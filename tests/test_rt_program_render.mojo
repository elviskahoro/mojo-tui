"""RT-100 (key/window/mode-report subset), RT-104, RT-105, RT-107, RT-160:
the Program loop driving the cursed renderer with in-memory (non-tty) input
and output (ProgramOptions.render_output).

Also RT-100 for paste/clipboard/colours/capability/version/program-status
events, RT-103 (capability upgrade), RT-116 (query buffer flushed on the
frame tick, wake of a parked ticker from the loop) and RT-150/RT-151 in the
loop. Not covered (issue #369): Cmd-leaf forms of the queries and
non-scripted terminal input."""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true
from std.utils import Variant

from tui.tea.cmd import Cmd
from tui.tea.input import (
    InputEvent,
    INPUT_KEY,
    INPUT_MODE_REPORT,
    INPUT_FOCUS,
    INPUT_MOUSE,
    INPUT_CURSOR_POSITION,
    INPUT_KEYBOARD_ENHANCEMENTS,
    INPUT_PASTE,
    INPUT_CLIPBOARD,
    INPUT_BACKGROUND_COLOR,
    INPUT_FOREGROUND_COLOR,
    INPUT_CURSOR_COLOR,
    INPUT_CAPABILITY,
    INPUT_TERMINAL_VERSION,
    INPUT_PROGRAM_STATUS_SUPPORT,
    INPUT_DELAY,
)
from tui.tea.terminal import read_clipboard_seq, set_clipboard_seq
from tui.tea.messages import (
    Msg,
    KEY_QUIT,
    MouseMsg,
    MOUSE_PRESS,
    PasteMsg,
    ClipboardMsg,
    BackgroundColorMsg,
    ForegroundColorMsg,
    CursorColorMsg,
    CapabilityMsg,
    TerminalVersionMsg,
    ProgramStatusSupportMsg,
    ColorProfileMsg,
)
from tui.tea.renderer import View, new_cursed_renderer
from tui.term.screen import Environ
from tui.tea.program import Program, ProgramOptions
from tui.term.cellcolor import PROFILE_ANSI, PROFILE_ASCII

comptime AppMsg = Variant[Int]


@fieldwise_init
struct Model(Copyable, Movable):
    var tags: List[String]


def _init(mut m: Model) raises -> Cmd[AppMsg]:
    return Cmd[AppMsg].none()


def _update(mut m: Model, var msg: Msg[AppMsg]) raises -> Cmd[AppMsg]:
    if msg.is_key():
        var k = msg^.take_key()
        m.tags.append("key" + String(k.key_code))
        if k.key_code == KEY_QUIT:
            return Cmd[AppMsg].quit()
    elif msg.is_mode_report():
        m.tags.append("mode")
    elif msg.is_window():
        m.tags.append("window")
    elif msg.is_focus():
        m.tags.append("focus")
    elif msg.is_mouse():
        var mm = msg^.take_system().unwrap[MouseMsg]()
        m.tags.append(
            "mouse"
            + String(mm.x)
            + ","
            + String(mm.y)
            + "b"
            + String(mm.button)
            + "a"
            + String(mm.action)
        )
    elif msg.is_cursor_position():
        m.tags.append("cursorpos")
    elif msg.is_keyboard_enhancements():
        m.tags.append("kbd")
    elif msg.is_paste():
        m.tags.append("paste:" + msg^.take_system().unwrap[PasteMsg]().content)
    elif msg.is_clipboard():
        var c = msg^.take_system().unwrap[ClipboardMsg]()
        m.tags.append("clip:" + c.selection + ":" + c.content)
    elif msg.is_background_color():
        var c = msg^.take_system().unwrap[BackgroundColorMsg]()
        m.tags.append("bg:" + String(c.is_dark()))
    elif msg.is_foreground_color():
        var c = msg^.take_system().unwrap[ForegroundColorMsg]()
        m.tags.append("fg:" + String(c.is_dark()))
    elif msg.is_cursor_color():
        var c = msg^.take_system().unwrap[CursorColorMsg]()
        m.tags.append("cur:" + String(c.r) + "," + String(c.g) + "," + String(c.b))
    elif msg.is_capability():
        m.tags.append("cap:" + msg^.take_system().unwrap[CapabilityMsg]().content)
    elif msg.is_terminal_version():
        m.tags.append("ver:" + msg^.take_system().unwrap[TerminalVersionMsg]().name)
    elif msg.is_program_status_support():
        var c = msg^.take_system().unwrap[ProgramStatusSupportMsg]()
        m.tags.append("status:" + String(c.supported))
    elif msg.is_color_profile():
        var c = msg^.take_system().unwrap[ColorProfileMsg]()
        m.tags.append("profile" + String(c.profile))
    return Cmd[AppMsg].none()


