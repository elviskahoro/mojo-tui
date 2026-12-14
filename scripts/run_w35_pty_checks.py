#!/usr/bin/env python3
"""Run the W3.5 RT-082 atexit-restore check under a real pty.

Task W3.5 (issue #37, 02-runtime §4.6; README D7): cmd/teaexit enters
raw mode, registers an atexit hook that restores the terminal, and exits
without any explicit restore. A Mojo test process cannot observe its own
exit, so — like the W5.9 process goldens — the check runs as a real
subprocess: this driver spawns teaexit with a fresh pty slave as its
stdin/stdout/stderr, waits for exit, and asserts the pty's termios is
back to the pre-run state (byte-for-byte, masking the kernel-reported
PENDIN/FLUSHO status bits the same way tui.term.tty.termios_equals does).

Usage: python3 scripts/run_w35_pty_checks.py <teaexit-binary>
"""

from __future__ import annotations

import os
import pty
import subprocess
import sys
import termios

# ~(PENDIN | FLUSHO) on the c_lflag word, mirroring
# src/term/tty.mojo termios_equals: a raw-mode round trip can set these
# status bits on macOS without the state itself having changed.
LFLAG_MASK = ~(0x20000000 | 0x00800000)


def main() -> int:
    if len(sys.argv) != 2:
        print(f"usage: {sys.argv[0]} <teaexit-binary>", file=sys.stderr)
        return 2
    binary = sys.argv[1]
    if not os.path.isfile(binary):
        print(f"teaexit binary not found: {binary}", file=sys.stderr)
        return 2

    master, slave = pty.openpty()
    failures: list[str] = []
    try:
        before = termios.tcgetattr(slave)
        proc = subprocess.Popen(
            [binary],
            stdin=slave,
            stdout=slave,
            stderr=slave,
            close_fds=True,
        )
        rc = proc.wait(timeout=60)
        after = termios.tcgetattr(slave)

        if rc != 0:
            failures.append(f"teaexit exited {rc}, want 0")
        for i, name in enumerate(
            ("iflag", "oflag", "cflag", "lflag", "ispeed", "ospeed"),
        ):
            want, got = before[i], after[i]
            if name == "lflag":
                want &= LFLAG_MASK
                got &= LFLAG_MASK
            if got != want:
                failures.append(f"{name} not restored: {want:#x} -> {got:#x}")
        if before[6] != after[6]:
            failures.append("c_cc not restored")
    except subprocess.TimeoutExpired:
        failures.append("teaexit did not exit within 60 s")
    finally:
        os.close(master)
        os.close(slave)

    for line in failures:
        print(f"teaexit pty check: {line}", file=sys.stderr)
    if failures:
        return 1
    print("teaexit pty check: terminal restored by the atexit hook (RT-082)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
