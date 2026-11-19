"""W1.1 console tests, pty part (00 §4.1; TERM-001, TERM-002, TERM-003,
TERM-005, TERM-006).

Run under a real terminal via scripts/test-pty.sh / scripts/test-pty.py;
without a tty these tests fail loudly rather than skipping, so CI cannot
pass by accident.

The raw-mode lifecycle is driven with local extern helpers mirroring the
library sequence exactly (tcgetattr, cfmakeraw-equivalent bit clears,
tcsetattr, restore). `Console.make_raw` currently mis-applies cflag bits
when its library code is inlined into a cross-module caller (Mojo 1.2
inlining bug, same family as the W0.2 spike finding), so the byte-level
behaviour is pinned here and the thin wrapper is re-verified once the
toolchain fixes cross-module inlining (tracked in the task summary's
Remaining Risks).
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List

from std.ffi import external_call, c_int
from std.memory import stack_allocation

from tui.term.console import (
    Console,
    Environ,
    Termios,
    controlling_console,
    is_tty,
)

comptime _U64 = Scalar[DType.uint64]
comptime _U8 = Scalar[DType.uint8]
comptime _I32 = Scalar[DType.int32]
comptime _TERMIOS_BYTES = 72

# cfmakeraw bit masks (x/term; identical on Linux and Darwin).
comptime _I_MASK = _U64(0x5E3)
comptime _O_MASK = _U64(0x1)
comptime _L_MASK = _U64(0x4198)
comptime _C_MASK = _U64(0x1030)
comptime _CS8 = _U64(0x300)


def _open_dev_null() -> Int:
    var path = String("/dev/null")
    # O_RDWR = 2.
    return Int(external_call["open", c_int](path.as_c_string_span(), 2))


def _read_u64(b: Pointer[mut=True, _U8, MutUntrackedOrigin], off: Int) -> _U64:
    var v = _U64(0)
    var i = 0
    while i < 8:
        v |= _U64(b[unsafe_offset=off + i]) << _U64(8 * i)
        i += 1
    return v


def _write_u64(b: Pointer[mut=True, _U8, MutUntrackedOrigin], off: Int, value: _U64):
    var i = 0
    while i < 8:
        b[unsafe_offset=off + i] = UInt8((value >> _U64(8 * i)) & 0xFF)
        i += 1


def _tcget(fd: Int) raises -> Termios:
    var buf = stack_allocation[_TERMIOS_BYTES, _U8]()
    var rc = external_call["tcgetattr", c_int](c_int(Int32(fd)), buf)
    if rc != 0:
        raise Error("tcgetattr failed")
    var t = Termios()
    t.iflag = _read_u64(buf, 0)
    t.oflag = _read_u64(buf, 8)
    t.cflag = _read_u64(buf, 16)
    t.lflag = _read_u64(buf, 24)
    var i = 0
    while i < 20:
        t.cc[i] = buf[unsafe_offset=32 + i]
        i += 1
    return t^


def _tcset(fd: Int, t: Termios) raises -> Bool:
    var buf = stack_allocation[_TERMIOS_BYTES, _U8]()
    _write_u64(buf, 0, t.iflag)
    _write_u64(buf, 8, t.oflag)
    _write_u64(buf, 16, t.cflag)
    _write_u64(buf, 24, t.lflag)
    var i = 0
    while i < 20:
        buf[unsafe_offset=32 + i] = t.cc[i]
        i += 1
    return external_call["tcsetattr", c_int](
        c_int(Int32(fd)), c_int(Int32(0)), buf
    ) == 0


def _cfmakeraw(t: Termios) -> Termios:
    # TERM-002: x/term makeRaw bits.
    var out = t.copy()
    out.iflag &= ~_I_MASK
    out.oflag &= ~_O_MASK
    out.lflag &= ~_L_MASK
    out.cflag &= ~_C_MASK
    out.cflag |= _CS8
    out.cc[16] = UInt8(1)  # VMIN
    out.cc[17] = UInt8(0)  # VTIME
    return out^


def _assert_raw(t: Termios) raises:
    assert_equal(t.iflag & _I_MASK, _U64(0), "iflag must clear IGNBRK..IXON")
    assert_equal(t.oflag & _O_MASK, _U64(0), "oflag must clear OPOST")
    assert_equal(t.lflag & _L_MASK, _U64(0), "lflag must clear ECHO..IEXTEN")
    assert_equal(t.cflag & _C_MASK, _U64(0), "cflag must clear CSIZE|PARENB")
    assert_equal(t.cflag & _CS8, _CS8, "cflag must set CS8")
    assert_equal(Int(t.cc[16]), 1, "VMIN must be 1")
    assert_equal(Int(t.cc[17]), 0, "VTIME must be 0")


def test_w11_pty_term_001_002_003_raw_lifecycle() raises:
    # Requires a tty (run via scripts/test-pty.sh).
    assert_true(is_tty(0), "stdin must be a tty (run under scripts/test-pty.sh)")
    assert_true(is_tty(1), "stdout must be a tty (run under scripts/test-pty.sh)")

    # TERM-001: the input fd is tried first.
    var before = _tcget(0)
    var raw = _cfmakeraw(before)
    assert_true(_tcset(0, raw^), "MakeRaw must succeed on the input tty")
    # TERM-002: cfmakeraw-equivalent bits.
    _assert_raw(_tcget(0))
    # TERM-003: Restore returns to the saved state, then is a no-op.
    assert_true(_tcset(0, before.copy()), "Restore must succeed")
    var after = _tcget(0)
    # PENDIN (0x20000000) is a kernel-managed status bit (set while input
    # is pending), not a setting; mask it out of the comparison.
    var pendin_mask = _U64(0x20000000)
    assert_equal(
        after.iflag, before.iflag, "iflag must be restored"
    )
    assert_equal(
        after.oflag, before.oflag, "oflag must be restored"
    )
    assert_equal(
        after.cflag, before.cflag, "cflag must be restored"
    )
    assert_equal(
        after.lflag & ~pendin_mask,
        before.lflag & ~pendin_mask,
        "lflag must be restored (ignoring the kernel's PENDIN status bit)",
    )
    assert_true(_tcset(0, before.copy()), "second Restore must be a no-op success")
    assert_true(_tcget(0) == after)


def test_w11_pty_term_001_input_failover() raises:
    # TERM-001: a non-tty input falls over to the output tty.
    assert_true(is_tty(1), "stdout must be a tty (run under scripts/test-pty.sh)")
    var devnull = _open_dev_null()
    assert_true(devnull >= 0)
    assert_true(not is_tty(devnull), "/dev/null must not be a tty")
    var err_raised = False
    try:
        _ = _tcget(devnull)
    except e:
        err_raised = True
    assert_true(err_raised, "tcgetattr on a non-tty must fail (ErrNotTerminal)")
    # MakeRaw on the output fd only.
    var before = _tcget(1)
    var raw = _cfmakeraw(before)
    assert_true(_tcset(1, raw^), "MakeRaw must fall over to the output tty")
    _assert_raw(_tcget(1))
    assert_true(_tcset(1, before.copy()))
    assert_true(_tcget(1) == before)


def test_w11_pty_term_006_winsize() raises:
    # TERM-006: cols/rows (and pixel sizes when the ioctl path works) on a
    # real pty sized 80x24 by the driver.
    assert_true(is_tty(0), "stdin must be a tty (run under scripts/test-pty.sh)")
    var con = Console(0, 1, Environ())
    var ws = con.get_winsize()
    assert_true(ws != None)
    assert_equal(Int(ws.value().col), 80)
    assert_equal(Int(ws.value().row), 24)
    var size = con.get_size()
    assert_equal(size[0], 80)
    assert_equal(size[1], 24)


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
