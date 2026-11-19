"""tui.term.console: console, raw mode, TTY, size (00 §4.1, task W1.1).

Port of ultraviolet's console layer @ a45b7c8 over x/term + x/termios:
`Environ` (last-wins lookup, TERM-007), `Console` (default stdin/stdout,
TERM-004; MakeRaw trying the input fd first then the output fd, TERM-001;
cfmakeraw-equivalent bits, TERM-002; idempotent Restore, TERM-003;
TIOCGWINSZ size, TERM-006), `ControllingConsole` opening /dev/tty
(TERM-005), and the TABDLY/BSDLY cursor-optimization gates (TERM-009,
TERM-010).

termios access goes through libc FFI (tcgetattr/tcsetattr/isatty/ioctl).
The struct layout and the TABDLY/BSDLY masks are the macOS (Darwin)
values this port targets first; the Linux values are noted inline for the
CI port. Suspend (TERM-008) needs signal handling and is deferred to the
signal wave (02 §4.4, W3.4).
"""

from std.collections import List, Optional
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation


comptime _U64 = Scalar[DType.uint64]
comptime _U8 = Scalar[DType.uint8]
comptime _U16 = Scalar[DType.uint16]
comptime _I32 = Scalar[DType.int32]

comptime _TERMIOS_BYTES = 72  # darwin: 4 x u64 flags, 20 x u8 cc, 2 x u64 speed
comptime _NCCS = 20

# Darwin ioctl requests (Linux: TIOCGETA 0x5401, TIOCSETA 0x5402,
# TIOCGWINSZ 0x5413).
comptime _TIOCGETA = 0x40487413
comptime _TIOCSETA = 0x80487414
comptime _TIOCGWINSZ = 0x40087468

# cfmakeraw bit masks (x/term makeRaw; identical on Linux and Darwin).
comptime _IGNBRK = _U64(0x00000001)
comptime _BRKINT = _U64(0x00000002)
comptime _PARMRK = _U64(0x00000008)
comptime _ISTRIP = _U64(0x00000020)
comptime _INLCR = _U64(0x00000040)
comptime _IGNCR = _U64(0x00000080)
comptime _ICRNL = _U64(0x00000100)
comptime _IXON = _U64(0x00000400)
comptime _I_INPUT_MASK = (
    _IGNBRK | _BRKINT | _PARMRK | _ISTRIP | _INLCR | _IGNCR | _ICRNL | _IXON
)
comptime _OPOST = _U64(0x00000001)
comptime _ECHO = _U64(0x00000008)
comptime _ECHONL = _U64(0x00000010)
comptime _ISIG = _U64(0x00000080)
comptime _ICANON = _U64(0x00000100)
comptime _IEXTEN = _U64(0x00004000)
comptime _L_OUTPUT_MASK = _ECHO | _ECHONL | _ISIG | _ICANON | _IEXTEN
comptime _CSIZE = _U64(0x00000030)
comptime _PARENB = _U64(0x00001000)
comptime _CS8 = _U64(0x00000300)

# VMIN/VTIME indices into c_cc.
comptime _VMIN = 16
comptime _VTIME = 17

# Darwin TABDLY/BSDLY (Linux: TABDLY 0x1800, BSDLY 0x2000; Darwin BSDLY is 0,
# so backspace optimization is always enabled there).
comptime _TABDLY = _U64(0x00000004)
comptime _TAB0 = _U64(0)
comptime _BSDLY = _U64(0x00000000)
comptime _BS0 = _U64(0)


def supports_hard_tabs(oflag: _U64) -> Bool:
    """TERM-009: hard tabs only when oflag & TABDLY == TAB0."""
    return oflag & _TABDLY == _TAB0


def supports_backspace(lflag: _U64) -> Bool:
    """TERM-010: backspace only when lflag & BSDLY == BS0 (always on Darwin)."""
    return lflag & _BSDLY == _BS0


# ---------------------------------------------------------------------------
# Termios FFI
# ---------------------------------------------------------------------------