def _view(m: Model) raises -> String:
    if len(m.tags) == 0:
        return "plain"
    return "\x1b[31mred" + String(len(m.tags))


def _run(events: List[InputEvent], profile: Int) raises -> Tuple[String, List[String]]:
    var texts = List[String]()
    var r = _run_full(events, profile, texts, 0, False)
    return (r[0].copy(), r[1].copy())


def _run_full(
    events: List[InputEvent],
    profile: Int,
    texts: List[String],
    fps: Int,
    queries: Bool,
) raises -> Tuple[String, List[String], List[String]]:
    var opts = ProgramOptions()
    opts.input_texts = texts.copy()
    opts.fps = fps
    opts.input_enabled = True
    opts.render_output = True
    opts.window_size = (20, 5)
    opts.color_profile = profile
    var environ = List[String]()
    environ.append("TERM=xterm-256color")
    opts.environ = environ^
    opts.input_events = events.copy()
    var p = Program[AppMsg](opts^)
    if queries:
        p.read_clipboard()
        p.set_clipboard("success")
    var res = p.run(Optional[Model](Model(tags=List[String]())), _init, _update, _view)
    assert_true(res.ok(), "graceful run")
    var out = p.output()
    var tags = res.model.value().tags.copy()
    var tlog = p.teardown_log()
    _ = p.is_killed()
    return (out^, tags^, tlog^)


def _quit() -> InputEvent:
    return InputEvent(kind=INPUT_KEY, a=KEY_QUIT, b=0)


def test_rt_160_in_memory_run_captures_output() raises:
    """RT-160: in-memory input/output run end to end; the output is
    captured and the initial and updated views both reach the writer."""
    var events = List[InputEvent]()
    events.append(_quit())
    var r = _run(events, PROFILE_ANSI)
    assert_true("plain" in r[0], "initial view drawn")
    assert_true("red" in r[0], "later view drawn")
    assert_true("\x1b[31m" in r[0], "ANSI profile keeps colour")


def test_rt_100_events_become_messages() raises:
    """RT-100 (key, window, mode report): scripted events reach update as
    the matching Msg kinds."""
    var events = List[InputEvent]()
    events.append(InputEvent(kind=INPUT_MODE_REPORT, a=2026, b=2))
    events.append(_quit())
    var r = _run(events, PROFILE_ANSI)
    var seen = String()
    for t in r[1]:
        seen += t + ","
    assert_true("mode" in seen, "mode report reached update: " + seen)
    assert_true("key" + String(KEY_QUIT) in seen, "key reached update")
    assert_true("window" in seen, "startup window size reached update")


def test_rt_100_remaining_event_kinds_become_messages() raises:
    """RT-100 (focus, mouse, cursor position, keyboard enhancements)."""
    var events = List[InputEvent]()
    events.append(InputEvent(kind=INPUT_FOCUS, a=1, b=0))
    events.append(
        InputEvent(kind=INPUT_MOUSE, a=3, b=4 | (1 << 16) | (MOUSE_PRESS << 24))
    )
    events.append(InputEvent(kind=INPUT_CURSOR_POSITION, a=5, b=6))
    events.append(InputEvent(kind=INPUT_KEYBOARD_ENHANCEMENTS, a=3, b=0))
    events.append(_quit())
    var r = _run(events, PROFILE_ANSI)
    var seen = String()
    for t in r[1]:
        seen += t + ","
    assert_true("focus," in seen, seen)
    assert_true("mouse3,4b1a0," in seen, seen)
    assert_true("cursorpos," in seen, seen)
    assert_true("kbd," in seen, seen)


def test_rt_102_on_mouse_uses_last_flushed_view() raises:
    """RT-102: the mouse handler comes from the last flushed view, not the
    one render() stored but flush() has not drawn."""
    var r = new_cursed_renderer(Environ(term="xterm-256color"), 20, 5)
    r.set_no_input(True)
    assert_equal(r.mouse_handler(), "")
    var v1 = View("one")
    v1.on_mouse = "first"
    r.render(v1^)
    assert_equal(r.mouse_handler(), "")  # rendered, not flushed
    _ = r.flush(False)
    assert_equal(r.mouse_handler(), "first")
    var v2 = View("two")
    v2.on_mouse = "second"
    r.render(v2^)
    assert_equal(r.mouse_handler(), "first")  # pending view ignored
    _ = r.flush(False)
    assert_equal(r.mouse_handler(), "second")


