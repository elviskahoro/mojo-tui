#!/usr/bin/env python3
"""PTY driver for the W1.1 console lifecycle tests (task W1.1, spec 00 §5).

Spawns tests/pty/w11_pty_child.mojo as a real process on a real
controlling terminal (a fresh pty per scenario) and asserts the
behaviour that cannot be exercised headlessly in-process:

- raw mode is entered on Start (ECHO/ICANON/ISIG cleared in the slave
  termios) and restored after a normal exit (TERM-002/003/022),
- the console is restored after an error exit (decision D7),
- resizing the pty produces WindowSize events (TERM-016),
- suspend stops the process group until SIGCONT and stays raw (TERM-008).

mojotui's scripts/test-pty.py was read as the reference for the pty
driver shape; this driver is written for tui's W1.1 scenarios.

Usage: python3 scripts/test-pty.py  (run from the repository root; mojo
must be on PATH, e.g. via `pixi run test`).
"""

import fcntl
import os
import select
import signal
import struct
import subprocess
import sys
import termios
import time

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHILD = os.path.join("tests", "pty", "w11_pty_child.mojo")

# ioctl + termios constants (the termios module exports the flag bits)
TIOCSWINSZ = 0x80087467 if sys.platform == "darwin" else 0x5414
ECHO = termios.ECHO
ICANON = termios.ICANON
ISIG = termios.ISIG

FAILURES = []


def fail(scenario, message):
    FAILURES.append(f"{scenario}: {message}")
    print(f"  FAIL {scenario}: {message}")


def spawn(mode, rows=24, cols=80):
    """Spawn the child under a fresh pty; returns (master, slave, proc)."""
    master, slave = os.openpty()
    fcntl.ioctl(master, TIOCSWINSZ, struct.pack("HHHH", rows, cols, 0, 0))
    env = dict(os.environ)
    env["W11_MODE"] = mode
    proc = subprocess.Popen(
        ["mojo", "run", "-I", "build", "-I", ".", CHILD],
        stdin=slave,
        stdout=slave,
        stderr=slave,
        cwd=REPO,
        env=env,
        close_fds=True,
    )
    return master, slave, proc


def read_until(master, needle, timeout=180):
    """Read from the pty master until `needle` (bytes) appears."""
    buf = b""
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        remaining = deadline - time.monotonic()
        ready, _, _ = select.select([master], [], [], min(remaining, 1.0))
        if not ready:
            continue
        try:
            chunk = os.read(master, 4096)
        except OSError:
            break
        if not chunk:
            break
        buf += chunk
        if needle in buf:
            return True
    return False


def flags(fd):
    """The slave termios flag words (iflag, oflag, cflag, lflag)."""
    attrs = termios.tcgetattr(fd)
    return attrs[0], attrs[1], attrs[2], attrs[3]


def lflag_bits(fd):
    return termios.tcgetattr(fd)[3]


def wait_exit(proc, timeout=60):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        pid, status = os.waitpid(proc.pid, os.WNOHANG)
        if pid != 0:
            return status
        time.sleep(0.05)
    return None


def assert_raw(scenario, slave):
    lflag = lflag_bits(slave)
    if lflag & (ECHO | ICANON | ISIG):
        fail(scenario, f"expected raw lflag, got {oct(lflag)}")


def assert_cooked(scenario, slave):
    lflag = lflag_bits(slave)
    if not (lflag & ECHO and lflag & ICANON and lflag & ISIG):
        fail(scenario, f"expected cooked lflag restored, got {oct(lflag)}")


def scenario_raw_exit():
    name = "raw-exit"
    master, slave, proc = spawn("raw-exit")
    try:
        if not read_until(master, b"W11-READY"):
            fail(name, "no W11-READY marker")
            return
        assert_raw(name, slave)
        if not read_until(master, b"W11-STOPPED"):
            fail(name, "no W11-STOPPED marker")
            return
        status = wait_exit(proc)
        if status is None or not os.WIFEXITED(status) or os.WEXITSTATUS(status) != 0:
            fail(name, f"bad exit status {status}")
            return
        assert_cooked(name, slave)
        print("  ok: raw on start, cooked restored after normal stop")
    finally:
        close_all(master, slave, proc)


