#!/usr/bin/env python3
"""Generate tests/w36_data.mojo (task W3.6, decision D16).

Golden sources (all read-only, committed under tests/goldens/bubbletea):

- input/translation.json            RT-100 input->message corpus (also pins
                                    RT-103..RT-105, RT-108, RT-110..RT-114 rows)
- unit/keyboard_enhancements_msg.json  RT-108 accessor table (flags 0..31)
- unit/msg_strings.json             String()/IsDark()/Clipboard() of reply
                                    messages (RT-110/111/113/114 + RT-100)
- unit/mouse_strings.json           the four mouse message String()s
- unit/key_strings.json             KeyPress/KeyReleaseMsg.String (RT-100)
- lifecycle/lifecycle.json          RT-106 shouldQuerySynchronizedOutput env
                                    table (key RT-106_should_query_synchronized_output)
- query/*.golden                    the query emitters' exact bytes
                                    (RT-109..RT-115, RT-116/RT-051 raw write)

The query-golden rows embed each full session and the expected emitter
output; this script asserts the expected bytes occur verbatim inside the
committed session before writing them, so a hand-written expectation can
never drift from the golden.

Regenerate with: python3 tools/goldens/gen_w36_data.py
"""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GOLD = ROOT / "tests" / "goldens" / "bubbletea"
OUT = ROOT / "tests" / "w36_data.mojo"


def mojo_str(s: str) -> str:
    out = s.replace("\\", "\\\\").replace('"', '\\"')
    out = out.replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
    return f'"{out}"'


def bytes_call(data: bytes) -> str:
    return "bs(" + ",".join(str(b) for b in data) + ")"


def str_list(items) -> str:
    return "strs(" + ",".join(mojo_str(i) for i in items) + ")"


def parse_update_msg(m: str):
    """'tea.KeyPressMsg "a"' -> (kind, text, flags, x, y, mode, value);
    'uv.*' -> ('Unknown', ...)."""
    if m.startswith("uv."):
        return ("Unknown", "", -1, -1, -1, -1, -1)
    kind = m[len("tea.") :].split(" ", 1)[0].split("{", 1)[0]
    text = ""
    flags = x = y = mode = value = -1
    q = re.search(r'"((?:[^"\\]|\\.)*)"', m)
    if q:
        text = q.group(1)
        # %q-style escapes in the golden's rendering of String()
        text = text.replace("\\n", "\n").replace("\\t", "\t")
        text = text.replace("\\r", "\r").replace("\\\\", "\\")
        text = text.replace('\\\"', '"')
    f = re.search(r"\{Flags:(\d+)\}", m)
    if f:
        flags = int(f.group(1))
    c = re.search(r"\{X:(\d+) Y:(\d+)\}", m)
    if c:
        x, y = int(c.group(1)), int(c.group(2))
    r = re.search(r"\{Mode:(\d+) Value:(\d+)\}", m)
    if r:
        mode, value = int(r.group(1)), int(r.group(2))
    return (kind, text, flags, x, y, mode, value)


def gen_translation():
    rows = json.loads((GOLD / "input" / "translation.json").read_text())
    out = []
    for row in rows:
        input_bytes = row["input"].encode()
        exps = [parse_update_msg(m) for m in row["update_msgs"]]
        out.append((row["case"], input_bytes, exps))
    return out


def gen_kbd():
    rows = json.loads((GOLD / "unit" / "keyboard_enhancements_msg.json").read_text())
    return [
        (
            r["flags"],
            r["SupportsKeyDisambiguation"],
            r["SupportsEventTypes"],
            r["SupportsAlternateKeys"],
            r["SupportsAllKeysAsEscapeCodes"],
            r["SupportsAssociatedText"],
        )
        for r in rows
    ]


