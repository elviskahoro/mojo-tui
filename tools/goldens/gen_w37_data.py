#!/usr/bin/env python3
"""Generate tests/w37_golden_data.mojo (task W3.7).

Source of truth: the committed bubbletea goldens
tests/goldens/bubbletea/program/<name>.golden and
tests/goldens/bubbletea/print/<name>.golden for the scenarios whose
requirement IDs intersect W3.7 (02 s4.11/s4.12: RT-118..RT-149). Inputs
mirror the Go generator tests/goldens/gen/cmd/bubbletea/programs.go (same
view sequence, default 20x6 terminal, TERM=xterm-256color, ANSI256
profile, mapnl on like the harness's non-tty input, startup resize before
start). Scenarios whose steps need the program loop (input replies, exec,
queries, message-driven resizes) are driven through the renderer's own
APIs instead (SET_SYNC / SET_WIDTH_METHOD / RESIZE / SET_NO_INPUT).

The expected bytes are the committed golden with the leading program-level
startup DECRQM queries (`\\x1b[?2026$p\\x1b[?2027$p`, flushed from the
query buffer by the first tick — RT-106, input-loop territory) stripped;
nothing else is altered. print/println_altscreen (RT-049 DEVIATION) is not
converted: the port emits nothing there by decision D6.

Regenerate with: python3 tools/goldens/gen_w37_data.py
"""

import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLDENS = os.path.join(ROOT, "tests", "goldens", "bubbletea")
OUT = os.path.join(ROOT, "tests", "w37_golden_data.mojo")

QUERY_PREFIX = b"\x1b[?2026$p\x1b[?2027$p"

# Call opcodes (mirrored by the runner in tests/test_w37_renderer.mojo).
OPS = {
    "RENDER_FLUSH": 0,  # spec + flush(False)
    "RENDER_FLUSH_CLOSING": 1,  # spec + flush(True) (the final flush)
    "RENDER_ONLY": 2,  # spec, no flush (pending view)
    "CLOSE": 3,
    "RESIZE": 4,  # a=w b=h
    "SET_SYNC": 5,  # a=1/0
    "SET_WIDTH_METHOD": 6,  # a=0 wcwidth / 1 grapheme
    "INSERT_ABOVE": 7,  # s1
    "FLUSH_CLOSING": 8,  # flush(True): stopRenderer's final flush
}

# kitty enhancement bits (without the implicit disambiguate bit 1)
KB_ET, KB_ALT, KB_ALL, KB_ASSOC = 2, 4, 8, 16

CURSOR_BLOCK, CURSOR_UNDERLINE, CURSOR_BAR = 0, 1, 2

RED, BLUE, WHITE = 0xFC618D, 0x5AD4E6, 0xFFFFFF


def spec(
    content="",
    alt=False,
    mouse=0,
    focus=False,
    no_bp=False,
    kb=0,
    has_cur=False,
    cur_x=0,
    cur_y=0,
    cur_shape=CURSOR_BLOCK,
    cur_blink=True,
    cur_color=-1,
    fg=-1,
    bg=-1,
    title="",
    has_pb=False,
    pb_state=0,
    pb_value=0,
    has_ps=False,
    ps_state="",
    ps_id="",
    ps_app="",
    ps_kind="",
    ps_progress=0,
    ps_has_progress=False,
    ps_title="",
    ps_msg="",
):
    return dict(locals())


def call(op, a=0, b=0, s1="", sp=None):
    return (OPS[op], a, b, s1, sp if sp is not None else spec())


