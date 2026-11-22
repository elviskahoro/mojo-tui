"""The W3.5 atexit restore harness (task W3.5, 02-runtime §4.6; D7).

RT-082 (SHOULD): Mojo cannot catch `abort()`, so the last-resort safety
net is an atexit hook that restores the tty. A Mojo test process cannot
observe its own exit, so scripts/test.sh builds this binary and
scripts/run_w35_pty_checks.py runs it under a real pty: the program
enters raw mode, registers the hook, and exits *without* any explicit
restore — the hook must put the terminal back.

The registration site lives here, in the application module, because of
the W0.2 cross-module function-value bug (`external_call["atexit", ...]`
with a foreign-module function corrupts the argument); see
src/tea/panics.mojo and docs/decisions/w0-2-commands-callbacks-threads.md.

Mojo 1.2 has no module-level mutable globals and atexit(3) handlers take
no arguments, so the fd and the pre-raw termios snapshot are handed to
the hook through the environment: `TEAEXIT_FD=<fd>` and
`TEAEXIT_TERMIOS=<hex>` (src/tea/cleanup.mojo encodes/decodes). The
run-loop's real guard (src/tea/cleanup.mojo TerminalGuard) remains the
primary restoration path; this hook is the D7 best-effort net.

Usage: teaexit  (no arguments; uses stdin when it is a terminal, else
the controlling TTY)
"""

from std.ffi import external_call, c_int

from tui.term.tty import (
    TermiosState,
    is_terminal,
    make_raw,
    restore,
    termios_equals,
)

from tui.tea.ffi import getenv, setenv
from tui.tea.cleanup import termios_from_hex, termios_to_hex


comptime OPEN_RDONLY = c_int(0)


def _open_controlling_tty() -> Int:
    """`open("/dev/tty", O_RDONLY)`; -1 on failure (RT-084's fallback
    target, used here only to find a tty at all)."""
    var path = String("/dev/tty")
    return Int(external_call["open", c_int](path.as_c_string_span(), OPEN_RDONLY))


def _parse_fd(s: String) -> Int:
    """Decimal parse for TEAEXIT_FD (best effort; -1 when malformed)."""
    if s.byte_length() == 0:
        return -1
    var acc = 0
    for b in s.bytes():
        var v = Int(b)
        if v < 48 or v > 57:  # not '0'..'9'
            return -1
        acc = acc * 10 + v - 48
    return acc


def teaexit_restore_hook():
    """The RT-082 hook: restore the tty recorded in the environment.

    No arguments, no raise, no output — an atexit(3) contract. Every
    failure mode is silent best effort (D7), exactly like upstream's
    recover paths swallow restoration errors.
    """
    var fd_s = getenv("TEAEXIT_FD")
    if fd_s is None:
        return
    var hex_s = getenv("TEAEXIT_TERMIOS")
    if hex_s is None:
        return
    var fd = _parse_fd(fd_s.value())
    if fd < 0:
        return
    var state = termios_from_hex(hex_s.value())
    try:
        restore(fd, state)
    except:
        pass


def main() raises:
    var fd = 0
    if not is_terminal(fd):
        fd = _open_controlling_tty()
        if fd < 0:
            print("teaexit: no terminal to restore; exiting")
            return
    var saved = make_raw(fd)
    setenv("TEAEXIT_FD", String(fd))
    setenv("TEAEXIT_TERMIOS", termios_to_hex(saved))
    var rc = external_call["atexit", c_int](teaexit_restore_hook)
    if rc != 0:
        # Registration failed: the ordinary path must restore instead.
        restore(fd, saved)
        raise Error("teaexit: atexit registration failed with code " + String(rc))
    # Deliberately no explicit restore and no further output: exiting now,
    # the atexit hook is the whole point of the check (RT-082).