def gen_msg_strings():
    rows = json.loads((GOLD / "unit" / "msg_strings.json").read_text())
    out = []
    for r in rows:
        kind = r["type"].split(".", 1)[1]
        text = r.get("String", r.get("profile_String", ""))
        sel = r.get("Clipboard", "")
        is_dark = r.get("IsDark", False)
        profile = r.get("profile_String", "")
        out.append((kind, text, sel, is_dark, profile))
    return out


def gen_mouse():
    rows = json.loads((GOLD / "unit" / "mouse_strings.json").read_text())
    return [
        (
            r["button"],
            r["mod"],
            r["MouseClickMsg"],
            r["MouseReleaseMsg"],
            r["MouseWheelMsg"],
            r["MouseMotionMsg"],
        )
        for r in rows
    ]


def gen_keys():
    rows = json.loads((GOLD / "unit" / "key_strings.json").read_text())
    out = []
    for r in rows:
        k = r["key"]
        out.append(
            (
                k["code"],
                k["mod"],
                k["shifted_code"],
                k["base_code"],
                k["is_repeat"],
                k["text"],
                r["String"],
                r["Keystroke"],
                r["KeyPressMsg.String"],
            )
        )
    return out


def gen_env():
    data = json.loads((GOLD / "lifecycle" / "lifecycle.json").read_text())
    rows = data["RT-106_should_query_synchronized_output"]
    return [(r["environ"], r["queries_sync_output"]) for r in rows]


QUERY_GOLDENS = [
    # (label, golden file, expected emitter output)
    ("set_clipboard", "query/set_clipboard.golden", "\x1b]52;c;aGkgdGhlcmU=\x07"),
    ("set_primary_clipboard", "query/set_primary_clipboard.golden", "\x1b]52;p;aGk=\x07"),
    ("read_clipboard", "query/read_clipboard.golden", "\x1b]52;c;?\x07"),
    ("read_primary_clipboard", "query/read_primary_clipboard.golden", "\x1b]52;p;?\x07"),
    ("request_background_color", "query/request_background_color.golden", "\x1b]11;?\x07"),
    ("request_foreground_color", "query/request_foreground_color.golden", "\x1b]10;?\x07"),
    ("request_cursor_color", "query/request_cursor_color.golden", "\x1b]12;?\x07"),
    ("request_cursor_position", "query/request_cursor_position.golden", "\x1b[6n"),
    ("request_terminal_version", "query/request_terminal_version.golden", "\x1b[>q"),
    ("request_capability", "query/request_capability.golden", "\x1bP+q524742\x1b\\"),
    (
        "request_program_status_support",
        "query/request_program_status_support.golden",
        "\x1b]7501;?\x07",
    ),
    ("raw_write", "query/raw.golden", "\x1b]0;raw\x07"),
]


def gen_queries():
    out = []
    for label, rel, expected in QUERY_GOLDENS:
        session = (GOLD / rel).read_bytes()
        assert expected.encode() in session, (
            f"{rel}: expected emitter bytes not found in the committed golden"
        )
        out.append((label, expected, session))
    return out


def call_lines(name: str, args, indent: int) -> list:
    """Emit NAME(args) the way `mojo format -l 88` would: inline when the
    whole call fits in 88 columns, else one argument per line."""
    inline = " " * indent + name + "(" + ", ".join(args) + ")"
    if len(inline) <= 88:
        return [inline]
    lines = [" " * indent + name + "("]
    for a in args:
        lines.append(" " * (indent + 4) + a + ",")
    lines.append(" " * indent + ")")
    return lines


def append_lines(name: str, args) -> list:
    """Emit `out.append(NAME(args))` the way mojo format would."""
    inner = name + "(" + ", ".join(args) + ")"
    if len("    out.append(" + inner + ")") <= 88:
        return ["    out.append(" + inner + ")"]
    if len("        " + inner) <= 88:
        return ["    out.append(", "        " + inner, "    )"]
    lines = ["    out.append("]
    lines.extend(call_lines(name, args, 8))
    lines.append("    )")
    return lines


