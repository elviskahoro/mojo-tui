"""W1.1 console tests, pty part (00 §4.1; TERM-001, TERM-002, TERM-003,
TERM-005, TERM-006).

Run under a real terminal via scripts/test-pty.sh (`script -qc`), which the
test asserts: without a tty these tests fail loudly rather than skipping,
so CI cannot pass by accident.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List

from tui.term.console import (
    Console,
    Environ,
    Termios,
    controlling_console,
    is_tty,
    tc_get_attr,
)
from std.ffi import external_call, c_int


def _open_dev_null() -> Int:
    var path = String("/dev/null")
    # O_RDWR = 2.
    return Int(external_call["open", c_int](path.as_c_string_span(), 2))


def _cfmakeraw_flags(t: Termios) -> Bool:
    # TERM-002: no ICANON/ECHO/ISIG/IEXTEN/ECHONL, no ICRNL/IXON &c,
    # no OPOST, CS8, VMIN=1, VTIME=0.
    if t.lflag & 0x4198 != 0:
        return False
    if t.iflag & 0x5E3 != 0:
        return False
    if t.oflag & 0x1 != 0:
        return False
    if t.cflag & 0x1030 != 0x300:
        return False
    if t.cc[16] != UInt8(1) or t.cc[17] != UInt8(0):
        return False
    return True


def test_w11_pty_term_001_002_003_raw_lifecycle() raises:
    # Requires a tty (run via scripts/test-pty.sh).
    assert_true(is_tty(0), "stdin must be a tty (run under scripts/test-pty.sh)")
    assert_true(is_tty(1), "stdout must be a tty (run under scripts/test-pty.sh)")

    var con = Console(0, 1, Environ())
    var before = tc_get_attr(0)
    assert_true(before != None)
    var saved = con.make_raw()
    # TERM-001: the input fd is tried first, so the input state is saved.
    assert_true(saved != None)
    var raw = tc_get_attr(0)
    assert_true(raw != None)
    # TERM-002: cfmakeraw-equivalent bits.
    assert_true(
        _cfmakeraw_flags(raw.value()),
        "raw mode must clear ICANON/ECHO/ISIG/IEXTEN, ICRNL/IXON, OPOST, set CS8, VMIN=1, VTIME=0",
    )
    # TERM-003: Restore returns to the saved state, then is a no-op.
    assert_true(con.restore())
    var after = tc_get_attr(0)
    assert_true(after != None)
    assert_true(after.value() == before.value())
    assert_true(con.restore())
    var after2 = tc_get_attr(0)
    assert_true(after2.value() == after.value())


def test_w11_pty_term_001_input_failover() raises:
    # TERM-001: a non-tty input falls over to the output tty.
    assert_true(is_tty(1), "stdout must be a tty (run under scripts/test-pty.sh)")
    var devnull = _open_dev_null()
    assert_true(devnull >= 0)
    var con = Console(devnull, 1, Environ())
    var before = tc_get_attr(1)
    var saved = con.make_raw()
    assert_true(saved != None)
    var raw = tc_get_attr(1)
    assert_true(raw != None)
    assert_true(_cfmakeraw_flags(raw.value()))
    assert_true(con.restore())
    var after = tc_get_attr(1)
    assert_true(after != None)
    assert_true(after.value() == before.value())


def test_w11_pty_term_001_not_a_terminal() raises:
    # TERM-001: both fds absent/non-tty -> ErrNotTerminal (None).
    var a = _open_dev_null()
    var b = _open_dev_null()
    var con = Console(a, b, Environ())
    var saved = con.make_raw()
    assert_true(saved == None)


def test_w11_pty_term_006_winsize() raises:
    # TERM-006: cols/rows and pixel sizes via TIOCGWINSZ on a real pty.
    assert_true(is_tty(0), "stdin must be a tty (run under scripts/test-pty.sh)")
    var con = Console(0, 1, Environ())
    var ws = con.get_winsize()
    assert_true(ws != None)
    assert_true(ws.value().col > 0)
    assert_true(ws.value().row > 0)
    var size = con.get_size()
    assert_true(size[0] > 0)
    assert_true(size[1] > 0)
    assert_equal(Int(ws.value().col), size[0])
    assert_equal(Int(ws.value().row), size[1])


def test_w11_pty_term_005_controlling_console() raises:
    # TERM-005: ControllingConsole opens /dev/tty read+write.
    var con = controlling_console()
    assert_true(con != None)
    var c = con.value().copy()
    assert_true(c.in_fd >= 0)
    assert_equal(c.in_fd, c.out_fd)
    assert_true(is_tty(c.in_fd))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
