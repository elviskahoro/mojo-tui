"""Python-facing extension for tui (#84): coarse calls + the Program loop.

Boundary rules (docs/python-api-design.md):
- Coarse calls only: a whole table/string/model crosses in one call.
- Messages and commands cross as plain values (dict / str), matching the
  closed message union (D1) and commands-as-data (D2):
    msg  = {"kind": "key", "key": "up"|"down"|"r"|"q"|..., "code": int}
         | {"kind": "tick", "at_ns": int}
         | {"kind": "window", "width": int, "height": int}
         | {"kind": "quit", "code": int}
         | {"kind": "app", "name": str}
    cmd  = ""            (none)
         | "quit"
         | "emit:<name>" (enqueue {"kind": "app", "name": <name>} next)
  Any other cmd raises Error -- unsupported commands must fail loudly,
  never be silently dropped.
- run_app calls model.update(msg) then model.view() on the calling
  (loop) thread only; command threads never touch Python objects (D4/GIL).
"""

from std.os import abort
from std.python import Python, PythonObject
from std.python.bindings import PythonModuleBuilder

from tui.style import Color, Style, Table, color, strip_ansi, width


def _cmd_name(cmd: String) -> String:
    # "emit:<name>" -> "<name>"; callers check the prefix first.
    var out = String("")
    var seen_colon = False
    for ch in cmd.codepoints():
        if seen_colon:
            out += String(ch)
        elif String(ch) == ":":
            seen_colon = True
    return out^


def run_app(model: PythonObject, messages: PythonObject) raises -> PythonObject:
    """Run the scripted message loop against a Python model.

    Returns {"frames": [view(), ...], "quit": bool}. One frame is appended
    after every update call, including the quit/emit-triggering one, so
    frames[i] is the view after messages[i] (emit-inserted messages get
    their own frame). Stops early on a "quit" command (quit=True) or when
    the message list is exhausted (quit=False).
    """
    var pending = List[PythonObject]()
    for m in messages:
        pending.append(m)
    var frames = Python.list()
    var quit_flag = False
    var i = 0
    while i < len(pending):
        var cmd_obj = model.update(pending[i])
        var frame = model.view()
        frames.append(String(frame))
        var cmd = String(cmd_obj)
        if cmd == "":
            pass
        elif cmd == "quit":
            quit_flag = True
            break
        elif cmd.byte_length() > 5 and String(cmd[byte=0:5]) == "emit:":
            var app_msg = Python.dict()
            app_msg["kind"] = PythonObject("app")
            app_msg["name"] = PythonObject(_cmd_name(cmd))
            pending.insert(i + 1, app_msg^)
        else:
            raise Error("run_app: unsupported cmd from update(): '" + cmd + "'")
        i += 1
    var out = Python.dict()
    out["frames"] = frames
    out["quit"] = PythonObject(quit_flag)
    return out^


def render_table(rows: PythonObject) raises -> PythonObject:
    """Render a bordered table from a Python list[list[str]] in one call."""
    var data = List[List[String]]()
    for r in rows:
        var row = List[String]()
        for c in r:
            row.append(String(c))
        data.append(row^)
    var t = Table().rows(data)
    return PythonObject(t.render())


def style_render(
    text: PythonObject, fg: PythonObject, bold: PythonObject
) raises -> PythonObject:
    """Style.render(text) with an optional fg colour spec and bold flag.

    fg is "" (no colour) or any spec tui.style.color.color parses
    ("#RRGGBB", "#RGB", "0".."255", ...)."""
    var s = Style()
    var fg_str = String(fg)
    if fg_str != "":
        s = s.foreground(Optional[Color](color(fg_str)))
    if Bool(py=bold):
        s = s.bold(True)
    return PythonObject(s.render(String(text)))


def color_rgba16(spec: PythonObject) raises -> PythonObject:
    """Parse a colour spec; return [r, g, b, a] as Go-style 16-bit values."""
    var c = color(String(spec))
    var v = c.rgba16()
    var out = Python.list()
    out.append(PythonObject(Int(v[0])))
    out.append(PythonObject(Int(v[1])))
    out.append(PythonObject(Int(v[2])))
    out.append(PythonObject(Int(v[3])))
    return out^


def strip_ansi_text(text: PythonObject) raises -> PythonObject:
    return PythonObject(strip_ansi(String(text)))


def text_width(text: PythonObject) raises -> PythonObject:
    return PythonObject(width(String(text)))


@export
def PyInit_tui_ext() abi("C") -> PythonObject:
    try:
        var m = PythonModuleBuilder("tui_ext")
        m.def_function[run_app](
            "run_app",
            docstring="Run scripted messages through a Python model's update/view",
        )
        m.def_function[render_table](
            "render_table", docstring="Render list[list[str]] as a bordered table"
        )
        m.def_function[style_render](
            "style_render", docstring="Render text with fg colour spec + bold"
        )
        m.def_function[color_rgba16](
            "color_rgba16", docstring="Colour spec -> [r,g,b,a] 16-bit values"
        )
        m.def_function[strip_ansi_text]("strip_ansi", docstring="Strip ANSI escapes")
        m.def_function[text_width](
            "text_width", docstring="Terminal cell width of a string"
        )
        return m.finalize()
    except e:
        abort(String("error creating tui_ext: ", e))
