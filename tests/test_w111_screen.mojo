"""W1.11 TerminalScreen tests (00 §4.18/§4.19; goldens
tests/goldens/ultraviolet/screen and .../tabstop).

Requirement IDs covered here (task W1.11; every ID below appears in a test
name or docstring):
- TERM-178 (00 §4.18): inline defaults — not fullscreen, relative cursor,
  cursor hidden initially; via test_w111_term_178_inline_defaults and the
  inline goldens.
- TERM-179/TERM-180: EnterAltScreen/ExitAltScreen re-assert cursor
  visibility and kitty flags, save/erase/fullscreen once; via the
  altscreen goldens.
- TERM-181: Flush cursor moves (visible positioned cursor; hidden inline
  cursor parked at column 0; deferred to the next render, upstream).
- TERM-182: synchronized updates wrap non-empty output in CSI ? 2026 h/l.
- TERM-183: Render copies non-zero window cells stepping by cell width
  (min 1); unit test on the render buffer.
- TERM-184: Display clears, draws, renders and flushes; nil re-renders.
- TERM-185/TERM-186: Reset (stop/suspend) and Restore (resume) byte order.
- TERM-187: setters re-queue their sequence on every call (no change
  detection) — the golden pins upstream's behaviour (spec correction).
- TERM-188: Resize resizes window, render buffer and renderer; unit test
  plus the resize goldens.
- TERM-189: colour profile detection from env + tty-ness, overridable.
- TERM-190: TabStops default interval 8, Set/Reset/Clear, Resize with
  default stops, Next/Prev/Find clamping (tests/goldens/ultraviolet/
  tabstop/tabstops.json).

The screen goldens whose IDs belong to W1.10 (insert_above TERM-177,
width_method_grapheme, styled_frame_profiles_*) are not converted here.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.cell import Cell
from tui.term.cellcolor import (
    PROFILE_ANSI,
    PROFILE_ANSI256,
    PROFILE_ASCII,
    PROFILE_NO_TTY,
    PROFILE_TRUE_COLOR,
)
from tui.term.color import Color, RGB
from tui.term.mode_encoders import (
    CURSOR_BLOCK,
    CursorShape,
    ProgressBar,
    ProgressBarState,
    ProgramStatus,
)
from tui.term.renderer import TabStops
from tui.term.screen import (
    MOUSE_ENCODING_SGR,
    MOUSE_MODE_DRAG,
    MOUSE_MODE_NONE,
    Environ,
    KeyboardEnhancements,
    TerminalScreen,
    detect_color_profile,
    new_terminal_screen,
)
from tui.term.styled import StyledString

from tests.w111_golden_data import (
    W111Case,
    W111Call,
    W111_DISPLAY,
    W111_ENABLE_PASTE,
    W111_ENTER_ALT,
    W111_EXIT_ALT,
    W111_FLUSH,
    W111_HIDE_CURSOR,
    W111_RESTORE,
    W111_RESET,
    W111_RESIZE,
    W111_SET_BG_COLOR,
    W111_SET_CURSOR_COLOR,
    W111_SET_CURSOR_POS,
    W111_SET_CURSOR_STYLE,
    W111_SET_FG_COLOR,
    W111_SET_KITTY,
    W111_SET_MOUSE_ENCODING,
    W111_SET_MOUSE_MODE,
    W111_SET_PROGRAM_STATUS,
    W111_SET_PROGRESS,
    W111_SET_SYNC,
    W111_SET_TITLE,
    W111_SHOW_CURSOR,
    w111_cases,
    w111_tab_cases,
)


def _vis(s: String) -> String:
    var v = s.replace("\x1b", "\\e")
    v = v.replace("\n", "\\n")
    v = v.replace("\r", "\\r")
    v = v.replace("\t", "\\t")
    v = v.replace("\b", "\\b")
    return v


def _b(b: Bool) -> String:
    if b:
        return "true"
    return "false"


def _do_call(mut s: TerminalScreen, call: W111Call) raises:
    if call.op == W111_DISPLAY:
        if call.a == 1:
            s.display(Optional[StyledString](StyledString(call.s1)))
        else:
            s.display(Optional[StyledString](None))
    elif call.op == W111_FLUSH:
        s.flush()
    elif call.op == W111_ENTER_ALT:
        s.enter_alt_screen()
    elif call.op == W111_EXIT_ALT:
        s.exit_alt_screen()
    elif call.op == W111_SHOW_CURSOR:
        s.show_cursor()
    elif call.op == W111_HIDE_CURSOR:
        s.hide_cursor()
    elif call.op == W111_SET_CURSOR_POS:
        s.set_cursor_position(call.a, call.b)
    elif call.op == W111_SET_CURSOR_STYLE:
        s.set_cursor_style(CursorShape(call.a), call.b == 1)
    elif call.op == W111_SET_CURSOR_COLOR:
        s.set_cursor_color(Color(RGB(UInt8(call.a), UInt8(call.b), UInt8(call.c))))
    elif call.op == W111_SET_BG_COLOR:
        s.set_background_color(Color(RGB(UInt8(call.a), UInt8(call.b), UInt8(call.c))))
    elif call.op == W111_SET_FG_COLOR:
        s.set_foreground_color(Color(RGB(UInt8(call.a), UInt8(call.b), UInt8(call.c))))
    elif call.op == W111_ENABLE_PASTE:
        s.enable_bracketed_paste()
    elif call.op == W111_SET_MOUSE_MODE:
        s.set_mouse_mode(call.a)
    elif call.op == W111_SET_MOUSE_ENCODING:
        s.set_mouse_encoding(call.a)
    elif call.op == W111_SET_KITTY:
        s.set_keyboard_enhancements(
            Optional[KeyboardEnhancements](KeyboardEnhancements(call.a))
        )
    elif call.op == W111_SET_TITLE:
        s.set_window_title(call.s1)
    elif call.op == W111_SET_PROGRESS:
        s.set_progress_bar(
            Optional[ProgressBar](ProgressBar(ProgressBarState(call.a), call.b))
        )
    elif call.op == W111_SET_PROGRAM_STATUS:
        if call.a == 1:
            s.set_program_status(
                Optional[ProgramStatus](
                    ProgramStatus("working", progress=call.b, has_progress=True)
                )
            )
        elif call.a == 2:
            s.set_program_status(Optional[ProgramStatus](ProgramStatus("working")))
        else:
            s.set_program_status(Optional[ProgramStatus](None))
    elif call.op == W111_SET_SYNC:
        s.set_synchronized_updates(call.a == 1)
    elif call.op == W111_RESET:
        s.reset()
    elif call.op == W111_RESTORE:
        s.restore()
    elif call.op == W111_RESIZE:
        s.resize(call.a, call.b)
    else:
        raise Error("unknown W111Call op " + String(call.op))


def run_w111_case(c: W111Case) raises:
    """Drive one screen golden exactly as the upstream generator did:
    TERM=xterm-256color, TrueColor profile set explicitly, one screen
    reused across steps, writer bytes compared after each step."""
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    s.set_color_profile(PROFILE_TRUE_COLOR)
    s.resize(c.width, c.height)

    var i = 0
    for step in c.steps:
        for call in step.calls:
            _do_call(s, call)
        var got = s.take_output()
        if got != step.out:
            print("FAIL case=" + c.name + " step " + String(i) + " (" + step.name + ")")
            print("  expected: " + _vis(step.out))
            print("  got:      " + _vis(got))
        assert_equal(got, step.out)
        i += 1


def _run_by_name(name: String) raises:
    for c in w111_cases():
        if c.name == name:
            run_w111_case(c)
            return
    raise Error("no W1.11 golden case named " + name)


def test_w111_term_178_inline_defaults() raises:
    # TERM-178: default mode is inline, relative cursor, cursor hidden.
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    assert_true(not s.alt_screen())
    assert_true(not s.cursor_visible())
    assert_true(not s.rend.fullscreen())
    assert_equal(s.cursor_position()[0], -1)
    assert_equal(s.cursor_position()[1], -1)


def test_w111_term_178_133_181_184_inline_first_frame() raises:
    # TERM-178/TERM-184: inline Display of a 2-line frame (with the
    # TERM-133 first-move and TERM-181 flush behaviour pinned by it).
    _run_by_name("inline_first_frame")


def test_w111_term_134_135_184_inline_single_cell_change() raises:
    # TERM-184 (with W1.9's TERM-134/TERM-135): second Display changes one
    # cell; a nil drawable re-renders only.
    _run_by_name("inline_single_cell_change")


def test_w111_term_179_180_alt_screen_enter_display_exit() raises:
    # TERM-179/TERM-180: enter, display fullscreen, exit, display inline.
    _run_by_name("altscreen_enter_display_exit")


def test_w111_term_179_180_067_alt_screen_kitty_reassert() raises:
    # TERM-179/TERM-180 (with W1.7's TERM-067): alt screen enter/exit
    # re-assert visible cursor and kitty flags; re-entering is idempotent
    # for the renderer state but re-queues the sequences.
    _run_by_name("altscreen_with_visible_cursor_and_kitty")


def test_w111_term_181_182_cursor_visible_positioned() raises:
    # TERM-181/TERM-182: visible positioned cursor wraps output in
    # hide/show cursor; the flush move is deferred to the next render.
    _run_by_name("cursor_visible_positioned")


def test_w111_term_182_synchronized_updates() raises:
    # TERM-182: mode 2026 wraps non-empty output; empty flush writes
    # nothing.
    _run_by_name("synchronized_updates")


def test_w111_term_181_inline_cursor_at_last_column() raises:
    # TERM-181: hidden inline cursor ending at width-1 is parked at column
    # 0 (queued, written by the next render).
    _run_by_name("inline_cursor_at_last_column")


def test_w111_term_185_186_105_103_104_reset_restore_all_modes() raises:
    # TERM-185/TERM-186 (with W1.7's TERM-103/TERM-104/TERM-105): every
    # mode set, then Reset and Restore.
    _run_by_name("reset_and_restore_all_modes")


def test_w111_term_178_185_reset_defaults() raises:
    # TERM-185 (and TERM-178): Reset/Restore on a fresh inline screen;
    # Reset's move to the last row is written by the Render in Restore.
    _run_by_name("reset_defaults")


def test_w111_term_185_reset_hidden_cursor_block_steady() raises:
    # TERM-185: Reset with an explicitly hidden cursor and a steady block
    # shape writes DECSCUSR 0 but no show-cursor.
    _run_by_name("reset_hidden_cursor_block_steady")


def test_w111_term_187_setters_repeated() raises:
    # TERM-187: each setter re-queues its sequence every call (upstream
    # has no change detection; the golden pins it).
    _run_by_name("setters_repeated")


def test_w111_term_105_185_program_status_reset_restore() raises:
    # TERM-185 (with W1.7's TERM-105): program status is kept across Reset
    # and re-sent on Restore; nil removes it.
    _run_by_name("program_status")


def test_w111_term_188_163_164_167_resize_inline() raises:
    # TERM-188 (with W1.10's TERM-163/TERM-164/TERM-167): inline screen
    # resized smaller then larger between frames.
    _run_by_name("resize_inline")


def test_w111_term_188_164_166_resize_altscreen() raises:
    # TERM-188 (with W1.10's TERM-164/TERM-166): alt screen resized
    # between frames.
    _run_by_name("resize_altscreen")


def test_w111_term_183_render_steps_by_cell_width() raises:
    # TERM-183: Render copies non-zero window cells into the render buffer
    # stepping by cell width (min 1); zero cells are skipped.
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    s.resize(6, 2)
    # A wide cell (width 2) at col 1: col 2 is stepped over.
    s.set_cell(1, 0, Optional[Cell](Cell("w", width=2)))
    # The zero cell at col 4 is skipped ("" width 0).
    s.set_cell(4, 0, Optional[Cell](Cell()))
    # A width-0 content cell at col 5 is copied and steps min 1.
    s.set_cell(5, 0, Optional[Cell](Cell("x", width=0)))
    s.render()

    var r1 = s.rbuf.cell_at(1, 0)
    assert_true(r1 != None and r1.value().content == "w")
    # Stepped over by the wide cell: the render buffer keeps a wide
    # continuation placeholder there (TERM-120), never the wide content.
    var r2 = s.rbuf.cell_at(2, 0)
    assert_true(r2 != None and r2.value().content != "w")
    assert_true(r2 != None and r2.value().width == 0)
    # Skipped zero cell: the render buffer keeps its empty cell ("", width
    # 0 would show if the zero cell had been copied).
    var r4 = s.rbuf.cell_at(4, 0)
    assert_true(r4 != None and r4.value().content == " ")
    var r5 = s.rbuf.cell_at(5, 0)
    assert_true(r5 != None and r5.value().content == "x")
    # Row 1 untouched: stays empty.
    var r10 = s.rbuf.cell_at(0, 1)
    assert_true(r10 != None and r10.value().content == " ")


def test_w111_term_188_resize_propagates() raises:
    # TERM-188: Resize resizes the window, the render buffer and the
    # renderer, and latches an erase for the next render.
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    s.resize(8, 3)
    assert_equal(s.width(), 8)
    assert_equal(s.height(), 3)
    assert_equal(s.rbuf.width(), 8)
    assert_equal(s.rbuf.height(), 3)
    assert_equal(s.rend.term_w, 8)
    assert_equal(s.rend.term_h, 3)
    # A real size change latches a repaint in the renderer.
    s.resize(10, 4)
    assert_equal(s.rend.term_w, 10)
    assert_equal(s.rend.term_h, 4)
    assert_true(s.rend.term_resized)
    assert_true(s.rend.clear_)


def test_w111_term_189_color_profile_detection() raises:
    # TERM-189: profile detected from output + env; non-tty -> NoTTY.
    assert_equal(
        detect_color_profile(Environ(term="xterm-256color"), False), PROFILE_NO_TTY
    )
    assert_equal(
        detect_color_profile(Environ(term="xterm-256color"), True), PROFILE_ANSI256
    )
    assert_equal(detect_color_profile(Environ(term="xterm"), True), PROFILE_ANSI)
    assert_equal(detect_color_profile(Environ(term="dumb"), True), PROFILE_NO_TTY)
    assert_equal(detect_color_profile(Environ(), True), PROFILE_NO_TTY)
    # COLORTERM upgrades (but not under screen/tmux).
    assert_equal(
        detect_color_profile(Environ(term="xterm", colorterm="truecolor"), True),
        PROFILE_TRUE_COLOR,
    )
    assert_equal(
        detect_color_profile(
            Environ(term="tmux-256color", colorterm="truecolor"), True
        ),
        PROFILE_ANSI256,
    )
    # Known true-color terminal families and -direct.
    assert_equal(
        detect_color_profile(Environ(term="wezterm"), True), PROFILE_TRUE_COLOR
    )
    assert_equal(
        detect_color_profile(Environ(term="xterm-direct"), True), PROFILE_TRUE_COLOR
    )
    # tmux/screen floor at ANSI256.
    assert_equal(detect_color_profile(Environ(term="tmux"), True), PROFILE_ANSI256)
    assert_equal(detect_color_profile(Environ(term="screen"), True), PROFILE_ANSI256)
    # NO_COLOR (a true value) drops a tty profile to Ascii.
    assert_equal(
        detect_color_profile(Environ(term="xterm-256color", no_color="1"), True),
        PROFILE_ASCII,
    )
    assert_equal(
        detect_color_profile(Environ(term="xterm-256color", no_color="0"), True),
        PROFILE_ANSI256,
    )
    # CLICOLOR_FORCE colors even a non-tty writer, and the env profile
    # still wins through it.
    assert_equal(
        detect_color_profile(Environ(term="xterm", clicolor_force="1"), False),
        PROFILE_ANSI,
    )
    assert_equal(
        detect_color_profile(Environ(term="xterm-256color", clicolor_force="1"), False),
        PROFILE_ANSI256,
    )
    # CLICOLOR=1 with a missing TERM stays NoTTY (dumb).
    assert_equal(detect_color_profile(Environ(clicolor="1"), True), PROFILE_NO_TTY)
    # TTY_FORCE treats the writer as a tty.
    assert_equal(
        detect_color_profile(Environ(term="xterm-256color", tty_force="1"), False),
        PROFILE_ANSI256,
    )


def test_w111_term_189_color_profile_override() raises:
    # TERM-189: detected at construction, overridable afterwards (the
    # golden setup overrides to TrueColor on a non-tty writer).
    var s = new_terminal_screen(Environ(term="xterm-256color"), False)
    assert_equal(s.profile, PROFILE_NO_TTY)
    s.set_color_profile(PROFILE_TRUE_COLOR)
    assert_equal(s.profile, PROFILE_TRUE_COLOR)
    assert_equal(s.rend.profile, PROFILE_TRUE_COLOR)


def test_w111_term_190_tab_stops() raises:
    # TERM-190: default interval 8; NewTabStops(width, interval);
    # Set/Reset/Clear; Resize extends with default stops; Next/Prev/Find
    # clamp to [0, width-1] (tests/goldens/ultraviolet/tabstop/
    # tabstops.json).
    var tabs = TabStops(0)
    for c in w111_tab_cases():
        if c.fresh:
            if c.create_interval > 0:
                tabs = TabStops(c.create_width, c.create_interval)
            else:
                tabs = TabStops(c.create_width)
        if c.set_col >= 0:
            tabs.set(c.set_col)
        if c.reset_col >= 0:
            tabs.reset(c.reset_col)
        if c.resize_width >= 0:
            tabs.resize(c.resize_width)
        if c.do_clear:
            tabs.clear()

        assert_equal(tabs.width(), c.width)
        # Every column's stop bit matches the expected stop list.
        var si = 0
        var col = 0
        while col < c.width:
            var expected = si < len(c.stops) and c.stops[si] == col
            if tabs.is_stop(col) != expected:
                print(
                    "FAIL tab case="
                    + c.step
                    + " col "
                    + String(col)
                    + " is_stop="
                    + _b(tabs.is_stop(col))
                )
            assert_equal(tabs.is_stop(col), expected)
            if expected:
                si += 1
            col += 1
        assert_equal(si, len(c.stops))

        if c.has_nav:
            var i = 0
            var colv = c.nav.col_lo
            while colv <= c.nav.col_hi:
                if tabs.next(colv) != c.nav.next[i]:
                    print(
                        "FAIL tab case="
                        + c.step
                        + " next("
                        + String(colv)
                        + ")="
                        + String(tabs.next(colv))
                        + " want "
                        + String(c.nav.next[i])
                    )
                assert_equal(tabs.next(colv), c.nav.next[i])
                assert_equal(tabs.prev(colv), c.nav.prev[i])
                i += 1
                colv += 1
            assert_equal(tabs.find(0, 3), c.nav.find_0_p3)
            assert_equal(tabs.find(0, 99), c.nav.find_0_p99)
            assert_equal(tabs.find(0, -1), c.nav.find_0_m1)
            assert_equal(tabs.find(5, 0), c.nav.find_5_0)
            assert_equal(tabs.find(c.width - 1, -2), c.nav.find_last_m2)
        if not c.has_nav and c.width == 0:
            assert_equal(tabs.next(0), c.next_0)
            assert_equal(tabs.prev(0), c.prev_0)


def test_w111_term_178_181_screen_state_getters() raises:
    # Screen state surface used by §4.18: alt screen flag, cursor
    # visibility/position/style, mouse mode/encoding getters.
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    s.resize(10, 3)
    assert_equal(s.mouse_mode(), MOUSE_MODE_NONE)
    assert_equal(s.mouse_encoding(), 0)
    s.set_mouse_mode(MOUSE_MODE_DRAG)
    s.set_mouse_encoding(MOUSE_ENCODING_SGR)
    assert_equal(s.mouse_mode(), MOUSE_MODE_DRAG)
    assert_equal(s.mouse_encoding(), MOUSE_ENCODING_SGR)
    assert_true(not s.bracketed_paste())
    s.enable_bracketed_paste()
    assert_true(s.bracketed_paste())
    assert_true(not s.synchronized_updates())
    s.set_synchronized_updates(True)
    assert_true(s.synchronized_updates())
    assert_equal(s.string_width("héllo"), 5)
    var style = s.cursor_style()
    assert_equal(Int(style[0].value), CURSOR_BLOCK)
    assert_true(style[1])
    assert_true(s.cursor_color() == None)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
