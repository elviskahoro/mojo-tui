"""tui.term.ffi: libc/pthread FFI boundary for the console layer (task W1.1).

Everything unsafe-by-design that `tui.term.console` and `tui.term.terminal`
need from the C library lives here, behind small owned-Mojo wrappers:
termios get/set (with the raw-mode surgery from `x/term` v0.2.2 `makeRaw`),
isatty, winsize ioctls, `/dev/tty` and pty opening, pipes, blocking and
waiting for signals, poll(2), and nanosecond time.

Layout notes (audited against the pinned sources; spec 00 §4.1, and the
W0.2 pthread findings in docs/decisions/w0-2-commands-callbacks-threads.md):

- `struct termios` is held as 96 bytes of inline storage — larger than
  glibc's 60-byte (Linux) and Darwin's 72-byte layouts — and libc writes
  only its own structure size. Fields are read and written at per-platform
  byte offsets so no Mojo struct-layout assumptions are made.
- All supported targets (linux-64, linux-aarch64, osx-arm64) are
  little-endian; the word-based accessors and poll packing rely on that.
- Environment lookups go through libc `getenv`, which distinguishes absent
  (NULL) from present-but-empty, so the default console environment does
  not need to walk the `environ` global.
- Threads are spawned by the module that owns their entry points (see
  `src/tea/ffi.mojo`: `pthread_create` call sites must be compiled in the
  same module as the entry `def`), so this module only exports join/kill
  primitives, never a generic spawn.
"""

from std.ffi import external_call, c_int, c_short, c_uint, c_ulong, get_errno
from std.memory import stack_allocation

comptime CUInt = c_uint
from std.sys import CompilationTarget
from std.time import perf_counter_ns


comptime I64 = Scalar[DType.int64]
comptime I32 = Scalar[DType.int32]
comptime U8 = Scalar[DType.uint8]
comptime U16 = Scalar[DType.uint16]
comptime U32 = Scalar[DType.uint32]
comptime U64 = Scalar[DType.uint64]
comptime VoidPtr = Pointer[mut=True, I64, MutUntrackedOrigin]
comptime OptPtr = Optional[VoidPtr]

comptime NULL = OptPtr(None)

comptime IS_MACOS = CompilationTarget.is_macos()
comptime IS_LINUX = CompilationTarget.is_linux()

comptime EINTR = 4
comptime EAGAIN = 11

# open(2) flags (numerically different between Darwin and Linux)
comptime O_RDWR = 2
comptime O_WRONLY = 1
comptime O_CREAT = 0x200 if IS_MACOS else 64
comptime O_NOCTTY = 0x20000 if IS_MACOS else 256
comptime O_NONBLOCK = 4 if IS_MACOS else 2048

# ioctl winsize requests (Darwin: _IOC'd, Linux: plain)
comptime TIOCGWINSZ = c_ulong(0x40087468) if IS_MACOS else c_ulong(0x5413)
comptime TIOCSCTTY = c_ulong(0x20007461) if IS_MACOS else c_ulong(0x540E)
comptime TIOCSWINSZ = c_ulong(0x80087467) if IS_MACOS else c_ulong(0x5414)

# tcsetattr action: change immediately (same value on both platforms)
comptime TCSANOW = c_int(0)

# ---- termios layout ----------------------------------------------------
#
# Linux (glibc `struct termios`): c_iflag..c_lflag are uint32 at 0/4/8/12,
# c_line (uint8) at 16, c_cc[32] at 17, then c_ispeed/c_ospeed (uint32).
# Darwin (`struct termios`): tcflag_t is unsigned long, so the four flags
# are uint64 at 0/8/16/24, c_cc[20] at 32, then c_ispeed/c_ospeed (uint64).

comptime TERMIOS_BYTES = 96
comptime TERMIOS_FLAG_WIDTH = 8 if IS_MACOS else 4
comptime TERMIOS_OFF_IFLAG = 0
comptime TERMIOS_OFF_OFLAG = 8 if IS_MACOS else 4
comptime TERMIOS_OFF_CFLAG = 16 if IS_MACOS else 8
comptime TERMIOS_OFF_LFLAG = 24 if IS_MACOS else 12
comptime TERMIOS_OFF_CC = 32 if IS_MACOS else 17