def test_rt_107_profile_applies_before_update() raises:
    """RT-107: ColorProfileMsg updates the renderer before update, so the
    first frame after it already uses the new profile."""
    var events = List[InputEvent]()
    events.append(_quit())
    var ascii = _run(events, PROFILE_ASCII)
    assert_true("red" in ascii[0], "view drawn")
    assert_true("\x1b[31m" not in ascii[0], "ASCII profile strips colour")


def test_rt_104_mode_2026_reset_enables_sync_from_loop() raises:
    """RT-104: a ModeReportMsg for 2026 (Reset) from the loop enables
    synchronized updates in the renderer."""
    var events = List[InputEvent]()
    events.append(InputEvent(kind=INPUT_MODE_REPORT, a=2026, b=2))
    events.append(_quit())
    var with_report = _run(events, PROFILE_ANSI)
    assert_true("\x1b[?2026h" in with_report[0], "sync updates enabled")
    var plain = List[InputEvent]()
    plain.append(_quit())
    var without = _run(plain, PROFILE_ANSI)
    assert_true("\x1b[?2026h" not in without[0], "off without a report")


def test_rt_105_mode_2027_enables_grapheme_width_from_loop() raises:
    """RT-105: a ModeReportMsg for 2027 (Set) emits enable-2027."""
    var events = List[InputEvent]()
    events.append(InputEvent(kind=INPUT_MODE_REPORT, a=2027, b=1))
    events.append(_quit())
    var r = _run(events, PROFILE_ANSI)
    assert_true("\x1b[?2027h" in r[0], "mode 2027 enabled")


def _joined(tags: List[String]) -> String:
    var seen = String()
    for t in tags:
        seen += t + ","
    return seen


def test_rt_100_string_events_become_messages() raises:
    """RT-100 (paste, clipboard, colours, capability, version, program
    status): string-carrying scripted events reach update as their Msg kinds."""
    var texts = List[String]()
    texts.append("hello")  # 0
    texts.append("copied")  # 1
    texts.append("TN")  # 2
    texts.append("xterm(388)")  # 3
    var events = List[InputEvent]()
    events.append(InputEvent(kind=INPUT_PASTE, a=0, b=0))
    events.append(InputEvent(kind=INPUT_CLIPBOARD, a=1, b=112))
    events.append(InputEvent(kind=INPUT_BACKGROUND_COLOR, a=0xFFFFFF, b=0))
    events.append(InputEvent(kind=INPUT_FOREGROUND_COLOR, a=0x000000, b=0))
    events.append(InputEvent(kind=INPUT_CURSOR_COLOR, a=0x112233, b=0))
    events.append(InputEvent(kind=INPUT_CAPABILITY, a=2, b=0))
    events.append(InputEvent(kind=INPUT_TERMINAL_VERSION, a=3, b=0))
    events.append(InputEvent(kind=INPUT_PROGRAM_STATUS_SUPPORT, a=1, b=0))
    events.append(_quit())
    var r = _run_full(events, PROFILE_ANSI, texts, 0, False)
    var seen = _joined(r[1])
    assert_true("paste:hello," in seen, seen)
    assert_true("clip:p:copied," in seen, seen)
    assert_true("bg:False," in seen, seen)  # white background is light
    assert_true("fg:True," in seen, seen)  # black foreground is dark
    assert_true("cur:17,34,51," in seen, seen)
    assert_true("cap:TN," in seen, seen)
    assert_true("ver:xterm(388)," in seen, seen)
    assert_true("status:True," in seen, seen)


def test_rt_103_capability_rgb_upgrades_profile_from_loop() raises:
    """RT-103: a CapabilityMsg "RGB" upgrades the profile to TrueColor and
    the program sends a ColorProfileMsg; other capabilities do not."""
    var texts = List[String]()
    texts.append("RGB")
    texts.append("TN")
    var events = List[InputEvent]()
    events.append(InputEvent(kind=INPUT_CAPABILITY, a=0, b=0))
    events.append(_quit())
    var up = _run_full(events, PROFILE_ANSI, texts, 0, False)
    assert_true("profile5," in _joined(up[1]), _joined(up[1]))
    var other = List[InputEvent]()
    other.append(InputEvent(kind=INPUT_CAPABILITY, a=1, b=0))
    other.append(_quit())
    var no = _run_full(other, PROFILE_ANSI, texts, 0, False)
    assert_true("profile5," not in _joined(no[1]), _joined(no[1]))


