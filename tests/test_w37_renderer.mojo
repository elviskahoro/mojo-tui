"""W3.7 cursed renderer tests (02 §4.11/§4.12; goldens
tests/goldens/bubbletea/program and .../print).

Requirement IDs covered here (task W3.7; every ID below appears in a test
name or docstring):
- RT-118 (02 §4.11): render() only stores the view; output happens on the
  next flush; lines wider than the terminal are clipped.
- RT-119: unchanged frames are skipped (view equality + same frame area).
- RT-120: inline frame height = content line count (empty -> 0); alt
  screen uses the full terminal height.
- RT-121: inline content taller than the terminal keeps only the bottom
  lines.
- RT-122: frame size change forces a full erase/redraw (resize stale race
  included).
- RT-123: alt screen on/off emits ?1049h/l and switches the uv renderer
  between fullscreen/absolute and inline/relative.
- RT-124: alt screen is exited automatically on close.
- RT-125: bracketed paste default on, DisableBracketedPasteMode toggles.
- RT-126: ReportFocus toggles ?1004h/l.
- RT-127: mouse mode transitions reset the mode they leave.
- RT-128: window title changes emit OSC 2; empty only clears a set title.
- RT-129/RT-130: kitty keyboard push/set-in-place/pop lifecycle.
- RT-131: cursor/terminal colour changes emit OSC 12/10/11 or the resets.
- RT-132: cursor style = shape*2+1 (+1 steady), emitted only on change.
- RT-133: cursor None hides (?25l), Some shows it at (x, y).
- RT-134: new_cursor defaults to block, blinking, no colour.
- RT-135: inline hidden cursor at the last column parks at column 0.
- RT-136: sync output wraps non-empty frames; else hide/show cursor.
- RT-137/RT-138: progress bar OSC 9;4 per state, only on change; value
  clamped, out-of-range state strings "Unknown".
- RT-139: program status OSC 7501 set/clear; not cleared on exit.
- RT-140: the close sequence.
- RT-141: hard tabs restore DECST8C on the starting flush.
- RT-142: mapnl propagates to the uv renderer (ONLCR model).
- RT-143: scroll optimization on (non-Windows default).
- RT-144: the renderer always restarts inline/relative after reset.
- RT-145..RT-149: insert_above / Println (empty no-op, byte format,
  pending-view height before the first flush, active width method, wrap
  boundaries) — plus the RT-049 D6 deviation (alt screen -> no output).

The golden scenarios that need the full program loop (input replies,
exec, queries) are W3.3/W3.6 territory; the startup DECRQM query bytes
stripped from the expected goldens belong to the input loop (RT-106).
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.term.cellcolor import PROFILE_ANSI256
from tui.term.color import Color, RGB
from tui.term.mode_encoders import (
    CURSOR_BAR,
    CURSOR_BLOCK,
    CURSOR_UNDERLINE,
    PROGRESS_DEFAULT,
    PROGRESS_NONE,
    ProgressBar,
    ProgressBarState,
    ProgramStatus,
    CursorShape,
)
from tui.term.screen import Environ
from tui.term.width import GRAPHEME_WIDTH, WC_WIDTH, WidthMethod, string_width

from tui.tea.renderer import (
    Cursor,
    CursedRenderer,
    KeyboardEnhancements,
    TEA_MOUSE_MODE_ALL_MOTION,
    TEA_MOUSE_MODE_CELL_MOTION,
    TEA_MOUSE_MODE_NONE,
    View,
    new_cursed_renderer,
    new_cursor,
    new_view,
    progress_bar_state_string,
    view_equals,
)

from tests.w37_golden_data import W37Call, W37Case, W37Spec, w37_cases


def _rgb(hexcode: Int) -> Color:
    return Color(
        RGB(
            UInt8((hexcode >> 16) & 0xFF),
            UInt8((hexcode >> 8) & 0xFF),
            UInt8(hexcode & 0xFF),
        )
    )


def _vis(s: String) -> String:
    var v = s.replace("\x1b", "\\e")
    v = v.replace("\n", "\\n")
    v = v.replace("\r", "\\r")
    v = v.replace("\t", "\\t")
    return v


def _rep(s: String, n: Int) -> String:
    var out = String()
    var i = 0
    while i < n:
        out += s
        i += 1
    return out


def _from_byte(s: String, start: Int) -> String:
    var total = s.byte_length()
    var piece = s[byte=start:total]
    return String(piece)


def _count(haystack: String, needle: String) -> Int:
    var n = 0
    var rest = haystack
    while True:
        var idx = rest.find(needle).or_else(-1)
        if idx < 0:
            break
        n += 1
        rest = _from_byte(rest, idx + 1)
    return n


def _in_order(haystack: String, wants: List[String]) -> Bool:
    """assertInOrder: every want appears after the previous one."""
    var rest = haystack
    for w in wants:
        var idx = rest.find(w).or_else(-1)
        if idx < 0:
            return False
        var skip = idx + len(w.bytes())
        rest = _from_byte(rest, skip)
    return True


def _build_view(sp: W37Spec) -> View:
    var v = View(sp.content)
    v.alt_screen = sp.alt_screen
    v.mouse_mode = sp.mouse_mode
    v.report_focus = sp.report_focus
    v.disable_bracketed_paste = sp.disable_bracketed_paste
    if sp.kb_flags != 0:
        v.keyboard_enhancements = KeyboardEnhancements(
            report_event_types=sp.kb_flags & 2 != 0,
            report_alternate_keys=sp.kb_flags & 4 != 0,
            report_all_keys_as_escape_codes=sp.kb_flags & 8 != 0,
            report_associated_text=sp.kb_flags & 16 != 0,
        )
    if sp.has_cursor:
        var cur = new_cursor(sp.cursor_x, sp.cursor_y)
        if sp.cursor_shape == CURSOR_UNDERLINE:
            cur.shape = CursorShape(CURSOR_UNDERLINE)
        elif sp.cursor_shape == CURSOR_BAR:
            cur.shape = CursorShape(CURSOR_BAR)
        cur.blink = sp.cursor_blink
        if sp.cursor_color != -1:
            cur.color = Optional[Color](_rgb(sp.cursor_color))
        v.cursor = Optional[Cursor](cur^)
    if sp.fg_color != -1:
        v.foreground_color = Optional[Color](_rgb(sp.fg_color))
    if sp.bg_color != -1:
        v.background_color = Optional[Color](_rgb(sp.bg_color))
    if len(sp.title.bytes()) > 0:
        v.window_title = sp.title
    if sp.has_progress:
        v.progress_bar = Optional[ProgressBar](
            ProgressBar(ProgressBarState(sp.progress_state), sp.progress_value)
        )
    if sp.has_status:
        v.program_status = Optional[ProgramStatus](
            ProgramStatus(
                state=sp.status_state,
                id=sp.status_id,
                app=sp.status_app,
                kind=sp.status_kind,
                progress=sp.status_progress,
                has_progress=sp.status_has_progress,
                title=sp.status_title,
                message=sp.status_message,
            )
        )
    return v^


def _new_renderer(cs: W37Case) raises -> CursedRenderer:
    """The Go harness setup (harness.go runScenario): default size,
    TERM=xterm-256color, ANSI256 profile, mapnl on (non-tty input), the
    startup resize before start."""
    var env = Environ(term="xterm-256color")
    var r = new_cursed_renderer(env, cs.width, cs.height)
    r.set_no_input(cs.no_input)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(cs.width, cs.height)
    r.start()
    return r^


def _run_case(cs: W37Case) raises -> String:
    var r = _new_renderer(cs)
    for c in cs.calls:
        if c.op == 0:
            r.render(_build_view(c.spec))
            _ = r.flush(False)
        elif c.op == 1:
            r.render(_build_view(c.spec))
            _ = r.flush(True)
        elif c.op == 2:
            r.render(_build_view(c.spec))
        elif c.op == 3:
            r.close()
        elif c.op == 4:
            r.resize(c.a, c.b)
        elif c.op == 5:
            r.set_syncd_updates(c.a == 1)
        elif c.op == 6:
            if c.a == 1:
                r.set_width_method(WidthMethod(GRAPHEME_WIDTH))
            else:
                r.set_width_method(WidthMethod(WC_WIDTH))
        elif c.op == 7:
            r.insert_above(c.s1)
        elif c.op == 8:
            _ = r.flush(True)
        else:
            raise Error("unknown W37Call op " + String(c.op))
    return r.take_output()


def _run_by_name(name: String) raises:
    for cs in w37_cases():
        if cs.name == name:
            var got = _run_case(cs)
            if got != cs.expected:
                print("FAIL case=" + cs.name)
                print("  expected: " + _vis(cs.expected))
                print("  got:      " + _vis(got))
            assert_equal(got, cs.expected)
            return
    raise Error("no W3.7 golden case named " + name)


# ---- golden cases (byte-exact vs the committed bubbletea goldens) --------


def test_w37_rt_118_119_125_129_130_140_142_inline_startup_quit() raises:
    # RT-118/RT-125/RT-129/RT-130/RT-140/RT-142: first inline frame (paste
    # on, kitty push+query, mapnl'd movement) and the close sequence.
    _run_by_name("inline_startup_quit")


def test_w37_rt_120_140_inline_empty_view() raises:
    # RT-120/RT-140: empty content -> frame height 0, then quit.
    _run_by_name("inline_empty_view")


def test_w37_rt_118_inline_quit_renders_final() raises:
    # RT-118: a view changed in the same tick as Quit is still rendered by
    # the final (closing) flush.
    _run_by_name("inline_quit_renders_final")


def test_w37_rt_124_altscreen_kill() raises:
    # RT-124: kill while in alt screen still exits alt screen on close.
    _run_by_name("altscreen_kill")


def test_w37_rt_129_no_input_kitty_flags() raises:
    # RT-129 (input gate): without input no kitty/modifyOtherKeys
    # sequences are written even when enhancements are requested.
    _run_by_name("no_input_kitty_flags")


def test_w37_rt_118_119_inline_content_change() raises:
    # RT-118/RT-119: frame diffs across content edits; the identical
    # frame is skipped.
    _run_by_name("inline_content_change")


def test_w37_rt_120_122_inline_grow_shrink() raises:
    # RT-120/RT-122: inline frame height follows the line count; every
    # size change forces a full redraw.
    _run_by_name("inline_grow_shrink")


def test_w37_rt_121_inline_taller_than_terminal() raises:
    # RT-121: 7-line content in a 20x4 terminal keeps only the bottom 4.
    _run_by_name("inline_taller_than_terminal")


def test_w37_rt_118_inline_line_wider_than_terminal() raises:
    # RT-118: a 30-column line in a 20-column terminal is clipped.
    _run_by_name("inline_line_wider_than_terminal")


def test_w37_rt_135_inline_last_column() raises:
    # RT-135: content exactly at the last column parks the hidden cursor
    # at column 0.
    _run_by_name("inline_last_column")


def test_w37_rt_148_inline_wide_chars() raises:
    # RT-148: CJK/emoji content measured with the default wcwidth method.
    _run_by_name("inline_wide_chars")


def test_w37_rt_123_129_130_144_altscreen_toggle() raises:
    # RT-123/RT-129/RT-130/RT-144: inline -> alt -> inline -> alt with the
    # kitty stack popped/re-pushed per switch.
    _run_by_name("altscreen_toggle")


def test_w37_rt_120_123_124_altscreen_start_autoexit() raises:
    # RT-120/RT-123/RT-124: alt screen from the first frame, full
    # terminal height, auto-exit on close.
    _run_by_name("altscreen_start_autoexit")


def test_w37_rt_127_mouse_modes() raises:
    # RT-127: none -> cell motion -> all motion -> cell motion -> none.
    _run_by_name("mouse_modes")


def test_w37_rt_127_140_mouse_allmotion_quit() raises:
    # RT-127/RT-140: all-motion active at quit is reset by close.
    _run_by_name("mouse_allmotion_quit")


def test_w37_rt_126_140_focus_toggle() raises:
    # RT-126/RT-140: ReportFocus on -> off -> on, active at quit.
    _run_by_name("focus_toggle")


def test_w37_rt_125_140_bracketed_paste_toggle() raises:
    # RT-125/RT-140: DisableBracketedPasteMode true -> false -> true,
    # disabled at quit.
    _run_by_name("bracketed_paste_toggle")


def test_w37_rt_129_kitty_flags_in_place() raises:
    # RT-129: enhancement flag changes update the stack entry in place
    # (CSI =flags;1u) then query (CSI ?u).
    _run_by_name("kitty_flags_in_place")


def test_w37_rt_129_130_kitty_flags_initial() raises:
    # RT-129/RT-130: all enhancements from the first frame (push) and
    # popped on close.
    _run_by_name("kitty_flags_initial")


def test_w37_rt_129_130_kitty_flags_altscreen() raises:
    # RT-129/RT-130: kitty flags across alt-screen switches.
    _run_by_name("kitty_flags_altscreen")


def test_w37_rt_133_134_136_cursor_show_move_hide() raises:
    # RT-133/RT-134/RT-136: hidden -> shown at (0,0) -> moved to (3,1) ->
    # hidden, with the hide/show cursor wrap.
    _run_by_name("cursor_show_move_hide")


def test_w37_rt_132_134_cursor_shapes() raises:
    # RT-132/RT-134: DECSCUSR for shape x blink pairs; non-default at
    # quit is reset to 0.
    _run_by_name("cursor_shapes")


def test_w37_rt_131_140_cursor_color() raises:
    # RT-131/RT-140: cursor colour set -> changed -> unset (OSC 12/112),
    # set again at quit.
    _run_by_name("cursor_color")


def test_w37_rt_123_133_cursor_altscreen() raises:
    # RT-123/RT-133: a visible cursor at (2,1) in alt screen positions
    # absolutely.
    _run_by_name("cursor_altscreen")


def test_w37_rt_131_140_fg_bg_colors() raises:
    # RT-131/RT-140: terminal fg/bg colours set, changed, unset, set.
    _run_by_name("fg_bg_colors")


def test_w37_rt_128_140_window_title() raises:
    # RT-128/RT-140: title changes emit OSC 2; close clears a set title.
    _run_by_name("window_title")


def test_w37_rt_128_window_title_initial_empty() raises:
    # RT-128: no title ever set -> no OSC 2 at start or close.
    _run_by_name("window_title_initial_empty")


def test_w37_rt_137_138_140_progress_bar() raises:
    # RT-137/RT-138/RT-140: every progress bar state and value, unchanged
    # state skipped, value clamped, active at quit reset.
    _run_by_name("progress_bar")


def test_w37_rt_139_program_status() raises:
    # RT-139: OSC 7501 set/changed/ID-change/unset; left set at quit.
    _run_by_name("program_status")


def test_w37_rt_136_sync_output_enabled() raises:
    # RT-136: synchronized output wraps every non-empty later frame in
    # ?2026h/l (the golden enables it through a DECRPM reply; here
    # through set_syncd_updates).
    _run_by_name("sync_output_enabled")


def test_w37_rt_105_140_unicode_core_enabled() raises:
    # RT-105/RT-140 (renderer side): switching to grapheme width emits
    # ?2027h and close resets ?2027l (the golden enables it through a
    # DECRPM reply; here through set_width_method).
    _run_by_name("unicode_core_enabled")


def test_w37_rt_122_resize_inline() raises:
    # RT-122: inline resizes force a full redraw at the new size.
    _run_by_name("resize_inline")


def test_w37_rt_122_resize_altscreen() raises:
    # RT-122: alt-screen resize forces a full redraw.
    _run_by_name("resize_altscreen")


def test_w37_rt_146_println_basic() raises:
    # RT-146: Println/Printf above a 1-line inline view, byte format.
    _run_by_name("println_basic")


def test_w37_rt_146_println_multiline_view() raises:
    # RT-146: Println above a 3-line inline view.
    _run_by_name("println_multiline_view")


def test_w37_rt_145_println_empty_noop() raises:
    # RT-145: Println("") writes nothing.
    _run_by_name("println_empty_noop")


def test_w37_rt_147_println_before_first_flush() raises:
    # RT-147: Println before the first flush uses the pending view height.
    _run_by_name("println_before_first_flush")


def test_w37_rt_146_149_println_wrap_boundaries() raises:
    # RT-146/RT-149: 10-column terminal; a width-exact line does not
    # wrap, width+1 adds one row, 25 columns two rows.
    _run_by_name("println_wrap_boundaries")


def test_w37_rt_148_println_width_wcwidth() raises:
    # RT-148: the ZWJ family emoji measured with the wcwidth method.
    _run_by_name("println_width_wcwidth")


# ---- unit tests ------------------------------------------------------------


def test_w37_rt_118_render_stores_only() raises:
    # RT-118: render(view) only stores the view; nothing reaches the
    # writer until the next frame flush.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    r.render(new_view("hello"))
    assert_equal(r.take_output().byte_length(), 0)
    var drew = r.flush(False)
    assert_true(drew)
    var out = r.take_output()
    assert_true(out.find("hello").or_else(-1) >= 0)


def test_w37_rt_119_skip_unchanged_frame() raises:
    # RT-119: not starting, not closing, no pending erase, view equal and
    # same frame area -> nothing is drawn; a closing flush is never
    # skipped.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    r.render(new_view("hello"))
    _ = r.flush(False)
    _ = r.take_output()
    r.render(new_view("hello"))
    assert_false(r.flush(False))
    assert_equal(r.take_output().byte_length(), 0)
    assert_true(r.flush(True))


def test_w37_rt_122_resize_stale_frame() raises:
    # RT-122/RT-118: TestCursedRenderer_resizeStaleFrame — after resize()
    # the old view must not be drawn at the new size; a flush before
    # render is a no-op, the new view then draws.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 80, 24)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(80, 24)
    r.start()
    var v1 = new_view("initial 80x24 content")
    v1.alt_screen = True
    r.render(v1^)
    _ = r.flush(False)
    _ = r.take_output()
    r.resize(100, 30)
    assert_false(r.flush(False))
    assert_equal(r.take_output().byte_length(), 0)
    var v2 = new_view("resized 100x30 content")
    v2.alt_screen = True
    r.render(v2^)
    assert_true(r.flush(False))
    assert_true(r.take_output().find("resized 100x30 content").or_else(-1) >= 0)


def test_w37_rt_129_130_restores_kitty_keyboard_stack() raises:
    # RT-129/RT-130: TestCursedRenderer_restoresKittyKeyboardStack — one
    # push per screen activation, one pop per stop/start cycle and screen
    # switch, alternating; never a set-in-place reset.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 80, 24)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(80, 24)
    r.start()
    comptime push = "\x1b[>3u"  # PushKittyKeyboard(1|2)
    comptime pop = "\x1b[<1u"
    var view = new_view("hello")
    view.keyboard_enhancements = KeyboardEnhancements(report_event_types=True)
    r.render(view^)
    _ = r.flush(False)
    r.close()
    r.start()
    var alt_view = new_view("hello")
    alt_view.alt_screen = True
    alt_view.keyboard_enhancements = KeyboardEnhancements(report_event_types=True)
    r.render(alt_view^)
    _ = r.flush(False)
    var back_view = new_view("hello")
    back_view.keyboard_enhancements = KeyboardEnhancements(report_event_types=True)
    r.render(back_view^)
    _ = r.flush(False)
    r.close()
    var got = r.take_output()
    assert_equal(_count(got, push), 4)
    assert_equal(_count(got, pop), 4)
    var wants = List[String](capacity=7)
    wants.append(push)
    wants.append(pop)
    wants.append(pop)
    wants.append(push)
    wants.append(pop)
    wants.append(push)
    wants.append(pop)
    assert_true(_in_order(got, wants))
    assert_false(got.find("\x1b[=0;1u").or_else(-1) >= 0)


def test_w37_rt_129_updates_kitty_keyboard_flags_in_place() raises:
    # RT-129: TestCursedRenderer_updatesKittyKeyboardFlagsInPlace — a
    # flags-only change updates the top stack entry in place (CSI
    # =flags;1u), no new push, no pop.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 80, 24)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(80, 24)
    r.start()
    var view = new_view("hello")
    r.render(view^)
    _ = r.flush(False)
    var changed = new_view("hello")
    changed.keyboard_enhancements = KeyboardEnhancements(report_event_types=True)
    r.render(changed^)
    _ = r.flush(False)
    var got = r.take_output()
    assert_true(got.find("\x1b[=3;1u").or_else(-1) >= 0)
    var wants = List[String](capacity=2)
    wants.append("\x1b[>1u")
    wants.append("\x1b[=3;1u")
    assert_true(_in_order(got, wants))
    assert_false(got.find("\x1b[<1u").or_else(-1) >= 0)
    assert_equal(_count(got, "\x1b[>1u"), 1)


def test_w37_rt_134_new_cursor_defaults() raises:
    # RT-134: new_cursor(x, y) is block, blinking, no colour.
    var c = new_cursor(2, 3)
    assert_equal(c.x, 2)
    assert_equal(c.y, 3)
    assert_true(c.color == None)
    assert_equal(Int(c.shape.value), CURSOR_BLOCK)
    assert_true(c.blink)


def test_w37_rt_138_progress_bar_clamp_and_state_strings() raises:
    # RT-138: NewProgressBar clamps the value to [0, 100]; the state
    # string returns "Unknown" outside the known range.
    assert_equal(ProgressBar(ProgressBarState(PROGRESS_DEFAULT), -5).value, 0)
    assert_equal(ProgressBar(ProgressBarState(PROGRESS_DEFAULT), 150).value, 100)
    assert_equal(ProgressBar(ProgressBarState(PROGRESS_DEFAULT), 42).value, 42)
    assert_equal(progress_bar_state_string(ProgressBarState(PROGRESS_NONE)), "None")
    assert_equal(
        progress_bar_state_string(ProgressBarState(PROGRESS_DEFAULT)), "Default"
    )
    assert_equal(progress_bar_state_string(ProgressBarState(2)), "Error")
    assert_equal(progress_bar_state_string(ProgressBarState(3)), "Indeterminate")
    assert_equal(progress_bar_state_string(ProgressBarState(4)), "Warning")
    assert_equal(progress_bar_state_string(ProgressBarState(7)), "Unknown")


def test_w37_rt_141_hard_tabs_starting_flush() raises:
    # RT-141: with hard tabs enabled (termios TABDLY==TAB0 is the
    # caller's gate), the starting flush re-emits DECST8C (tab stops
    # every 8 columns) before the mode writes; a non-starting flush
    # does not.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(True, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    r.render(new_view("hello"))
    _ = r.flush(False)
    var out = r.take_output()
    var tabs = out.find("\x1b[?5W").or_else(-1)
    assert_true(tabs >= 0)
    assert_true(tabs < out.find("\x1b[?2004h").or_else(-1))
    r.render(new_view("hello2"))
    _ = r.flush(False)
    assert_false(r.take_output().find("\x1b[?5W").or_else(-1) >= 0)


def test_w37_rt_142_mapnl_propagates() raises:
    # RT-142: mapnl (non-tty input, non-Windows) makes the renderer's
    # cursor model treat LF as CR+LF, so frame lines are separated by
    # bare newlines — the shape the goldens pin.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    r.render(new_view("one\ntwo\nthree"))
    _ = r.flush(False)
    var out = r.take_output()
    assert_true(out.find("one\ntwo\nthree").or_else(-1) >= 0)


def test_w37_rt_143_scroll_optimization_on() raises:
    # RT-143 (SHOULD): scroll optimization is enabled except on Windows;
    # this port targets non-Windows termios only, so it is on after
    # construction and after every reset.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    assert_true(r.scr.scroll_optim())
    r.render(new_view("hello"))
    _ = r.flush(False)
    r.close()
    assert_true(r.scr.scroll_optim())


def test_w37_rt_144_inline_relative_after_reset() raises:
    # RT-144: after close() (which resets), the renderer restarts inline
    # with a relative cursor — the next frame never uses an absolute CUP.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    var alt = new_view("alt")
    alt.alt_screen = True
    r.render(alt^)
    _ = r.flush(False)
    r.close()
    _ = r.take_output()
    r.start()
    r.render(new_view("inline again"))
    _ = r.flush(False)
    var out = r.take_output()
    assert_false(out.find("\x1b[H").or_else(-1) >= 0)
    assert_true(out.find("inline again").or_else(-1) >= 0)


def test_w37_rt_145_empty_insert_noop() raises:
    # RT-145: Println("") writes nothing.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 80, 24)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(80, 24)
    r.start()
    r.render(new_view("hello"))
    _ = r.flush(False)
    _ = r.take_output()
    r.insert_above("")
    assert_equal(r.take_output().byte_length(), 0)


def test_w37_rt_147_insert_above_before_first_flush() raises:
    # RT-147: TestCursedRenderer_insertAboveBeforeFirstFlush — the
    # pending view's content height sizes the scroll, exact bytes.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 80, 24)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(80, 24)
    r.start()
    r.render(new_view("footer"))
    r.insert_above("startup")
    var want = "\r\n" + "\x1b[A" + "\x1b[L" + "\x1b[K" + "startup" + "\r\n"
    var got = r.take_output()
    if got != want:
        print("  expected: " + _vis(want))
        print("  got:      " + _vis(got))
    assert_equal(got, want)


def test_w37_rt_148_insert_above_uses_active_width_method() raises:
    # RT-148: TestCursedRenderer_insertAboveUsesActiveWidthMethod — the
    # family-emoji ZWJ line is one grapheme cluster but four wide
    # codepoints under wcwidth, so the newline count differs per method.
    var line = "👩‍👩‍👧aaaaaa"

    var r1 = new_cursed_renderer(Environ(term="xterm-256color"), 8, 4)
    r1.set_optimizations(False, False, True)
    r1.set_color_profile(PROFILE_ANSI256)
    r1.resize(8, 4)
    r1.start()
    r1.set_width_method(WidthMethod(WC_WIDTH))
    r1.insert_above(line)
    assert_equal(_count(r1.take_output(), "\n"), 3)

    var r2 = new_cursed_renderer(Environ(term="xterm-256color"), 8, 4)
    r2.set_optimizations(False, False, True)
    r2.set_color_profile(PROFILE_ANSI256)
    r2.resize(8, 4)
    r2.start()
    r2.set_width_method(WidthMethod(GRAPHEME_WIDTH))
    r2.insert_above(line)
    assert_equal(_count(r2.take_output(), "\n"), 2)


def test_w37_rt_149_insert_above_line_boundaries() raises:
    # RT-149: TestCursedRenderer_insertAboveLineBoundaries — a line
    # exactly at the terminal width does not wrap; width+1 does; and no
    # EL0 right at the margin (it would delete the last cell).
    comptime width = 40
    var cases = List[Tuple[String, Int]](capacity=8)
    cases.append((_rep("-", width - 2) + "#", 1))
    cases.append((_rep("-", width - 1) + "#", 1))
    cases.append((_rep("-", width) + "#", 2))
    cases.append((_rep("-", 2 * width - 1) + "#", 2))
    cases.append((_rep("-", 3 * width - 1) + "#", 3))
    cases.append((_rep("界", width - 1) + "-#", 2))
    cases.append(("\x1b[31m" + _rep("-", 2 * width - 1) + "#" + "\x1b[m", 2))
    cases.append((_rep("-", width - 1) + "#\n" + _rep("-", 2 * width - 1) + "#", 3))
    for tup in cases:
        var r = new_cursed_renderer(Environ(term="xterm-256color"), width, 2)
        r.set_optimizations(False, False, True)
        r.set_color_profile(PROFILE_ANSI256)
        r.resize(width, 2)
        r.start()
        r.render(new_view("view\nview"))
        r.scr.set_position(0, 0)
        r.insert_above(tup[0])
        var got = r.take_output()
        var rows = tup[1]
        # h = 2 (the view is "view\nview"), so up = offset + h - 1. The
        # IL parameter is omitted when 1, like x/ansi.
        var il = "\x1b[L"
        if rows > 1:
            il = "\x1b[" + String(rows) + "L"
        var prefix = (
            "\r" + "\x1b[B" + _rep("\n", rows) + "\x1b[" + String(rows + 1) + "A" + il
        )
        if not got.startswith(prefix):
            print("  expected prefix: " + _vis(prefix))
            print("  got:             " + _vis(got))
        assert_true(got.startswith(prefix))
        var lines = tup[0].split("\n")
        for line in lines:
            var l = String(line)
            if string_width(l) % width == 0:
                assert_false(got.find(l + "\x1b[K").or_else(-1) >= 0)


def test_w37_rt_049_deviation_println_altscreen_noop() raises:
    # RT-049 (D6 deviation): Println while the alt screen is active
    # writes nothing — upstream still emits the insert-above sequence
    # (print/println_altscreen.golden, DEVIATION); the port follows the
    # spec. See docs/spec-corrections.md.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    var alt = new_view("alt")
    alt.alt_screen = True
    r.render(alt^)
    _ = r.flush(False)
    _ = r.take_output()
    r.insert_above("hidden")
    assert_equal(r.take_output().byte_length(), 0)
    # A pending alt view (before the first flush) is also a no-op.
    var r2 = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r2.set_optimizations(False, False, True)
    r2.set_color_profile(PROFILE_ANSI256)
    r2.resize(20, 6)
    r2.start()
    var alt2 = new_view("alt")
    alt2.alt_screen = True
    r2.render(alt2^)
    r2.insert_above("hidden")
    assert_equal(r2.take_output().byte_length(), 0)


def test_w37_rt_119_view_equals_fields() raises:
    # RT-119: view equality covers every field a frame depends on.
    var a = new_view("same")
    var b = new_view("same")
    assert_true(view_equals(a, b))
    b.content = "other"
    assert_false(view_equals(a, b))
    b.content = "same"
    b.alt_screen = True
    assert_false(view_equals(a, b))
    b.alt_screen = False
    b.report_focus = True
    assert_false(view_equals(a, b))
    b.report_focus = False
    b.disable_bracketed_paste = True
    assert_false(view_equals(a, b))
    b.disable_bracketed_paste = False
    b.mouse_mode = TEA_MOUSE_MODE_CELL_MOTION
    assert_false(view_equals(a, b))
    b.mouse_mode = TEA_MOUSE_MODE_NONE
    b.window_title = "t"
    assert_false(view_equals(a, b))
    b.window_title = ""
    b.keyboard_enhancements = KeyboardEnhancements(report_event_types=True)
    assert_false(view_equals(a, b))
    b.keyboard_enhancements = KeyboardEnhancements()
    b.cursor = Optional[Cursor](new_cursor(0, 0))
    assert_false(view_equals(a, b))
    b.cursor = Optional[Cursor](None)
    b.foreground_color = Optional[Color](_rgb(0xFC618D))
    assert_false(view_equals(a, b))
    b.foreground_color = Optional[Color](None)
    b.progress_bar = Optional[ProgressBar](
        ProgressBar(ProgressBarState(PROGRESS_DEFAULT), 10)
    )
    assert_false(view_equals(a, b))
    b.progress_bar = Optional[ProgressBar](None)
    b.program_status = Optional[ProgramStatus](ProgramStatus(state="done"))
    assert_false(view_equals(a, b))
    b.program_status = Optional[ProgramStatus](None)
    # Cursor fields: position, blink, shape, colour.
    var ca = new_view("x")
    ca.cursor = Optional[Cursor](new_cursor(1, 1))
    var cb = new_view("x")
    cb.cursor = Optional[Cursor](new_cursor(1, 2))
    assert_false(view_equals(ca, cb))
    cb.cursor = Optional[Cursor](new_cursor(1, 1))
    assert_true(view_equals(ca, cb))
    var cc = new_cursor(1, 1)
    cc.blink = False
    cb.cursor = Optional[Cursor](cc^)
    assert_false(view_equals(ca, cb))
    var cd = new_cursor(1, 1)
    cd.color = Optional[Color](_rgb(0xFFFFFF))
    cb.cursor = Optional[Cursor](cd^)
    assert_false(view_equals(ca, cb))


def test_w37_rt_129_keyboard_enhancement_flags() raises:
    # RT-129: the flags always include basic key disambiguation (bit 1)
    # plus 2/4/8/16 for the four switches.
    assert_equal(KeyboardEnhancements().flags(), 1)
    assert_equal(KeyboardEnhancements(report_event_types=True).flags(), 3)
    assert_equal(
        KeyboardEnhancements(
            report_event_types=True, report_alternate_keys=True
        ).flags(),
        7,
    )
    assert_equal(KeyboardEnhancements(report_all_keys_as_escape_codes=True).flags(), 9)
    assert_equal(KeyboardEnhancements(report_associated_text=True).flags(), 17)
    assert_equal(
        KeyboardEnhancements(
            report_event_types=True,
            report_alternate_keys=True,
            report_all_keys_as_escape_codes=True,
            report_associated_text=True,
        ).flags(),
        31,
    )


def test_w37_rt_127_mouse_mode_transitions() raises:
    # RT-127: switching between cell motion and all motion resets the
    # mode being left; None after a mode resets all three.
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 6)
    r.set_optimizations(False, False, True)
    r.set_color_profile(PROFILE_ANSI256)
    r.resize(20, 6)
    r.start()
    var v = new_view("hello")
    v.mouse_mode = TEA_MOUSE_MODE_CELL_MOTION
    r.render(v^)
    _ = r.flush(False)
    var out = r.take_output()
    assert_true(out.find("\x1b[?1002h\x1b[?1006h").or_else(-1) >= 0)
    assert_false(out.find("\x1b[?1003").or_else(-1) >= 0)

    var v2 = new_view("all")
    v2.mouse_mode = TEA_MOUSE_MODE_ALL_MOTION
    r.render(v2^)
    _ = r.flush(False)
    out = r.take_output()
    assert_true(out.find("\x1b[?1002l\x1b[?1003h\x1b[?1006h").or_else(-1) >= 0)

    var v3 = new_view("back")
    v3.mouse_mode = TEA_MOUSE_MODE_CELL_MOTION
    r.render(v3^)
    _ = r.flush(False)
    out = r.take_output()
    assert_true(out.find("\x1b[?1003l\x1b[?1002h\x1b[?1006h").or_else(-1) >= 0)

    var v4 = new_view("none")
    v4.mouse_mode = TEA_MOUSE_MODE_NONE
    r.render(v4^)
    _ = r.flush(False)
    out = r.take_output()
    assert_true(out.find("\x1b[?1002l\x1b[?1003l\x1b[?1006l").or_else(-1) >= 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
