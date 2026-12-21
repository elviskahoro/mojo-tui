"""tui.term.poll: the cancelable poll-based reader (task W1.2, spec 00
§4.3; port of ultraviolet poll.go / poll_linux.go / poll_fallback.go
under decision D4).

D4 keeps the poll-based cancelable reader so the input thread can be
stopped: `Terminal` owns one `PollReader` for its console's input fd, its
input thread blocks in `poll(-1)` on [input fd, cancel pipe], and `stop`
wakes it through `Cancel` (TERM-022/024 join deterministically).

Backend selection (TERM-027..030):

- `PollReader` (fd-based) supports `poll` (negative timeout = forever),
  `read`, `cancel` and `close`; a canceled operation raises
  `err_canceled()` (poll.go ErrCanceled) — TERM-027.
- Linux arms epoll(7) on the input fd plus a cancel pipe, exactly like
  poll_linux.go — TERM-028 (MUST).
- macOS and other Unix use poll(2) over the same fd pair, which TERM-030
  explicitly allows ("the Mojo port MAY use poll(2) everywhere"); upstream
  uses kqueue/select there (SHOULD, superseded by the quoted MAY).
- `FallbackReader` (TERM-029) is the poll_fallback.go port for non-file
  sources: a pipe-backed byte queue — producers `push` (a write(2)),
  consumers `poll`/`read` (blocking over [data pipe, cancel pipe]).
  Upstream wraps any `io.Reader` with a peek goroutine; Mojo foreign
  pthreads cannot own reader closures (W0.2 finding), and a first draft
  of this reader with a pthread mutex + condvar over an in-memory List
  aborted the process when Cancel ran on a foreign pthread (receiver
  copies of heap-owning structs touch tcmalloc off the runtime's
  threads — the W1.1 finding), so the finished port is kernel-mediated
  end to end: `Cancel` is one non-allocating write(2) to the cancel
  pipe, safe from any thread by construction.

`Cancel` follows the poll.go interface contract ("true if an operation
was canceled, false otherwise"): the first call returns True and repeats
return False. Upstream's Linux epoll impl deviates (its pipe write
succeeds on repeat, so it keeps returning True); the port follows the
interface doc, and the call is recorded in
docs/decisions/w1-2-cancelable-reader.md.

TERM-026 (StreamEvents, SHOULD) is deferred: it yields decoded *events*
with a 50 ms escape timeout, so it needs the W1.3 input decoder; the
reader primitives it will drive (cancelable poll + expired-flush seam in
Terminal.poll_event) are in place. Tracked with W1.3 (08-work-breakdown).

Layout notes:

- The pthread mutex/cond primitives are raw-storage free functions
  aligned with `tui.term.terminal`'s shapes (one declaration shape per C
  symbol, process-wide — mismatched shapes fail LLVM legalization), and
  each module owns its own primitives (consolidation is a follow-up).
  Only `PollReader` uses them now; the fallback reader is pipe-backed
  and needs no lock at all (see its section note).
- `struct pollfd` is 8 bytes on both targets (32-bit fd + two 16-bit
  masks), packed into two 32-bit words per entry; little-endian only, as
  documented in `tui.term.ffi`.
- Linux `struct epoll_event` is *packed* (events u32 at 0, the 8-byte
  data union at 4 → 12 bytes), so each event is three 32-bit words and
  the data union is written/read at the odd word offset.
- PINNED: a reader owns live pthread objects and raw allocations, so
  construct it where it lives and never copy or move it afterwards (the
  W0.2 queue rule). `Terminal` keeps its reader inside the preallocated
  `_TermShared` for exactly this reason.
"""

from std.ffi import external_call, c_int, c_ulong, get_errno
from std.memory import Allocation, alloc, dealloc, Layout, stack_allocation
from std.sys import CompilationTarget

from tui.term.ffi import (
    CUInt,
    EINTR,
    I32,
    I64,
    OptPtr,
    U8,
    U32,
    VoidPtr,
    fd_close,
    fd_read,
    make_pipe_pair,
    now_ms,
)


comptime IS_LINUX = CompilationTarget.is_linux()

# poll.go: `var ErrCanceled = fmt.Errorf("poll canceled")`.
comptime ERR_CANCELED_MESSAGE = "poll canceled"

