"""tui.term.tty — POSIX terminal plumbing (task W2.3, spec 01 §4.4).

Thin libc FFI for the pieces the background-colour query needs: tty
detection, raw mode, `poll(2)` with a deadline, and raw `read(2)`/`write(2)`
on file descriptors. Upstream reference (read for behaviour only): lipgloss
v2 `query.go`/`terminal.go` on top of `x/term` `MakeRaw`/`Restore` and
`ultraviolet`'s cancel reader; the spec (01 §3.2) replaces the goroutine +
timer timeout with `poll(2)` and a wall-clock deadline.

Design notes:
- `struct termios` layouts differ between macOS (64-bit `tcflag_t`, 20 `cc_t`
  slots) and Linux (32-bit flags, 32 `cc_t` slots). Nothing here inspects the
  fields, so the termios is held as an opaque 128-byte inline buffer (16 x
  int64, 8-byte aligned, larger than either layout, zero-initialised) and
  handed to `tcgetattr`/`cfmakeraw`/`tcsetattr`, which know the real size.
  This mirrors the opaque pthread storage approach in `src/tea/ffi.mojo` and
  avoids any platform-conditional code.
- `cfmakeraw` returns void in C. `external_call` cannot express a void
  return, so it is declared as returning `c_int` and the (absent) value is
  discarded — safe on arm64/x86_64 where the return register is simply not
  set by the callee. `MakeRaw`'s flag arithmetic (x/term replicates the
  `cfmakeraw(3)` manpage) is thereby delegated to libc itself.
- Raw-mode restore happens on every exit path: callers wrap the query in
  `try/finally` with `restore` in the `finally` (spec STY-037).
"""

from std.collections import List
from std.ffi import c_int, c_ulong, external_call
from std.memory import stack_allocation
from std.sys import CompilationTarget
from std.time import perf_counter_ns

comptime I64 = Scalar[DType.int64]
comptime I32 = Scalar[DType.int32]
comptime I16 = Scalar[DType.int16]
comptime U8 = Scalar[DType.uint8]
comptime VoidPtr = Pointer[mut=True, I64, MutUntrackedOrigin]

comptime TERMIOS_I64S = 16  # 128 bytes, > sizeof(struct termios) on mac+linux
comptime TCSANOW = 0
comptime POLLIN = 1
comptime READ_BUF = 256
comptime WRITE_CHUNK_I64S = 512  # 4096 bytes per write(2)


# ---------------------------------------------------------------------------
# Clock


