"""W3.9 tests — the example set: counter, countdown, fullscreen, inline
(08-work-breakdown wave 3; PLAN.md build order step 3).

The counter and countdown examples are the W0.2 spike programs and are
already exercised end to end (real threads, queues and data commands) by
tests/test_w02_d4_counter_countdown.mojo. This file covers the two new
W3.9 examples — fullscreen (alt screen) and inline (scrollback) — in two
layers:

- the app logic (model / update / view / log line), duplicated in-module
  per the W0.2 decision doc: values of generic types are corrupted when
  they cross module boundaries, so each module instantiates its own
  (docs/decisions/w0-2-commands-callbacks-threads.md);
- the rendering path through tui.term.TerminalScreen, which is not
  generic and is imported directly: alt-screen enter/exit bytes wrapping
  the fullscreen frames, and inline frames whose window height follows
  the content line count, with persistent insert-above log lines.

Task/requirement IDs covered here (task W3.9; every ID below appears in
a test name or docstring):
- W3.9: Examples: counter, countdown, fullscreen, inline.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from std.utils import Variant

from tui.term.screen import (
    RESET_MODE_ALT_SCREEN,
    SET_MODE_ALT_SCREEN,
    Environ,
    TerminalScreen,
    new_terminal_screen,
)
from tui.term.styled import StyledString
from tui.tea.cmd import Cmd
from tui.tea.messages import KEY_QUIT, Msg


# ---- shared helpers ---------------------------------------------------------


def _contains(hay: String, needle: String) -> Bool:
    """Substring check over raw bytes."""
    var h = List[UInt8]()
    for b in hay.bytes():
        h.append(b)
    var n = List[UInt8]()
    for b in needle.bytes():
        n.append(b)
    var hl = len(h)
    var nl = len(n)
    if nl == 0:
        return True
    if hl < nl:
        return False
    for i in range(hl - nl + 1):
        var ok = True
        for j in range(nl):
            if h[i + j] != n[j]:
                ok = False
                break
        if ok:
            return True
    return False


def _line_count(s: String) -> Int:
    """Content line count; the empty string is the 0-height frame."""
    if len(s.bytes()) == 0:
        return 0
    return len(s.split("\n"))


def _find(hay: String, needle: String) -> Int:
    """Byte offset of needle in hay, or -1 (mirrors _contains)."""
    var h = List[UInt8]()
    for b in hay.bytes():
        h.append(b)
    var n = List[UInt8]()
    for b in needle.bytes():
        n.append(b)
    var hl = len(h)
    var nl = len(n)
    if nl == 0:
        return 0
    if hl < nl:
        return -1
    for i in range(hl - nl + 1):
        var ok = True
        for j in range(nl):
            if h[i + j] != n[j]:
                ok = False
                break
        if ok:
            return i
    return -1


# ---- the fullscreen app (duplicated from examples/fullscreen.mojo) ---------

comptime FS_START = 5
comptime FS_WIDTH = 80
comptime FS_HEIGHT = 24


@fieldwise_init
struct LiftoffMsg(Copyable, Movable):
    var marker: Int


comptime FullscreenMsg = Variant[LiftoffMsg]


@fieldwise_init
struct FullscreenModel(Copyable, Movable):
    var remaining: Int
    var liftoff: Bool
    var quitting: Bool
    var frames: Int


def fullscreen_update(
    mut model: FullscreenModel, var msg: Msg[FullscreenMsg]
) raises -> Cmd[FullscreenMsg]:
    if msg.is_key():
        var k = msg^.take_key()
        if k.key_code == KEY_QUIT:
            model.quitting = True
            return Cmd[FullscreenMsg].quit()
        return Cmd[FullscreenMsg].none()
    if msg.is_tick():
        var t = msg^.take_tick()
        model.remaining -= 1
        if model.remaining <= 0:
            return Cmd[FullscreenMsg].emit(
                Msg[FullscreenMsg].app(FullscreenMsg(LiftoffMsg(marker=0)))
            )
        return Cmd[FullscreenMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[LiftoffMsg]():
            _ = a^.unwrap[LiftoffMsg]()
            model.liftoff = True
            model.quitting = True
            return Cmd[FullscreenMsg].quit()
        return Cmd[FullscreenMsg].none()
    return Cmd[FullscreenMsg].none()


def fullscreen_view(model: FullscreenModel) raises -> String:
    if model.liftoff:
        return "\n\n     Liftoff! Leaving the alt screen now..."
    var remaining = model.remaining
    return (
        "\n\n     Hi. This program will exit in "
        + String(remaining)
        + " seconds..."
        + "\n\n     (fullscreen demo; q, esc or ctrl+c quits sooner)"
    )


# ---- the inline app (duplicated from examples/inline.mojo) -----------------

comptime INL_WIDTH = 40
comptime INL_PHASES = 5


@fieldwise_init
struct DoneMsg(Copyable, Movable):
    var marker: Int


comptime InlineMsg = Variant[DoneMsg]


def phase_height(step: Int) -> Int:
    """Frame height per phase: 1 -> 3 -> 5 -> 2 -> 0 lines."""
    if step == 0:
        return 1
    if step == 1:
        return 3
    if step == 2:
        return 5
    if step == 3:
        return 2
    return 0


@fieldwise_init
struct InlineModel(Copyable, Movable):
    var step: Int
    var ticks_seen: Int
    var logs_seen: Int
    var done: Bool
    var quitting: Bool
    var frames: Int


def inline_update(
    mut model: InlineModel, var msg: Msg[InlineMsg]
) raises -> Cmd[InlineMsg]:
    if msg.is_key():
        var k = msg^.take_key()
        if k.key_code == KEY_QUIT:
            model.quitting = True
            return Cmd[InlineMsg].quit()
        return Cmd[InlineMsg].none()
    if msg.is_tick():
        var t = msg^.take_tick()
        model.ticks_seen += 1
        if model.step >= INL_PHASES - 1:
            return Cmd[InlineMsg].emit(Msg[InlineMsg].app(InlineMsg(DoneMsg(marker=0))))
        model.step += 1
        return Cmd[InlineMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[DoneMsg]():
            _ = a^.unwrap[DoneMsg]()
            model.done = True
            model.quitting = True
            return Cmd[InlineMsg].quit()
        return Cmd[InlineMsg].none()
    return Cmd[InlineMsg].none()


def inline_view(model: InlineModel) raises -> String:
    """One line per frame row; the empty string is the 0-height frame."""
    var h = phase_height(model.step)
    if h == 0:
        return ""
    var sb = String()
    for i in range(h):
        if i > 0:
            sb += "\n"
        sb += "inline frame: line " + String(i + 1) + " of " + String(h)
    return sb


def inline_log_line(model: InlineModel) raises -> String:
    """The persistent line inserted above the frame on each tick."""
    var h = phase_height(model.step)
    return (
        "tick " + String(model.ticks_seen) + ": frame height " + String(h) + " line(s)"
    )


# ---- fullscreen tests (W3.9) ------------------------------------------------


def test_w39_fullscreen_countdown_logic() raises:
    """W3.9: the fullscreen example counts down, lifts off via a data
    command and quits (the example-side shape of the program loop)."""
    var model = FullscreenModel(
        remaining=FS_START, liftoff=False, quitting=False, frames=0
    )

    # the initial view renders before any message is handled
    assert_true(_contains(fullscreen_view(model), "exit in 5 seconds"))

    # four ticks count down to 1, each returning no command
    for i in range(4):
        var cmd = fullscreen_update(model, Msg[FullscreenMsg].tick(0))
        assert_equal(cmd.kind(), "none")
        assert_equal(model.remaining, 4 - i)
    assert_true(_contains(fullscreen_view(model), "exit in 1 seconds"))

    # the fifth tick emits liftoff through a data command (D2)
    var cmd = fullscreen_update(model, Msg[FullscreenMsg].tick(0))
    assert_equal(cmd.kind(), "emit")
    assert_equal(model.remaining, 0)
    var e = cmd^.take_emit()
    var delivered = e.msg.copy()

    # delivering the emitted message lifts off and quits
    var cmd2 = fullscreen_update(model, delivered^)
    assert_equal(cmd2.kind(), "quit")
    assert_true(model.liftoff)
    assert_true(model.quitting)
    assert_true(_contains(fullscreen_view(model), "Liftoff"))


def test_w39_fullscreen_quit_key() raises:
    """W3.9: q / esc / ctrl+c map to the quit key and end the fullscreen
    example without liftoff."""
    var model = FullscreenModel(
        remaining=FS_START, liftoff=False, quitting=False, frames=0
    )
    var cmd = fullscreen_update(model, Msg[FullscreenMsg].key(KEY_QUIT))
    assert_equal(cmd.kind(), "quit")
    assert_true(model.quitting)
    assert_equal(model.liftoff, False)


def test_w39_fullscreen_alt_screen_render() raises:
    """W3.9: fullscreen frames are wrapped in the alt-screen enter/exit
    sequences and rendered with absolute positioning over the window."""
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    s.resize(FS_WIDTH, FS_HEIGHT)

    # startup: enter the alt screen, render the initial view
    s.enter_alt_screen()
    var model = FullscreenModel(
        remaining=FS_START, liftoff=False, quitting=False, frames=0
    )
    s.display(Optional[StyledString](StyledString(fullscreen_view(model))))
    var first = s.take_output()
    assert_true(first.startswith(SET_MODE_ALT_SCREEN))
    assert_true(_contains(first, "Hi. This program will exit in 5 seconds..."))
    assert_true(_contains(first, "(fullscreen demo; q, esc or ctrl+c quits sooner)"))
    assert_true(s.alt_screen())

    # a countdown frame re-renders the changed digit only (the renderer
    # diffs frames), and does not toggle the alt screen mid-run
    model.remaining = 4
    s.display(Optional[StyledString](StyledString(fullscreen_view(model))))
    var second = s.take_output()
    assert_true(_contains(second, "4"))
    assert_false(_contains(second, "5"))
    assert_false(_contains(second, "1049"))

    # graceful close: exit the alt screen and restore the inline model
    s.exit_alt_screen()
    s.flush()
    var close = s.take_output()
    assert_true(_contains(close, RESET_MODE_ALT_SCREEN))
    assert_equal(s.alt_screen(), False)


# ---- inline tests (W3.9) ----------------------------------------------------


def test_w39_inline_grow_shrink_logic() raises:
    """W3.9: the inline example's frame height follows the content line
    count through the 1 -> 3 -> 5 -> 2 -> 0 phase cycle, then finishes via
    a data command."""
    var model = InlineModel(
        step=0, ticks_seen=0, logs_seen=0, done=False, quitting=False, frames=0
    )

    # initial frame: one line
    assert_equal(phase_height(model.step), 1)
    assert_equal(_line_count(inline_view(model)), 1)

    # ticks advance the phases; the frame height tracks the content
    for i in range(4):
        var cmd = inline_update(model, Msg[InlineMsg].tick(0))
        assert_equal(cmd.kind(), "none")
        var want = 0
        if i == 0:
            want = 3
        elif i == 1:
            want = 5
        elif i == 2:
            want = 2
        assert_equal(phase_height(model.step), want)
        assert_equal(_line_count(inline_view(model)), want)

    # the fifth tick (at the 0-height phase) emits done through a command
    var cmd = inline_update(model, Msg[InlineMsg].tick(0))
    assert_equal(cmd.kind(), "emit")
    var e = cmd^.take_emit()
    var delivered = e.msg.copy()

    # delivering it finishes the demo and quits
    var cmd2 = inline_update(model, delivered^)
    assert_equal(cmd2.kind(), "quit")
    assert_true(model.done)
    assert_true(model.quitting)
    assert_equal(_line_count(inline_view(model)), 0)


def test_w39_inline_quit_key() raises:
    """W3.9: q / esc / ctrl+c map to the quit key and end the inline
    example before the cycle finishes."""
    var model = InlineModel(
        step=0, ticks_seen=0, logs_seen=0, done=False, quitting=False, frames=0
    )
    var cmd = inline_update(model, Msg[InlineMsg].key(KEY_QUIT))
    assert_equal(cmd.kind(), "quit")
    assert_true(model.quitting)
    assert_equal(model.done, False)


def test_w39_inline_frame_render() raises:
    """W3.9: inline frames resize the window to the content height and
    insert-above log lines persist above the frame; close parks below the
    last frame row and shows the cursor."""
    var s = new_terminal_screen(Environ(term="xterm-256color"))
    var model = InlineModel(
        step=0, ticks_seen=0, logs_seen=0, done=False, quitting=False, frames=0
    )

    # initial frame: window height 1, one content line
    s.resize(INL_WIDTH, phase_height(model.step))
    s.display(Optional[StyledString](StyledString(inline_view(model))))
    var first = s.take_output()
    assert_equal(s.height(), 1)
    assert_true(_contains(first, "inline frame: line 1 of 1"))

    # tick 1: log line above, frame grows to 3 lines
    _ = inline_update(model, Msg[InlineMsg].tick(0))
    s.insert_above(inline_log_line(model))
    s.resize(INL_WIDTH, phase_height(model.step))
    s.display(Optional[StyledString](StyledString(inline_view(model))))
    var frame1 = s.take_output()
    assert_equal(s.height(), 3)
    assert_true(_contains(frame1, "tick 1: frame height 3"))
    assert_true(_contains(frame1, "inline frame: line 3 of 3"))
    # the inserted log line is written before the frame content
    var log_at = _find(frame1, "tick 1: frame height 3")
    var content_at = _find(frame1, "inline frame: line 1 of 3")
    assert_true(log_at >= 0 and content_at >= 0 and log_at < content_at)

    # tick 2: frame grows to 5 lines
    _ = inline_update(model, Msg[InlineMsg].tick(0))
    s.insert_above(inline_log_line(model))
    s.resize(INL_WIDTH, phase_height(model.step))
    s.display(Optional[StyledString](StyledString(inline_view(model))))
    var frame2 = s.take_output()
    assert_equal(s.height(), 5)
    assert_true(_contains(frame2, "tick 2: frame height 5"))
    assert_true(_contains(frame2, "inline frame: line 5 of 5"))

    # tick 3: frame shrinks to 2 lines
    _ = inline_update(model, Msg[InlineMsg].tick(0))
    s.insert_above(inline_log_line(model))
    s.resize(INL_WIDTH, phase_height(model.step))
    s.display(Optional[StyledString](StyledString(inline_view(model))))
    var frame3 = s.take_output()
    assert_equal(s.height(), 2)
    assert_true(_contains(frame3, "tick 3: frame height 2"))
    assert_true(_contains(frame3, "inline frame: line 2 of 2"))

    # tick 4: the 0-height frame; nothing in the renderer's model above it
    _ = inline_update(model, Msg[InlineMsg].tick(0))
    s.insert_above(inline_log_line(model))
    s.resize(INL_WIDTH, phase_height(model.step))
    s.display(Optional[StyledString](StyledString(inline_view(model))))
    var frame4 = s.take_output()
    assert_equal(s.height(), 0)
    assert_true(_contains(frame4, "tick 4: frame height 0"))
    assert_false(_contains(frame4, "inline frame:"))

    # graceful close: a row to park on, cursor visible again, still inline
    s.resize(INL_WIDTH, 1)
    s.reset()
    s.display(Optional[StyledString](None))
    var close = s.take_output()
    assert_true(_contains(close, "\x1b[?25h"))
    assert_equal(s.alt_screen(), False)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()

    # counter + countdown (the other half of the W3.9 example set) are
    # the W0.2 spike programs and run end to end in
    # tests/test_w02_d4_counter_countdown.mojo.
