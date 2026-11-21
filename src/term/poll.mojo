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
  sources: an in-memory byte queue with blocking `poll`/`read`, guarded by
  a pthread mutex + condvar so a concurrent `Cancel` is always safe.
  Upstream wraps any `io.Reader` with a peek goroutine; Mojo foreign
  pthreads cannot own reader closures (W0.2 finding), so the port models
  the buffered source directly — producers `push`, consumers `poll`/`read`
  — which is the shape upstream's own tests exercise (pipes/buffers).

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

- The pthread mutex/cond primitives are private duplicates of the
  W0.2-proven shapes in `tui.term.terminal` (each module owns its thread
  entry points and primitives; consolidation is a follow-up).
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

from std.ffi import external_call, c_int, get_errno
from std.memory import Allocation, alloc, dealloc, Layout, stack_allocation
from std.sys import CompilationTarget

from tui.term.ffi import (
    CUInt,
    EINTR,
    I32,
    I64,
    NULL,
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


# ---- pthread primitives (W0.2-proven shapes; private to this module) ----


comptime MUTEX_BYTES = 128
comptime COND_BYTES = 128


struct _Mutex:
    """A `pthread_mutex_t` as opaque inline storage; pinned where created."""

    var _bytes: List[UInt8]

    def __init__(out self):
        self._bytes = List[UInt8](capacity=MUTEX_BYTES)
        for _ in range(MUTEX_BYTES):
            self._bytes.append(0)
        _ = external_call["pthread_mutex_init", c_int](self._ptr(), NULL)

    def _ptr(mut self) -> OptPtr:
        return (
            Pointer(to=self._bytes[0])
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )

    def lock(mut self):
        _ = external_call["pthread_mutex_lock", c_int](self._ptr())

    def unlock(mut self):
        _ = external_call["pthread_mutex_unlock", c_int](self._ptr())


struct _Cond:
    """A `pthread_cond_t` as opaque inline storage; pinned where created."""

    var _bytes: List[UInt8]

    def __init__(out self):
        self._bytes = List[UInt8](capacity=COND_BYTES)
        for _ in range(COND_BYTES):
            self._bytes.append(0)
        _ = external_call["pthread_cond_init", c_int](self._ptr(), NULL)

    def _ptr(mut self) -> OptPtr:
        return (
            Pointer(to=self._bytes[0])
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )

    def wait(mut self, mut mutex: _Mutex):
        """Block until signaled; `mutex` must be locked by the caller."""
        _ = external_call["pthread_cond_wait", c_int](self._ptr(), mutex._ptr())

    def wait_timeout(mut self, mut mutex: _Mutex, timeout_ms: Int):
        """Bounded wait; returns on timeout, signal or spurious wake.

        The absolute deadline is computed from gettimeofday (Darwin's
        default condvar attributes interpret pthread_cond_timedwait
        against the realtime clock, and clock_gettime's clockid_t argument
        is 64-bit on Darwin while passing a 32-bit 0 fails) — the same
        audited dance as the W0.2 spike's RawCond.wait_timeout.
        """
        comptime I32L = Scalar[DType.int32]
        # struct timespec: tv_sec (I64) then tv_nsec (I64). stack_allocation
        # is uninitialized, so BOTH words must be written — a 4-byte
        # tv_usec-style store into tv_nsec leaves garbage in the upper half
        # and the wait never times out.
        var ts = stack_allocation[2, I64]()
        _ = external_call["gettimeofday", Int](ts, OptPtr(None))
        var t32 = ts.unsafe_bitcast[I32L]()
        var sec = ts[unsafe_offset=0]
        var usec = Int(t32[unsafe_offset=2])
        var total_us = usec + timeout_ms * 1000
        ts[unsafe_offset=0] = sec + I64(total_us // 1_000_000)
        ts[unsafe_offset=1] = I64((total_us % 1_000_000) * 1000)
        _ = external_call["pthread_cond_timedwait", Int](
            self._ptr(), mutex._ptr(), ts
        )

    def signal(mut self):
        _ = external_call["pthread_cond_signal", c_int](self._ptr())


def _write_one_byte(fd: Int32, value: UInt8):
    """One write(2) of a single byte without allocating (Cancel runs on
    the caller's thread, including foreign pthreads in tests). The stack
    pointer is passed directly, like _Cond.wait_timeout's timespec."""
    var b = stack_allocation[1, U8]()
    b[unsafe_offset=0] = value
    while True:
        var n = external_call["write", Int](c_int(fd), b, 1)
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


# ---- PollReader (fd-based: epoll on Linux, poll(2) elsewhere) ------------


comptime _POLLFD_WORDS = 4    # [fd, events] [cancel_r, events]
comptime _EPOLL_CTL_WORDS = 3     # one packed epoll_event for epoll_ctl
comptime _EPOLL_WAIT_EVENTS = 2   # input fd + cancel pipe
comptime _EPOLL_WAIT_WORDS = _EPOLL_WAIT_EVENTS * 3

# _wait_raw outcomes.
comptime _WAIT_ERROR = -1
comptime _WAIT_TIMEOUT = 0
comptime _WAIT_DATA = 1
comptime _WAIT_CANCELED = 2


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
    var _lock: _Mutex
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
        self._lock = _Mutex()
        comptime U32L = Scalar[DType.uint32]
        self._poll_alloc = alloc(Layout[U32L](count=_POLLFD_WORDS))
        self._poll_items = (
            self._poll_alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
        )
        self._poll_items[unsafe_offset=0] = UInt32(Int(fd))
        self._poll_items[unsafe_offset=1] = UInt32(POLLIN)
        self._poll_items[unsafe_offset=2] = UInt32(Int(cr))
        self._poll_items[unsafe_offset=3] = UInt32(POLLIN)
        self._ev_alloc = alloc(Layout[U32L](count=_EPOLL_WAIT_WORDS))
        self._ev_items = (
            self._ev_alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
        )
        for i in range(_EPOLL_WAIT_WORDS):
            self._ev_items[unsafe_offset=i] = 0

    def __deinit__(deinit self):
        """Release the cancel pipe and epoll set (never the polled fd) and
        consume the owned wait storage — Allocations have no automatic
        field deinit, unlike the List-backed mutex."""
        if self.cancel_r >= 0:
            fd_close(self.cancel_r)
        if self.cancel_w >= 0:
            fd_close(self.cancel_w)
        if self.epfd >= 0:
            fd_close(self.epfd)
        dealloc(self._poll_alloc^)
        dealloc(self._ev_alloc^)

    def _disarm(mut self):
        """Close and forget the cancel pipe + epoll set (best-effort,
        non-raising so close() stays non-raising)."""
        self._lock.lock()
        var cr = self.cancel_r
        var cw = self.cancel_w
        var ep = self.epfd
        self.cancel_r = I32(-1)
        self.cancel_w = I32(-1)
        self.epfd = I32(-1)
        self._lock.unlock()
        if cr >= 0:
            fd_close(cr)
        if cw >= 0:
            fd_close(cw)
        if ep >= 0:
            fd_close(ep)

    def _wait_raw(mut self, timeout_ms: Int) -> Int32:
        """The shared wait: 1 = data ready, 0 = timeout, 2 = canceled,
        -1 = poll error. Non-raising and allocation-free so the Terminal's
        input thread (a foreign pthread) can call it; a negative timeout
        waits forever. EINTR retries, like poll_linux.go's EpollWait loop.
        """
        self._lock.lock()
        var stopped = self._canceled or self._closed
        self._lock.unlock()
        if stopped:
            return Int32(_WAIT_CANCELED)
        if IS_LINUX:
            while True:
                var n = external_call["epoll_wait", Int](
                    c_int(self.epfd), self._ev_items, c_int(_EPOLL_WAIT_EVENTS),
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

    def read(mut self, dst: VoidPtr, max_bytes: Int) raises -> Int:
        """TERM-027 Read: one read(2) of up to `max_bytes` into `dst`
        (call poll first — this blocks like poll.go's Read). Returns n
        (0 = EOF); raises ErrCanceled once canceled, Error on read
        failure."""
        self._lock.lock()
        var stopped = self._canceled or self._closed
        self._lock.unlock()
        if stopped:
            raise err_canceled()
        var n = fd_read(self.fd, dst, max_bytes)
        if n < 0:
            # Prefer ErrCanceled when a concurrent Cancel closed in around
            # the read (poll_fallback.go's error-preference rule).
            self._lock.lock()
            var now_canceled = self._canceled or self._closed
            self._lock.unlock()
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
        self._lock.lock()
        if self._canceled or self._closed:
            self._lock.unlock()
            return False
        self._canceled = True
        var cw = self.cancel_w
        self._lock.unlock()
        # poll_linux.go writes 'c' to the cancel pipe.
        if cw >= 0:
            _write_one_byte(cw, 99)
        return True

    def close(mut self):
        """TERM-027 Close: release the cancel pipe and (Linux) the epoll
        set; idempotent; never closes the polled input fd."""
        self._lock.lock()
        if self._closed:
            self._lock.unlock()
            return
        self._closed = True
        self._lock.unlock()
        self._disarm()

    def is_canceled(mut self) -> Bool:
        self._lock.lock()
        var v = self._canceled
        self._lock.unlock()
        return v

    def is_closed(mut self) -> Bool:
        self._lock.lock()
        var v = self._closed
        self._lock.unlock()
        return v

    def reset(mut self) raises:
        """Re-arm after close/cancel (Terminal Start-after-Stop, TERM-023:
        upstream builds a new reader; the pinned port refreshes the same
        object's machinery — fresh cancel pipe, fresh epoll set, cleared
        flag). A healthy armed reader is left alone."""
        self._lock.lock()
        var healthy = not self._closed and not self._canceled
        self._lock.unlock()
        if healthy:
            return
        self.close()
        self._lock.lock()
        self._canceled = False
        self._closed = False
        self._lock.unlock()
        # Fresh cancel pipe + epoll set over the same input fd (a method
        # on a fully-constructed reader may raise freely — only __init__
        # has the raising-before-storage ordering rule).
        var (cr, cw, ep) = _open_reader_fds(self.fd)
        self._lock.lock()
        self.cancel_r = cr
        self.cancel_w = cw
        self.epfd = ep
        self._lock.unlock()
        self._poll_items[unsafe_offset=2] = UInt32(Int(cr))


# ---- FallbackReader (non-file sources; TERM-029) --------------------------


struct FallbackReader:
    """poll_fallback.go port for non-file readers (TERM-029): an
    in-memory byte queue with blocking poll/read, safe under concurrent
    Cancel (mutex + condvar; Cancel signals every waiter).

    PINNED: construct where it lives; never copy or move after
    construction.
    """

    var _lock: _Mutex
    var _cond: _Cond
    var _queue: List[UInt8]
    var _head: Int
    var _canceled: Bool
    var _closed: Bool

    def __init__(out self):
        self._lock = _Mutex()
        self._cond = _Cond()
        self._queue = List[UInt8](capacity=64)
        self._head = 0
        self._canceled = False
        self._closed = False

    def _stopped(mut self) -> Bool:
        return self._canceled or self._closed

    def push(mut self, mut data: List[UInt8]) -> Bool:
        """Producer side: append bytes (upstream's underlying source
        delivering data). False once canceled/closed — bytes are dropped,
        like a write after Cancel."""
        self._lock.lock()
        if self._stopped():
            self._lock.unlock()
            return False
        for x in data:
            self._queue.append(x)
        self._lock.unlock()
        self._cond.signal()
        return True

    def available(mut self) -> Int:
        """Queued bytes ready to read (test seam)."""
        self._lock.lock()
        var n = len(self._queue) - self._head
        self._lock.unlock()
        return n

    def poll(mut self, timeout_ms: Int) raises -> Bool:
        """TERM-027 Poll for the fallback: True when bytes are queued now
        or within `timeout_ms` (negative = forever), False on timeout;
        raises ErrCanceled once canceled (poll_fallback.go returns
        ErrCanceled from both channels)."""
        self._lock.lock()
        if self._stopped():
            self._lock.unlock()
            raise err_canceled()
        var deadline = now_ms() + timeout_ms if timeout_ms > 0 else 0
        while self._head == len(self._queue):
            if self._stopped():
                self._lock.unlock()
                raise err_canceled()
            if timeout_ms == 0:
                self._lock.unlock()
                return False
            if timeout_ms > 0:
                var remaining = deadline - now_ms()
                if remaining <= 0:
                    self._lock.unlock()
                    return False
                self._cond.wait_timeout(self._lock, remaining)
            else:
                self._cond.wait(self._lock)
        self._lock.unlock()
        return True

    def read(mut self, max_bytes: Int) raises -> List[UInt8]:
        """TERM-027 Read for the fallback: block until at least one byte
        is queued (a pipe's semantics — the source upstream blocks on),
        then return up to `max_bytes` of them. Raises ErrCanceled once
        canceled (including a Cancel that lands mid-wait)."""
        self._lock.lock()
        if self._stopped():
            self._lock.unlock()
            raise err_canceled()
        if max_bytes <= 0:
            self._lock.unlock()
            return List[UInt8]()
        while self._head == len(self._queue):
            if self._stopped():
                self._lock.unlock()
                raise err_canceled()
            self._cond.wait(self._lock)
        var avail = len(self._queue) - self._head
        var n = avail if avail < max_bytes else max_bytes
        var out = List[UInt8](capacity=n)
        var i = 0
        while i < n:
            out.append(self._queue[self._head + i])
            i += 1
        self._head += n
        if self._head == len(self._queue):
            # Queue fully consumed: reset the storage so it cannot grow
            # without bound across a long session.
            self._queue = List[UInt8](capacity=64)
            self._head = 0
        self._lock.unlock()
        return out^

    def cancel(mut self) -> Bool:
        """TERM-027/poll_fallback.go Cancel: True the first time, False
        after; wakes every blocked poll/read through the condvar."""
        self._lock.lock()
        if self._canceled:
            self._lock.unlock()
            return False
        self._canceled = True
        self._lock.unlock()
        self._cond.signal()
        return True

    def close(mut self):
        """TERM-027 Close = Cancel (poll_fallback.go: Close cancels);
        idempotent."""
        self._lock.lock()
        if self._closed:
            self._lock.unlock()
            return
        self._closed = True
        self._lock.unlock()
        self._cond.signal()
