"""tui.tea.cleanup: terminal restoration on every exit path (02-runtime
§4.6; README D7; task W3.5).

Upstream restores the terminal from exactly two places: `shutdown()`
(normal exit, error returns, Kill — RT-081's "every early-return error
path in run() after raw mode was entered") and `recoverFromPanic`. With
catch-panics disabled there is no recover, so no shutdown runs and the
terminal is left unrestored (RT-080).

`TerminalGuard` encodes that contract for the concrete (application- or
test-owned) run loop:

- `__init__` snapshots tty state and enters raw mode (the run-loop entry
  step; upstream `initTerminal`).
- `restore()` puts the tty back, once; idempotent afterwards.
- The best-effort deinit restore covers every early-return error path
  after raw mode was entered (RT-081): however `run()` unwinds — error
  return or raise — the guard restores unless disarmed.
- `disarm()` opts a path out of restoration: the RT-080 configuration
  (catch-panics disabled) disarms before calling model code, so a model
  raise propagates without restoring, exactly like upstream.
- `release()` marks a successful explicit restore (normal exit).

RT-082 (SHOULD, D7): Mojo cannot catch `abort()`, so the last-resort
safety net is an atexit hook that restores the tty. Because of the W0.2
cross-module function-value bug, the `external_call["atexit", ...]` site
must live in the application module; `cmd/teaexit/main.mojo` is the
canonical pattern and `scripts/run_w35_pty_checks.py` verifies it under a
real pty (driven from `scripts/test.sh`).
"""

from std.collections import List

from tui.term.tty import (
    TERMIOS_I64S,
    TermiosState,
    make_raw,
    restore,
    termios_equals,
    termios_snapshot,
)

comptime U8 = Scalar[DType.uint8]
comptime HEX_A = 87  # ord('a') - 10
comptime HEX_0 = 48  # ord('0')


struct TerminalGuard:
    """Owns the raw-mode lifetime of one tty descriptor (RT-081, D7).

    Non-copyable and non-movable on purpose: exactly one live guard per
    run(), pinned in run()'s frame (the same discipline as `MsgQueue`).
    """

    var _fd: Int
    var _saved: TermiosState
    var _held: Bool  # raw mode is currently entered
    var _armed: Bool  # deinit/restore should still restore

    def __init__(out self, fd: Int) raises:
        """Snapshot `fd`'s tty state and enter raw mode (upstream
        `initTerminal`). Raises (without touching the tty further) if `fd`
        is not a terminal — matching run()'s pre-raw-mode error paths,
        which owe no restoration."""
        self._fd = fd
        self._saved = make_raw(fd)
        self._held = True
        self._armed = True

    def fd(self) -> Int:
        return self._fd

    def raw_mode_held(self) -> Bool:
        """True while raw mode is entered (RT-080 tests assert this)."""
        return self._held

    def restore(mut self) raises:
        """Restore the saved tty state (idempotent)."""
        if self._held and self._armed:
            restore(self._fd, self._saved)
            self._held = False

    def release(mut self) raises:
        """Explicit restore on the normal-exit path (upstream shutdown)."""
        self.restore()

    def disarm(mut self):
        """Drop the restoration duty (RT-080: catch-panics disabled —
        model raises propagate with the terminal left as-is)."""
        self._armed = False

    def is_armed(self) -> Bool:
        return self._armed

    def __deinit__(deinit self):
        # RT-081: best-effort restore on every unwound path; failures are
        # swallowed (a deinit cannot raise).
        if self._held and self._armed:
            try:
                restore(self._fd, self._saved)
            except:
                pass
            self._held = False


def tty_state_equals(fd: Int, state: TermiosState) raises -> Bool:
    """Is `fd`'s current tty state equal to `state`? (test helper for
    RT-080/RT-081 restoration assertions)."""
    var current = termios_snapshot(fd)
    return termios_equals(current, state)


def snapshot_tty(fd: Int) raises -> TermiosState:
    """`termios_snapshot` re-export for test convenience."""
    return termios_snapshot(fd)


# ---------------------------------------------------------------------------
# RT-082 support: snapshot smuggling for the application atexit hook


def _hex_digit(d: Int) -> UInt8:
    """One lowercase hex digit as a byte."""
    if d < 10:
        return UInt8(HEX_0 + d)
    return UInt8(HEX_A + d)


def termios_to_hex(state: TermiosState) -> String:
    """Encode a termios snapshot as lowercase hex (RT-082).

    Mojo 1.2 has no module-level mutable globals and atexit(3) handlers
    take no arguments, so the canonical application pattern
    (cmd/teaexit/main.mojo) hands the snapshot to its exit hook through
    the environment: `TEAEXIT_FD=<fd>` plus `TEAEXIT_TERMIOS=<hex>`.

    Pointer-into-struct-field views are unreliable across module
    instantiations (the W0.2 spike's generic-boundary class of bugs), so
    the words are read directly from the `_bytes` field instead.
    """
    var out = String()
    for w in range(TERMIOS_I64S):
        var v = Int(state._bytes[w])
        # big-endian byte order within each word (decode reverses it)
        for j in range(7, -1, -1):
            var b = (v >> (j * 8)) & 0xFF
            var pair = List[UInt8](capacity=2)
            pair.append(_hex_digit((b >> 4) & 0xF))
            pair.append(_hex_digit(b & 0xF))
            out = out + String(unsafe_from_utf8=Span[UInt8](pair))
    return out


def termios_from_hex(s: String) -> TermiosState:
    """Decode `termios_to_hex` output (RT-082). Best effort: a malformed
    or wrong-length string yields the zeroed state, never a raise (the
    atexit hook cannot raise)."""
    var st = TermiosState()
    if s.byte_length() != TERMIOS_I64S * 16:
        return st^
    var digits = List[UInt8](capacity=TERMIOS_I64S * 16)
    for b in s.bytes():
        digits.append(b)
    for w in range(TERMIOS_I64S):
        var v = 0
        for j in range(8):
            var hi = _hex_value(digits[w * 16 + j * 2])
            var lo = _hex_value(digits[w * 16 + j * 2 + 1])
            if hi < 0 or lo < 0:
                return TermiosState()
            v = (v << 8) | (hi * 16 + lo)
        st._bytes[w] = Scalar[DType.int64](v)
    return st^


def _hex_value(b: UInt8) -> Int:
    """Hex digit byte -> value, -1 when not a lowercase hex digit."""
    var v = Int(b)
    if v >= 48 and v <= 57:  # '0'..'9'
        return v - 48
    if v >= 97 and v <= 102:  # 'a'..'f'
        return v - 87
    return -1
