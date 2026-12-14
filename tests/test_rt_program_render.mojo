"""RT-100 (key/window/mode-report subset), RT-104, RT-105, RT-107, RT-160:
the Program loop driving the cursed renderer with in-memory (non-tty) input
and output (ProgramOptions.render_output).

Not covered (see issue #369): RT-100 conversion of mouse, paste, focus,
clipboard, colours, cursor position, capability, version, keyboard
enhancements and program-status events (no scripted input kinds for them
yet); RT-102 on_mouse with the last flushed view; RT-116's wake-up of a
parked renderer from the loop (renderer half is in test_rt_gaps_render)."""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true
from std.utils import Variant

from tui.tea.cmd import Cmd
from tui.tea.input import InputEvent, INPUT_KEY, INPUT_MODE_REPORT
from tui.tea.messages import Msg, KEY_QUIT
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
    return Cmd[AppMsg].none()


def _view(m: Model) raises -> String:
    if len(m.tags) == 0:
        return "plain"
    return "\x1b[31mred" + String(len(m.tags))


def _run(
    events: List[InputEvent], profile: Int
) raises -> Tuple[String, List[String]]:
    var opts = ProgramOptions()
    opts.input_enabled = True
    opts.render_output = True
    opts.window_size = (20, 5)
    opts.color_profile = profile
    var environ = List[String]()
    environ.append("TERM=xterm-256color")
    opts.environ = environ^
    opts.input_events = events.copy()
    var p = Program[AppMsg](opts^)
    var res = p.run(Optional[Model](Model(tags=List[String]())), _init, _update, _view)
    assert_true(res.ok(), "graceful run")
    var out = p.output()
    var tags = res.model.value().tags.copy()
    _ = p.is_killed()
    return (out^, tags^)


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


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
