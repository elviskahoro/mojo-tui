"""W3.4 exec tests (spec 02 §4.4; RT-053..RT-057, RT-060, RT-063).

Terminal-dependent behaviour is not golden-covered (issue #20 §1: exec
needs a real terminal), so these drive the full upstream exec sequence
(exec.go `Program.exec`) against a real pty:

- RT-053: blank the view (content and cursor), release the terminal
  (the RT-058 sequence: ignore-signals, cancel reader + bounded wait,
  final flush, tty restore), attach the program's input/output to the
  child, run it, restore the terminal (the RT-059 sequence: raw mode
  re-entered, reader re-initialised, size re-checked, queued output
  flushed), report the outcome (the callback becomes `ExecResult`).
- RT-054: if the release fails, exec aborts: no subprocess runs and
  the error is reported.
- RT-055: if the subprocess fails, the terminal is still restored and
  the run error is reported.
- RT-056: the last view never leaks to the terminal during exec — the
  blanking output the master receives contains no view text.
- RT-057: exec with input disabled works; release does not wait on a
  reader that does not exist.
- RT-060: a release/restore cycle closes the old cancel reader's pipe
  fds (no fd leak).
- RT-063: after restore the program's terminal state is back (raw mode
  re-entered); the full re-emission of view modes (alt screen, mouse,
  title, ...) is the cursed renderer's job (wave 3.7) — the byte-exact
  exec goldens (exec/exec_inline.golden and friends) are blocked on
  waves 3.1+3.7 and listed as missing goldens in the task summary.
"""

from std.collections import List
from std.ffi import c_int, external_call
from std.testing import TestSuite, assert_equal, assert_false, assert_true
from std.time import perf_counter_ns

from tui.term.buffer import ScreenBuffer
from tui.term.renderer import TerminalRenderer
from tui.term.styled import StyledString
from tui.term.tty import (
    ISIG_FLAG,
    TermiosState,
    close_fd,
    drain_fd,
    open_pty,
    termios_equals,
    termios_lflag,
    termios_snapshot,
)
from tui.tea.signals import SIGINT, SIGTERM, SignalBroker
from tui.tea.terminal import TerminalSession, exec_process


def _fd_is_open(fd: Int) -> Bool:
    # fcntl(fd, F_GETFD): -1 means EBADF (closed)
    return external_call["fcntl", c_int, num_fixed_args=2](c_int(fd), c_int(1)) != -1


def _count_open_fds() -> Int:
    # fd numbers are recycled by the new pipe after a release/restore
    # cycle, so the no-leak check is a count over a fixed range
    var n = 0
    for fd in range(3, 64):
        if _fd_is_open(fd):
            n += 1
    return n


def _broker() raises -> SignalBroker:
    var sigs = List[Int]()
    sigs.append(SIGINT)
    sigs.append(SIGTERM)
    return SignalBroker(sigs^)


def _blank_view(mut r: TerminalRenderer, width: Int, height: Int) raises -> String:
    """The canonical blank-the-view step before exec (RT-053/RT-056):
    erase + render an empty frame; returns the bytes to flush so the
    master-side assertions can see exactly what was emitted."""
    r.erase()
    var blank = ScreenBuffer(width, height)
    blank.render = r.render(blank.render.copy())
    r.flush()
    return r.take_output()^


def _child_env() -> List[String]:
    var env = List[String]()
    env.append("PATH=/usr/bin:/bin")
    return env^


