"""W3.4 suspend tests (spec 02 §4.4; RT-061, RT-062).

SIGTSTP stops the whole process group, so the sequence runs in an
isolated child: scripts/test.sh builds cmd/w34suspend and this test
posix_spawns it with POSIX_SPAWN_SETPGROUP. The child enters raw mode
on a real pty, releases the terminal, suspends (RT-061: SIGTSTP to the
group, block until SIGCONT), and after being resumed restores the
terminal and reports through an outcome file.

The parent observes the stop with waitpid(WUNTRACED), sends SIGCONT,
waits for the exit, and asserts:

- RT-061: the child actually stopped (WIFSTOPPED, SIGTSTP), resumed
  via SIGCONT, observed the resume (SUSPEND_OK), re-entered raw mode
  (RAW_ACTIVE), left the tty in the program's raw state (TERMIOS_RAW),
  and got the pty size back from the restore-time re-check
  (RESIZE=100x40).
- RT-062: suspend is supported on this platform (POSIX-only port; the
  Windows branch of the requirement is vacuous).
"""

from std.collections import List
from std.ffi import c_int, external_call
from std.memory import stack_allocation
from std.testing import TestSuite, assert_equal, assert_true
from std.time import sleep

from tui.tea.signals import SUSPEND_SUPPORTED, SIGCONT
from tui.tea.terminal import (
    read_file_str,
    spawn_process,
    write_outcome_file,
)

comptime I32 = Scalar[DType.int32]

comptime WUNTRACED = 2
comptime WNOHANG = 1


def _waitpid_flags(pid: Int, flags: Int) raises -> Int:
    """waitpid status word, or -1 when WNOHANG found no event yet (the
    status word is only written on an actual event)."""
    var statusp = stack_allocation[1, I32]()
    statusp[unsafe_offset=0] = I32(0)
    var rc = external_call["waitpid", c_int](
        c_int(pid), statusp.unsafe_bitcast[I32](), c_int(flags)
    )
    if rc < 0:
        raise Error("w34 suspend: waitpid failed")
    if rc == 0:
        return -1
    return Int(statusp[unsafe_offset=0])


def test_w34_rt_061_suspend_stops_resumes_and_restores() raises:
    assert_true(SUSPEND_SUPPORTED)  # RT-062 (POSIX-only port)

    var pid = external_call["getpid", c_int]()
    var outcome = "/tmp/w34_suspend_out_" + String(pid) + ".txt"

    var argv = List[String]()
    argv.append(outcome)
    var env = List[String]()
    env.append("PATH=/usr/bin:/bin")

    # the child setsid()s and claims the pty as its controlling
    # terminal (see its module docstring), so the group stop hits only
    # the child — never this test process
    var child = spawn_process("build/w34suspend", argv^, env^, -1, 1, False)

    # observe the stop (bounded: the child must actually suspend)
    var stopped = False
    var exit_status = -1
    var waited = 0
    while waited < 150:
        var status = _waitpid_flags(child, WUNTRACED | WNOHANG)
        if status >= 0:
            if status & 0xFF == 0x7F:  # WIFSTOPPED (any stop signal)
                stopped = True
                break
            exit_status = (status >> 8) & 0xFF
            break
        sleep(0.1)
        waited += 1
    assert_true(stopped)

    # resume it (RT-061: SIGCONT ends the block)
    _ = external_call["kill", c_int](c_int(child), c_int(SIGCONT))

    var final = _waitpid_flags(child, 0)
    assert_equal((final >> 8) & 0xFF, 0)

    var report = read_file_str(outcome)
    assert_true(report.find("SUSPEND_OK").or_else(-1) >= 0)
    assert_true(report.find("RAW_ACTIVE").or_else(-1) >= 0)
    assert_true(report.find("TERMIOS_RAW").or_else(-1) >= 0)
    assert_true(report.find("RESIZE=100x40").or_else(-1) >= 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