def now_ms() -> Int:
    """Wall-clock milliseconds (deadline math for the 2 s query timeout)."""
    return Int(perf_counter_ns() // 1_000_000)


# ---------------------------------------------------------------------------
# Terminal detection and raw mode (STY-037)


def is_terminal(fd: Int) -> Bool:
    """`x/term.IsTerminal`: libc `isatty(3)`."""
    return external_call["isatty", c_int](c_int(fd)) == 1


struct TermiosState(Copyable, Movable):
    """Opaque `struct termios` snapshot: what `tcgetattr` filled in.

    Inline storage (never moved while in use); see `src/tea/ffi.mojo` for
    the same opaque-bytes pattern.
    """

    var _bytes: SIMD[DType.int64, TERMIOS_I64S]

    def __init__(out self):
        self._bytes = SIMD[DType.int64, TERMIOS_I64S]()

    def _ptr(mut self) -> VoidPtr:
        return (
            Pointer(to=self._bytes)
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )


def termios_equals(a: TermiosState, b: TermiosState) -> Bool:
    """Termios comparison for STY-037 verification.

    Byte-for-byte except the kernel-reported status bits in c_lflag: after
    a raw-mode round trip macOS sets PENDIN (0x20000000, "pending input")
    — the identical syscalls in C and in Go's x/term produce the same
    artifact, so those bits are masked rather than treated as a restore
    failure. FLUSHO is masked for the same reason.
    """
    # c_lflag is the 4th 64-bit word (iflag, oflag, cflag, lflag).
    comptime MASK_LFLAG = ~0x20800000  # ~(PENDIN | FLUSHO)
    var wa = a._bytes
    var wb = b._bytes
    wa[3] = wa[3] & MASK_LFLAG
    wb[3] = wb[3] & MASK_LFLAG
    return wa == wb


def termios_snapshot(fd: Int) raises -> TermiosState:
    """Current termios of `fd` as an opaque snapshot (verification helper)."""
    var state = TermiosState()
    var rc = external_call["tcgetattr", c_int](c_int(fd), state._ptr())
    if rc != 0:
        raise Error("tcgetattr failed with code " + String(rc))
    return state^


def make_raw(fd: Int) raises -> TermiosState:
    """`x/term.MakeRaw`: raw mode, returning the state to restore later.

    `tcgetattr` snapshots, `cfmakeraw` rewrites in place, `tcsetattr`
    applies immediately (TCSANOW). The snapshot is returned so the caller
    can restore on every exit path (STY-037).
    """
    var state = TermiosState()
    var rc = external_call["tcgetattr", c_int](c_int(fd), state._ptr())
    if rc != 0:
        raise Error(
            "error setting raw state to detect background color: tcgetattr"
            + " failed with code "
            + String(rc)
        )
    # Work on a copy: the returned snapshot must be the PRE-raw state
    # (x/term MakeRaw saves oldState before rewriting the termios).
    var work = TermiosState()
    work._bytes = state._bytes
    # void in C; the fabricated c_int result is discarded (module doc).
    _ = external_call["cfmakeraw", c_int](work._ptr())
    rc = external_call["tcsetattr", c_int](c_int(fd), c_int(TCSANOW), work._ptr())
    if rc != 0:
        raise Error(
            "error setting raw state to detect background color: tcsetattr"
            + " failed with code "
            + String(rc)
        )
    return state^


def restore(fd: Int, mut state: TermiosState) raises:
    """`x/term.Restore`: put `fd` back into `state` (TCSANOW)."""
    var rc = external_call["tcsetattr", c_int](c_int(fd), c_int(TCSANOW), state._ptr())
    if rc != 0:
        raise Error("termios restore failed with code " + String(rc))


# ---------------------------------------------------------------------------
# Window size (x/term GetSize; consumed by tui.tea W3.4)


comptime TIOCGWINSZ = 0x5413 if CompilationTarget.is_linux() else 0x40087468
comptime TIOCSWINSZ = 0x5414 if CompilationTarget.is_linux() else 0x80087467


def window_size_fd(fd: Int) raises -> Tuple[Int, Int]:
    """`x/term.GetSize`: (width, height) of the terminal on `fd`.

    `ioctl(fd, TIOCGWINSZ, &ws)` with the four `unsigned short` fields of
    `struct winsize` read through a 16-byte stack buffer. `ioctl` is
    variadic, so the call goes through `num_fixed_args=2` (the first two
    arguments are the fixed ones; the pointer rides in the variadic slot
    — without the flag the JIT marshals it wrong and the kernel sees a
    garbage pointer, EFAULT). Raises on any non-tty/invalid fd.
    """
    var ws = stack_allocation[2, I64]()  # 4 x uint16
    var rc = external_call["ioctl", c_int, num_fixed_args=2](
        c_int(fd), c_ulong(TIOCGWINSZ), ws.unsafe_bitcast[I64]()
    )
    if rc != 0:
        raise Error("could not get window size: ioctl failed")
    var w16 = ws.unsafe_bitcast[I16]()
    # struct winsize: ws_row, ws_col, ws_xpixel, ws_ypixel
    return (Int(w16[unsafe_offset=1]), Int(w16[unsafe_offset=0]))


def set_window_size_fd(fd: Int, width: Int, height: Int) raises:
    """`ioctl(fd, TIOCSWINSZ, &ws)` — test driver: set a pty's size.

    Setting the winsize of a pty delivers SIGWINCH to its foreground
    process group; tests that only need the queryable size (not the
    signal) call this directly.
    """
    var ws = stack_allocation[2, I64]()
    var w16 = ws.unsafe_bitcast[I16]()
    w16[unsafe_offset=0] = I16(height)  # ws_row
    w16[unsafe_offset=1] = I16(width)  # ws_col
    w16[unsafe_offset=2] = I16(0)
    w16[unsafe_offset=3] = I16(0)
    var rc = external_call["ioctl", c_int, num_fixed_args=2](
        c_int(fd), c_ulong(TIOCSWINSZ), ws.unsafe_bitcast[I64]()
    )
    if rc != 0:
        raise Error("could not set window size: ioctl failed")


def termios_lflag(fd: Int) raises -> Int:
    """The c_lflag word of `fd`'s termios (verification helper: raw mode
    must clear ISIG so ctrl+c is a keystroke, not a signal — RT-067).

    Layout differs: macOS `tcflag_t` is 64-bit (lflag = word 3), Linux
    32-bit flags pack c_cflag/c_lflag into word 1 (lflag = high half).
    """
    var state = termios_snapshot(fd)
    if CompilationTarget.is_linux():
        return Int(state._bytes[1] >> 32) & 0xFFFFFFFF
    return Int(state._bytes[3]) & 0xFFFFFFFF


comptime ISIG_FLAG = 0x1 if CompilationTarget.is_linux() else 0x80


# ---------------------------------------------------------------------------
# Raw descriptor I/O


def write_fd(fd: Int, data: String) raises -> Int:
    """Full `write(2)` of `data`'s bytes to `fd` (retries short writes)."""
    var n = data.byte_length()
    if n == 0:
        return 0
    var src = List[UInt8](capacity=n)
    for b in data.bytes():
        src.append(b)
    var buf = stack_allocation[WRITE_CHUNK_I64S, I64]()
    var bytes = buf.unsafe_bitcast[U8]()
    var written = 0
    while written < n:
        var chunk = n - written
        if chunk > WRITE_CHUNK_I64S * 8:
            chunk = WRITE_CHUNK_I64S * 8
        for k in range(chunk):
            bytes[unsafe_offset=written + k] = src[written + k]
        var got = external_call["write", Int](
            c_int(fd), buf.unsafe_bitcast[I64](), chunk
        )
        if got <= 0:
            raise Error("could not write query: write failed")
        written += Int(got)
    return written


def poll_fd(fd: Int, timeout_ms: Int) raises -> Int:
    """`poll(2)` on one fd for POLLIN: 1 ready, 0 timeout, raises on error."""
    var pfd = stack_allocation[1, I64]()
    var i32v = pfd.unsafe_bitcast[I32]()
    i32v[unsafe_offset=0] = I32(fd)  # .fd
    var i16v = pfd.unsafe_bitcast[I16]()
    i16v[unsafe_offset=2] = I16(POLLIN)  # .events at byte 4
    i16v[unsafe_offset=3] = I16(0)  # .revents at byte 6
    var rc = external_call["poll", c_int](
        pfd.unsafe_bitcast[I64](), c_int(1), c_int(timeout_ms)
    )
    if rc < 0:
        raise Error("could not read from input: poll failed")
    return Int(rc)


def read_fd(fd: Int, mut sink: List[UInt8]) raises -> Int:
    """One `read(2)` of up to `READ_BUF` bytes, appended to `sink`.

    Returns the count (0 = EOF). The caller is expected to `poll_fd` first.
    """
    var buf = stack_allocation[READ_BUF, I64]()
    var bytes = buf.unsafe_bitcast[U8]()
    var rc = external_call["read", Int](c_int(fd), buf.unsafe_bitcast[I64](), READ_BUF)
    if rc < 0:
        raise Error("could not read from input: read failed")
    var count = Int(rc)
    for k in range(count):
        sink.append(bytes[unsafe_offset=k])
    return count


def close_fd(fd: Int):
    """`close(2)`, best effort (test fixtures)."""
    _ = external_call["close", c_int](c_int(fd))


# ---------------------------------------------------------------------------
# Test-fixture helpers: pipes and pty pairs


def pipe_fds() raises -> Tuple[Int, Int]:
    """A `pipe(2)` pair: (read end, write end); neither is a terminal."""
    var fds = stack_allocation[2, I32]()
    var rc = external_call["pipe", c_int](fds.unsafe_bitcast[I32]())
    if rc != 0:
        raise Error("pipe failed with code " + String(rc))
    return (Int(fds[unsafe_offset=0]), Int(fds[unsafe_offset=1]))


def open_pty() raises -> Tuple[Int, Int]:
    """A pty pair via `posix_openpt`: (master, slave); the slave IS a tty.

    Writes to the slave are readable from the master and vice versa, which
    is exactly the shape the background-colour query tests need (spec §5.4:
    terminal-dependent behaviour is not golden-covered and needs a pty
    driver written in tui).
    """
    var master = external_call["posix_openpt", c_int](c_int(2))  # O_RDWR
    if master < 0:
        raise Error("posix_openpt failed")
    if external_call["grantpt", c_int](master) != 0:
        raise Error("grantpt failed")
    if external_call["unlockpt", c_int](master) != 0:
        raise Error("unlockpt failed")
    var namep = external_call["ptsname", Pointer[mut=True, U8, MutUntrackedOrigin]](
        master
    )
    var slave = external_call["open", c_int](namep, c_int(2))  # O_RDWR
    if slave < 0:
        raise Error("open pty slave failed")
    return (Int(master), Int(slave))


def drain_fd(fd: Int, timeout_ms: Int) raises -> String:
    """Read everything currently (or soon) available on `fd` as a String."""
    var acc = List[UInt8]()
    var deadline = now_ms() + timeout_ms
    while True:
        var remain = deadline - now_ms()
        if remain < 0:
            remain = 0
        if poll_fd(fd, Int(remain)) == 0:
            break
        var got: Int
        try:
            got = read_fd(fd, acc)
        except:
            # Linux reports a pty master whose slave side is fully closed
            # as EIO where macOS reports EOF: either way the stream has
            # ended, so return what was collected.
            break
        if got == 0:
            break
    return String(unsafe_from_utf8=Span[UInt8](acc))