# name -> (golden relpath, w, h, no_input, calls, end)
# end: "quit" (default) appends stopRenderer's final flush(True) before
# close (harness endQuit); "kill" skips it (endKill); "none" already has
# the final flush as a step (endNone).
CASES = [
    # --- lifecycle ----------------------------------------------------------
    ("inline_startup_quit", "program/inline_startup_quit.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("CLOSE"),
    ]),
    ("inline_empty_view", "program/inline_empty_view.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("")),
        call("CLOSE"),
    ]),
    ("inline_quit_renders_final", "program/inline_quit_renders_final.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH_CLOSING", sp=spec("final")),
        call("CLOSE"),
    ], "none"),
    ("altscreen_kill", "program/altscreen_kill.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("alt", alt=True)),
        call("CLOSE"),
    ], "kill"),
    ("no_input_kitty_flags", "program/no_input_kitty_flags.golden", 20, 6, True, [
        # The generator's only step raced the first tick, so the first
        # flushed frame already carries the step's view.
        call("RENDER_ONLY", sp=spec("k", kb=KB_ET | KB_ALT)),
        call("RENDER_FLUSH", sp=spec("k2", kb=KB_ET)),
        call("CLOSE"),
    ]),
    # --- content diffing ----------------------------------------------------
    ("inline_content_change", "program/inline_content_change.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("help!")),
        call("RENDER_FLUSH", sp=spec("hello world")),
        call("RENDER_FLUSH", sp=spec("hello world")),
        call("CLOSE"),
    ]),
    ("inline_grow_shrink", "program/inline_grow_shrink.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("one\ntwo\nthree")),
        call("RENDER_FLUSH", sp=spec("a\nb\nc\nd\ne")),
        call("RENDER_FLUSH", sp=spec("x\ny")),
        call("RENDER_FLUSH", sp=spec("")),
        call("CLOSE"),
    ]),
    ("inline_taller_than_terminal", "program/inline_taller_than_terminal.golden", 20, 4, False, [
        call("RENDER_FLUSH", sp=spec("l1\nl2\nl3\nl4\nl5\nl6\nl7")),
        call("RENDER_FLUSH", sp=spec("m1\nm2\nm3\nm4\nm5\nm6\nm7")),
        call("CLOSE"),
    ]),
    ("inline_line_wider_than_terminal", "program/inline_line_wider_than_terminal.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("abcdefghijklmnopqrstuvwxyz0123")),
        call("RENDER_FLUSH", sp=spec("short")),
        call("CLOSE"),
    ]),
    ("inline_last_column", "program/inline_last_column.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("12345678901234567890")),
        call("RENDER_FLUSH", sp=spec("1234567890123456789X")),
        call("CLOSE"),
    ]),
    ("inline_wide_chars", "program/inline_wide_chars.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("日本語 ok\n👩‍👩‍👧 fam")),
        call("RENDER_FLUSH", sp=spec("日本 ok!\n👩‍👩‍👧 fam")),
        call("CLOSE"),
    ]),
    # --- alt screen ---------------------------------------------------------
    ("altscreen_toggle", "program/altscreen_toggle.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("alt", alt=True)),
        call("RENDER_FLUSH", sp=spec("back")),
        call("RENDER_FLUSH", sp=spec("alt2", alt=True)),
        call("CLOSE"),
    ]),
    ("altscreen_start_autoexit", "program/altscreen_start_autoexit.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("alt\nscreen", alt=True)),
        call("RENDER_FLUSH", sp=spec("alt\nSCREEN", alt=True)),
        call("CLOSE"),
    ]),
    # --- modes --------------------------------------------------------------
    ("mouse_modes", "program/mouse_modes.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("cell", mouse=1)),
        call("RENDER_FLUSH", sp=spec("all", mouse=2)),
        call("RENDER_FLUSH", sp=spec("cel2", mouse=1)),
        call("RENDER_FLUSH", sp=spec("none")),
        call("CLOSE"),
    ]),
    ("mouse_allmotion_quit", "program/mouse_allmotion_quit.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("all", mouse=2)),
        call("CLOSE"),
    ]),
    ("focus_toggle", "program/focus_toggle.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("f1", focus=True)),
        call("RENDER_FLUSH", sp=spec("f0")),
        call("RENDER_FLUSH", sp=spec("f2", focus=True)),
        call("CLOSE"),
    ]),
    ("bracketed_paste_toggle", "program/bracketed_paste_toggle.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("nobp", no_bp=True)),
        call("RENDER_FLUSH", sp=spec("bp")),
        call("RENDER_FLUSH", sp=spec("nobp2", no_bp=True)),
        call("CLOSE"),
    ]),
    ("kitty_flags_in_place", "program/kitty_flags_in_place.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("et", kb=KB_ET)),
        call("RENDER_FLUSH", sp=spec("alt", kb=KB_ET | KB_ALT)),
        call("RENDER_FLUSH", sp=spec("all", kb=KB_ET | KB_ALT | KB_ALL)),
        call("RENDER_FLUSH", sp=spec("assoc", kb=KB_ET | KB_ALT | KB_ALL | KB_ASSOC)),
        call("RENDER_FLUSH", sp=spec("none")),
        call("CLOSE"),
    ]),
    ("kitty_flags_initial", "program/kitty_flags_initial.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("kb", kb=KB_ET | KB_ALT | KB_ALL | KB_ASSOC)),
        call("CLOSE"),
    ]),
    ("kitty_flags_altscreen", "program/kitty_flags_altscreen.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("kb", kb=KB_ET)),
        call("RENDER_FLUSH", sp=spec("alt", alt=True, kb=KB_ET)),
        call("RENDER_FLUSH", sp=spec("inline", kb=KB_ET | KB_ALT)),
        call("CLOSE"),
    ]),
    # --- cursor ---------------------------------------------------------------
    ("cursor_show_move_hide", "program/cursor_show_move_hide.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("abcdef\nghijkl")),
        call("RENDER_FLUSH", sp=spec("abcdef\nghijkl", has_cur=True, cur_x=0, cur_y=0)),
        call("RENDER_FLUSH", sp=spec("abcdef\nghijkl", has_cur=True, cur_x=3, cur_y=1)),
        call("RENDER_FLUSH", sp=spec("abcdef\nghijkl")),
        call("CLOSE"),
    ]),
    ("cursor_shapes", "program/cursor_shapes.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=1, cur_y=0)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=1, cur_y=0, cur_blink=False)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=1, cur_y=0, cur_shape=CURSOR_UNDERLINE)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=1, cur_y=0, cur_shape=CURSOR_UNDERLINE, cur_blink=False)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=1, cur_y=0, cur_shape=CURSOR_BAR)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=1, cur_y=0, cur_shape=CURSOR_BAR, cur_blink=False)),
        call("CLOSE"),
    ]),
    ("cursor_color", "program/cursor_color.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=0, cur_y=0)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=0, cur_y=0, cur_color=RED)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=0, cur_y=0, cur_color=BLUE)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=0, cur_y=0)),
        call("RENDER_FLUSH", sp=spec("c", has_cur=True, cur_x=0, cur_y=0, cur_color=WHITE)),
        call("CLOSE"),
    ]),
    ("cursor_altscreen", "program/cursor_altscreen.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("alt\nscreen", alt=True, has_cur=True, cur_x=2, cur_y=1)),
        call("RENDER_FLUSH", sp=spec("alt\nscreen", alt=True, has_cur=True, cur_x=4, cur_y=0)),
        call("CLOSE"),
    ]),
    # --- colours, title, progress, status --------------------------------------
    ("fg_bg_colors", "program/fg_bg_colors.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("fg", fg=RED)),
        call("RENDER_FLUSH", sp=spec("bg", fg=RED, bg=BLUE)),
        call("RENDER_FLUSH", sp=spec("sw", fg=BLUE, bg=RED)),
        call("RENDER_FLUSH", sp=spec("un")),
        call("RENDER_FLUSH", sp=spec("end", fg=WHITE, bg=BLUE)),
        call("CLOSE"),
    ]),
    ("window_title", "program/window_title.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("t1", title="one")),
        call("RENDER_FLUSH", sp=spec("t2", title="two")),
        call("RENDER_FLUSH", sp=spec("t0")),
        call("RENDER_FLUSH", sp=spec("t3", title="three")),
        call("CLOSE"),
    ]),
    ("window_title_initial_empty", "program/window_title_initial_empty.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("CLOSE"),
    ]),
    ("progress_bar", "program/progress_bar.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec("d10", has_pb=True, pb_state=1, pb_value=10)),
        call("RENDER_FLUSH", sp=spec("d50", has_pb=True, pb_state=1, pb_value=50)),
        call("RENDER_FLUSH", sp=spec("e", has_pb=True, pb_state=2, pb_value=70)),
        call("RENDER_FLUSH", sp=spec("i", has_pb=True, pb_state=3, pb_value=0)),
        call("RENDER_FLUSH", sp=spec("w", has_pb=True, pb_state=4, pb_value=150)),
        call("RENDER_FLUSH", sp=spec("n", has_pb=True, pb_state=0, pb_value=0)),
        call("RENDER_FLUSH", sp=spec("nil")),
        call("RENDER_FLUSH", sp=spec("q", has_pb=True, pb_state=1, pb_value=-5)),
        call("CLOSE"),
    ]),
    ("program_status", "program/program_status.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("RENDER_FLUSH", sp=spec(
            "s1", has_ps=True, ps_state="working", ps_app="gen",
            ps_title="Build", ps_progress=10, ps_has_progress=True)),
        call("RENDER_FLUSH", sp=spec(
            "s2", has_ps=True, ps_state="working", ps_app="gen",
            ps_title="Build", ps_progress=60, ps_has_progress=True)),
        call("RENDER_FLUSH", sp=spec(
            "s3", has_ps=True, ps_state="blocked", ps_id="job/1",
            ps_app="gen", ps_kind="question", ps_msg="Continue?")),
        call("RENDER_FLUSH", sp=spec("s4")),
        call("RENDER_FLUSH", sp=spec("s5", has_ps=True, ps_state="done", ps_app="gen")),
        call("CLOSE"),
    ]),
    # --- renderer state switches (goldens drive them through input replies;
    #       here through the renderer APIs) -------------------------------------
    ("sync_output_enabled", "program/sync_output_enabled.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("a", has_cur=True, cur_x=1, cur_y=0)),
        call("SET_SYNC", a=1),
        call("RENDER_FLUSH", sp=spec("ab", has_cur=True, cur_x=2, cur_y=0)),
        call("RENDER_FLUSH", sp=spec("abc")),
        call("CLOSE"),
    ]),
    ("unicode_core_enabled", "program/unicode_core_enabled.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("👩‍👩‍👧 x")),
        call("SET_WIDTH_METHOD", a=1),
        call("RENDER_FLUSH", sp=spec("👩‍👩‍👧 y")),
        call("CLOSE"),
    ]),
    # --- resize -----------------------------------------------------------------
    ("resize_inline", "program/resize_inline.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("one\ntwo\nthree")),
        call("RESIZE", a=30, b=6),
        call("RENDER_FLUSH", sp=spec("one\ntwo\nthree")),
        call("RESIZE", a=10, b=4),
        call("RENDER_FLUSH", sp=spec("one\ntwo\nthree")),
        call("CLOSE"),
    ]),
    ("resize_altscreen", "program/resize_altscreen.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("alt\nscreen", alt=True)),
        call("RESIZE", a=12, b=3),
        call("RENDER_FLUSH", sp=spec("alt\nscreen", alt=True)),
        call("CLOSE"),
    ]),
    # --- insert above (Println) ---------------------------------------------------
    ("println_basic", "print/println_basic.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("INSERT_ABOVE", s1="line one"),
        call("INSERT_ABOVE", s1="n=2"),
        call("INSERT_ABOVE", s1="a\nb"),
        call("CLOSE"),
    ]),
    ("println_multiline_view", "print/println_multiline_view.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("one\ntwo\nthree")),
        call("INSERT_ABOVE", s1="above"),
        call("CLOSE"),
    ]),
    ("println_empty_noop", "print/println_empty_noop.golden", 20, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("INSERT_ABOVE", s1=""),
        call("CLOSE"),
    ]),
    ("println_before_first_flush", "print/println_before_first_flush.golden", 20, 6, False, [
        call("RENDER_ONLY", sp=spec("one\ntwo\nthree")),
        call("INSERT_ABOVE", s1="early"),
        call("RENDER_FLUSH", sp=spec("one\ntwo\nthree")),
        call("CLOSE"),
    ]),
    ("println_wrap_boundaries", "print/println_wrap_boundaries.golden", 10, 6, False, [
        call("RENDER_FLUSH", sp=spec("hello")),
        call("INSERT_ABOVE", s1="0123456789"),
        call("INSERT_ABOVE", s1="0123456789A"),
        call("INSERT_ABOVE", s1="0123456789012345678901234"),
        call("CLOSE"),
    ]),
    ("println_width_wcwidth", "print/println_width_wcwidth.golden", 4, 6, False, [
        call("RENDER_FLUSH", sp=spec("v")),
        call("INSERT_ABOVE", s1="👩‍👩‍👧"),
        call("CLOSE"),
    ]),
]