def test_w34_rt_053_exec_blank_release_run_restore() raises:
    var pty = open_pty()
    var master = pty[0]
    var slave = pty[1]

    var r = TerminalRenderer("xterm-256color")
    r.resize(20, 6)
    var broker = _broker()
    var session = TerminalSession(slave, slave)
    var raw_state = termios_snapshot(slave)

    # a rendered view exists (it must not leak: RT-056)
    var scr = ScreenBuffer(20, 6)
    var view = StyledString("VIEWMARKER")
    view.draw(scr, scr.bounds())
    scr.render = r.render(scr.render.copy())
    # the view was on screen (flushed) before exec blanks it
    r.flush()
    _ = r.take_output()

    # canonical sequence: blank the view, flush it, then exec
    var blanking = _blank_view(r, 20, 6)
    assert_true(blanking.byte_length() > 0)
    assert_true(blanking.find("VIEWMARKER").or_else(-1) < 0)
    session.queue_out(blanking)
    session.flush()

    var argv = List[String]()
    argv.append("child output")
    var result = exec_process(session, broker, "/bin/echo", argv^, _child_env())

    assert_equal(result.exit_code, 0)
    assert_equal(result.exit_signal, 0)
    assert_equal(result.error, String())

    # the master saw the blanking then the child output, never the view
    var seen = drain_fd(master, 500)
    assert_true(seen.find("child output").or_else(-1) >= 0)
    assert_true(seen.find("VIEWMARKER").or_else(-1) < 0)

    # RT-063 (program-state half): raw mode re-entered after restore
    assert_true(session.raw_active)
    assert_equal(termios_lflag(slave) & ISIG_FLAG, 0)
    assert_true(termios_equals(termios_snapshot(slave), raw_state))

    session.close()
    close_fd(slave)
    close_fd(master)


def test_w34_rt_054_release_failure_aborts_exec() raises:
    # the tty fd dies under the session after init (raw mode was
    # entered, so release's termios restore now fails): exec aborts and
    # no subprocess output ever reaches the master.
    var pty = open_pty()
    var master = pty[0]
    var slave = pty[1]

    var broker = _broker()
    var session = TerminalSession(slave, slave)
    close_fd(slave)

    var argv = List[String]()
    argv.append("child output")
    var result = exec_process(session, broker, "/bin/echo", argv^, _child_env())
    assert_equal(result.exit_code, -1)
    assert_true(result.error.find("release").or_else(-1) >= 0)

    var seen = drain_fd(master, 300)
    assert_true(seen.find("child output").or_else(-1) < 0)

    session.close()
    close_fd(master)


def test_w34_rt_055_subprocess_failure_still_restores() raises:
    var pty = open_pty()
    var slave = pty[1]

    var broker = _broker()
    var session = TerminalSession(slave, slave)

    var argv = List[String]()
    argv.append("-c")
    argv.append("exit 3")
    var result = exec_process(session, broker, "/bin/sh", argv^, _child_env())

    assert_equal(result.exit_code, 3)
    assert_equal(result.error, "exit status 3")
    # the terminal was still restored (RT-055)
    assert_true(session.raw_active)
    assert_equal(termios_lflag(slave) & ISIG_FLAG, 0)

    session.close()
    close_fd(pty[0])
    close_fd(slave)


def test_w34_rt_057_exec_with_input_disabled() raises:
    # input disabled: no cancel reader exists, release must not wait
    var pty = open_pty()
    var slave = pty[1]

    var broker = _broker()
    var session = TerminalSession(-1, slave)
    assert_false(session.reader.active())

    var argv = List[String]()
    argv.append("no-input child")
    var t0 = perf_counter_ms()
    var result = exec_process(session, broker, "/bin/echo", argv^, _child_env())
    var dt = perf_counter_ms() - t0
    assert_equal(result.exit_code, 0)
    assert_equal(result.error, String())
    # release did not hang waiting for a reader that does not exist
    assert_true(dt < 10_000)

    var seen = drain_fd(pty[0], 500)
    assert_true(seen.find("no-input child").or_else(-1) >= 0)

    session.close()
    close_fd(pty[0])
    close_fd(slave)


def test_w34_rt_060_release_restore_closes_old_cancel_reader() raises:
    var pty = open_pty()
    var slave = pty[1]

    var broker = _broker()
    var session = TerminalSession(slave, slave)
    var before = _count_open_fds()

    # a release/restore cycle: the old pipe pair is closed and replaced
    # (the new pair may recycle the old fd numbers, so the leak check is
    # the open-fd count, not individual fd numbers)
    session.release(broker)
    session.restore(broker)
    assert_equal(_count_open_fds(), before)
    assert_true(session.reader.active())

    # teardown closes the current pair too
    var new_fds = session.reader.fds()
    assert_true(new_fds[0] >= 0)
    session.close()
    assert_equal(_count_open_fds(), before - 2)
    close_fd(pty[0])
    close_fd(slave)


def perf_counter_ms() -> Int:
    return Int(perf_counter_ns() // 1_000_000)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
