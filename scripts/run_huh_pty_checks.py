#!/usr/bin/env python3
"""Run cmd/huhrun under a real pty and drive it with keystrokes.

Scenarios: (1) type a name, enter, `y`: the form completes and prints the
answers, the terminal is back to its pre-run state; (2) ctrl+c aborts with
exit status 1 and the terminal is restored too.

Usage: python3 scripts/run_huh_pty_checks.py <huhrun-binary>
"""

from __future__ import annotations

import os
import pty
import select
import subprocess
import sys
import termios
import time

LFLAG_MASK = ~(0x20000000 | 0x00800000)


def read_until(fd: int, needle: bytes, seconds: float) -> bytes:
    buf = b""
    end = time.time() + seconds
    while time.time() < end and needle not in buf:
        r, _, _ = select.select([fd], [], [], 0.2)
        if r:
            try:
                chunk = os.read(fd, 4096)
            except OSError:
                break
            if not chunk:
                break
            buf += chunk
    return buf


def run(
    binary: str,
    keys: list[bytes],
    waits: list[bytes],
    env: dict | None = None,
) -> tuple[int, bytes, list]:
    master, slave = pty.openpty()
    before = termios.tcgetattr(slave)
    proc = subprocess.Popen(
        [binary],
        stdin=slave,
        stdout=slave,
        stderr=slave,
        close_fds=True,
        env=env,
    )
    out = b""
    for key, wait in zip(keys, waits, strict=False):
        out += read_until(master, wait, 20)
        os.write(master, key)
    out += read_until(master, b"\x00never", 6)
    rc = proc.wait(timeout=30)
    after = termios.tcgetattr(slave)
    problems = []
    for i, name in enumerate(("iflag", "oflag", "cflag", "lflag", "ispeed", "ospeed")):
        want, got = before[i], after[i]
        if name == "lflag":
            want &= LFLAG_MASK
            got &= LFLAG_MASK
        if want != got:
            problems.append(f"{name} not restored: {want:#x} -> {got:#x}")
    os.close(master)
    os.close(slave)
    return rc, out, problems


def main() -> int:
    if len(sys.argv) != 2 or not os.path.isfile(sys.argv[1]):
        print(f"usage: {sys.argv[0]} <huhrun-binary>", file=sys.stderr)
        return 2
    binary = sys.argv[1]
    failures: list[str] = []

    rc, out, problems = run(
        binary,
        [b"Ada", b"\r", b"y"],
        [b"Name", b"Proceed?", b"Yes"],
    )
    if rc != 0:
        failures.append(f"complete: exit {rc}, want 0")
    if b"name=Ada confirm=true" not in out:
        failures.append(f"complete: answers missing in {out[-200:]!r}")
    failures += [f"complete: {p}" for p in problems]

    rc, out, problems = run(binary, [b"\x03"], [b"Name"])
    if rc != 1:
        failures.append(f"abort: exit {rc}, want 1")
    if b"aborted" not in out:
        failures.append(f"abort: 'aborted' missing in {out[-200:]!r}")
    failures += [f"abort: {p}" for p in problems]

    # Accessible mode on a tty: each prompt appears before its answer is sent
    # (the script waits for the prompt text), and no redraw sequences are used.
    dumb = dict(os.environ, TERM="dumb")
    rc, out, problems = run(
        binary,
        [b"Ada\r", b"y\r"],
        [b"Name", b"Proceed?"],
        env=dumb,
    )
    if rc != 0:
        failures.append(f"accessible: exit {rc}, want 0")
    if b"name=Ada confirm=true" not in out:
        failures.append(f"accessible: answers missing in {out[-200:]!r}")
    if b"\x1b[?25l" in out:
        failures.append("accessible: raw-mode cursor hiding was emitted")
    failures += [f"accessible: {p}" for p in problems]

    for line in failures:
        print(f"huh pty check: {line}", file=sys.stderr)
    if failures:
        return 1
    print(
        "huh pty check: form completed, aborted and ran accessibly on a real pty, terminal restored",
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
