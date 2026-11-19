#!/usr/bin/env python3
"""Generate tests/w111_golden_data.mojo (task W1.11, D16).

Source of truth: the committed ultraviolet goldens
tests/goldens/ultraviolet/screen/<name>.json for the scenarios whose
requirement IDs intersect W1.11 (00 s4.18/s4.19), and
tests/goldens/ultraviolet/tabstop/tabstops.json (TERM-190). Inputs mirror
the Go generator tests/goldens/gen/cmd/ultraviolet/screen.go (same setup
order, one TerminalScreen reused across steps, per-step writer bytes).
Scenarios whose IDs belong to other tasks (insert_above -> TERM-177,
width_method_grapheme, styled_frame_profiles_*) are not converted here.

Regenerate with: python3 tools/goldens/gen_w111_data.py
"""

import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLDENS = os.path.join(ROOT, "tests", "goldens", "ultraviolet")
OUT = os.path.join(ROOT, "tests", "w111_golden_data.mojo")

# Call opcodes (mirrored by the runner in tests/test_w111_screen.mojo).
OPS = {
    "DISPLAY": 0,  # a=1 text (s1) / a=0 nil drawable
    "FLUSH": 1,
    "ENTER_ALT": 2,
    "EXIT_ALT": 3,
    "SHOW_CURSOR": 4,
    "HIDE_CURSOR": 5,
    "SET_CURSOR_POS": 6,  # a=x b=y
    "SET_CURSOR_STYLE": 7,  # a=shape b=blink
    "SET_CURSOR_COLOR": 8,  # a,b,c = rgb
    "SET_BG_COLOR": 9,
    "SET_FG_COLOR": 10,
    "ENABLE_PASTE": 11,
    "SET_MOUSE_MODE": 12,  # a
    "SET_MOUSE_ENCODING": 13,  # a
    "SET_KITTY": 14,  # a=flags
    "SET_TITLE": 15,  # s1
    "SET_PROGRESS": 16,  # a=state b=value
    "SET_PROGRAM_STATUS": 17,  # a=1 working(progress=b) / a=0 nil
    "SET_SYNC": 18,  # a=1/0
    "RESET": 19,
    "RESTORE": 20,
    "RESIZE": 21,  # a=w b=h
}

MOUSE_MODES = {"none": 0, "press": 1, "click": 2, "drag": 3, "motion": 4}
MOUSE_ENCODINGS = {"legacy": 0, "sgr": 1, "sgr-pixel": 2}
SHAPES = {"block": 0, "underline": 1, "bar": 2}
PROGRESS_STATES = {"none": 0, "default": 1, "error": 2, "indeterminate": 3, "warning": 4}

# The screen scenarios W1.11 owns (name -> note). Scenarios mixing in
# W1.10's renderer IDs (resize_*) are included because they pin TERM-188.
SCREEN_GOLDENS = [
    "inline_first_frame",
    "inline_single_cell_change",
    "altscreen_enter_display_exit",
    "altscreen_with_visible_cursor_and_kitty",
    "cursor_visible_positioned",
    "synchronized_updates",
    "inline_cursor_at_last_column",
    "reset_and_restore_all_modes",
    "reset_defaults",
    "reset_hidden_cursor_block_steady",
    "setters_repeated",
    "program_status",
    "resize_inline",
    "resize_altscreen",
]


def call(op, a=0, b=0, c=0, s1=""):
    return (OPS[op], a, b, c, s1)


def go_text(literal):
    """Decode the inner Go string literal of a Display("...") label."""
    return literal.replace("\\n", "\n")


