"""Freeze: beautiful code screenshots (port of charmbracelet/freeze).

SVG output only in this port (D18): input is a file, `-`/piped stdin, or
`--execute` command output. Output defaults to `<input-stem>.svg` (or
`freeze.svg` for stdin), `-` writes the SVG to stdout, and `.png`/`.webp`
outputs are rejected. Interactive mode (`-i`) collects the common
options through a huh form.
"""

from std.ffi import c_int, external_call
from std.memory import ArcPointer, stack_allocation
from std.sys import argv

from tui.cobra import ArgsRule, Command, CommandTree, Invocation, NoState, SLOT_RUN
from tui.fang.execute import Settings, execute_with
from tui.freeze import (
    FreezeConfig,
    cut_lines,
    expand_padding,
    render_svg,
    template_config,
    wrap_lines,
)
from tui.glow import file_extension, is_directory
from tui.huh.form import Form, FormField
from tui.huh.run import run_form
from tui.pflag.flagset import FlagSet
from tui.tea.ffi import getenv
from tui.term.ffi import open_dev_tty, string_to_c_bytes
from tui.term.tty import is_terminal, now_ms, read_fd, write_fd

comptime VERSION = "0.1.0"


def exit(code: Int):
    var _ = external_call["exit", Int](code)


def _args() -> List[String]:
    var raw = argv()
    var out = List[String]()
    for i in range(1, len(raw)):
        out.append(String(raw[i]))
    return out^


struct FlagReader(Movable):
    """Typed view over an Invocation's flags (no env layer upstream;
    freeze reads config JSON + flags only)."""

    var fs: ArcPointer[FlagSet]

    def __init__(out self, var fs: ArcPointer[FlagSet]):
        self.fs = fs^

    def changed(mut self, name: String) raises -> Bool:
        return self.fs[].changed(name)

    def get_str(mut self, name: String) raises -> String:
        return self.fs[].get_string(name)

    def get_bool(mut self, name: String) raises -> Bool:
        return self.fs[].get_bool(name)

    def get_float(mut self, name: String) raises -> Float64:
        return self.fs[].get_float64(name)

    def get_int(mut self, name: String) raises -> Int:
        return self.fs[].get_int(name)


def _str(mut fr: FlagReader, name: String) raises -> String:
    return fr.get_str(name)


def _bool(mut fr: FlagReader, name: String) raises -> Bool:
    return fr.get_bool(name)


def _float(mut fr: FlagReader, name: String) raises -> Float64:
    return fr.get_float(name)


def _int(mut fr: FlagReader, name: String) raises -> Int:
    return fr.get_int(name)


def _c_open(path: String, flags: Int) raises -> Int:
    """`open(2)` by path (see gum/glow: builtin open() lowering conflicts
    with term.ffi's external_call["open"])."""
    comptime U8L = Scalar[DType.uint8]
    var src = string_to_c_bytes(path)
    var buf = stack_allocation[4096, U8L]()
    if len(src) > 4096:
        raise Error("path too long: " + path)
    var i = 0
    while i < len(src):
        buf[unsafe_offset=i] = src[i]
        i += 1
    var fd = external_call["open", Int, num_fixed_args=2](
        buf.unsafe_bitcast[Scalar[DType.int64]](), c_int(flags), c_int(420)
    )
    if fd < 0:
        raise Error("cannot open file: " + path)
    return Int(fd)


def _read_file(path: String) raises -> String:
    var fd = _c_open(path, 0)
    var acc = List[UInt8]()
    var failed = False
    try:
        while True:
            var chunk = List[UInt8]()
            var n = read_fd(fd, chunk)
            if n == 0:
                break
            for b in chunk:
                acc.append(b)
    except:
        failed = True
    _ = external_call["close", c_int](c_int(fd))
    if failed:
        raise Error("cannot read file: " + path)
    return String(unsafe_from_utf8=acc)