# cc indices
comptime VMIN_INDEX = 16 if IS_MACOS else 6
comptime VTIME_INDEX = 17 if IS_MACOS else 5

# ---- termios flag constants --------------------------------------------
#
# The values golang.org/x/sys/unix reports (which is what the pinned
# ultraviolet actually compares against). glibc and Darwin agree
# numerically except where noted; both values are pinned per platform.

comptime IGNBRK = 0x1
comptime BRKINT = 0x2
comptime PARMRK = 0x8
comptime ISTRIP = 0x20
comptime INLCR = 0x40
comptime IGNCR = 0x80
comptime ICRNL = 0x100
comptime IXON = 0x200 if IS_MACOS else 0x400

comptime OPOST = 0x1
comptime TABDLY = 0xC04 if IS_MACOS else 0x1800
comptime TAB0 = 0x0
comptime BSDLY = 0x8000 if IS_MACOS else 0x2000
comptime BS0 = 0x0

comptime ISIG = 0x80 if IS_MACOS else 0x1
comptime ICANON = 0x100 if IS_MACOS else 0x2
comptime ECHO = 0x8
comptime ECHONL = 0x10 if IS_MACOS else 0x40
comptime IEXTEN = 0x400 if IS_MACOS else 0x8000

comptime CSIZE = 0x300 if IS_MACOS else 0x30
comptime CS8 = 0x300 if IS_MACOS else 0x30
comptime PARENB = 0x1000 if IS_MACOS else 0x100

# ---- signals ------------------------------------------------------------

comptime SIGWINCH = 28
comptime SIGTSTP = 18 if IS_MACOS else 20
comptime SIGCONT = 19 if IS_MACOS else 18

comptime SIG_BLOCK = 1 if IS_MACOS else 0
comptime SIG_UNBLOCK = 1 if IS_MACOS else 1

# sigset_t is 128 bytes on Darwin and on glibc; inline storage covers both.
comptime SIGSET_BYTES = 128


def _errno_str(action: String) -> String:
    return String(action, " failed with errno ", String(get_errno().value))