def parse_op(label):
    """Split one golden step label into runner calls, in call order."""
    s = label.strip()

    if s == "Flush with nothing pending":
        return [call("FLUSH")]

    if s == "EnterAltScreen; Flush" or s == "EnterAltScreen again; Flush":
        return [call("ENTER_ALT"), call("FLUSH")]

    if s == "ExitAltScreen; Flush":
        return [call("EXIT_ALT"), call("FLUSH")]

    if s.startswith("Display(\"") and s.endswith("\")"):
        return [call("DISPLAY", a=1, s1=go_text(s[len("Display(\"") : -len("\")")]))]

    if s == "Display(nil) no change":
        return [call("DISPLAY", a=0)]

    if s.startswith("Resize(") and "; Display(" in s:
        resize, disp = s.split("; ", 1)
        w, h = resize[len("Resize(") : -1].split(",")
        text = disp[len("Display(\"") : -len("\")")]
        return [
            call("RESIZE", a=int(w), b=int(h)),
            call("DISPLAY", a=1, s1=go_text(text)),
        ]

    if s == "EnterAltScreen; Display(\"aaaa\\nbbbb\")":
        return [call("ENTER_ALT"), call("DISPLAY", a=1, s1="aaaa\nbbbb")]

    if s.startswith("ShowCursor; SetCursorPosition("):
        rest = s[len("ShowCursor; SetCursorPosition(") :]
        pos, disp = rest.split('); Display("', 1)
        x, y = pos.split(",")
        text = disp[: -len('")')]
        return [
            call("SHOW_CURSOR"),
            call("SET_CURSOR_POS", a=int(x), b=int(y)),
            call("DISPLAY", a=1, s1=go_text(text)),
        ]

    if s.startswith("SetCursorPosition("):
        rest = s[len("SetCursorPosition(") :]
        pos, disp = rest.split('); Display("', 1)
        x, y = pos.split(",")
        text = disp[: -len('")')]
        return [
            call("SET_CURSOR_POS", a=int(x), b=int(y)),
            call("DISPLAY", a=1, s1=go_text(text)),
        ]

    if s.startswith("SetSynchronizedUpdates("):
        on = s[len("SetSynchronizedUpdates(") : s.index(")")]
        rest = s.split("; ", 1)[1]
        var_disp = rest.split('; Display("', 1)[1]
        return [
            call("SET_SYNC", a=1 if on == "true" else 0),
            call("SHOW_CURSOR"),
            call("DISPLAY", a=1, s1=go_text(var_disp[: -len('")')])),
        ]

    if s == "ShowCursor; SetKeyboardEnhancements(3); Flush":
        return [call("SHOW_CURSOR"), call("SET_KITTY", a=3), call("FLUSH")]

    if s == "set all modes; Flush":
        # The Go generator's fixed sequence (screen.go genScreen).
        return [
            call("ENTER_ALT"),
            call("SHOW_CURSOR"),
            call("SET_CURSOR_STYLE", a=SHAPES["bar"], b=0),
            call("SET_CURSOR_COLOR", a=0x94, b=0x8A, c=0xE3),
            call("SET_BG_COLOR", a=0x22, b=0x22, c=0x22),
            call("SET_FG_COLOR", a=0xF7, b=0xF1, c=0xFF),
            call("ENABLE_PASTE"),
            call("SET_MOUSE_MODE", a=MOUSE_MODES["motion"]),
            call("SET_MOUSE_ENCODING", a=MOUSE_ENCODINGS["sgr"]),
            call("SET_KITTY", a=3),
            call("SET_TITLE", s1="demo"),
            call("SET_PROGRESS", a=PROGRESS_STATES["default"], b=50),
            call("SET_PROGRAM_STATUS", a=2),
            call("FLUSH"),
        ]

    if s == "Reset; Flush":
        return [call("RESET"), call("FLUSH")]

    if s == "Restore; Flush":
        return [call("RESTORE"), call("FLUSH")]

    if s == "ShowCursor; SetCursorStyle(block, blink=false); HideCursor; Flush":
        return [
            call("SHOW_CURSOR"),
            call("SET_CURSOR_STYLE", a=SHAPES["block"], b=0),
            call("HIDE_CURSOR"),
            call("FLUSH"),
        ]

    if s.endswith(" x2; Flush"):
        head = s[: -len(" x2; Flush")]
        if head == "EnableBracketedPaste":
            c1 = call("ENABLE_PASTE")
        elif head == "HideCursor":
            c1 = call("HIDE_CURSOR")
        elif head.startswith("SetMouseMode("):
            c1 = call("SET_MOUSE_MODE", a=MOUSE_MODES[head[len("SetMouseMode(") : -1]])
        elif head.startswith("SetWindowTitle("):
            c1 = call("SET_TITLE", s1=head[len('SetWindowTitle("') : -len('")')])
        elif head.startswith("SetCursorStyle("):
            shape, blink = head[len("SetCursorStyle(") : -1].split(",")
            c1 = call(
                "SET_CURSOR_STYLE", a=SHAPES[shape], b=1 if blink == "true" else 0
            )
        else:
            raise ValueError(f"unknown repeated setter: {label}")
        return [c1, c1, call("FLUSH")]

    if s == "SetProgramStatus(working 40%); Flush":
        return [call("SET_PROGRAM_STATUS", a=1, b=40), call("FLUSH")]

    if s == "SetProgramStatus(nil); Flush":
        return [call("SET_PROGRAM_STATUS", a=0), call("FLUSH")]

    raise ValueError(f"unrecognized golden op label: {label!r}")