# TERM-028/TERM-030 backend selection, exposed for tests and diagnostics.
comptime POLL_READER_USES_EPOLL = IS_LINUX
comptime POLL_READER_BACKEND = (
    "epoll(7) + cancel pipe" if IS_LINUX else "poll(2) + cancel pipe"
)

# PIPE_BUF: every supported target's atomic pipe-write bound (512);
# the fallback reader's pushes and reads are chunked to it.
comptime PIPE_BUF_BYTES = 512

# poll(2) / epoll(7) interest bits (both 0x001 on every supported target).
comptime POLLIN = 0x0001
comptime EPOLLIN = 0x0001
comptime EPOLL_CTL_ADD = 1


def err_canceled() -> Error:
    """poll.go ErrCanceled: raised by poll/read once the reader is
    canceled (TERM-027)."""
    return Error(ERR_CANCELED_MESSAGE)


def is_canceled(e: Error) -> Bool:
    """True when `e` is the reader's ErrCanceled (tests and callers that
    catch by kind)."""
    return String(e) == ERR_CANCELED_MESSAGE


def _errno_str(action: String) -> String:
    return String(action, " failed with errno ", String(get_errno().value))


# ---- pthread primitives (raw storage; private to this module) -------------
#
# Mutexes and condvars are raw byte storage reached through pointers, not
# List-backed structs: the List-backed shape hangs or corrupts when the
# lock is taken from a foreign pthread (W1.1 finding — a `mut` struct
# parameter or `Pointer(to=<List element>)` can hand the thread a copy or
# a temporary's address; every W1.2 wait/wake crosses threads). This is
# the same raw-POD design `tui.term.terminal` uses for its event ring;
# see docs/decisions/w1-1-console-lifecycle.md.


comptime MUTEX_BYTES = 128
comptime COND_BYTES = 128

comptime U8L = Scalar[DType.uint8]
comptime U16 = Scalar[DType.uint16]
comptime RawPtr = Pointer[mut=True, U8, MutUntrackedOrigin]


def _mtx_rawp(p: RawPtr) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    return p.unsafe_bitcast[I64]()


def _mtx_init(p: RawPtr):
    _ = external_call["pthread_mutex_init", Int](_mtx_rawp(p), OptPtr(None))


def _mtx_dispose(p: RawPtr):
    _ = external_call["pthread_mutex_destroy", Int](_mtx_rawp(p))


def _mtx_lock(p: RawPtr):
    _ = external_call["pthread_mutex_lock", Int](_mtx_rawp(p))


def _mtx_unlock(p: RawPtr):
    _ = external_call["pthread_mutex_unlock", Int](_mtx_rawp(p))


def _cond_init(p: RawPtr):
    _ = external_call["pthread_cond_init", Int](_mtx_rawp(p), OptPtr(None))


def _cond_dispose(p: RawPtr):
    _ = external_call["pthread_cond_destroy", Int](_mtx_rawp(p))


def _cond_signal(p: RawPtr):
    _ = external_call["pthread_cond_signal", Int](_mtx_rawp(p))


def _cond_wait(cond: RawPtr, mtx: RawPtr):
    """Block until signaled; `mtx` must be locked by the caller."""
    _ = external_call["pthread_cond_wait", Int](_mtx_rawp(cond), _mtx_rawp(mtx))