@fieldwise_init
struct Termios(Copyable, Movable):
    """A Darwin termios structure (flags as u64, 20 control chars, speeds)."""

    var iflag: _U64
    var oflag: _U64
    var cflag: _U64
    var lflag: _U64
    var cc: List[UInt8]

    def __init__(out self):
        self.iflag = 0
        self.oflag = 0
        self.cflag = 0
        self.lflag = 0
        self.cc = List[UInt8](capacity=_NCCS)
        var i = 0
        while i < _NCCS:
            self.cc.append(UInt8(0))
            i += 1

    def __eq__(self, other: Termios) -> Bool:
        if not (
            self.iflag == other.iflag
            and self.oflag == other.oflag
            and self.cflag == other.cflag
            and self.lflag == other.lflag
        ):
            return False
        var i = 0
        while i < _NCCS:
            if self.cc[i] != other.cc[i]:
                return False
            i += 1
        return True


def is_tty(fd: Int) -> Bool:
    return external_call["isatty", c_int](c_int(Int32(fd))) == 1


def _read_u64(b: Pointer[mut=True, _U8, MutUntrackedOrigin], byte_offset: Int) -> _U64:
    """Little-endian u64 read."""
    var v = _U64(0)
    var i = 0
    while i < 8:
        v |= _U64(b[unsafe_offset=byte_offset + i]) << _U64(8 * i)
        i += 1
    return v


def _write_u64(
    b: Pointer[mut=True, _U8, MutUntrackedOrigin], byte_offset: Int, value: _U64
):
    """Little-endian u64 write."""
    var i = 0
    while i < 8:
        b[unsafe_offset=byte_offset + i] = UInt8((value >> _U64(8 * i)) & 0xFF)
        i += 1


def tc_get_attr(fd: Int) raises -> Optional[Termios]:
    """tcgetattr; None when fd is not a terminal.

    Buffers are malloc'd rather than stack-allocated: these helpers get
    inlined into cross-module callers, and a stack allocation that crosses
    an inline boundary reads a stale slot (spike finding W0.2)."""
    var buf = external_call["malloc", Pointer[mut=True, _U8, MutUntrackedOrigin]](
        _U64(_TERMIOS_BYTES)
    )
    var rc = external_call["tcgetattr", c_int](c_int(Int32(fd)), buf)
    if rc != 0:
        return Optional[Termios](None)
    var t = Termios()
    t.iflag = _read_u64(buf, 0)
    t.oflag = _read_u64(buf, 8)
    t.cflag = _read_u64(buf, 16)
    t.lflag = _read_u64(buf, 24)
    var i = 0
    while i < _NCCS:
        t.cc[i] = buf[unsafe_offset=32 + i]
        i += 1
    _ = external_call["free", c_int](buf)
    return Optional[Termios](t^)


def tc_set_attr(fd: Int, t: Termios) raises -> Bool:
    """tcsetattr with TCSANOW; false on failure (malloc'd buffer; see
    tc_get_attr)."""
    var buf = external_call["malloc", Pointer[mut=True, _U8, MutUntrackedOrigin]](
        _U64(_TERMIOS_BYTES)
    )
    var words = buf.unsafe_bitcast[_U64]()
    words[unsafe_offset=0] = t.iflag
    words[unsafe_offset=1] = t.oflag
    words[unsafe_offset=2] = t.cflag
    words[unsafe_offset=3] = t.lflag
    var bytes_ = buf.unsafe_bitcast[_U8]()
    var i = 0
    while i < _NCCS:
        bytes_[unsafe_offset=32 + i] = t.cc[i]
        i += 1
    var p = buf.unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[_U64]()
    var rc = external_call["ioctl", c_int](
        c_int(Int32(fd)), _U64(_TIOCSETA), p
    )
    return rc == 0


def make_raw_fd(fd: Int) raises -> Optional[Termios]:
    """x/term MakeRaw on one fd: cfmakeraw-equivalent bits (TERM-002),
    returning the saved state, or None when fd is not a terminal."""
    var saved = tc_get_attr(fd)
    if saved == None:
        return Optional[Termios](None)
    var raw = saved.value().copy()
    raw.iflag &= ~_I_INPUT_MASK
    raw.oflag &= ~_OPOST
    raw.lflag &= ~_L_OUTPUT_MASK
    raw.cflag &= ~(_CSIZE | _PARENB)
    raw.cflag |= _CS8
    raw.cc[_VMIN] = UInt8(1)
    raw.cc[_VTIME] = UInt8(0)
    if not tc_set_attr(fd, raw):
        return Optional[Termios](None)
    return saved^