def mojo_str(s):
    out = ['"']
    for ch in s:
        if ch == '"':
            out.append('\\"')
        elif ch == "\\":
            out.append("\\\\")
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif 32 <= ord(ch) < 127:
            out.append(ch)
        else:
            out.append("\\x%02x" % ord(ch))
    out.append('"')
    return "".join(out)


def emit_call(c):
    op, a, b, cc, s1 = c
    args = [str(op)]
    if a or b or cc or s1:
        args.append(str(a))
    if b or cc or s1:
        args.append(str(b))
    if cc or s1:
        args.append(str(cc))
    if s1:
        args.append(mojo_str(s1))
    return "W111Call(" + ", ".join(args) + ")"


def emit_int_list(values):
    if not values:
        return "List[Int]()"
    return "List[Int]([" + ", ".join(str(v) for v in values) + "])"


def gen_screen():
    chunks = []
    for name in SCREEN_GOLDENS:
        with open(os.path.join(GOLDENS, "screen", name + ".json")) as f:
            data = json.load(f)
        setup = data["setup"]
        lines = []
        lines.append(f'    # {name}: {setup["width"]}x{setup["height"]}')
        step_emits = []
        for step in data["steps"]:
            calls = parse_op(step["op"])
            call_str = ", ".join(emit_call(c) for c in calls)
            step_emits.append(
                "        W111Step(\n"
                f"            {mojo_str(step['op'])},\n"
                f"            List[W111Call]([{call_str}]),\n"
                f"            {mojo_str(step['out'])},\n"
                "        ),"
            )
        lines.append("    cases.append(")
        lines.append(f'        W111Case("{name}", {setup["width"]}, {setup["height"]},')
        lines.append("        List[W111Step]([")
        lines.extend(step_emits)
        lines.append("        ]),")
        lines.append("    ))")
        chunks.append("\n".join(lines))
    return chunks


def parse_tab_case(c):
    """One tabstop.json case -> fields for W111TabCase."""
    step = c["step"]
    fresh = step.startswith("DefaultTabStops") or step.startswith("NewTabStops") or step.startswith("Set(")
    create_width = 0
    create_interval = 0
    set_col = -1
    reset_col = -1
    resize_width = -1
    do_clear = False
    if step.startswith("DefaultTabStops("):
        create_width = int(step[len("DefaultTabStops(") : -1])
    elif step.startswith("NewTabStops("):
        w, i = step[len("NewTabStops(") : -1].split(",")
        create_width, create_interval = int(w), int(i)
    elif step.startswith("Set("):
        # "Set(3) Reset(8)": fresh default-width object, then Set/Reset.
        set_part, reset_part = step.split(" ")
        create_width = 30
        set_col = int(set_part[len("Set(") : -1])
        reset_col = int(reset_part[len("Reset(") : -1])
    elif step.startswith("Resize("):
        resize_width = int(step[len("Resize(") : step.index(")")])
    elif step == "Clear()":
        do_clear = True
    else:
        raise ValueError(f"unrecognized tabstop step: {step!r}")

    nav = c.get("nav")
    has_nav = nav is not None
    nav_fields = dict(
        col_lo=0, col_hi=0, next=[], prev=[],
        find_0_p3=0, find_0_p99=0, find_0_m1=0, find_5_0=0, find_last_m2=0,
    )
    if has_nav:
        lo, hi = nav["cols"].split("..")
        nav_fields = dict(
            col_lo=int(lo), col_hi=int(hi),
            next=nav["next"], prev=nav["prev"],
            find_0_p3=nav["find_0_+3"], find_0_p99=nav["find_0_+99"],
            find_0_m1=nav["find_0_-1"], find_5_0=nav["find_5_0"],
            find_last_m2=nav["find_last_-2"],
        )
    return dict(
        step=step, fresh=fresh, create_width=create_width,
        create_interval=create_interval, set_col=set_col, reset_col=reset_col,
        resize_width=resize_width, do_clear=do_clear, width=c["width"],
        stops=c["stops"], has_nav=has_nav, nav=nav_fields,
        next_0=c.get("next_0", 0), prev_0=c.get("prev_0", 0),
    )