def _cond_wait_timeout(cond: RawPtr, mtx: RawPtr, timeout_ms: Int):
    """Bounded wait; returns on timeout, signal or spurious wake.

    The absolute deadline is computed from gettimeofday (Darwin's default
    condvar attributes interpret pthread_cond_timedwait against the
    realtime clock). struct timespec is tv_sec (I64) then tv_nsec (I64);
    stack_allocation is uninitialized, so BOTH words are written — a
    4-byte tv_usec-style store into tv_nsec leaves garbage in the upper
    half and the wait never times out.
    """
    comptime I32L = Scalar[DType.int32]
    comptime I64L = Scalar[DType.int64]
    var ts = stack_allocation[2, I64L]()
    _ = external_call["gettimeofday", Int](ts, OptPtr(None))
    var t32 = ts.unsafe_bitcast[I32L]()
    var sec = ts[unsafe_offset=0]
    var usec = Int(t32[unsafe_offset=2])
    var total_us = usec + timeout_ms * 1000
    ts[unsafe_offset=0] = sec + I64L(total_us // 1_000_000)
    ts[unsafe_offset=1] = I64L((total_us % 1_000_000) * 1000)
    _ = external_call["pthread_cond_timedwait", Int](
        _mtx_rawp(cond), _mtx_rawp(mtx), ts
    )


def _write_one_byte(fd: Int32, value: UInt8):
    """One write(2) of a single byte without allocating (Cancel runs on
    the caller's thread, including foreign pthreads in tests). The stack
    pointer is passed directly, like _cond_wait_timeout's timespec."""
    var b = stack_allocation[1, U8L]()
    b[unsafe_offset=0] = value
    while True:
        var n = external_call["write", Int](c_int(fd), b.unsafe_bitcast[I64](), 1)
        if n >= 0:
            return
        if get_errno().value != EINTR:
            return


def _open_reader_fds(fd: Int32) raises -> Tuple[Int32, Int32, Int32]:
    """The reader's fd machinery: a cancel pipe plus, on Linux, an epoll
    set holding [fd, cancel_r] (poll_linux.go's EpollCreate1/EpollCtl
    pair). Returns (cancel_r, cancel_w, epfd); epfd is -1 off Linux. On
    any failure everything opened so far is closed before raising — pure
    fd work, so it is safe to call before any owned storage exists (the
    __init__ ordering rule) and from reset().

    Linux `struct epoll_event` is *packed* (events u32 at 0, the 8-byte
    data union at 4 → 12 bytes), so one event is three 32-bit words:
    [events, data.u64 lo, data.u64 hi]; data.u64 carries the fd so
    epoll_wait results can be told apart.
    """
    var (cr, cw) = make_pipe_pair()
    var ep: Int32 = I32(-1)
    if IS_LINUX:
        var epv = external_call["epoll_create1", Int](c_int(0))
        if epv < 0:
            fd_close(cr)
            fd_close(cw)
            raise Error(_errno_str("epoll_create1"))
        ep = I32(epv)
        var ctl = stack_allocation[_EPOLL_CTL_WORDS, U32]()
        ctl[unsafe_offset=0] = UInt32(EPOLLIN)
        ctl[unsafe_offset=1] = UInt32(Int(fd))
        ctl[unsafe_offset=2] = 0
        var rc = external_call["epoll_ctl", Int](
            c_int(epv), c_int(EPOLL_CTL_ADD), c_int(fd), ctl
        )
        if rc != 0:
            fd_close(ep)
            fd_close(cr)
            fd_close(cw)
            raise Error(_errno_str("epoll_ctl add input fd"))
        ctl[unsafe_offset=1] = UInt32(Int(cr))
        rc = external_call["epoll_ctl", Int](
            c_int(epv), c_int(EPOLL_CTL_ADD), c_int(cr), ctl
        )
        if rc != 0:
            fd_close(ep)
            fd_close(cr)
            fd_close(cw)
            raise Error(_errno_str("epoll_ctl add cancel pipe"))
    return (cr, cw, ep)


# Backend-selection constants live with the wait storage they describe.
comptime _POLLFD_WORDS = 4  # [fd, events] [cancel_r, events]
comptime _EPOLL_CTL_WORDS = 3  # one packed epoll_event for epoll_ctl
comptime _EPOLL_WAIT_EVENTS = 2  # input fd + cancel pipe
comptime _EPOLL_WAIT_WORDS = _EPOLL_WAIT_EVENTS * 3


# ---- PollReader (fd-based: epoll on Linux, poll(2) elsewhere) ------------


# Wait outcomes (shared by both readers; the Terminal's input thread
# consumes them through PollReader.wait_outcome).
comptime WAIT_ERROR = -1
comptime WAIT_TIMEOUT = 0
comptime WAIT_DATA = 1
comptime WAIT_CANCELED = 2

comptime _WAIT_ERROR = WAIT_ERROR
comptime _WAIT_TIMEOUT = WAIT_TIMEOUT
comptime _WAIT_DATA = WAIT_DATA
comptime _WAIT_CANCELED = WAIT_CANCELED


struct PollReader:
    """The fd-based cancelable reader (TERM-027/028/030).

    Owns a cancel pipe (and, on Linux, an epoll set holding the input fd
    and the cancel pipe's read end). The polled input fd itself is NOT
    owned — closing the reader never closes it (poll.go newPollReader
    takes the caller's reader; Close releases only the poll machinery).

    PINNED: construct where it lives; never copy or move after
    construction (live pthread mutex + raw allocations inside).
    """

    var fd: Int32
    var cancel_r: Int32
    var cancel_w: Int32
    var epfd: Int32
    # Raw mutex storage (Allocation-backed — the foreign-thread-safe
    # shape; see the primitives section note).
    var _mtx_alloc: Allocation[U8L]
    var _mtx: RawPtr
    var _canceled: Bool
    var _closed: Bool
    # poll(2) storage: two packed pollfds ([fd, POLLIN], [cancel_r, POLLIN]),
    # revents land in the high 16 bits of the events words. Owned
    # allocation (Pointer(to=list_element) binds to a temporary — W1.1
    # finding), so foreign threads can poll it without allocating.
    var _poll_alloc: Allocation[U32]
    var _poll_items: Pointer[mut=True, U32, MutUntrackedOrigin]
    # Linux: a two-event buffer for epoll_wait (data.u64 carries the fd,
    # read from the packed odd word offset). epoll_ctl's event is packed
    # on the stack where it is used (see _open_reader_fds).
    var _ev_alloc: Allocation[U32]
    var _ev_items: Pointer[mut=True, U32, MutUntrackedOrigin]

    def __init__(out self, fd: Int32) raises:
        """newPollReader over a file descriptor: cancel pipe + (on Linux)
        the epoll set, then the owned wait storage.

        Ordering rule: every raising call runs BEFORE any owned storage
        exists — Mojo does not run __deinit__ for a partially-built object
        when __init__ throws, so storage allocated before a raise would
        be abandoned (the compiler enforces exactly that).
        """
        var (cr, cw, ep) = _open_reader_fds(fd)
        self.fd = fd
        self.cancel_r = cr
        self.cancel_w = cw
        self.epfd = ep
        self._canceled = False
        self._closed = False
        self._mtx_alloc = alloc(Layout[U8L](length=MUTEX_BYTES))
        self._mtx = self._mtx_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        _mtx_init(self._mtx)
        comptime U32L = Scalar[DType.uint32]
        self._poll_alloc = alloc(Layout[U32L](length=_POLLFD_WORDS))
        self._poll_items = self._poll_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        self._poll_items[unsafe_offset=0] = UInt32(Int(fd))
        self._poll_items[unsafe_offset=1] = UInt32(POLLIN)
        self._poll_items[unsafe_offset=2] = UInt32(Int(cr))
        self._poll_items[unsafe_offset=3] = UInt32(POLLIN)
        self._ev_alloc = alloc(Layout[U32L](length=_EPOLL_WAIT_WORDS))
        self._ev_items = self._ev_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        for i in range(_EPOLL_WAIT_WORDS):
            self._ev_items[unsafe_offset=i] = 0

    def __deinit__(deinit self):
        """Release the cancel pipe and epoll set (never the polled fd) and
        consume the owned wait storage — Allocations have no automatic
        field deinit."""
        if self.cancel_r >= 0:
            fd_close(self.cancel_r)
        if self.cancel_w >= 0:
            fd_close(self.cancel_w)
        if self.epfd >= 0:
            fd_close(self.epfd)
        _mtx_dispose(self._mtx)
        dealloc(self._mtx_alloc^)
        dealloc(self._poll_alloc^)
        dealloc(self._ev_alloc^)

    def _wait_raw(mut self, timeout_ms: Int) -> Int32:
        """The shared wait: 1 = data ready, 0 = timeout, 2 = canceled,
        -1 = poll error. Non-raising and allocation-free so the Terminal's
        input thread (a foreign pthread) can call it; a negative timeout
        waits forever. EINTR retries, like poll_linux.go's EpollWait loop.
        """
        _mtx_lock(self._mtx)
        var stopped = self._canceled or self._closed
        _mtx_unlock(self._mtx)
        if stopped:
            return Int32(_WAIT_CANCELED)
        if IS_LINUX:
            while True:
                var n = external_call["epoll_wait", Int](
                    c_int(self.epfd),
                    self._ev_items,
                    c_int(_EPOLL_WAIT_EVENTS),
                    c_int(timeout_ms),
                )
                if n < 0:
                    if get_errno().value == EINTR:
                        continue
                    return Int32(_WAIT_ERROR)
                if n == 0:
                    return Int32(_WAIT_TIMEOUT)
                # Packed epoll_event: [events, data.u32 lo, data.u32 hi];
                # match the fd like poll_linux.go's switch on event.Fd
                # (an fd match wins even on EPOLLHUP — the following read
                # then reports EOF to the caller).
                var i = 0
                while i < n:
                    var base = i * 3
                    var data_lo = Int(self._ev_items[unsafe_offset=base + 1])
                    if data_lo == Int(self.fd):
                        return Int32(_WAIT_DATA)
                    if data_lo == Int(self.cancel_r):
                        return Int32(_WAIT_CANCELED)
                    i += 1
                return Int32(_WAIT_ERROR)
        else:
            while True:
                var rc = external_call["poll", Int](
                    self._poll_items, CUInt(2), c_int(timeout_ms)
                )
                if rc < 0:
                    if get_errno().value == EINTR:
                        continue
                    return Int32(_WAIT_ERROR)
                if rc == 0:
                    return Int32(_WAIT_TIMEOUT)
                var fd_revents = Int(self._poll_items[unsafe_offset=1] >> 16)
                var wake_revents = Int(self._poll_items[unsafe_offset=3] >> 16)
                if wake_revents != 0:
                    return Int32(_WAIT_CANCELED)
                if fd_revents != 0:
                    return Int32(_WAIT_DATA)
                return Int32(_WAIT_ERROR)

    def poll(mut self, timeout_ms: Int) raises -> Bool:
        """TERM-027 Poll(timeout): True when data is ready, False on
        timeout; a negative timeout waits forever. Raises ErrCanceled once
        the reader is canceled."""
        var st = Int(self._wait_raw(timeout_ms))
        if st == _WAIT_DATA:
            return True
        if st == _WAIT_TIMEOUT:
            return False
        if st == _WAIT_CANCELED:
            raise err_canceled()
        raise Error(_errno_str("poll wait"))

    def wait_outcome(mut self, timeout_ms: Int) -> Int32:
        """Public non-raising wait for the Terminal's input thread (a
        foreign pthread): the `_wait_raw` outcomes — 1 = data ready,
        0 = timeout, 2 = canceled, -1 = poll error. A negative timeout
        waits forever. No allocation, no raise, POD-only receiver state
        (safe from any thread; the concurrent-cancel test proves the
        shape)."""
        return self._wait_raw(timeout_ms)

    def read(mut self, dst: VoidPtr, max_bytes: Int) raises -> Int:
        """TERM-027 Read: one read(2) of up to `max_bytes` into `dst`
        (call poll first — this blocks like poll.go's Read). Returns n
        (0 = EOF); raises ErrCanceled once canceled, Error on read
        failure."""
        _mtx_lock(self._mtx)
        var stopped = self._canceled or self._closed
        _mtx_unlock(self._mtx)
        if stopped:
            raise err_canceled()
        var n = fd_read(self.fd, dst, max_bytes)
        if n < 0:
            # Prefer ErrCanceled when a concurrent Cancel closed in around
            # the read (poll_fallback.go's error-preference rule).
            _mtx_lock(self._mtx)
            var now_canceled = self._canceled or self._closed
            _mtx_unlock(self._mtx)
            if now_canceled:
                raise err_canceled()
            raise Error(_errno_str("read"))
        return n

    def read_bytes(mut self, max_bytes: Int) raises -> List[UInt8]:
        """Read into a fresh list (main-thread convenience over `read`;
        empty result = EOF)."""
        var buf = List[UInt8](capacity=max_bytes)
        for _ in range(max_bytes):
            buf.append(0)
        var n = 0
        if max_bytes > 0:
            var p = (
                Pointer(to=buf[0])
                .unsafe_origin_cast[MutUntrackedOrigin]()
                .unsafe_bitcast[I64]()
            )
            n = self.read(p, max_bytes)
        var out = List[UInt8](capacity=n)
        var i = 0
        while i < n:
            out.append(buf[i])
            i += 1
        return out^

    def cancel(mut self) -> Bool:
        """TERM-027 Cancel: wake any blocked poll/read through the cancel
        pipe. True when this call canceled an operation, False when
        already canceled or closed (the poll.go interface contract).
        Allocation-free: safe from any thread, including foreign pthreads
        (concurrent-cancel safety, TERM-029's rule for the fallback, holds
        here by the same mutex discipline)."""
        _mtx_lock(self._mtx)
        if self._canceled or self._closed:
            _mtx_unlock(self._mtx)
            return False
        self._canceled = True
        var cw = self.cancel_w
        _mtx_unlock(self._mtx)
        # poll_linux.go writes 'c' to the cancel pipe.
        if cw >= 0:
            _write_one_byte(cw, 99)
        return True

    def close(mut self):
        """TERM-027 Close: release the cancel pipe and (Linux) the epoll
        set; idempotent; never closes the polled input fd. Flattened (no
        nested mut-self calls): only leaf methods compile when invoked
        through a pointer."""
        _mtx_lock(self._mtx)
        if self._closed:
            _mtx_unlock(self._mtx)
            return
        self._closed = True
        var cr = self.cancel_r
        var cw = self.cancel_w
        var ep = self.epfd
        self.cancel_r = I32(-1)
        self.cancel_w = I32(-1)
        self.epfd = I32(-1)
        _mtx_unlock(self._mtx)
        if cr >= 0:
            fd_close(cr)
        if cw >= 0:
            fd_close(cw)
        if ep >= 0:
            fd_close(ep)

    def is_canceled(mut self) -> Bool:
        _mtx_lock(self._mtx)
        var v = self._canceled
        _mtx_unlock(self._mtx)
        return v

    def is_closed(mut self) -> Bool:
        _mtx_lock(self._mtx)
        var v = self._closed
        _mtx_unlock(self._mtx)
        return v

    def reset(mut self) raises:
        """Re-arm after close/cancel (Terminal Start-after-Stop, TERM-023:
        upstream builds a new reader; the pinned port refreshes the same
        object's machinery — fresh cancel pipe, fresh epoll set, cleared
        flag). A healthy armed reader is left alone. Flattened (no nested
        mut-self calls: only leaf methods compile when invoked through a
        pointer)."""
        _mtx_lock(self._mtx)
        var healthy = not self._closed and not self._canceled
        if not healthy:
            # Inline close(): disarm the fd machinery.
            if not self._closed:
                self._closed = True
            var cr = self.cancel_r
            var cw = self.cancel_w
            var ep = self.epfd
            self.cancel_r = I32(-1)
            self.cancel_w = I32(-1)
            self.epfd = I32(-1)
            _mtx_unlock(self._mtx)
            if cr >= 0:
                fd_close(cr)
            if cw >= 0:
                fd_close(cw)
            if ep >= 0:
                fd_close(ep)
            # Fresh cancel pipe + epoll set over the same input fd (a
            # method on a fully-constructed reader may raise freely —
            # only __init__ has the raising-before-storage rule).
            var (ncr, ncw, nep) = _open_reader_fds(self.fd)
            _mtx_lock(self._mtx)
            self._canceled = False
            self._closed = False
            self.cancel_r = ncr
            self.cancel_w = ncw
            self.epfd = nep
            self._poll_items[unsafe_offset=2] = UInt32(Int(ncr))
        _mtx_unlock(self._mtx)


# ---- FallbackReader (non-file sources; TERM-029) --------------------------
#
# The first draft of this reader used a pthread mutex + condvar over an
# in-memory List queue — the shape upstream's poll_fallback.go goroutines
# suggest. That design cannot survive this toolchain: a method call on a
# heap-owning struct from a foreign pthread (`fb[].cancel()` from the
# cancel thread) copies the receiver's List and touches tcmalloc off the
# Mojo runtime's threads, which aborts the process (verified: SIGSEGV /
# runtime abort in the W1.2 concurrency test). The W1.1 finding applies:
# cross-thread communication must be kernel-mediated. The fallback is
# therefore pipe-backed — `push` writes the bytes into a data pipe,
# waits block in poll(2) over [data pipe, cancel pipe], and `cancel` is
# a single non-allocating write(2) to the cancel pipe, safe from ANY
# thread by construction (no shared memory exists at all).
#
# Consequences vs upstream's unbounded channel: the queue is bounded by
# the pipe buffer (64 KiB on both targets), pushes are atomic only up to
# PIPE_BUF (512 bytes here — the same bound the Terminal's data pipe
# uses), and `close`/`cancel` are sticky through the kernel: after a
# cancel the cancel pipe stays readable, so every later poll/read raises
# ErrCanceled without needing a flag read that could race.


comptime FIONREAD = 0x4004667F if CompilationTarget.is_macos() else 0x541B

comptime _FB_POLLFD_WORDS = 4  # [data_r, events] [cancel_r, events]


def _pipe_bytes_available(fd: Int32) -> Int:
    """FIONREAD: bytes currently sitting in the pipe (test seam for
    `available`; the count is exact on pipes for both targets). The
    buffer is U16 words so the ioctl keeps the single process-wide
    U16-pointer declaration shape the winsize calls use."""
    var n = stack_allocation[2, U16]()
    var rc = external_call["ioctl", Int, num_fixed_args=2](
        c_int(fd), c_ulong(FIONREAD), n
    )
    if rc != 0:
        return 0
    return Int(n[unsafe_offset=0]) | Int(n[unsafe_offset=1]) << 16


struct FallbackReader:
    """poll_fallback.go port for non-file readers (TERM-029): a
    pipe-backed byte queue with blocking poll/read, safe under
    concurrent Cancel from any thread — the wake is a kernel pipe write,
    not shared memory (see the section note).

    PINNED: construct where it lives; never copy or move after
    construction (it owns live file descriptors; a copied struct would
    double-close them at deinit).
    """

    var data_r: Int32
    var data_w: Int32
    var cancel_r: Int32
    var cancel_w: Int32
    # Main-thread contract state only (the kernel pipe byte is the real,
    # race-free signal; these flags make Cancel/Close return values
    # idempotent for main-thread callers).
    var _canceled: Bool
    var _closed: Bool

    def __init__(out self) raises:
        var (dr, dw) = make_pipe_pair()
        var (cr, cw) = make_pipe_pair()
        self.data_r = dr
        self.data_w = dw
        self.cancel_r = cr
        self.cancel_w = cw
        self._canceled = False
        self._closed = False

    def __deinit__(deinit self):
        # Best-effort, ordered so a peer blocked on the data pipe is woken
        # by the cancel byte first: cancel, then the rest.
        if self.cancel_w >= 0:
            _write_one_byte(self.cancel_w, 99)
        if self.data_r >= 0:
            fd_close(self.data_r)
        if self.data_w >= 0:
            fd_close(self.data_w)
        if self.cancel_r >= 0:
            fd_close(self.cancel_r)
        if self.cancel_w >= 0:
            fd_close(self.cancel_w)

    def push(mut self, mut data: List[UInt8]) -> Bool:
        """Producer side: append bytes (upstream's underlying source
        delivering data). False once canceled/closed — bytes are dropped,
        like a write after Cancel. One write(2) per push (atomic up to
        PIPE_BUF, matching the Terminal's data-pipe bound)."""
        if self._canceled or self._closed:
            return False
        if len(data) == 0:
            return True
        var buf = stack_allocation[PIPE_BUF_BYTES, U8L]()
        var done = 0
        while done < len(data):
            var chunk = len(data) - done
            if chunk > PIPE_BUF_BYTES:
                chunk = PIPE_BUF_BYTES
            var i = 0
            while i < chunk:
                buf[unsafe_offset=i] = data[done + i]
                i += 1
            while True:
                var n = external_call["write", Int](c_int(self.data_w), buf, chunk)
                if n >= 0:
                    break
                if get_errno().value != EINTR:
                    return False
            done += chunk
        return True

    def available(mut self) -> Int:
        """Queued bytes ready to read (test seam; FIONREAD is exact on
        pipes)."""
        return _pipe_bytes_available(self.data_r)

    def _wait_raw(mut self, timeout_ms: Int) -> Int32:
        """The shared wait over [data_r, cancel_r] (stack pollfds — the
        reliable spelling): 1 = data ready, 0 = timeout, 2 = canceled,
        -1 = poll error. Non-raising and allocation-free, like
        PollReader._wait_raw, so any thread may wait."""
        var pfds = stack_allocation[_FB_POLLFD_WORDS, U32]()
        pfds[unsafe_offset=0] = UInt32(Int(self.data_r))
        pfds[unsafe_offset=1] = UInt32(POLLIN)
        pfds[unsafe_offset=2] = UInt32(Int(self.cancel_r))
        pfds[unsafe_offset=3] = UInt32(POLLIN)
        while True:
            var rc = external_call["poll", Int](pfds, CUInt(2), c_int(timeout_ms))
            if rc < 0:
                if get_errno().value == EINTR:
                    continue
                return Int32(_WAIT_ERROR)
            if rc == 0:
                return Int32(_WAIT_TIMEOUT)
            var data_revents = Int(pfds[unsafe_offset=1] >> 16)
            var wake_revents = Int(pfds[unsafe_offset=3] >> 16)
            if wake_revents != 0:
                return Int32(_WAIT_CANCELED)
            if data_revents != 0:
                return Int32(_WAIT_DATA)
            return Int32(_WAIT_ERROR)

    def poll(mut self, timeout_ms: Int) raises -> Bool:
        """TERM-027 Poll for the fallback: True when bytes are queued now
        or within `timeout_ms` (negative = forever), False on timeout;
        raises ErrCanceled once canceled (the cancel pipe stays readable
        after Cancel, so every later poll raises — no racy flag read)."""
        var st = Int(self._wait_raw(timeout_ms))
        if st == _WAIT_DATA:
            return True
        if st == _WAIT_TIMEOUT:
            return False
        if st == _WAIT_CANCELED:
            raise err_canceled()
        raise Error(_errno_str("poll wait"))

    def read(mut self, max_bytes: Int) raises -> List[UInt8]:
        """TERM-027 Read for the fallback: block until at least one byte
        is queued (a pipe's semantics — the source upstream blocks on),
        then return up to `max_bytes` of them; the remainder stays queued
        for the next read. Raises ErrCanceled once canceled (including a
        Cancel that lands mid-wait — the cancel pipe wakes the poll)."""
        if max_bytes <= 0:
            # Still honor a cancel: a zero-byte read on a canceled reader
            # raises like any other operation.
            var st0 = Int(self._wait_raw(0))
            if st0 == _WAIT_CANCELED:
                raise err_canceled()
            return List[UInt8]()
        var st = Int(self._wait_raw(-1))
        if st == _WAIT_CANCELED:
            raise err_canceled()
        if st != _WAIT_DATA:
            raise Error(_errno_str("poll wait"))
        var buf = stack_allocation[PIPE_BUF_BYTES, U8L]()
        var want = max_bytes if max_bytes < PIPE_BUF_BYTES else PIPE_BUF_BYTES
        var n = fd_read(self.data_r, buf.unsafe_bitcast[I64](), want)
        if n < 0:
            raise Error(_errno_str("read"))
        var out = List[UInt8](capacity=n)
        var i = 0
        while i < n:
            out.append(buf[unsafe_offset=i])
            i += 1
        return out^

    def cancel(mut self) -> Bool:
        """TERM-027/poll_fallback.go Cancel: wake every blocked
        poll/read. True when this call canceled the reader, False when
        already canceled or closed (the poll.go interface contract; the
        state lives in main-thread fields plus the kernel — the pipe byte
        is sticky either way, so a cancel racing itself can at worst make
        a repeat call return True spuriously, never lose the wake)."""
        if self._canceled or self._closed:
            return False
        self._canceled = True
        if self.cancel_w >= 0:
            _write_one_byte(self.cancel_w, 99)
        return True

    def close(mut self):
        """TERM-027 Close = Cancel (poll_fallback.go: Close cancels);
        idempotent."""
        if self._closed:
            return
        self._closed = True
        if self.cancel_w >= 0:
            _write_one_byte(self.cancel_w, 99)
