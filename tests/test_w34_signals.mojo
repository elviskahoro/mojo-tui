"""W3.4 signal tests (spec 02 §4.5; RT-064..RT-068).

Terminal-dependent behaviour is not golden-covered (issue #20 §1:
signals need tests written in tui), so these drive the real POSIX
signal machinery through `tui.tea.signals`:

- RT-064: SIGINT -> one InterruptMsg-equivalent event, then the handler
  exits (a second SIGINT yields nothing; the default disposition is
  restored, so a further real kill would terminate like Go's
  unregistered handler). SIGTERM likewise yields one Quit-equivalent
  event.
- RT-065: while ignore-signals is set, deliveries are dropped (the
  epoch advances, no event surfaces) and the handler stays alive for
  the post-ignore window.
- RT-066: a cancelled broker returns promptly from a wait even with a
  long timeout (and a delivery during cancellation is dropped).
- RT-067: raw mode clears ISIG, so ctrl+c arrives as input data, not a
  signal — the app sees a "ctrl+c" keystroke and decides to quit.
- RT-068: SIGWINCH triggers a size re-query when the output is a tty
  (and the queried size reflects a real pty winsize); a non-tty output
  has no resize listener at all.

The event -> message mapping (SIGINT -> Msg.interrupt(), SIGTERM ->
Msg.quit(), size -> Msg.window) is the app loop's job per the W0.2
spike; tests/test_w34_window_size.mojo exercises the mapping helpers.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_false, assert_true
from std.utils import Variant
from std.time import perf_counter_ns, sleep

from tui.term.key import MOD_CTRL, Key, KeyMod
from tui.term.tty import (
    ISIG_FLAG,
    close_fd,
    make_raw,
    open_pty,
    pipe_fds,
    restore as termios_restore,
    set_window_size_fd,
    termios_lflag,
    termios_snapshot,
)
from tui.tea.messages import Msg
from tui.tea.signals import (
    SIGINT,
    SIGTERM,
    SIGWINCH,
    SignalBroker,
    raise_signal,
    self_pid,
)
from tui.tea.terminal import WindowSize, check_resize

comptime AppMsg = Variant[Int]


def _broker(sigs: List[Int]) raises -> SignalBroker:
    return SignalBroker(sigs)


def test_w34_rt_064_sigint_one_event_then_handler_exits() raises:
    # One SIGINT event, then the handler exits: no further event is
    # delivered. (After the one-shot the default disposition is
    # restored — Go's signal.Stop — so a second real kill(1) would
    # terminate the process; that half cannot be self-tested in-process
    # and is covered by the restore_default call itself.)
    var sigs = List[Int]()
    sigs.append(SIGINT)
    sigs.append(SIGTERM)
    var broker = _broker(sigs)
    assert_false(broker.finished())

    raise_signal(self_pid(), SIGINT)
    var ev = broker.wait_event(5.0)
    assert_true(ev is not None)
    assert_equal(ev[].signo, SIGINT)
    assert_true(broker.finished())

    # the handler has exited: the broker surfaces nothing more
    var second = broker.wait_event(0.3)
    assert_true(second is None)


def test_w34_rt_064_sigterm_one_event() raises:
    var sigs = List[Int]()
    sigs.append(SIGINT)
    sigs.append(SIGTERM)
    var broker = _broker(sigs)
    raise_signal(self_pid(), SIGTERM)
    var ev = broker.wait_event(5.0)
    assert_true(ev is not None)
    assert_equal(ev[].signo, SIGTERM)
    assert_true(broker.finished())


def test_w34_rt_065_ignored_signals_are_dropped() raises:
    var sigs = List[Int]()
    sigs.append(SIGINT)
    sigs.append(SIGWINCH)
    var broker = _broker(sigs)

    broker.set_ignore_signals(True)
    assert_true(broker.ignoring_signals())
    raise_signal(self_pid(), SIGINT)
    var ev = broker.wait_event(0.3)
    assert_true(ev is None)

    # the ignore window ends (release/restore); the handler is still
    # alive for the repeatable signals
    broker.set_ignore_signals(False)
    raise_signal(self_pid(), SIGWINCH)
    var after = broker.wait_event(5.0)
    assert_true(after is not None)
    assert_equal(after[].signo, SIGWINCH)


def test_w34_rt_066_cancellation_returns_promptly() raises:
    var sigs = List[Int]()
    sigs.append(SIGINT)
    var broker = _broker(sigs)
    broker.cancel()
    var t0 = perf_counter_ns()
    var ev = broker.wait_event(5.0)
    var dt_ms = Int((perf_counter_ns() - t0) // 1_000_000)
    assert_true(ev is None)
    assert_true(dt_ms < 1000)

    # a delivery racing a cancelled broker is dropped, not reported
    raise_signal(self_pid(), SIGINT)
    var dropped = broker.wait_event(1.0)
    assert_true(dropped is None)


def test_w34_rt_067_raw_mode_ctrl_c_is_a_keypress() raises:
    # In raw mode ISIG is cleared: ctrl+c is input data the app decodes
    # (and quits on), never a SIGINT (tea.go handleSignals comment).
    var pty = open_pty()
    var slave = pty[1]
    var pre = termios_snapshot(slave)
    var raw_state = make_raw(slave)
    assert_equal(termios_lflag(slave) & ISIG_FLAG, 0)

    # the decoded byte arrives as a KeyMsg: a ctrl-modified 'c' prints
    # "ctrl+c" (TERM-068 keystroke contract); the full byte -> Key
    # mapping is W1.3's input decoder.
    var msg = Msg[AppMsg].key(0x03)
    assert_true(msg.is_key())
    var ctrl_c = Key(mod=KeyMod(MOD_CTRL), code=0x63)
    assert_equal(ctrl_c.keystroke(), "ctrl+c")

    termios_restore(slave, pre)
    close_fd(pty[0])
    close_fd(slave)


def test_w34_rt_068_sigwinch_requeries_size_on_tty() raises:
    var pty = open_pty()
    var master = pty[0]
    var slave = pty[1]
    set_window_size_fd(slave, 120, 50)

    var sigs = List[Int]()
    sigs.append(SIGWINCH)
    var broker = _broker(sigs)
    raise_signal(self_pid(), SIGWINCH)
    var ev = broker.wait_event(5.0)
    assert_true(ev is not None)
    assert_equal(ev[].signo, SIGWINCH)

    # the re-query behind the event: real pty winsize, with fallbacks
    var size = check_resize(slave, True)
    assert_true(size is not None)
    assert_equal(size[].width, 120)
    assert_equal(size[].height, 50)

    # and the message the loop would deliver
    var msg = Msg[AppMsg].window(size[].width, size[].height)
    assert_true(msg.is_window())

    # repeatable: another WINCH, another event
    raise_signal(self_pid(), SIGWINCH)
    var again = broker.wait_event(5.0)
    assert_true(again is not None)
    assert_equal(again[].signo, SIGWINCH)

    close_fd(master)
    close_fd(slave)


def test_w34_rt_068_non_tty_has_no_resize_listener() raises:
    var fds = pipe_fds()
    # a pipe is not a tty: no listener, no message, no query attempted
    var size = check_resize(fds[1], False)
    assert_true(size is None)
    close_fd(fds[0])
    close_fd(fds[1])


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