@fieldwise_init
struct Winsize(Copyable, Movable, ImplicitlyCopyable):
    """Terminal size in cells and pixels (TERM-006)."""

    var row: UInt16
    var col: UInt16
    var xpixel: UInt16
    var ypixel: UInt16

    def __eq__(self, other: Winsize) -> Bool:
        return (
            self.row == other.row
            and self.col == other.col
            and self.xpixel == other.xpixel
            and self.ypixel == other.ypixel
        )


def get_winsize_fd(fd: Int) raises -> Optional[Winsize]:
    """TIOCGWINSZ on one fd; None on failure.

    Mojo 1.2's external_call cannot call variadic C functions (it fails
    instantiation, and a forced call passes a garbage variadic pointer ->
    EFAULT), so the direct ioctl is attempted first and an `stty size`
    subprocess query is used as the fallback. The fallback reports real
    cell counts but zero pixel sizes; when the FFI gains variadic support
    the direct path returns full TIOCGWINSZ data (rows, cols, xpixel,
    ypixel) unchanged.
    """
    var buf = stack_allocation[4, _U16]()
    var buf_word = buf.unsafe_bitcast[_U64]()
    buf_word[unsafe_offset=0] = _U64(0)
    var rc = external_call["ioctl", c_int](
        c_int(Int32(fd)), _U64(_TIOCGWINSZ), buf
    )
    if rc == 0 and buf_word[unsafe_offset=0] != 0:
        return Optional[Winsize](
            Winsize(
                buf[unsafe_offset=0],
                buf[unsafe_offset=1],
                buf[unsafe_offset=2],
                buf[unsafe_offset=3],
            )
        )
    return _stty_winsize(fd)


def _stty_winsize(fd: Int) raises -> Optional[Winsize]:
    """Query the terminal size with `stty size` (fixed-arity FFI only).

    `system` runs sh with the current standard input, so the query must
    run while `fd` is dup2'd onto stdin; the output is collected through
    a temp file named by pid.
    """
    var pid = Int(external_call["getpid", c_int]())
    var path = String("/tmp/tui-winsize-" + String(pid))
    var saved_stdin = external_call["dup", c_int](c_int(0))
    if saved_stdin < 0:
        return Optional[Winsize](None)
    _ = external_call["dup2", c_int](c_int(Int32(fd)), c_int(0))
    var cmd = String("stty size > " + path + " 2>/dev/null")
    _ = external_call["system", c_int](cmd.as_c_string_span())
    _ = external_call["dup2", c_int](c_int(saved_stdin), c_int(0))
    _ = external_call["close", c_int](c_int(saved_stdin))
    # Read "ROWS COLS\n" back.
    var rfd = external_call["open", c_int](path.as_c_string_span(), 0)
    if rfd < 0:
        return Optional[Winsize](None)
    var data = stack_allocation[64, _U8]()
    var n = Int(external_call["read", c_int](rfd, data, 64))
    _ = external_call["close", c_int](rfd)
    _ = external_call["unlink", c_int](path.as_c_string_span())
    if n <= 0:
        return Optional[Winsize](None)
    var text = String()
    var i = 0
    while i < n:
        text += String(Codepoint(unsafe_unchecked_codepoint=UInt32(data[unsafe_offset=i])))
        i += 1
    var parts = List[String]()
    var current = String()
    for cp in text.codepoints():
        if cp == Codepoint(unsafe_unchecked_codepoint=UInt32(32)) or cp == Codepoint(unsafe_unchecked_codepoint=UInt32(10)):
            if current.byte_length() > 0:
                parts.append(current^)
                current = String()
        else:
            current += String(cp)
    if current.byte_length() > 0:
        parts.append(current^)
    if len(parts) < 2:
        return Optional[Winsize](None)
    var rows = _parse_u16(parts[0])
    var cols = _parse_u16(parts[1])
    if rows == 0 or cols == 0:
        return Optional[Winsize](None)
    return Optional[Winsize](Winsize(rows, cols, 0, 0))


def _parse_u16(s: String) -> UInt16:
    var v = 0
    for cp in s.codepoints():
        var d = Int(cp) - 48
        if d < 0 or d > 9:
            return UInt16(0)
        v = v * 10 + d
    if v > 65535:
        return UInt16(0)
    return UInt16(v)


# ---------------------------------------------------------------------------
# Environ (TERM-007)
# ---------------------------------------------------------------------------