def main():
    translation = gen_translation()
    kbd = gen_kbd()
    msg_strings = gen_msg_strings()
    mouse = gen_mouse()
    keys = gen_keys()
    env = gen_env()
    queries = gen_queries()

    lines = []
    w = lines.append
    w('"""GENERATED FILE \u2014 do not edit by hand.')
    w("")
    w("Golden cases for tests/test_w36_input.mojo and")
    w("tests/test_w36_queries.mojo (task W3.6, D16). Source of truth:")
    w("tests/goldens/bubbletea/ (see the generator header for the exact")
    w("files and requirement IDs).")
    w("Regenerate with: python3 tools/goldens/gen_w36_data.py")
    w('"""')
    w("")
    w("from std.collections import List")
    w("")
    w("")
    w("def bs(*xs: Int) -> List[UInt8]:")
    w("    var out = List[UInt8](capacity=len(xs))")
    w("    for b in xs:")
    w("        out.append(UInt8(b))")
    w("    return out^")
    w("")
    w("")
    w("def strs(*xs: String) -> List[String]:")
    w("    var out = List[String](capacity=len(xs))")
    w("    for s in xs:")
    w("        out.append(String(s))")
    w("    return out^")
    w("")
    w("")
    w("def exps(*xs: W36Expect) -> List[W36Expect]:")
    w("    var out = List[W36Expect](capacity=len(xs))")
    w("    for e in xs:")
    w("        out.append(e)")
    w("    return out^")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36Expect(Copyable, ImplicitlyCopyable, Movable):")
    w('    """One expected message: kind name, String() text, and the')
    w("    KeyboardEnhancements/CursorPosition/ModeReport integer fields")
    w('    (-1 when unused)."""')
    w("")
    w("    var kind: String")
    w("    var text: String")
    w("    var flags: Int")
    w("    var x: Int")
    w("    var y: Int")
    w("    var mode: Int")
    w("    var value: Int")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36Case(Copyable, Movable):")
    w("    var label: String")
    w("    var input: List[UInt8]")
    w("    var expected: List[W36Expect]")
    w("")
    w("")
    w("def w36_translation_cases() -> List[W36Case]:")
    w("    var out = List[W36Case]()")
    for label, data, exps in translation:
        w("    out.append(")
        w("        W36Case(")
        w("            label=" + mojo_str(label) + ",")
        bl = call_lines("bs", [str(b) for b in data], 0)
        if len(bl) == 1:
            w("            input=" + bl[0].strip())
        else:
            w("            input=bs(")
            for b in data:
                w("                " + str(b) + ",")
            w("            )")
        w("            expected=exps(")
        for kind, text, flags, x, y, mode, value in exps:
            eargs = [
                "kind=" + mojo_str(kind),
                "text=" + mojo_str(text),
                "flags=" + str(flags),
                "x=" + str(x),
                "y=" + str(y),
                "mode=" + str(mode),
                "value=" + str(value),
            ]
            for el in call_lines("W36Expect", eargs, 16):
                w(el)
        w("            ),")
        w("        )")
        w("    )")
    w("    return out^")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36KbdRow(Copyable, ImplicitlyCopyable, Movable):")
    w("    var flags: Int")
    w("    var disambiguation: Bool")
    w("    var event_types: Bool")
    w("    var alternate: Bool")
    w("    var all_keys: Bool")
    w("    var associated: Bool")
    w("")
    w("")
    w("def w36_kbd_rows() -> List[W36KbdRow]:")
    w("    var out = List[W36KbdRow]()")
    for flags, d, e, a, k, t in kbd:
        args = [
            "flags=" + str(flags),
            "disambiguation=" + str(d),
            "event_types=" + str(e),
            "alternate=" + str(a),
            "all_keys=" + str(k),
            "associated=" + str(t),
        ]
        for al in append_lines("W36KbdRow", args):
            w(al)
    w("    return out^")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36MsgRow(Copyable, ImplicitlyCopyable, Movable):")
    w("    var kind: String")
    w("    var text: String")
    w("    var selection: String")
    w("    var is_dark: Bool")
    w("    var profile: String")
    w("")
    w("")
    w("def w36_msg_rows() -> List[W36MsgRow]:")
    w("    var out = List[W36MsgRow]()")
    for kind, text, sel, is_dark, profile in msg_strings:
        args = [
            "kind=" + mojo_str(kind),
            "text=" + mojo_str(text),
            "selection=" + mojo_str(sel),
            "is_dark=" + str(is_dark),
            "profile=" + mojo_str(profile),
        ]
        for al in append_lines("W36MsgRow", args):
            w(al)
    w("    return out^")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36MouseRow(Copyable, ImplicitlyCopyable, Movable):")
    w("    var button: Int")
    w("    var mod: Int")
    w("    var click: String")
    w("    var release: String")
    w("    var wheel: String")
    w("    var motion: String")
    w("")
    w("")
    w("def w36_mouse_rows() -> List[W36MouseRow]:")
    w("    var out = List[W36MouseRow]()")
    for button, mod, click, release, wheel, motion in mouse:
        args = [
            "button=" + str(button),
            "mod=" + str(mod),
            "click=" + mojo_str(click),
            "release=" + mojo_str(release),
            "wheel=" + mojo_str(wheel),
            "motion=" + mojo_str(motion),
        ]
        for al in append_lines("W36MouseRow", args):
            w(al)
    w("    return out^")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36KeyRow(Copyable, ImplicitlyCopyable, Movable):")
    w("    var code: Int")
    w("    var mod: Int")
    w("    var shifted_code: Int")
    w("    var base_code: Int")
    w("    var is_repeat: Bool")
    w("    var text: String")
    w("    var key_string: String")
    w("    var keystroke: String")
    w("    var press_string: String")
    w("")
    w("")
    w("def w36_key_rows() -> List[W36KeyRow]:")
    w("    var out = List[W36KeyRow]()")
    for code, mod, shifted, base, repeat, text, ks, stroke, press in keys:
        args = [
            "code=" + str(code),
            "mod=" + str(mod),
            "shifted_code=" + str(shifted),
            "base_code=" + str(base),
            "is_repeat=" + str(repeat),
            "text=" + mojo_str(text),
            "key_string=" + mojo_str(ks),
            "keystroke=" + mojo_str(stroke),
            "press_string=" + mojo_str(press),
        ]
        for al in append_lines("W36KeyRow", args):
            w(al)
    w("    return out^")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36EnvRow(Copyable, Movable):")
    w("    var env: List[String]")
    w("    var queries: Bool")
    w("")
    w("")
    w("def w36_env_rows() -> List[W36EnvRow]:")
    w("    var out = List[W36EnvRow]()")
    for environ, queries_flag in env:
        args = [
            "env=" + str_list(environ),
            "queries=" + str(queries_flag),
        ]
        for al in append_lines("W36EnvRow", args):
            w(al)
    w("    return out^")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct W36QueryGolden(Copyable, Movable):")
    w("    var label: String")
    w("    var expected: String")
    w("    var session: List[UInt8]")
    w("")
    w("")
    w("def w36_query_goldens() -> List[W36QueryGolden]:")
    w("    var out = List[W36QueryGolden]()")
    for label, expected, session in queries:
        w("    out.append(")
        w("        W36QueryGolden(")
        w("            label=" + mojo_str(label) + ",")
        w("            expected=" + mojo_str(expected) + ",")
        w("            session=bs(")
        for b in session:
            w("                " + str(b) + ",")
        w("            ),")
        w("        )")
        w("    )")
    w("    return out^")
    w("")

    OUT.write_text("\n".join(lines) + "\n")
    print(f"wrote {OUT} ({len(lines)} lines)")
    print(
        f"  translation={len(translation)} kbd={len(kbd)} msg={len(msg_strings)}"
        f" mouse={len(mouse)} keys={len(keys)} env={len(env)} queries={len(queries)}"
    )