def _write_file(path: String, content: String) raises:
    var fd = _c_open(path, 577)
    _ = write_fd(fd, content)
    _ = external_call["close", c_int](c_int(fd))


def _read_stdin() raises -> String:
    var out = String()
    try:
        while True:
            out += input() + "\n"
    except:
        pass
    return out^


def _system(cmd: String) -> Int:
    var buf = List[UInt8]()
    for b in cmd.as_bytes():
        buf.append(b)
    buf.append(0)
    return Int(external_call["system", c_int](buf.unsafe_ptr()))


def _parse_floats(raw: String) -> List[Float64]:
    var out = List[Float64]()
    if raw.byte_length() == 0:
        return out^
    for part in raw.split(","):
        var t = String(part).strip()
        if t.byte_length() > 0:
            try:
                out.append(Float64(t))
            except:
                pass
    return out^


def _parse_ints(raw: String) -> List[Int]:
    var out = List[Int]()
    if raw.byte_length() == 0:
        return out^
    for part in raw.split(","):
        var t = String(part).strip()
        if t.byte_length() > 0:
            try:
                out.append(Int(t))
            except:
                pass
    return out^


def _duration_seconds(raw: String) -> Float64:
    """Go duration subset for --execute.timeout: 500ms, 2s, 1m, bare=ns."""
    var t = raw.strip()
    if t.byte_length() == 0:
        return 10.0
    try:
        if t.endswith("ms"):
            return Float64(Int(String(t[byte = 0 : t.byte_length() - 2]))) / 1000.0
        if t.endswith("s"):
            return Float64(t[byte = 0 : t.byte_length() - 1])
        if t.endswith("m"):
            return Float64(t[byte = 0 : t.byte_length() - 1]) * 60.0
        return Float64(t) / 1e9
    except:
        return 10.0


def _config_from_flags(mut fr: FlagReader) raises -> Tuple[FreezeConfig, String, String]:
    """Template config overlaid with explicitly-changed flags, then the
    interactive form when -i is set."""
    var cfg_name = _str(fr, "config")
    var tmpl = template_config(cfg_name)
    var cfg = tmpl.value().copy() if tmpl else FreezeConfig()
    if not tmpl and cfg_name.byte_length() > 0 and cfg_name != "default":
        # A user config path: read it if it exists (base.json shape),
        # otherwise upstream falls back to base defaults silently.
        try:
            var text = _read_file(cfg_name)
            _apply_json_config(cfg, text)
        except:
            pass
    if fr.changed("background"):
        cfg.background = _str(fr, "background")
    if fr.changed("margin"):
        cfg.margin = expand_padding(_parse_floats(_str(fr, "margin")))
    if fr.changed("padding"):
        cfg.padding = expand_padding(_parse_floats(_str(fr, "padding")))
    if fr.changed("window"):
        cfg.window = _bool(fr, "window")
    if fr.changed("width"):
        cfg.width = _float(fr, "width")
    if fr.changed("height"):
        cfg.height = _float(fr, "height")
    if fr.changed("theme"):
        cfg.theme = _str(fr, "theme")
    if fr.changed("wrap"):
        cfg.wrap = _int(fr, "wrap")
    if fr.changed("border.radius"):
        cfg.border_radius = _float(fr, "border.radius")
    if fr.changed("border.width"):
        cfg.border_width = _float(fr, "border.width")
    if fr.changed("border.color"):
        cfg.border_color = _str(fr, "border.color")
    if fr.changed("shadow.blur"):
        cfg.shadow_blur = _float(fr, "shadow.blur")
    if fr.changed("shadow.x"):
        cfg.shadow_x = _float(fr, "shadow.x")
    if fr.changed("shadow.y"):
        cfg.shadow_y = _float(fr, "shadow.y")
    if fr.changed("font.family"):
        cfg.font_family = _str(fr, "font.family")
    if fr.changed("font.size"):
        cfg.font_size = _float(fr, "font.size")
    if fr.changed("line-height"):
        cfg.line_height = _float(fr, "line-height")
    if fr.changed("show-line-numbers"):
        cfg.show_line_numbers = _bool(fr, "show-line-numbers")
    var lang = String()
    var outp = String()
    if _bool(fr, "interactive"):
        var io = _interactive_form(cfg)
        lang = io[0]
        outp = io[1]
    return (cfg^, lang^, outp^)