def gen_tabstop():
    with open(os.path.join(GOLDENS, "tabstop", "tabstops.json")) as f:
        data = json.load(f)
    chunks = []
    for c in data["cases"]:
        f = parse_tab_case(c)
        lines = []
        lines.append(f'    # {f["step"]}')
        lines.append("    tab_cases.append(")
        lines.append(
            "        W111TabCase(\n"
            f'            "{f["step"]}",\n'
            f'            {f["fresh"]},\n'
            f'            {f["create_width"]},\n'
            f'            {f["create_interval"]},\n'
            f'            {f["set_col"]},\n'
            f'            {f["reset_col"]},\n'
            f'            {f["resize_width"]},\n'
            f'            {f["do_clear"]},\n'
            f'            {f["width"]},\n'
            f'            {emit_int_list(f["stops"])},\n'
            f'            {f["has_nav"]},\n'
            "            W111TabNav(\n"
            f'                {f["nav"]["col_lo"]},\n'
            f'                {f["nav"]["col_hi"]},\n'
            f'                {emit_int_list(f["nav"]["next"])},\n'
            f'                {emit_int_list(f["nav"]["prev"])},\n'
            f'                {f["nav"]["find_0_p3"]},\n'
            f'                {f["nav"]["find_0_p99"]},\n'
            f'                {f["nav"]["find_0_m1"]},\n'
            f'                {f["nav"]["find_5_0"]},\n'
            f'                {f["nav"]["find_last_m2"]},\n'
            "            ),\n"
            f'            {f["next_0"]},\n'
            f'            {f["prev_0"]},\n'
            "        ),"
        )
        lines.append("    )")
        chunks.append("\n".join(lines))
    return chunks


