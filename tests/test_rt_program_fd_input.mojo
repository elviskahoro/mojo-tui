"""RT-004 (translate step) for non-scripted input, issue #369: bytes written
to a pipe fd (ProgramOptions.input_fd) are decoded by the tui.term
EventScanner and reach update as Msgs, alongside scripted input_events.
Headless: a pipe stands in for the terminal (no raw mode, no pty)."""

from std.collections import List
from std.testing import TestSuite, assert_true
from std.utils import Variant

from tui.tea.cmd import Cmd
from tui.tea.messages import Msg, PasteMsg, MouseMsg
from tui.tea.program import Program, ProgramOptions
from tui.term.tty import pipe_fds, write_fd, close_fd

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
        if k.key_code == ord("q"):
            return Cmd[AppMsg].quit()
    elif msg.is_paste():
        m.tags.append("paste:" + msg^.take_system().unwrap[PasteMsg]().content)
    elif msg.is_focus():
        m.tags.append("focus")
    elif msg.is_mouse():
        var mm = msg^.take_system().unwrap[MouseMsg]()
        m.tags.append("mouse" + String(mm.x) + "," + String(mm.y))
    return Cmd[AppMsg].none()


def _view(m: Model) raises -> String:
    return "v"


def _joined(tags: List[String]) -> String:
    var s = String()
    for t in tags:
        s += t + ","
    return s^


def test_rt_004_fd_input_keys_paste_focus_mouse() raises:
    """RT-004/RT-100: pipe bytes decode into key, paste, focus, mouse Msgs."""
    var fds = pipe_fds()
    var opts = ProgramOptions()
    opts.input_fd = fds[0]
    _ = write_fd(
        fds[1],
        "ab\x1b[200~hi\x1b[201~\x1b[I\x1b[<0;3;4Mq",
    )
    var p = Program[AppMsg](opts^)
    var res = p.run(Optional[Model](Model(tags=List[String]())), _init, _update, _view)
    close_fd(fds[0])
    close_fd(fds[1])
    assert_true(res.ok(), "graceful run")
    var seen = _joined(res.model.value().tags.copy())
    assert_true("key97,key98," in seen, seen)
    assert_true("paste:hi," in seen, seen)
    assert_true("focus," in seen, seen)
    assert_true("mouse2,3," in seen, seen)
    assert_true(seen.endswith("key113,"), seen)


def test_rt_004_fd_eof_stops_reading_without_error() raises:
    """EOF on the fd is not a read error; input before EOF is delivered."""
    var fds = pipe_fds()
    var opts = ProgramOptions()
    opts.input_fd = fds[0]
    _ = write_fd(fds[1], "xq")
    close_fd(fds[1])
    var p = Program[AppMsg](opts^)
    var res = p.run(Optional[Model](Model(tags=List[String]())), _init, _update, _view)
    close_fd(fds[0])
    assert_true(res.ok(), "graceful run")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