def _apply_json_config(mut cfg: FreezeConfig, text: String):
    """Minimal base.json-shaped reader: string/number/bool fields by key
    search (full JSON parsing is not needed for the flat config)."""
    var bg = _json_string(text, "background")
    if bg.byte_length() > 0:
        cfg.background = bg
    var th = _json_string(text, "theme")
    if th.byte_length() > 0:
        cfg.theme = th
    var fam = _json_string(text, "family")
    if fam.byte_length() > 0:
        cfg.font_family = fam
    var lh = _json_number(text, "line_height")
    if lh != 0.0:
        cfg.line_height = lh
    var sz = _json_number(text, "size")
    if sz != 0.0:
        cfg.font_size = sz
    if _json_bool(text, "window"):
        cfg.window = True
    var pad = _json_numbers(text, "padding")
    if len(pad) > 0:
        cfg.padding = expand_padding(pad)
    var mar = _json_numbers(text, "margin")
    if len(mar) > 0:
        cfg.margin = expand_padding(mar)


def _json_string(text: String, key: String) -> String:
    var at = text.find('"' + key + '"')
    if not at:
        return String()
    var rest = String(text[byte = at.value() + key.byte_length() + 2 :])
    var colon = rest.find(":")
    if not colon:
        return String()
    var r = String(rest[byte = colon.value() + 1 :].strip())
    if not r.startswith('"'):
        return String()
    var end = r.find('"', 1)
    if not end:
        return String()
    return String(r[byte = 1 : end.value()])


def _json_number(text: String, key: String) -> Float64:
    var at = text.find('"' + key + '"')
    if not at:
        return 0.0
    var rest = String(text[byte = at.value() + key.byte_length() + 2 :])
    var colon = rest.find(":")
    if not colon:
        return 0.0
    var r = String(rest[byte = colon.value() + 1 :].strip())
    var tok = String()
    for cp in r.codepoint_slices():
        var c = String(cp)
        var cb = c.as_bytes()[0]
        if (cb >= 48 and cb <= 57) or c in ["-", ".", "e", "E", "+"]:
            tok += c
        else:
            break
    try:
        return Float64(tok) if tok.byte_length() > 0 else 0.0
    except:
        return 0.0


def _json_bool(text: String, key: String) -> Bool:
    var at = text.find('"' + key + '"')
    if not at:
        return False
    var rest = String(text[byte = at.value() + key.byte_length() + 2 :])
    return ": true" in rest[byte = 0 : min(rest.byte_length(), 16)]


def _json_numbers(text: String, key: String) -> List[Float64]:
    var out = List[Float64]()
    var at = text.find('"' + key + '"')
    if not at:
        return out^
    var rest = String(text[byte = at.value() + key.byte_length() + 2 :])
    var open_b = rest.find("[")
    if not open_b:
        # Scalar form ("margin": "0" upstream quirk) — one number.
        var n = _json_number(text, key)
        out.append(n)
        return out^
    var close_b = rest.find("]", open_b.value())
    if not close_b:
        return out^
    var body = String(rest[byte = open_b.value() + 1 : close_b.value()])
    for part in body.split(","):
        var t = String(part).strip()
        if t.byte_length() > 0:
            try:
                out.append(Float64(t))
            except:
                pass
    return out^