def now_ms() -> Int:
    """Monotonic milliseconds (escape-timeout deadlines)."""
    return Int(perf_counter_ns() // 1_000_000)


# ---- C string helpers ---------------------------------------------------


def c_string_to_string(ptr: Pointer[mut=True, U8, MutUntrackedOrigin]) -> String:
    """Copy a NUL-terminated C string into an owned Mojo String."""
    var n = 0
    while ptr[unsafe_offset=n] != 0:
        n += 1
    var out = String()
    var i = 0
    while ptr[unsafe_offset=i] != 0:
        out += chr(Int(ptr[unsafe_offset=i]))
        i += 1
    return out


def string_to_c_bytes(s: String) -> List[UInt8]:
    """Owned NUL-terminated byte copy of a Mojo String (for C `const char*`)."""
    var buf = List[UInt8](capacity=s.byte_length() + 1)
    for b in s.bytes():
        buf.append(b)
    buf.append(0)
    return buf^


# ---- fd helpers ---------------------------------------------------------


def dup_fd(fd: Int32) -> Int32:
    """fcntl(F_DUPFD): a second descriptor for the same open file (used by
    the Stop-with-failing-flush test to break only the output side).
    fcntl is used instead of the `dup` symbol, which the Mojo stdlib
    already declares with a conflicting signature."""
    var fd2 = external_call["fcntl", Int, num_fixed_args=2](
        c_int(fd), c_int(0), c_int(0)
    )
    return I32(fd2)


def is_tty(fd: Int32) -> Bool:
    """libc isatty(3): is this fd a terminal?"""
    return external_call["isatty", c_int](c_int(fd)) != 0


def fd_close(fd: Int32):
    """close(2); errors are ignored (best-effort teardown paths)."""
    _ = external_call["close", c_int](c_int(fd))


def fd_read(fd: Int32, buf: VoidPtr, count: Int) -> Int:
    """read(2) with EINTR retry; returns n (0 = EOF), negative on error.

    The symbol is declared with Mojo `Int` (not c_int) so it shares the
    stdlib's own `read` declaration instead of conflicting with it."""
    while True:
        var n = external_call["read", Int](c_int(fd), buf, count)
        if n >= 0:
            return n
        if get_errno().value != EINTR:
            return n


def fd_write_slice(fd: Int32, mut data: List[UInt8], offset: Int, count: Int) -> Int:
    """One write(2) of data[offset:offset+count]; returns bytes written
    (negative on error). EINTR retries."""
    # The pointer is normalized to the module's canonical void-pointer type
    # and the symbol declared with Mojo `Int` so it shares the stdlib's
    # `write` declaration instead of conflicting with it.
    var p = (
        Pointer(to=data[offset])
        .unsafe_origin_cast[MutUntrackedOrigin]()
        .unsafe_bitcast[I64]()
    )
    while True:
        var n = external_call["write", Int](c_int(fd), p, count)
        if n >= 0:
            return n
        if get_errno().value != EINTR:
            return n


def fd_write_all(fd: Int32, mut data: List[UInt8]) raises:
    """Write every byte of `data` (a write(2) loop); raise on short writes
    (the flush contract: one write loop to the fd)."""
    var done = 0
    while done < len(data):
        var n = fd_write_slice(fd, data, done, len(data) - done)
        if n <= 0:
            raise Error(_errno_str("write"))
        done += n


def open_dev_tty() raises -> Int32:
    """Open the controlling terminal `/dev/tty` read-write (TERM-005).

    The path bytes are copied into stack storage before the call: passing
    a `Pointer(to=<List element>)` built from a heap List to external_call
    is unreliable — the codegen can hand C the address of a *temporary*
    (verified in W1.1: that shape opened /dev/null fine in one compilation
    and failed with ENOENT in another; see
    docs/decisions/w1-1-console-lifecycle.md). Stack storage is the
    reliable spelling; the pointer is bitcast to the canonical void
    pointer so the `open` symbol keeps one declaration shape."""
    comptime U8L = Scalar[DType.uint8]
    var src = string_to_c_bytes("/dev/tty")
    var path = stack_allocation[16, U8L]()
    var i = 0
    while i < len(src):
        path[unsafe_offset=i] = src[i]
        i += 1
    var fd = external_call["open", Int, num_fixed_args=2](
        path.unsafe_bitcast[I64](), c_int(O_RDWR), 0
    )
    if fd < 0:
        raise Error(_errno_str("open /dev/tty"))
    return I32(fd)


def make_pipe_pair() raises -> Tuple[Int32, Int32]:
    """pipe(2) returning (read_fd, write_fd)."""
    var fds = List[Int32](capacity=2)
    fds.append(0)
    fds.append(0)
    var rc = external_call["pipe", Int](Pointer(to=fds[0]))
    if rc != 0:
        raise Error(_errno_str("pipe"))
    return (fds[0], fds[1])


def open_pty() raises -> Tuple[Int32, Int32]:
    """Open a fresh pty: posix_openpt/grantpt/unlockpt/ptsname/open.

    Returns (master_fd, slave_fd). Used by tests to exercise real termios
    and winsize behaviour without a controlling terminal (spec 00 §5).
    """
    var master = external_call["posix_openpt", Int](c_int(O_RDWR | O_NOCTTY))
    if master < 0:
        raise Error(_errno_str("posix_openpt"))
    var rc = external_call["grantpt", Int](c_int(master))
    if rc != 0:
        raise Error(_errno_str("grantpt"))
    rc = external_call["unlockpt", Int](c_int(master))
    if rc != 0:
        raise Error(_errno_str("unlockpt"))
    var namep = external_call["ptsname", OptPtr](c_int(master))
    if not namep:
        raise Error("ptsname returned NULL")
    var slave = external_call["open", Int, num_fixed_args=2](
        namep.value(), c_int(O_RDWR | O_NOCTTY), 0
    )
    if slave < 0:
        raise Error(_errno_str("open pty slave"))
    return (I32(master), I32(slave))


def getenv_c(key: String) -> Optional[String]:
    """libc getenv: None when absent, Some(value) when set (may be empty)."""
    var keyz = string_to_c_bytes(key)
    var ptr = external_call["getenv", OptPtr](Pointer(to=keyz[0]))
    if not ptr:
        return Optional[String](None)
    return Optional[String](c_string_to_string(ptr.value().unsafe_bitcast[U8]()))


# ---- winsize ------------------------------------------------------------


def get_winsize_raw(fd: Int32) raises -> Tuple[UInt16, UInt16, UInt16, UInt16]:
    """TIOCGWINSZ: (row, col, xpixel, ypixel) — TERM-006."""
    var ws = try_winsize(fd)
    if not ws:
        raise Error(_errno_str("TIOCGWINSZ"))
    var (row, col, xp, yp) = ws.value()
    return (row, col, xp, yp)


def try_winsize(fd: Int32) -> Optional[Tuple[UInt16, UInt16, UInt16, UInt16]]:
    """Non-raising TIOCGWINSZ for threads that cannot raise (foreign
    pthreads must not allocate — W0.2 finding). None on failure."""
    var ws = List[UInt16](capacity=4)
    ws.append(0)
    ws.append(0)
    ws.append(0)
    ws.append(0)
    var rc = external_call["ioctl", Int, num_fixed_args=2](
        c_int(fd), TIOCGWINSZ, Pointer(to=ws[0])
    )
    if rc != 0:
        return Optional[Tuple[UInt16, UInt16, UInt16, UInt16]](None)
    return Optional[Tuple[UInt16, UInt16, UInt16, UInt16]]((ws[0], ws[1], ws[2], ws[3]))


def set_winsize_raw(
    fd: Int32, row: UInt16, col: UInt16, xpixel: UInt16, ypixel: UInt16
):
    """TIOCSWINSZ (test driver side: resizing a pty raises SIGWINCH in the
    slave's foreground process group)."""
    var ws = List[UInt16](capacity=4)
    ws.append(row)
    ws.append(col)
    ws.append(xpixel)
    ws.append(ypixel)
    _ = external_call["ioctl", Int, num_fixed_args=2](
        c_int(fd), TIOCSWINSZ, Pointer(to=ws[0])
    )


def acquire_controlling_tty(fd: Int32) -> Bool:
    """setsid() + ioctl(fd, TIOCSCTTY, 0): become a session leader and
    make `fd`'s terminal this process's controlling terminal.

    TERM-005 test helper. A Mojo program is forked by its launcher into a
    session the launcher detached with setsid(), so the program never
    inherits a controlling terminal and /dev/tty opens fail with ENOENT
    (W1.1 finding, verified for `mojo run` and native binaries alike).
    A pty child re-acquires one with this helper so
    `tui.term.console.open_tty_console` can resolve /dev/tty end to end.
    The ioctl's third argument is spelled as a pointer to zeroed storage
    to keep the single process-wide `ioctl` declaration shape (the
    argument is ignored for TIOCSCTTY unless stealing).

    Returns True when both steps succeeded."""
    var sid = external_call["setsid", Int]()
    if sid < 0:
        return False
    comptime U8L = Scalar[DType.uint8]
    var zero = stack_allocation[8, U8L]()
    var zi = 0
    while zi < 8:
        zero[unsafe_offset=zi] = 0
        zi += 1
    var rc = external_call["ioctl", Int, num_fixed_args=2](c_int(fd), TIOCSCTTY, zero)
    return rc == 0


# ---- termios ------------------------------------------------------------


@fieldwise_init
struct Termios(Copyable, Movable):
    """`struct termios` as opaque inline storage with field accessors.

    `from_fd` captures what the kernel reports and `apply` writes it back.
    Copying is safe (plain bytes; `var copy = original`), which is what
    saving and restoring console states relies on.
    """

    var _bytes: List[UInt8]

    def _u8p(mut self) -> Pointer[mut=True, U8, MutUntrackedOrigin]:
        return Pointer(to=self._bytes[0]).unsafe_origin_cast[MutUntrackedOrigin]()

    def _load(mut self, offset: Int, width: Int) -> UInt64:
        var p = self._u8p()
        var v = UInt64(0)
        for i in range(width):
            v |= UInt64(p[unsafe_offset=offset + i]) << UInt64(8 * i)
        return v

    def _store(mut self, offset: Int, width: Int, value: UInt64):
        var p = self._u8p()
        for i in range(width):
            p[unsafe_offset=offset + i] = U8((value >> UInt64(8 * i)) & 0xFF)

    def iflag(mut self) -> UInt64:
        return self._load(TERMIOS_OFF_IFLAG, TERMIOS_FLAG_WIDTH)

    def set_iflag(mut self, value: UInt64):
        self._store(TERMIOS_OFF_IFLAG, TERMIOS_FLAG_WIDTH, value)

    def oflag(mut self) -> UInt64:
        return self._load(TERMIOS_OFF_OFLAG, TERMIOS_FLAG_WIDTH)

    def set_oflag(mut self, value: UInt64):
        self._store(TERMIOS_OFF_OFLAG, TERMIOS_FLAG_WIDTH, value)

    def cflag(mut self) -> UInt64:
        return self._load(TERMIOS_OFF_CFLAG, TERMIOS_FLAG_WIDTH)

    def set_cflag(mut self, value: UInt64):
        self._store(TERMIOS_OFF_CFLAG, TERMIOS_FLAG_WIDTH, value)

    def lflag(mut self) -> UInt64:
        return self._load(TERMIOS_OFF_LFLAG, TERMIOS_FLAG_WIDTH)

    def set_lflag(mut self, value: UInt64):
        self._store(TERMIOS_OFF_LFLAG, TERMIOS_FLAG_WIDTH, value)

    def cc_vm(mut self) -> UInt8:
        """The VMIN control character (platform index pinned above)."""
        return self.cc(VMIN_INDEX)

    def cc_vt(mut self) -> UInt8:
        """The VTIME control character (platform index pinned above)."""
        return self.cc(VTIME_INDEX)

    def cc(mut self, index: Int) -> UInt8:
        return self._u8p()[unsafe_offset=TERMIOS_OFF_CC + index]

    def set_cc(mut self, index: Int, value: UInt8):
        self._u8p()[unsafe_offset=TERMIOS_OFF_CC + index] = value

    def make_raw_bits(mut self):
        """The cfmakeraw-equivalent surgery from `x/term` v0.2.2 `makeRaw`
        (TERM-002): clear the input/output/local flags, force CS8, and set
        VMIN=1/VTIME=0 so reads return per byte without timing out."""
        self.set_iflag(
            self.iflag()
            & ~UInt64(IGNBRK | BRKINT | PARMRK | ISTRIP | INLCR | IGNCR | ICRNL | IXON)
        )
        self.set_oflag(self.oflag() & ~UInt64(OPOST))
        self.set_lflag(self.lflag() & ~UInt64(ECHO | ECHONL | ICANON | ISIG | IEXTEN))
        self.set_cflag((self.cflag() & ~UInt64(CSIZE | PARENB)) | UInt64(CS8))
        self.set_cc(VMIN_INDEX, 1)
        self.set_cc(VTIME_INDEX, 0)

    def is_raw_equivalent(mut self) -> Bool:
        """True when every cfmakeraw-equivalent bit is in place (used by
        tests to assert the *shape* of raw mode)."""
        return (
            (
                self.iflag()
                & UInt64(
                    IGNBRK | BRKINT | PARMRK | ISTRIP | INLCR | IGNCR | ICRNL | IXON
                )
            )
            == 0
            and (self.oflag() & UInt64(OPOST)) == 0
            and (self.lflag() & UInt64(ECHO | ECHONL | ICANON | ISIG | IEXTEN)) == 0
            and (self.cflag() & UInt64(CSIZE | PARENB)) == UInt64(CS8)
            and self.cc(VMIN_INDEX) == 1
            and self.cc(VTIME_INDEX) == 0
        )


def termios_zeroed() -> Termios:
    """A zeroed termios storage (filled in by `termios_get`)."""
    var bytes = List[UInt8](capacity=TERMIOS_BYTES)
    for _ in range(TERMIOS_BYTES):
        bytes.append(0)
    return Termios(_bytes=bytes^)


def termios_get(fd: Int32) raises -> Termios:
    """tcgetattr; raises on non-tty (ENOTTY) or other errors."""
    var t = termios_zeroed()
    var rc = external_call["tcgetattr", Int](c_int(fd), t._u8p())
    if rc != 0:
        raise Error(_errno_str("tcgetattr"))
    return t^


def termios_set(fd: Int32, mut t: Termios) raises:
    """tcsetattr(fd, TCSANOW, &t)."""
    var rc = external_call["tcsetattr", Int](c_int(fd), TCSANOW, t._u8p())
    if rc != 0:
        raise Error(_errno_str("tcsetattr"))


def supports_hard_tabs(oflag: UInt64) -> Bool:
    """TERM-009: hard-tab cursor optimization is enabled only when
    `oflag & TABDLY == TAB0` (ultraviolet terminal_tabdly.go)."""
    return (oflag & UInt64(TABDLY)) == UInt64(TAB0)


def supports_backspace(lflag: UInt64) -> Bool:
    """TERM-010: backspace cursor optimization is enabled only when
    `lflag & BSDLY == BS0`. (Upstream — and the spec — test the *local*
    flag word for this output-delay mask; the port replicates that
    exactly.)"""
    return (lflag & UInt64(BSDLY)) == UInt64(BS0)


# ---- signals ------------------------------------------------------------


def kill_process_group(sig: Int32):
    """kill(0, sig): signal the whole process group (suspend does this with
    SIGTSTP)."""
    _ = external_call["kill", Int](c_int(0), c_int(sig))


def reset_signal_to_default(sig: Int32) -> Int:
    """signal(sig, SIG_DFL): reset a disposition inherited as ignored.

    suspend() does this for SIGTSTP before kill(0, SIGTSTP): a harness or
    launcher that ignores SIGTSTP (the pty driver does, so the shared
    group's kill cannot stop it) leaves the child with an inherited
    SIG_IGN that would silently swallow the job-control stop. Returns
    the previous handler value (0 = SIG_DFL, 1 = SIG_IGN, else a handler
    address)."""
    return external_call["signal", Int](c_int(sig), OptPtr(None))


def kill_self(sig: Int32):
    """kill(getpid(), sig): process-directed signal. For a blocked signal
    this stays pending process-wide and wakes any sigwait — unlike
    pthread_kill's thread-directed delivery, which macOS does not wake
    sigwait with."""
    var pid = external_call["getpid", Int]()
    _ = external_call["kill", Int](c_int(pid), c_int(sig))


def pthread_kill(id: I64, sig: Int32):
    """pthread_kill: deliver a (blocked) signal to one thread to wake its
    sigwait."""
    _ = external_call["pthread_kill", Int](id, c_int(sig))


def join_thread(id: I64) raises:
    """pthread_join; raises on failure (W0.2-proven wrapper).

    The status out-argument is spelled NULL (an Optional pointer), exactly
    like `tui.tea.ffi.join_thread` — the same symbol must keep one
    declaration shape process-wide or LLVM legalization fails, and the
    NULL shape is the one W0.2 proved. Passing a real out-pointer here
    (a heap slot for the exit status) was probed during W1.1 and *corrupts
    the tcmalloc heap*: the next large deallocation on the main thread
    walks a freelist whose head was overwritten with the io POD's leading
    fd pair and SIGSEGVs inside tc_free (see
    docs/decisions/w1-1-console-lifecycle.md)."""
    var rc = external_call["pthread_join", c_int](id, NULL)
    if rc != 0:
        raise Error("pthread_join failed with code " + String(rc))


# ---- poll(2) -------------------------------------------------------------

# POLLIN is the only event the terminal's threads watch. The pollfd
# arrays themselves live in tui.term.terminal as stack-allocated packed
# words (passing a `Pointer(to=<List element>)` to poll is unreliable —
# see docs/decisions/w1-1-console-lifecycle.md).

comptime POLLIN = c_short(0x0001)