def mojolesc(data):
    """Escape bytes for a Mojo string literal: control chars as \\xNN,
    keep the UTF-8 payload raw, escape backslash and quote. Returns a
    latin-1 domain str; the file writer encodes it back to exact bytes."""
    out = []
    for byte in data:
        if byte == 0x5C:  # backslash
            out.append("\\\\")
        elif byte == 0x22:  # quote
            out.append('\\"')
        elif byte == 0x0A:
            out.append("\\n")
        elif byte == 0x0D:
            out.append("\\r")
        elif byte == 0x09:
            out.append("\\t")
        elif byte < 0x20 or byte == 0x7F:
            out.append("\\x%02x" % byte)
        else:
            out.append(chr(byte))
    return '"' + "".join(out) + '"'


def spec_ctor(sp):
    args = []
    if sp["content"] != "":
        args.append("content=" + mojolesc(sp["content"].encode()))
    if sp["alt"]:
        args.append("alt_screen=True")
    if sp["mouse"] != 0:
        args.append("mouse_mode=%d" % sp["mouse"])
    if sp["focus"]:
        args.append("report_focus=True")
    if sp["no_bp"]:
        args.append("disable_bracketed_paste=True")
    if sp["kb"] != 0:
        args.append("kb_flags=%d" % sp["kb"])
    if sp["has_cur"]:
        args.append("has_cursor=True")
        args.append("cursor_x=%d" % sp["cur_x"])
        args.append("cursor_y=%d" % sp["cur_y"])
        if sp["cur_shape"] != CURSOR_BLOCK:
            args.append("cursor_shape=%d" % sp["cur_shape"])
        if not sp["cur_blink"]:
            args.append("cursor_blink=False")
        if sp["cur_color"] != -1:
            args.append("cursor_color=%d" % sp["cur_color"])
    if sp["fg"] != -1:
        args.append("fg_color=%d" % sp["fg"])
    if sp["bg"] != -1:
        args.append("bg_color=%d" % sp["bg"])
    if sp["title"] != "":
        args.append("title=" + mojolesc(sp["title"].encode()))
    if sp["has_pb"]:
        args.append("has_progress=True")
        args.append("progress_state=%d" % sp["pb_state"])
        args.append("progress_value=%d" % sp["pb_value"])
    if sp["has_ps"]:
        args.append("has_status=True")
        args.append("status_state=" + mojolesc(sp["ps_state"].encode()))
        if sp["ps_id"] != "":
            args.append("status_id=" + mojolesc(sp["ps_id"].encode()))
        if sp["ps_app"] != "":
            args.append("status_app=" + mojolesc(sp["ps_app"].encode()))
        if sp["ps_kind"] != "":
            args.append("status_kind=" + mojolesc(sp["ps_kind"].encode()))
        if sp["ps_progress"] != 0:
            args.append("status_progress=%d" % sp["ps_progress"])
        if sp["ps_has_progress"]:
            args.append("status_has_progress=True")
        if sp["ps_title"] != "":
            args.append("status_title=" + mojolesc(sp["ps_title"].encode()))
        if sp["ps_msg"] != "":
            args.append("status_message=" + mojolesc(sp["ps_msg"].encode()))
    return "W37Spec(" + ", ".join(args) + ")"