def _interactive_form(mut cfg: FreezeConfig) raises -> Tuple[String, String]:
    """-i: collect the common options through a huh form (stderr UI).
    Empty answers keep the current values."""
    var names = List[String]()
    names.append("background")
    names.append("theme")
    names.append("language")
    names.append("output")
    names.append("font size")
    names.append("line height")
    names.append("border radius")
    names.append("shadow blur")
    var fields = List[FormField]()
    for n in names:
        var f = FormField.input(n)
        f.title = n
        fields.append(f^)
    var groups = List[List[FormField]]()
    groups.append(fields^)
    var form = Form(groups^)
    form.set_show_help(True)
    var res = run_form(form, 0, 2, 0)
    if res == "timeout":
        exit(124)
    if res != "":
        exit(130)
    var vals = List[String]()
    for f in form.groups[0]:
        vals.append(f.value())
    if vals[0].byte_length() > 0:
        cfg.background = vals[0]
    if vals[1].byte_length() > 0:
        cfg.theme = vals[1]
    # vals[2] (language) and vals[3] (output) are applied by run() via
    # the shared slots below.
    if vals[4].byte_length() > 0:
        try:
            cfg.font_size = Float64(vals[4])
        except:
            pass
    if vals[5].byte_length() > 0:
        try:
            cfg.line_height = Float64(vals[5])
        except:
            pass
    if vals[6].byte_length() > 0:
        try:
            cfg.border_radius = Float64(vals[6])
        except:
            pass
    if vals[7].byte_length() > 0:
        try:
            cfg.shadow_blur = Float64(vals[7])
        except:
            pass
    return (vals[2].copy(), vals[3].copy())


def _stem(path: String) -> String:
    var base = path.copy()
    var slash = base.rfind("/").or_else(-1)
    if slash >= 0:
        var tail = String(base[byte = slash + 1 :])
        base = tail^
    var ext = file_extension(base)
    if ext.byte_length() > 0:
        var stem = String(base[byte = 0 : base.byte_length() - ext.byte_length() - 1])
        base = stem^
    return base^


def _execute(cmd: String, timeout_s: Float64) raises -> String:
    """Capture command output (stdout+stderr) with a timeout; PTY
    capture (upstream) is not ported — piped output loses terminal
    control codes' spacing for ANSI programs."""
    var tmp = "/tmp/freeze-" + String(now_ms()) + ".out"
    var wrapped = "timeout " + String(timeout_s) + "s sh -c " + _quote(cmd)
    var rc = _system(wrapped + " > " + tmp + " 2>&1")
    var body = String()
    try:
        body = _read_file(tmp)
    except:
        pass
    _ = _system("rm -f " + tmp)
    if ((rc >> 8) & 255) == 124:
        raise Error("execution timed out: " + cmd)
    if body.byte_length() == 0:
        raise Error("no command output")
    return body^


def _quote(s: String) -> String:
    return "'" + s.replace("'", "'\\''") + "'"


def run(mut fr: FlagReader, args: List[String]) raises:
    var cfg_pack = _config_from_flags(fr)
    var cfg = cfg_pack[0].copy()
    var language = _str(fr, "language")
    var output = _str(fr, "output")
    if cfg_pack[1].byte_length() > 0:
        language = cfg_pack[1]
    if cfg_pack[2].byte_length() > 0:
        output = cfg_pack[2]
    var execute_cmd = _str(fr, "execute")
    var text = String()
    var source_name = String()
    var from_stdin = False
    if execute_cmd.byte_length() > 0:
        text = _execute(execute_cmd, _duration_seconds(_str(fr, "execute.timeout")))
        source_name = "ansi"
        if language.byte_length() == 0:
            language = "ansi"
    elif len(args) > 0 and args[0] != "-":
        source_name = args[0]
        if is_directory(source_name):
            raise Error("freeze: " + source_name + " is a directory")
        text = _read_file(source_name)
    elif len(args) > 0 or not is_terminal(0):
        from_stdin = True
        text = _read_stdin()
        source_name = "-"
    else:
        raise Error("no input: pass a file, pipe stdin, or use --execute")
    if language.byte_length() == 0:
        language = file_extension(source_name)
    # 1-based --lines (start,end) -> cut_lines' 0-based window.
    var win = _parse_ints(_str(fr, "lines"))
    var adjusted = List[Int]()
    for w in win:
        adjusted.append(w - 1)
    text = cut_lines(text, adjusted)
    if cfg.wrap > 0:
        text = wrap_lines(text, cfg.wrap)
    if text.strip().byte_length() == 0:
        raise Error("no input: check --lines is within bounds")
    var svg = render_svg(text, language, cfg)
    if output.byte_length() == 0 or output == "{{.svg}}":
        if source_name == "-" or source_name == "ansi":
            output = "freeze.svg"
        else:
            output = _stem(source_name) + ".svg"
    if output.endswith(".png") or output.endswith(".webp"):
        raise Error("freeze: png/webp output is not supported in this port (SVG only)")
    if output == "-":
        print(svg)
        return
    _write_file(output, svg)
    print("WROTE " + output)


