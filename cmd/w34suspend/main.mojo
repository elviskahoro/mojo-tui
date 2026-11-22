"""The W3.4 suspend harness: runs the RT-061 suspend sequence in an
isolated process group with the terminal on a real pty (task W3.4, spec
02 §4.4; upstream bubbletea@6b30ecf tty.go `suspendProcess` /
`suspend`).

SIGTSTP stops the whole process group, so this must never run inside the
test runner's group: scripts/test.sh builds this binary and
tests/test_w34_suspend.mojo posix_spawns it with
POSIX_SPAWN_SETPGROUP so the stop hits only this process. The parent
observes the stop with waitpid(WUNTRACED), sends SIGCONT, and then
reads the outcome file this program writes (its stdout/stderr are the
pty under test, so a file is the reliable channel).

Sequence (exactly the runtime's suspend, tty.go `p.suspend`):
become a session leader (a fresh fork is not a group leader, so
setsid() gives this process its own group — the group stop must never
reach the test runner's group), release the terminal (RT-058), suspend
the process group and block until SIGCONT (RT-061), restore the
terminal (RT-059), then report:

- `SUSPEND_OK` — SIGCONT was observed (the block ended via resume)
- `RAW_ACTIVE` — the session is back in raw mode after restore
- `TERMIOS_RAW` — the slave's termios matches the program's raw state
- `RESIZE=<w>x<h>` — the size re-check on restore saw the pty size

Usage: w34suspend <outcome-file-path>
"""

from std.collections import List
from std.ffi import c_int, external_call
from std.sys import argv

from tui.term.tty import (
    close_fd,
    open_pty,
    set_window_size_fd,
    termios_equals,
    termios_snapshot,
)

comptime I64 = Scalar[DType.int64]
from tui.tea.signals import SIGCONT, SIGWINCH, SignalBroker, suspend_process
from tui.tea.terminal import TerminalSession, write_outcome_file


def main() raises:
    var raw = argv()
    if len(raw) < 2:
        raise Error("usage: w34suspend <outcome-file-path>")
    var outcome_path = raw[1]

    var pair = open_pty()
    var master = pair[0]
    var slave = pair[1]
    # a known size so the restore-time re-check (RT-059/RT-068) is
    # deterministic
    set_window_size_fd(slave, 100, 40)

    # session leader => own process group, so the group stop below hits
    # only this process. (setsid() returns the new session id on some
    # platforms and 0 on others; only a negative result is failure.)
    var rc = external_call["setsid", c_int]()
    if rc < 0:
        raise Error("w34suspend: setsid failed")

    var sigs = List[Int]()
    sigs.append(SIGCONT)
    sigs.append(SIGWINCH)
    var broker = SignalBroker(sigs)
    var session = TerminalSession(slave, slave)
    # the program's raw-mode state, for the post-restore comparison
    var raw_state = termios_snapshot(slave)

    # suspend sequence (RT-061): release, stop the group, block until
    # SIGCONT (delivered by the parent), restore.
    session.release(broker)
    var resumed = suspend_process(broker)
    var size = session.restore(broker)

    var report = String()
    if resumed:
        report += "SUSPEND_OK\n"
    else:
        report += "SUSPEND_FAIL\n"
    if session.raw_active:
        report += "RAW_ACTIVE\n"
    if termios_equals(termios_snapshot(slave), raw_state):
        report += "TERMIOS_RAW\n"
    if size is not None:
        report += (
            "RESIZE="
            + String(size[].width)
            + "x"
            + String(size[].height)
            + "\n"
        )
    write_outcome_file(outcome_path, report)

    session.close()
    close_fd(slave)
    close_fd(master)