def call_ctor(c):
    op, a, b, s1, sp = c
    args = ["op=%d" % op]
    if a != 0:
        args.append("a=%d" % a)
    if b != 0:
        args.append("b=%d" % b)
    if s1 != "":
        args.append("s1=" + mojolesc(s1.encode()))
    if sp != spec():
        args.append("spec=" + spec_ctor(sp))
    return "W37Call(" + ", ".join(args) + ")"


HEADER = '''"""GENERATED FILE -- do not edit by hand.

Golden cases for tests/test_w37_renderer.mojo (task W3.7, D16).
Source of truth: tests/goldens/bubbletea/program/*.golden and
tests/goldens/bubbletea/print/*.golden (the scenarios whose requirement IDs
intersect 02 s4.11/s4.12). Expected bytes are the committed golden with the
leading program-level startup DECRQM queries (\\x1b[?2026$p\\x1b[?2027$p,
RT-106) stripped; the driver reproduces the Go generator's setup
(tests/goldens/gen/cmd/bubbletea/programs.go + harness.go: 20x6 default,
TERM=xterm-256color, ANSI256 profile, mapnl, startup resize then start).
print/println_altscreen (RT-049 DEVIATION) is a unit case in the test file
instead. Regenerate with: python3 tools/goldens/gen_w37_data.py

Call opcodes (W37Call.op):
  0 RENDER_FLUSH          spec + flush(False)
  1 RENDER_FLUSH_CLOSING  spec + flush(True)
  2 RENDER_ONLY           spec only (pending view)
  3 CLOSE
  4 RESIZE                a=w b=h
  5 SET_SYNC              a=1/0
  6 SET_WIDTH_METHOD      a=0 wcwidth / 1 grapheme
  7 INSERT_ABOVE          s1
"""


from std.collections import List


struct W37Spec(Copyable, Movable):
    """One declarative View spec (the Go generator's `spec` struct)."""

    var content: String
    var alt_screen: Bool
    var mouse_mode: Int
    var report_focus: Bool
    var disable_bracketed_paste: Bool
    var kb_flags: Int
    var has_cursor: Bool
    var cursor_x: Int
    var cursor_y: Int
    var cursor_shape: Int
    var cursor_blink: Bool
    var cursor_color: Int
    var fg_color: Int
    var bg_color: Int
    var title: String
    var has_progress: Bool
    var progress_state: Int
    var progress_value: Int
    var has_status: Bool
    var status_state: String
    var status_id: String
    var status_app: String
    var status_kind: String
    var status_progress: Int
    var status_has_progress: Bool
    var status_title: String
    var status_message: String

    def __init__(
        out self,
        content: String = "",
        alt_screen: Bool = False,
        mouse_mode: Int = 0,
        report_focus: Bool = False,
        disable_bracketed_paste: Bool = False,
        kb_flags: Int = 0,
        has_cursor: Bool = False,
        cursor_x: Int = 0,
        cursor_y: Int = 0,
        cursor_shape: Int = 0,
        cursor_blink: Bool = True,
        cursor_color: Int = -1,
        fg_color: Int = -1,
        bg_color: Int = -1,
        title: String = "",
        has_progress: Bool = False,
        progress_state: Int = 0,
        progress_value: Int = 0,
        has_status: Bool = False,
        status_state: String = "",
        status_id: String = "",
        status_app: String = "",
        status_kind: String = "",
        status_progress: Int = 0,
        status_has_progress: Bool = False,
        status_title: String = "",
        status_message: String = "",
    ):
        self.content = content.copy()
        self.alt_screen = alt_screen
        self.mouse_mode = mouse_mode
        self.report_focus = report_focus
        self.disable_bracketed_paste = disable_bracketed_paste
        self.kb_flags = kb_flags
        self.has_cursor = has_cursor
        self.cursor_x = cursor_x
        self.cursor_y = cursor_y
        self.cursor_shape = cursor_shape
        self.cursor_blink = cursor_blink
        self.cursor_color = cursor_color
        self.fg_color = fg_color
        self.bg_color = bg_color
        self.title = title.copy()
        self.has_progress = has_progress
        self.progress_state = progress_state
        self.progress_value = progress_value
        self.has_status = has_status
        self.status_state = status_state.copy()
        self.status_id = status_id.copy()
        self.status_app = status_app.copy()
        self.status_kind = status_kind.copy()
        self.status_progress = status_progress
        self.status_has_progress = status_has_progress
        self.status_title = status_title.copy()
        self.status_message = status_message.copy()


struct W37Call(Copyable, Movable):
    var op: Int
    var a: Int
    var b: Int
    var s1: String
    var spec: W37Spec

    def __init__(
        out self,
        op: Int,
        a: Int = 0,
        b: Int = 0,
        s1: String = "",
        spec: W37Spec = W37Spec(),
    ):
        self.op = op
        self.a = a
        self.b = b
        self.s1 = s1.copy()
        self.spec = spec.copy()


@fieldwise_init
struct W37Case(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var no_input: Bool
    var expected: String
    var calls: List[W37Call]


def w37_cases() -> List[W37Case]:
    var cases = List[W37Case](capacity={ncases})
'''