def _build() raises -> CommandTree[NoState]:
    var root = Command[NoState]("freeze [input]")
    root.short = "Beautiful code screenshots"
    root.hooks.run = "freeze"
    root.args = Optional[ArgsRule](ArgsRule.maximum_n(1))
    var tree = CommandTree[NoState](root^, NoState())
    var fs = tree.flags(tree.root())
    _ = fs[].string("background", "", "Apply a background fill.", "b")
    _ = fs[].string("margin", "", "Apply margin to the window.", "m")
    _ = fs[].string("padding", "", "Apply padding to the code.", "p")
    _ = fs[].bool("window", False, "Display window controls.")
    _ = fs[].float64("width", 0.0, "Width of terminal window.", "W")
    _ = fs[].float64("height", 0.0, "Height of terminal window.", "H")
    _ = fs[].string("config", "default", "Base configuration file or template.", "c")
    _ = fs[].bool("interactive", False, "Use an interactive form for configuration options.", "i")
    _ = fs[].string("language", "", "Language of code file.", "l")
    _ = fs[].string("theme", "", "Theme to use for syntax highlighting.", "t")
    _ = fs[].int("wrap", 0, "Wrap lines at a specific width.", "w")
    _ = fs[].string("output", "", "Output location for {{.svg}}, {{.png}}, or {{.webp}}.", "o")
    _ = fs[].string("execute", "", "Capture output of command execution.", "x")
    _ = fs[].string("execute.timeout", "10s", "Execution timeout.")
    _ = fs[].float64("border.radius", 0.0, "Corner radius of window.", "r")
    _ = fs[].float64("border.width", 0.0, "Border width thickness.")
    _ = fs[].string("border.color", "", "Border color.")
    _ = fs[].float64("shadow.blur", 0.0, "Shadow Gaussian Blur.")
    _ = fs[].float64("shadow.x", 0.0, "Shadow offset {{x}} coordinate.")
    _ = fs[].float64("shadow.y", 0.0, "Shadow offset {{y}} coordinate.")
    _ = fs[].string("font.family", "", "Font family to use for code.")
    _ = fs[].string("font.file", "", "Font file to embed.")
    _ = fs[].float64("font.size", 0.0, "Font size to use for code.")
    _ = fs[].bool("font.ligatures", True, "Use ligatures in the font.")
    _ = fs[].float64("line-height", 0.0, "Line height relative to font size.")
    _ = fs[].string("lines", "", "Lines to capture (start,end).")
    _ = fs[].bool("show-line-numbers", False, "Show line numbers.")
    return tree^


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    if slot != SLOT_RUN:
        return
    var fr = FlagReader(inv.flags())
    run(fr, inv.args())


def main() raises:
    var tree = _build()
    var st = Settings()
    st.version = VERSION
    var res = execute_with[NoState](tree, _args(), st, _hook)
    if res:
        exit(1)