def test_rt_116_query_buffer_flushed_with_frame() raises:
    """RT-116: queued queries/raw writes reach the output, in order, on the
    frame flush (query buffer before the frame, RT-150)."""
    var events = List[InputEvent]()
    events.append(_quit())
    var r = _run_full(events, PROFILE_ANSI, List[String](), 0, True)
    var want = read_clipboard_seq() + set_clipboard_seq("success")
    assert_true(want in r[0], "queries flushed in order")
    var q = r[0].find(want).or_else(-1)
    assert_true(q < r[0].find("plain").or_else(-1), "query buffer precedes the frame")


def test_rt_116_activity_wakes_parked_ticker_in_loop() raises:
    """RT-116/RT-151/RT-152: with a slow frame rate the ticker parks after
    an idle tick; a message arriving later wakes it from the loop."""
    var texts = List[String]()
    texts.append("late")
    var events = List[InputEvent]()
    events.append(InputEvent(kind=INPUT_DELAY, a=1400, b=0))
    events.append(InputEvent(kind=INPUT_PASTE, a=0, b=0))
    events.append(InputEvent(kind=INPUT_DELAY, a=100, b=0))
    events.append(_quit())
    var r = _run_full(events, PROFILE_ANSI, texts, 2, False)
    var log = _joined(r[2])
    assert_true("ticker-park," in log, log)
    assert_true("ticker-resume," in log, log)
    assert_true(
        log.find("ticker-park,").or_else(-1) < log.find("ticker-resume,").or_else(-1),
        log,
    )
    assert_true("paste:late," in _joined(r[1]), "message still delivered")


def test_rt_116_cmd_leaf_query_and_raw_commands() raises:
    """RT-116: query/raw commands as Cmd values; executed by the Program
    loop into the query buffer, ahead of the frame, in order."""
    var c = Cmd[AppMsg].raw("\x1b[?9999h")
    assert_equal(c.kind(), "raw")
    assert_equal(Cmd[AppMsg].read_clipboard().raw_seq(), read_clipboard_seq())
    var items = List[Cmd[AppMsg]]()
    items.append(Cmd[AppMsg].read_clipboard())
    items.append(Cmd[AppMsg].set_clipboard("hi"))
    var b = Cmd[AppMsg].sequence(items^)
    assert_equal(b.shape(), "seq[raw,raw]")

    var opts = ProgramOptions()
    opts.input_enabled = True
    opts.render_output = True
    opts.window_size = (20, 5)
    opts.color_profile = PROFILE_ANSI
    var environ = List[String]()
    environ.append("TERM=xterm-256color")
    opts.environ = environ^
    var events = List[InputEvent]()
    events.append(_quit())
    opts.input_events = events^
    var p = Program[AppMsg](opts^)
    var res = p.run(
        Optional[Model](Model(tags=List[String]())), _init_raw, _update, _view
    )
    assert_true(res.ok(), "graceful run")
    var out = p.output()
    var want = read_clipboard_seq() + set_clipboard_seq("hi")
    assert_true(want in out, "raw cmds flushed in order")
    # (init runs after the immediate first frame, so no ordering vs. it.)


def _init_raw(mut m: Model) raises -> Cmd[AppMsg]:
    var items = List[Cmd[AppMsg]]()
    items.append(Cmd[AppMsg].read_clipboard())
    items.append(Cmd[AppMsg].set_clipboard("hi"))
    return Cmd[AppMsg].sequence(items^)


def test_rt_101_on_mouse_tag_runs_cmd_then_update_sees_mouse() raises:
    """RT-101: View.on_mouse as tag + Cmd: the Cmd result and the mouse
    message both reach update."""
    var opts = ProgramOptions()
    opts.input_enabled = True
    opts.render_output = True
    opts.window_size = (20, 5)
    opts.color_profile = PROFILE_ANSI
    var environ = List[String]()
    environ.append("TERM=xterm-256color")
    opts.environ = environ^
    var events = List[InputEvent]()
    events.append(
        InputEvent(kind=INPUT_MOUSE, a=3, b=4 | (1 << 16) | (MOUSE_PRESS << 24))
    )
    events.append(_quit())
    opts.input_events = events^
    var p = Program[AppMsg](opts^)
    p.set_on_mouse("click", Cmd[AppMsg].emit(Msg[AppMsg].focus(True)))
    var res = p.run(Optional[Model](Model(tags=List[String]())), _init, _update, _view)
    assert_true(res.ok(), "graceful run")
    var seen = _joined(res.model.value().tags.copy())
    assert_true("mouse3,4b1a0," in seen, seen)
    assert_true("focus," in seen, seen)
    assert_true("mouse-handler click" in _joined(p.teardown_log()))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