def scenario_error_exit():
    name = "error-exit"
    master, slave, proc = spawn("error-exit")
    try:
        if not read_until(master, b"W11-READY"):
            fail(name, "no W11-READY marker")
            return
        assert_raw(name, slave)
        status = wait_exit(proc)
        if status is None or os.WIFEXITED(status) and os.WEXITSTATUS(status) == 0:
            fail(name, "expected a non-zero exit")
            return
        # D7: the error path still restored the console.
        assert_cooked(name, slave)
        print("  ok: console restored after error exit (D7)")
    finally:
        close_all(master, slave, proc)


def scenario_resize():
    name = "resize"
    master, slave, proc = spawn("resize")
    try:
        if not read_until(master, b"W11-READY"):
            fail(name, "no W11-READY marker")
            return
        fcntl.ioctl(master, TIOCSWINSZ, struct.pack("HHHH", 30, 100, 0, 0))
        if not read_until(master, b"W11-SIZE 100 30"):
            fail(name, "no W11-SIZE 100 30 marker")
            return
        if not read_until(master, b"W11-STOPPED"):
            fail(name, "no W11-STOPPED marker")
            return
        status = wait_exit(proc)
        if status is None or not os.WIFEXITED(status) or os.WEXITSTATUS(status) != 0:
            fail(name, f"bad exit status {status}")
            return
        assert_cooked(name, slave)
        print("  ok: resize produced WindowSize(100, 30) and clean exit")
    finally:
        close_all(master, slave, proc)


def scenario_suspend():
    name = "suspend"
    master, slave, proc = spawn("suspend")
    try:
        if not read_until(master, b"W11-READY"):
            fail(name, "no W11-READY marker")
            return
        if not read_until(master, b"W11-SUSPENDING"):
            fail(name, "no W11-SUSPENDING marker")
            return
        # The child SIGTSTP'd its process group: observe the stop.
        deadline = time.monotonic() + 30
        stopped = False
        while time.monotonic() < deadline:
            pid, status = os.waitpid(proc.pid, os.WNOHANG | os.WUNTRACED)
            if pid != 0 and os.WIFSTOPPED(status):
                stopped = True
                break
            time.sleep(0.05)
        if not stopped:
            fail(name, "child never stopped for SIGTSTP")
            return
        os.kill(proc.pid, signal.SIGCONT)
        if not read_until(master, b"W11-RESUMED"):
            fail(name, "no W11-RESUMED marker after SIGCONT")
            return
        # Still raw after the suspend round-trip.
        assert_raw(name, slave)
        if not read_until(master, b"W11-STOPPED"):
            fail(name, "no W11-STOPPED marker")
            return
        status = wait_exit(proc)
        if status is None or not os.WIFEXITED(status) or os.WEXITSTATUS(status) != 0:
            fail(name, f"bad exit status {status}")
            return
        assert_cooked(name, slave)
        print("  ok: suspend stopped until SIGCONT, stayed raw, clean exit")
    finally:
        close_all(master, slave, proc)


def close_all(master, slave, proc):
    try:
        if proc.poll() is None:
            proc.kill()
            proc.wait(timeout=10)
    except Exception:
        pass
    for fd in (master, slave):
        try:
            os.close(fd)
        except OSError:
            pass


def main():
    scenarios = [
        ("raw-exit", scenario_raw_exit),
        ("error-exit", scenario_error_exit),
        ("resize", scenario_resize),
        ("suspend", scenario_suspend),
    ]
    for name, fn in scenarios:
        print(f"==> pty scenario {name}")
        fn()
    if FAILURES:
        print(f"pty test driver: {len(FAILURES)} failure(s)")
        for f in FAILURES:
            print(f"  - {f}")
        sys.exit(1)
    print("pty test driver: all scenarios passed")


if __name__ == "__main__":
    main()