HEADER = '''"""GENERATED FILE — do not edit by hand.

Golden cases for tests/test_w111_screen.mojo (task W1.11, D16).
Source of truth: tests/goldens/ultraviolet/screen/*.json (the scenarios
whose requirement IDs intersect 00 s4.18/s4.19) and
tests/goldens/ultraviolet/tabstop/tabstops.json (TERM-190).
Inputs mirror the Go generator tests/goldens/gen/cmd/ultraviolet/screen.go.
Regenerate with: python3 tools/goldens/gen_w111_data.py

Call opcodes (W111Call.op):
  0 DISPLAY     a=1 draws s1, a=0 is the nil drawable
  1 FLUSH
  2 ENTER_ALT   3 EXIT_ALT
  4 SHOW_CURSOR 5 HIDE_CURSOR
  6 SET_CURSOR_POS a=x b=y
  7 SET_CURSOR_STYLE a=shape(0/1/2) b=blink
  8 SET_CURSOR_COLOR a,b,c=rgb
  9 SET_BG_COLOR 10 SET_FG_COLOR (a,b,c=rgb)
 11 ENABLE_PASTE
 12 SET_MOUSE_MODE a=none/press/click/drag/motion -> 0..4
 13 SET_MOUSE_ENCODING a=legacy/sgr/sgr-pixel -> 0..2
 14 SET_KITTY a=flags
 15 SET_TITLE s1
 16 SET_PROGRESS a=state b=value
 17 SET_PROGRAM_STATUS a=1 working(progress=b), a=0 nil
 18 SET_SYNC a=1/0
 19 RESET       20 RESTORE
 21 RESIZE a=w b=h
"""

from std.collections import List


comptime W111_DISPLAY = 0
comptime W111_FLUSH = 1
comptime W111_ENTER_ALT = 2
comptime W111_EXIT_ALT = 3
comptime W111_SHOW_CURSOR = 4
comptime W111_HIDE_CURSOR = 5
comptime W111_SET_CURSOR_POS = 6
comptime W111_SET_CURSOR_STYLE = 7
comptime W111_SET_CURSOR_COLOR = 8
comptime W111_SET_BG_COLOR = 9
comptime W111_SET_FG_COLOR = 10
comptime W111_ENABLE_PASTE = 11
comptime W111_SET_MOUSE_MODE = 12
comptime W111_SET_MOUSE_ENCODING = 13
comptime W111_SET_KITTY = 14
comptime W111_SET_TITLE = 15
comptime W111_SET_PROGRESS = 16
comptime W111_SET_PROGRAM_STATUS = 17
comptime W111_SET_SYNC = 18
comptime W111_RESET = 19
comptime W111_RESTORE = 20
comptime W111_RESIZE = 21


struct W111Call(Copyable, Movable):
    var op: Int
    var a: Int
    var b: Int
    var c: Int
    var s1: String

    def __init__(
        out self, op: Int, a: Int = 0, b: Int = 0, c: Int = 0, s1: String = ""
    ):
        self.op = op
        self.a = a
        self.b = b
        self.c = c
        self.s1 = s1.copy()


struct W111Step(Copyable, Movable):
    var name: String
    var calls: List[W111Call]
    var out: String

    def __init__(
        out self, name: String, var calls: List[W111Call], expected: String
    ):
        self.name = name.copy()
        self.calls = calls^
        self.out = expected.copy()


struct W111Case(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var steps: List[W111Step]

    def __init__(
        out self,
        name: String,
        width: Int,
        height: Int,
        var steps: List[W111Step],
    ):
        self.name = name.copy()
        self.width = width
        self.height = height
        self.steps = steps^


struct W111TabNav(Copyable, Movable):
    var col_lo: Int
    var col_hi: Int
    var next: List[Int]
    var prev: List[Int]
    var find_0_p3: Int
    var find_0_p99: Int
    var find_0_m1: Int
    var find_5_0: Int
    var find_last_m2: Int

    def __init__(
        out self,
        col_lo: Int,
        col_hi: Int,
        var next: List[Int],
        var prev: List[Int],
        find_0_p3: Int,
        find_0_p99: Int,
        find_0_m1: Int,
        find_5_0: Int,
        find_last_m2: Int,
    ):
        self.col_lo = col_lo
        self.col_hi = col_hi
        self.next = next^
        self.prev = prev^
        self.find_0_p3 = find_0_p3
        self.find_0_p99 = find_0_p99
        self.find_0_m1 = find_0_m1
        self.find_5_0 = find_5_0
        self.find_last_m2 = find_last_m2


struct W111TabCase(Copyable, Movable):
    var step: String
    var fresh: Bool
    var create_width: Int
    var create_interval: Int
    var set_col: Int
    var reset_col: Int
    var resize_width: Int
    var do_clear: Bool
    var width: Int
    var stops: List[Int]
    var has_nav: Bool
    var nav: W111TabNav
    var next_0: Int
    var prev_0: Int

    def __init__(
        out self,
        step: String,
        fresh: Bool,
        create_width: Int,
        create_interval: Int,
        set_col: Int,
        reset_col: Int,
        resize_width: Int,
        do_clear: Bool,
        width: Int,
        var stops: List[Int],
        has_nav: Bool,
        var nav: W111TabNav,
        next_0: Int,
        prev_0: Int,
    ):
        self.step = step.copy()
        self.fresh = fresh
        self.create_width = create_width
        self.create_interval = create_interval
        self.set_col = set_col
        self.reset_col = reset_col
        self.resize_width = resize_width
        self.do_clear = do_clear
        self.width = width
        self.stops = stops^
        self.has_nav = has_nav
        self.nav = nav^
        self.next_0 = next_0
        self.prev_0 = prev_0


def w111_cases() -> List[W111Case]:
    var cases = List[W111Case](capacity={ncases})
'''

FOOTER_CASES = """    return cases^


def w111_tab_cases() -> List[W111TabCase]:
    var tab_cases = List[W111TabCase](capacity={ntabs})
"""

FOOTER = """    return tab_cases^
"""


def main():
    screen_chunks = gen_screen()
    tab_chunks = gen_tabstop()

    parts = [HEADER.format(ncases=len(screen_chunks))]
    for chunk in screen_chunks:
        parts.append(chunk)
    parts.append(FOOTER_CASES.format(ntabs=len(tab_chunks)))
    for chunk in tab_chunks:
        parts.append(chunk)
    parts.append(FOOTER)

    with open(OUT, "w") as f:
        f.write("\n\n".join(parts) + "\n")
    print(f"wrote {OUT}: {len(screen_chunks)} screen cases, {len(tab_chunks)} tab cases")


if __name__ == "__main__":
    sys.exit(main())
