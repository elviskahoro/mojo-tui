#!/usr/bin/env python3
"""Pty test driver: run the *_pty.mojo test files under a real terminal.

Creates a pty pair with a proper winsize (80x24), attaches the child to
it, and runs `mojo run` — the pattern mojotui's scripts/test-pty.py uses
(PLAN.md testing; plain `script(1)` inherits a 0x0 window size when the
parent has no controlling terminal, which the tests would wrongly pin).
"""

import fcntl
import pty
import os
import select
import struct
import sys
import termios


def run_one(test_file: str) -> int:
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(os.path.join(os.path.dirname(__file__), ".."))
        os.execvp(
            "mojo", ["mojo", "run", "-I", "build", "-I", ".", test_file]
        )
        os._exit(127)
    # Give the pty a real window size: rows, cols, xpixel, ypixel.
    fcntl.ioctl(
        fd, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 480, 640)
    )
    output = b""
    while True:
        try:
            ready, _, _ = select.select([fd], [], [], 600)
            if not ready:
                break
            data = os.read(fd, 65536)
        except OSError:
            break
        if not data:
            break
        output += data
        try:
            os.write(sys.stdout.fileno(), data)
        except OSError:
            pass
    _, status = os.waitpid(pid, 0)
    return os.waitstatus_to_exitcode(status)


def main() -> int:
    tests = sys.argv[1:]
    if not tests:
        import glob

        tests = sorted(glob.glob("tests/test_*_pty.mojo"))
    repo = os.path.join(os.path.dirname(__file__), "..")
    os.chdir(repo)
    os.makedirs("build", exist_ok=True)
    if not os.path.exists("build/tui"):
        os.symlink("../src", "build/tui")
    failed = []
    for t in tests:
        print(f"==> pty: mojo run -I build -I . {t}", flush=True)
        code = run_one(t)
        if code != 0:
            failed.append((t, code))
    if failed:
        for t, code in failed:
            print(f"    FAIL {t} (exit {code})")
        return 1
    print(f"tui pty test suite: {len(tests)} file(s) run")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