def main():
    chunks = []
    for item in CASES:
        name, rel, w, h, no_input, calls = item[:6]
        end = item[6] if len(item) > 6 else "quit"
        if end == "quit":
            # stopRenderer(false): the final flush(True) runs before close.
            calls = [
                x for c in calls for x in (
                    [call("FLUSH_CLOSING"), c] if c[0] == OPS["CLOSE"] else [c]
                )
            ]
        path = os.path.join(GOLDENS, rel)
        data = open(path, "rb").read()
        # Strip the program-level startup DECRQM queries wherever they
        # sit (usually leading; after an early Println they land mid-
        # stream, flushed by the first tick).
        if data.count(QUERY_PREFIX) > 1:
            raise SystemExit("%s: query prefix appears more than once" % rel)
        data = data.replace(QUERY_PREFIX, b"")
        if end == "quit" and not any(c[0] == OPS["FLUSH_CLOSING"] for c in calls):
            raise SystemExit("%s: endQuit case missing the closing flush" % rel)
        lines = [
            'cases.append(W37Case(name=' + mojolesc(name.encode()) + ",",
            "    width=%d, height=%d, no_input=%s," % (w, h, "True" if no_input else "False"),
            "    expected=" + mojolesc(data) + ",",
            "    calls=List[W37Call]([",
        ]
        for c in calls:
            lines.append("        " + call_ctor(c) + ",")
        lines.append("    ]),")
        lines.append("))")
        chunks.append("\n".join(lines))

    indented = ["\n".join("    " + ln if ln else ln for ln in chunk.split("\n")) for chunk in chunks]
    out = (
        HEADER.format(ncases=len(chunks))
        + "\n"
        + "\n\n".join(indented)
        + "\n    return cases^\n"
    )
    with open(OUT, "wb") as f:
        f.write(out.encode("latin-1"))
    print("wrote %s: %d cases" % (OUT, len(chunks)))


if __name__ == "__main__":
    sys.exit(main())