struct Environ(Copyable, Movable):
    """Environment entries as `KEY=value` strings (Go os.Environ shape)."""

    var entries: List[String]

    def __init__(out self, entries: List[String]):
        self.entries = entries.copy()

    def __init__(out self):
        self.entries = List[String]()

    def getenv(self, key: String) -> String:
        """TERM-007: the value of the LAST matching `KEY=` entry."""
        var value = String()
        var i = len(self.entries) - 1
        while i >= 0:
            var entry = self.entries[i]
            var prefix = key + "="
            if entry.byte_length() >= prefix.byte_length():
                if entry[byte=0 : prefix.byte_length()] == prefix:
                    value = String(
                        entry[byte=prefix.byte_length() :]
                    )
                    break
            i -= 1
        return value

    def lookup_env(self, key: String) -> Tuple[String, Bool]:
        """TERM-007: (value, present); later entries override."""
        var value = String()
        var found = False
        var i = len(self.entries) - 1
        while i >= 0:
            var entry = self.entries[i]
            var prefix = key + "="
            if entry.byte_length() >= prefix.byte_length():
                if entry[byte=0 : prefix.byte_length()] == prefix:
                    value = String(entry[byte=prefix.byte_length() :])
                    found = True
                    break
            i -= 1
        return (value, found)


# ---------------------------------------------------------------------------
# Console (TERM-001..TERM-006)
# ---------------------------------------------------------------------------


@fieldwise_init
struct Console(Copyable, Movable):
    """Input/output fd pair plus environment, with raw-mode control."""

    var in_fd: Int
    var out_fd: Int
    var env: Environ
    var _saved_in: Optional[Termios]
    var _saved_out: Optional[Termios]

    def __init__(out self):
        # TERM-004: nil input/output/env default to stdin/stdout and an
        # empty environment (tests inject entries explicitly).
        self.in_fd = 0
        self.out_fd = 1
        self.env = Environ()
        self._saved_in = Optional[Termios](None)
        self._saved_out = Optional[Termios](None)

    def __init__(out self, in_fd: Int, out_fd: Int, env: Environ):
        self.in_fd = in_fd
        self.out_fd = out_fd
        self.env = env.copy()
        self._saved_in = Optional[Termios](None)
        self._saved_out = Optional[Termios](None)

    def is_input_tty(self) -> Bool:
        return is_tty(self.in_fd)

    def is_output_tty(self) -> Bool:
        return is_tty(self.out_fd)

    def make_raw(mut self) raises -> Optional[Termios]:
        """TERM-001: try the input fd first, then the output fd, keeping the
        first that succeeds; None (ErrNotTerminal) if both fail."""
        var state = make_raw_fd(self.in_fd)
        if state != None:
            self._saved_in = state.copy()
            return state^
        state = make_raw_fd(self.out_fd)
        if state != None:
            self._saved_out = state.copy()
            return state^
        return Optional[Termios](None)

    def restore(mut self) raises -> Bool:
        """TERM-003: restore input then output saved states and clear them;
        a second Restore is a no-op. False when a restore fails."""
        var ok = True
        if self._saved_in != None:
            if not tc_set_attr(self.in_fd, self._saved_in.value().copy()):
                ok = False
            self._saved_in = Optional[Termios](None)
        if self._saved_out != None:
            if not tc_set_attr(self.out_fd, self._saved_out.value().copy()):
                ok = False
            self._saved_out = Optional[Termios](None)
        return ok

    def get_winsize(self) raises -> Optional[Winsize]:
        """TERM-006: try both fds; None when neither is a terminal."""
        var ws = get_winsize_fd(self.in_fd)
        if ws != None:
            return ws
        return get_winsize_fd(self.out_fd)

    def get_size(self) raises -> Tuple[Int, Int]:
        """(cols, rows) or (0, 0)."""
        var ws = self.get_winsize()
        if ws == None:
            return (0, 0)
        return (Int(ws.value().col), Int(ws.value().row))

    def environ(self) -> Environ:
        return self.env.copy()

    def getenv(self, key: String) -> String:
        return self.env.getenv(key)

    def reader_fd(self) -> Int:
        return self.in_fd

    def writer_fd(self) -> Int:
        return self.out_fd


def controlling_console() raises -> Optional[Console]:
    """TERM-005: open /dev/tty for read+write and build a console on it."""
    var path = String("/dev/tty")
    # O_RDWR = 2 on Darwin and Linux.
    var fd = external_call["open", c_int](path.as_c_string_span(), 2)
    if fd < 0:
        return Optional[Console](None)
    return Optional[Console](
        Console(Int(fd), Int(fd), Environ())
    )
