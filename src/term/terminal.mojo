"""tui.term.terminal: terminal lifecycle and event loop (task W1.1,
spec 00 §4.2; port of ultraviolet terminal.go under decisions D4/D7).

One `Terminal` owns a `Console`, a `TerminalScreen` (the W1.1 slice),
and two threads, mirroring upstream's goroutines (README D4):

- an **input thread** that polls [console.in_fd, wake pipe] and hands each
  read's bytes to the main side as a private copy in a preallocated pool
  slot (TERM-020: the read buffer is never aliased across reads). The
  poll+wake-pipe loop here is the minimal seed of the cancelable reader;
  W1.2 (00 §4.3) formalizes it into a full pollReader with Cancel/Close.
- a **winch thread** that watches for resize: it sleeps on a 50 ms poll
  and re-emits WindowSize/PixelSize whenever the winsize changed, like
  upstream's winch goroutine (TERM-016). Upstream is woken by the
  SIGWINCH signal; Mojo cannot install stateful C signal handlers (W0.2
  finding) and POSIX sigwait is unusable here (Darwin does not wake
  sigwait for thread-directed signals, and process-directed signals are
  consumed by the Mojo runtime's pre-existing, unblocked threads before
  they can pend), so the port watches the size on the same 50 ms cadence
  mojotui uses. See docs/decisions/w1-1-console-lifecycle.md.

Lifecycle (Start/Stop/poll/SendEvent) follows terminal.go:
- `start` enters raw mode first and wraps a failure (TERM-014), emits the
  initial size events only for non-zero dimensions (TERM-015), writes the
  screen Restore sequence plus the DECRQM 2027 query and flushes
  (TERM-017), and `start` after `stop` resumes with fresh threads and
  re-raw (TERM-023).
- `poll_event` drains input chunks into a private accumulation buffer
  (copy, TERM-020), applies the escape timeout (bytes that do not yet form
  a complete event are kept until the deadline, then flushed as expired —
  TERM-021; the actual decoding of expired/incomplete sequences is the
  W1.3 decoder seam), and returns queued events.
- `stop` is idempotent and safe before `start` (TERM-022): it wakes and
  joins both threads (no use of freed state — TERM-024), writes Reset,
  flushes, and restores the console even when the flush fails. `send_event`
  never blocks and drops after stop (TERM-025).
- `handle_event` negotiates Unicode core mode 2027 (TERM-018) and is the
  hook the W1.3 decoder will call before forwarding events.
- D7: `__deinit__` restores the console on every exit path (including
  unwinding through an error), best-effort; abort() cannot be caught.

Pinning: a Terminal holds live pthread objects and shared queues, so it
must be constructed where it lives and never copied or moved afterwards
(same rule as the W0.2 spike queues). The thread entry points and their
`pthread_create` call sites live together in this module (W0.2
cross-module spawn rule), and the threads only touch preallocated storage
(no allocation on foreign pthreads — W0.2 finding).
"""

from std.ffi import external_call, c_int
from std.memory import stack_allocation
from std.time import sleep

from tui.term.console import Console, Environ, Winsize, I32, I64, OptPtr, NULL
from tui.term.events import (
    MODE_RESET,
    MODE_UNICODE_CORE,
    Event,
    ModeReport,
    PixelSize,
    WindowSize,
    mode_setting_is_set,
)
from tui.term.screen import TerminalScreen
from std.ffi import get_errno
from std.memory import Allocation, alloc, dealloc, Layout

from tui.term.ffi import (
    CUInt,
    EAGAIN,
    EINTR,
    TIOCGWINSZ,
    c_int,
    fd_read,
    fd_write_slice,
    join_thread,
    make_pipe_pair,
    now_ms,
    try_winsize,
)


comptime DEFAULT_BUFFER_SIZE = 4096
comptime DEFAULT_EVENT_TIMEOUT_MS = 100

# Preallocated ring capacities (bounded; drops are visible to callers).
comptime EVENT_RING_CAPACITY = 1024
comptime CHUNK_RING_CAPACITY = 64
comptime POOL_SLOTS = 16

comptime U8 = Scalar[DType.uint8]
comptime U16 = Scalar[DType.uint16]
comptime U32 = Scalar[DType.uint32]

comptime MUTEX_BYTES = 128
comptime COND_BYTES = 128


@fieldwise_init
struct TerminalOptions(Copyable, Movable):
    """terminal.go Options + DefaultOptions (TERM-013)."""

    var buffer_size: Int
    var event_timeout_ms: Int
    var lookup_keys: Bool
    var use_terminfo_keys: Bool


def default_terminal_options() -> TerminalOptions:
    """TERM-013: 4096-byte buffer, 100 ms escape timeout, lookup table on,
    terminfo keys off."""
    return TerminalOptions(
        buffer_size=DEFAULT_BUFFER_SIZE,
        event_timeout_ms=DEFAULT_EVENT_TIMEOUT_MS,
        lookup_keys=True,
        use_terminfo_keys=False,
    )


def normalized_terminal_options(var opts: TerminalOptions) -> TerminalOptions:
    """TERM-013: zero/negative values fall back to the defaults."""
    if opts.buffer_size <= 0:
        opts.buffer_size = DEFAULT_BUFFER_SIZE
    if opts.event_timeout_ms <= 0:
        opts.event_timeout_ms = DEFAULT_EVENT_TIMEOUT_MS
    return opts^


# ---- minimal pthread primitives (W0.2-proven shapes) --------------------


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
        default condvar attributes interpret pthread_cond_timedwait against
        the realtime clock, and clock_gettime's clockid_t argument is 64-bit
        on Darwin while passing a 32-bit 0 fails) — the same audited dance
        as the W0.2 spike's RawCond.wait_timeout.
        """
        comptime I32 = Scalar[DType.int32]
        # struct timespec: tv_sec (I64) then tv_nsec (I64). stack_allocation
        # is uninitialized, so BOTH words must be written — a 4-byte
        # tv_usec-style store into tv_nsec leaves garbage in the upper half
        # and the wait never times out.
        var ts = stack_allocation[2, I64]()
        _ = external_call["gettimeofday", Int](ts, OptPtr(None))
        var t32 = ts.unsafe_bitcast[I32]()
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


# ---- POD ring queues (no allocation on push/pop) -------------------------
#
# Concrete (non-generic) element types: Mojo cannot prove a generic
# List[Optional[T]] field is Deinitable (same W0.2 finding that made the
# spike's queue use raw word storage), so the two rings are written out
# concretely instead of sharing one generic body.


comptime _CHUNK_BYTES = 8


struct _ChunkRing:
    """Bounded ring of _Chunk over storage allocated once at creation."""

    var _lock: _Mutex
    var _cond: _Cond
    var _slots: List[Optional[_Chunk]]
    var _head: Int
    var _count: Int
    var _closed: Bool

    def __init__(out self, capacity: Int):
        self._lock = _Mutex()
        self._cond = _Cond()
        self._slots = List[Optional[_Chunk]](capacity=capacity)
        for _ in range(capacity):
            self._slots.append(Optional[_Chunk](None))
        self._head = 0
        self._count = 0
        self._closed = False

    def push(mut self, var item: _Chunk) -> Bool:
        """Queue one chunk; False (dropped) when full or closed."""
        self._lock.lock()
        if self._closed or self._count == len(self._slots):
            self._lock.unlock()
            return False
        var idx = (self._head + self._count) % len(self._slots)
        self._slots[idx] = Optional[_Chunk](item^)
        self._count += 1
        self._lock.unlock()
        self._cond.signal()
        return True

    def pop_now(mut self) -> Optional[_Chunk]:
        self._lock.lock()
        if self._count == 0:
            self._lock.unlock()
            return Optional[_Chunk](None)
        var idx = self._head
        self._head = (self._head + 1) % len(self._slots)
        self._count -= 1
        var item = self._slots[idx].take()
        self._slots[idx] = Optional[_Chunk](None)
        self._lock.unlock()
        return Optional[_Chunk](item^)

    def close(mut self):
        self._lock.lock()
        self._closed = True
        self._lock.unlock()

    def reopen(mut self):
        self._lock.lock()
        self._closed = False
        self._lock.unlock()


struct _EventRing:
    """Bounded ring of Event over storage allocated once at creation."""

    var _lock: _Mutex
    var _cond: _Cond
    var _slots: List[Optional[Event]]
    var _head: Int
    var _count: Int
    var _closed: Bool
    def __init__(out self, capacity: Int):
        self._lock = _Mutex()
        self._cond = _Cond()
        self._slots = List[Optional[Event]](capacity=capacity)
        for _ in range(capacity):
            self._slots.append(Optional[Event](None))
        self._head = 0
        self._count = 0
        self._closed = False

    def push(mut self, var item: Event) -> Bool:
        """Queue one event; False (dropped) when full or closed — SendEvent
        never blocks (TERM-025)."""
        self._lock.lock()
        if self._closed or self._count == len(self._slots):
            self._lock.unlock()
            return False
        var idx = (self._head + self._count) % len(self._slots)
        self._slots[idx] = Optional[Event](item^)
        self._count += 1
        self._lock.unlock()
        self._cond.signal()
        return True

    def pop_now(mut self) -> Optional[Event]:
        self._lock.lock()
        if self._count == 0:
            self._lock.unlock()
            return Optional[Event](None)
        var idx = self._head
        self._head = (self._head + 1) % len(self._slots)
        self._count -= 1
        var item = self._slots[idx].take()
        self._slots[idx] = Optional[Event](None)
        self._lock.unlock()
        return Optional[Event](item^)

    def pop_wait(mut self, timeout_ms: Int) -> Optional[Event]:
        """Pop one event, waiting up to `timeout_ms` for the first one
        (<=0: no wait)."""
        self._lock.lock()
        var deadline = now_ms() + timeout_ms if timeout_ms > 0 else now_ms()
        while self._count == 0 and not self._closed and timeout_ms > 0:
            var remaining = deadline - now_ms()
            if remaining <= 0:
                break
            self._cond.wait_timeout(self._lock, remaining)
        if self._count == 0:
            self._lock.unlock()
            return Optional[Event](None)
        var idx = self._head
        self._head = (self._head + 1) % len(self._slots)
        self._count -= 1
        var item = self._slots[idx].take()
        self._slots[idx] = Optional[Event](None)
        self._lock.unlock()
        return Optional[Event](item^)

    def close(mut self):
        self._lock.lock()
        self._closed = True
        self._lock.unlock()

    def reopen(mut self):
        self._lock.lock()
        self._closed = False
        self._lock.unlock()


@fieldwise_init
struct _Chunk(Copyable, Movable):
    """One read's bytes: pool slot index + length (POD, no allocation)."""

    var slot: Int32
    var n: Int32


# ---- shared state for the threads ---------------------------------------


struct _TermShared:
    """Everything the two threads touch, preallocated once (no allocation
    on foreign threads). Owned and pinned by one Terminal.

    Thread-touched byte/word storage is held as raw pointers over
    `Allocation`s (the W0.2 queue design): `Pointer(to=list_element)`
    binds to a *temporary*, which once made the input thread poll fd 0
    forever — element pointers must come from owned allocations.
    """

    var in_fd: Int32
    var out_fd: Int32
    var wake_r: Int32
    var wake_w: Int32
    var buffer_size: Int32

    var done: Int32

    var read_alloc: Allocation[U8]
    var read_buf: Pointer[mut=True, U8, MutUntrackedOrigin]
    var pool_alloc: Allocation[U8]
    var pool: Pointer[mut=True, U8, MutUntrackedOrigin]
    var free_stack: List[Int32]
    var free_top: Int32
    var pool_lock: _Mutex
    var chunks: _ChunkRing

    var events: _EventRing

    # Input-thread pollfds: [in_fd, wake_r] packed as fd + events|revents.
    var poll_alloc: Allocation[U32]
    var poll_items: Pointer[mut=True, U32, MutUntrackedOrigin]
    # Winch-thread pollfds: [wake_r] only (the size watcher times out).
    var wake_alloc: Allocation[U32]
    var wake_items: Pointer[mut=True, U32, MutUntrackedOrigin]
    var ws_alloc: Allocation[U16]
    var ws_buf: Pointer[mut=True, U16, MutUntrackedOrigin]
    # Last observed winsize (the watcher's change baseline).
    var last_row: Int32
    var last_col: Int32
    var last_xpixel: Int32
    var last_ypixel: Int32
    # The size watcher publishes changes through these plain Int32 fields
    # and the `resize_dirty` flag: cross-thread ring pushes from the
    # watcher thread proved unreliable (see the module docstring), while
    # plain field writes through the shared pointer are solid. The main
    # thread turns a dirty flag into the actual events.
    var cur_row: Int32
    var cur_col: Int32
    var cur_xpixel: Int32
    var cur_ypixel: Int32
    var resize_dirty: Int32

    def __init__(
        out self, in_fd: Int32, out_fd: Int32, wake_r: Int32, wake_w: Int32, buffer_size: Int
    ):
        self.in_fd = in_fd
        self.out_fd = out_fd
        self.wake_r = wake_r
        self.wake_w = wake_w
        self.buffer_size = I32(buffer_size)
        self.done = 0
        comptime U8L = Scalar[DType.uint8]
        comptime U16L = Scalar[DType.uint16]
        comptime U32L = Scalar[DType.uint32]
        self.read_alloc = alloc(Layout[U8L](count=buffer_size))
        self.read_buf = self.read_alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[U8]()
        self.pool_alloc = alloc(Layout[U8L](count=POOL_SLOTS * buffer_size))
        self.pool = self.pool_alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[U8]()
        self.free_stack = List[Int32](capacity=POOL_SLOTS)
        for i in range(POOL_SLOTS):
            self.free_stack.append(I32(POOL_SLOTS - 1 - i))
        self.free_top = POOL_SLOTS
        self.pool_lock = _Mutex()
        self.chunks = _ChunkRing(CHUNK_RING_CAPACITY)
        self.events = _EventRing(EVENT_RING_CAPACITY)
        # Four packed pollfd words: fd, events(POLLIN), fd, events.
        self.poll_alloc = alloc(Layout[U32L](count=4))
        self.poll_items = self.poll_alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
        self.poll_items[unsafe_offset=0] = 0
        self.poll_items[unsafe_offset=1] = 1
        self.poll_items[unsafe_offset=2] = 0
        self.poll_items[unsafe_offset=3] = 1
        # Two packed pollfd words for the size watcher.
        self.wake_alloc = alloc(Layout[U32L](count=2))
        self.wake_items = self.wake_alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
        self.wake_items[unsafe_offset=0] = 0
        self.wake_items[unsafe_offset=1] = 1
        self.ws_alloc = alloc(Layout[U16L](count=4))
        self.ws_buf = self.ws_alloc.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
        for i in range(4):
            self.ws_buf[unsafe_offset=i] = 0
        self.last_row = -1
        self.last_col = -1
        self.last_xpixel = -1
        self.last_ypixel = -1
        self.cur_row = -1
        self.cur_col = -1
        self.cur_xpixel = -1
        self.cur_ypixel = -1
        self.resize_dirty = 0

    def __deinit__(deinit self):
        """Release the raw allocations. Runs only when the owning Terminal
        dies, after its __deinit__ has stopped and joined both threads."""
        dealloc(self.read_alloc^)
        dealloc(self.pool_alloc^)
        dealloc(self.poll_alloc^)
        dealloc(self.wake_alloc^)
        dealloc(self.ws_alloc^)

    def _alloc_slot(mut self) -> Int32:
        """Take a free pool slot (-1 when the pool is exhausted)."""
        self.pool_lock.lock()
        if self.free_top == 0:
            self.pool_lock.unlock()
            return Int32(-1)
        self.free_top -= 1
        var slot = self.free_stack[self.free_top]
        self.pool_lock.unlock()
        return slot

    def _free_slot(mut self, slot: Int32):
        self.pool_lock.lock()
        if Int(self.free_top) < len(self.free_stack):
            self.free_stack[self.free_top] = slot
            self.free_top += 1
        self.pool_lock.unlock()


# ---- thread bodies (same module as their pthread_create call sites) ----


def _send_winsize(sh: Pointer[mut=True, _TermShared, MutUntrackedOrigin]):
    """Re-query the size and queue WindowSize/PixelSize exactly like
    upstream's sendWinsize (TERM-015/016): cells only when both dimensions
    are positive, pixels only when both pixel dimensions are positive.
    Runs on the winch thread, so it touches only preallocated storage
    (W0.2: foreign pthreads must not allocate)."""
    var wsp = sh[].ws_buf
    var rc = external_call["ioctl", Int, num_fixed_args=2](
        c_int(sh[].in_fd), TIOCGWINSZ, wsp
    )
    if rc != 0:
        rc = external_call["ioctl", Int, num_fixed_args=2](
            c_int(sh[].out_fd), TIOCGWINSZ, wsp
        )
    if rc != 0:
        return
    var row = Int(wsp[unsafe_offset=0])
    var col = Int(wsp[unsafe_offset=1])
    var xp = Int(wsp[unsafe_offset=2])
    var yp = Int(wsp[unsafe_offset=3])
    if col > 0 and row > 0:
        _ = sh[].events.push(
            Event(WindowSize(width=col, height=row))
        )
    if xp > 0 and yp > 0:
        _ = sh[].events.push(
            Event(PixelSize(width=xp, height=yp))
        )


def _input_thread(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    """Input loop: poll [in_fd, wake pipe]; on input, read into the shared
    read buffer and hand the event side a private copy in a pool slot
    (TERM-020). Exits when woken (stop) or at a real EOF/error — a
    spurious wakeup (poll ready, read EAGAIN) just polls again. Touches
    only preallocated storage: foreign pthreads must not allocate (W0.2)."""
    var sh = arg.unsafe_bitcast[_TermShared]()
    var readp = sh[].read_buf
    var itemp = sh[].poll_items
    # Fill in the pollfds: [in_fd, wake_r].
    itemp[unsafe_offset=0] = UInt32(Int(sh[].in_fd))
    itemp[unsafe_offset=2] = UInt32(Int(sh[].wake_r))
    while True:
        # poll(2) over the two packed pollfds (in_fd, wake pipe), forever.
        var rc = external_call["poll", Int](itemp, CUInt(2), c_int(-1))
        if rc < 0:
            if get_errno().value == EINTR:
                continue
            return arg
        var fd_ready = (itemp[unsafe_offset=1] >> 16 & 1) != 0
        var wake_ready = (itemp[unsafe_offset=3] >> 16 & 1) != 0
        if wake_ready or sh[].done != 0:
            return arg
        if not fd_ready:
            continue
        var n = fd_read(
            sh[].in_fd, readp.unsafe_bitcast[I64](), Int(sh[].buffer_size)
        )
        if n <= 0:
            # EAGAIN: the pty reported readable but has no data yet
            # (spurious wakeup) — poll again instead of dying.
            if get_errno().value == EAGAIN:
                continue
            return arg
        var slot = sh[]._alloc_slot()
        if slot < 0:
            continue  # pool exhausted: this bounded design drops the read
        var base = Int(slot) * Int(sh[].buffer_size)
        var poolp = sh[].pool
        var i = 0
        while i < n:
            poolp[unsafe_offset=base + i] = readp[unsafe_offset=i]
            i += 1
        if not sh[].chunks.push(_Chunk(slot=slot, n=I32(n))):
            sh[]._free_slot(slot)  # chunk ring full: drop


def _winch_thread(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    """Resize watcher (TERM-016): poll the wake pipe with a 50 ms timeout;
    each wake, re-query the winsize and emit WindowSize/PixelSize whenever
    it changed. The first observation is only a baseline (start() already
    emitted the initial size). Touches only preallocated storage (W0.2:
    foreign pthreads must not allocate)."""
    var sh = arg.unsafe_bitcast[_TermShared]()
    var wakep = sh[].wake_items
    var wsp = sh[].ws_buf
    # The size baseline was captured by start() before this thread was
    # spawned, so the first change the watcher sees is a real resize.
    while True:
        var prc = external_call["poll", Int](wakep, CUInt(1), c_int(50))
        if prc < 0:
            if get_errno().value == EINTR:
                continue
            return arg
        if sh[].done != 0:
            return arg
        # prc > 0 with done == 0 is a spurious wake; prc == 0 is the 50 ms
        # tick. Either way: re-query and publish a change through the
        # plain shared fields + `resize_dirty`; the main thread's
        # poll_event turns the flag into WindowSize/PixelSize events
        # (cross-thread ring pushes from this thread proved unreliable —
        # see the module docstring — while plain field writes are solid).
        var qrc = external_call["ioctl", Int, num_fixed_args=2](
            c_int(sh[].in_fd), TIOCGWINSZ, wsp
        )
        if qrc != 0:
            continue
        var row = Int(wsp[unsafe_offset=0])
        var col = Int(wsp[unsafe_offset=1])
        var xp = Int(wsp[unsafe_offset=2])
        var yp = Int(wsp[unsafe_offset=3])
        if (
            row != Int(sh[].last_row)
            or col != Int(sh[].last_col)
            or xp != Int(sh[].last_xpixel)
            or yp != Int(sh[].last_ypixel)
        ):
            sh[].cur_row = I32(row)
            sh[].cur_col = I32(col)
            sh[].cur_xpixel = I32(xp)
            sh[].cur_ypixel = I32(yp)
            sh[].resize_dirty = 1
            sh[].last_row = I32(row)
            sh[].last_col = I32(col)
            sh[].last_xpixel = I32(xp)
            sh[].last_ypixel = I32(yp)


def _spawn_input(arg: Pointer[mut=True, I64, MutUntrackedOrigin]) raises -> I64:
    var tid = List[I64](capacity=1)
    tid.append(0)
    var rc = external_call["pthread_create", c_int](
        Pointer(to=tid[0]), OptPtr(None), _input_thread, arg
    )
    if rc != 0:
        raise Error("pthread_create failed with code " + String(rc))
    return tid[0]


def _spawn_winch(arg: Pointer[mut=True, I64, MutUntrackedOrigin]) raises -> I64:
    var tid = List[I64](capacity=1)
    tid.append(0)
    var rc = external_call["pthread_create", c_int](
        Pointer(to=tid[0]), OptPtr(None), _winch_thread, arg
    )
    if rc != 0:
        raise Error("pthread_create failed with code " + String(rc))
    return tid[0]


# ---- Terminal -------------------------------------------------------------


struct Terminal:
    """The W1.1 terminal (see the module docstring for the lifecycle
    contract). PINNED: construct it where it lives; never copy or move a
    Terminal after construction (it owns live pthread objects and the
    shared queues the threads still touch)."""

    var con: Console
    var opts: TerminalOptions
    var scr: TerminalScreen
    var _sh: _TermShared
    var _input_tid: I64
    var _winch_tid: I64
    var _running: Bool
    var _input_buf: List[UInt8]
    var _esc_deadline_ms: Int
    var _last_expired: Bool

    def __init__(out self, var opts: TerminalOptions) raises:
        """NewTerminal(nil, opts): the default console is stdin/stdout."""
        self.con = Console()
        self.opts = normalized_terminal_options(opts^)
        self.scr = TerminalScreen(
            out_fd=self.con.out_fd,
            hard_tabs=self.con.hard_tabs_usable(),
            backspace=self.con.backspace_usable(),
            uv_debug_path=self.con.getenv("UV_DEBUG"),
        )
        var (wake_r, wake_w) = make_pipe_pair()
        self._sh = _TermShared(
            in_fd=self.con.in_fd,
            out_fd=self.con.out_fd,
            wake_r=wake_r,
            wake_w=wake_w,
            buffer_size=self.opts.buffer_size,
        )
        self._input_tid = 0
        self._winch_tid = 0
        self._running = False
        self._input_buf = List[UInt8](capacity=self.opts.buffer_size)
        self._esc_deadline_ms = 0
        self._last_expired = False

    def __init__(out self, var con: Console, var opts: TerminalOptions) raises:
        """NewTerminal(con, opts): takes ownership of the console."""
        self.con = con^
        self.opts = normalized_terminal_options(opts^)
        self.scr = TerminalScreen(
            out_fd=self.con.out_fd,
            hard_tabs=self.con.hard_tabs_usable(),
            backspace=self.con.backspace_usable(),
            uv_debug_path=self.con.getenv("UV_DEBUG"),
        )
        var (wake_r, wake_w) = make_pipe_pair()
        self._sh = _TermShared(
            in_fd=self.con.in_fd,
            out_fd=self.con.out_fd,
            wake_r=wake_r,
            wake_w=wake_w,
            buffer_size=self.opts.buffer_size,
        )
        self._input_tid = 0
        self._winch_tid = 0
        self._running = False
        self._input_buf = List[UInt8](capacity=self.opts.buffer_size)
        self._esc_deadline_ms = 0
        self._last_expired = False

    def __deinit__(deinit self):
        """D7: restore on every exit path. If still running, stop
        best-effort (wake + join are deterministic by construction); if raw
        mode is still held without a running loop, restore silently."""
        if self._running:
            try:
                self.stop()
            except:
                pass
        elif self.con.is_raw():
            self.con.restore_silently()
        self.scr.close_debug()

    def get_size(mut self) raises -> Tuple[Int, Int]:
        try:
            return self.con.get_size()
        except e:
            raise Error("getting terminal size: ", String(e))

    def get_winsize(mut self) raises -> Winsize:
        try:
            return self.con.get_winsize()
        except e:
            raise Error("getting terminal winsize: ", String(e))

    def start(mut self) raises:
        """terminal.go Start (TERM-014..017, 023)."""
        if self._running:
            raise Error("terminal already started")
        # TERM-014: raw mode first, wrapped failure.
        try:
            self.con.make_raw()
        except e:
            raise Error("failed to set terminal to raw mode: ", String(e))
        self._sh.done = 0
        self._sh.chunks.reopen()
        self._sh.events.reopen()
        # Capture the size-watcher baseline before the thread exists, so
        # the first change it reports is a real resize (no start race).
        var bl = try_winsize(self.con.in_fd)
        if not bl:
            bl = try_winsize(self.con.out_fd)
        if bl:
            var (brow, bcol, bxp, byp) = bl.value()
            self._sh.last_row = I32(Int(brow))
            self._sh.last_col = I32(Int(bcol))
            self._sh.last_xpixel = I32(Int(bxp))
            self._sh.last_ypixel = I32(Int(byp))
        var shp = (
            Pointer(to=self._sh)
            .unsafe_origin_cast[MutUntrackedOrigin]()
        )
        self._input_tid = _spawn_input(shp.unsafe_bitcast[I64]())
        self._winch_tid = _spawn_winch(shp.unsafe_bitcast[I64]())
        self._running = True
        # TERM-015: initial size events (from this thread, like upstream's
        # init goroutine).
        _send_winsize(shp)
        # TERM-017/019: Restore sequence + DECRQM 2027 query, then flush.
        self.scr.restore()
        if not self.scr.width_method_override:
            self.scr.request_grapheme_width()
        try:
            self.scr.flush()
        except e:
            raise Error("failed to flush terminal screen: ", String(e))

    def stop(mut self) raises:
        """terminal.go Stop (TERM-022/024): idempotent and safe before
        start. Wakes and joins both threads (the wake pipe and a
        pthread_kill'd SIGWINCH make both joins deterministic), writes
        Reset, flushes, and restores the console — restoring even when the
        flush fails."""
        self._sh.done = 1
        if self._running:
            var b = List[UInt8](capacity=1)
            b.append(1)
            _ = fd_write_slice(self._sh.wake_w, b, 0, 1)
            # The winch (size-watcher) thread checks `done` on every 50 ms
            # tick, so its join is bounded by the tick; the wake byte makes
            # the input thread's join immediate.
            if self._input_tid != 0:
                join_thread(self._input_tid)
            if self._winch_tid != 0:
                join_thread(self._winch_tid)
            self._input_tid = 0
            self._winch_tid = 0
        self._running = False
        self._sh.events.close()
        # Reset + flush; on flush failure restore anyway, then surface the
        # flush error (upstream Stop).
        self.scr.reset()
        try:
            self.scr.flush()
        except e:
            self.con.restore_silently()
            raise Error("failed to flush terminal screen: ", String(e))
        try:
            self.con.restore()
        except e:
            raise Error("failed to restore terminal state: ", String(e))

    def screen_set_width_method_override(mut self):
        """TERM-019 test seam: an explicit width-method choice on the
        screen suppresses the automatic mode-2027 negotiation."""
        self.scr.set_width_method_override()

    def replace_output_fd(mut self, fd: Int32):
        """Point the console and screen at a different output fd (the
        Stop-with-failing-flush test breaks only the output side)."""
        self.con.out_fd = fd
        self.scr.out_fd = fd

    def send_event(mut self, var ev: Event) -> Bool:
        """terminal.go SendEvent (TERM-025): inject into the event queue;
        never blocks, and drops (returns False) once stopped."""
        return self._sh.events.push(ev^)

    def handle_event(mut self, var ev: Event) raises:
        """terminal.go handleEvent (TERM-018): the pre-forward hook the
        W1.3 decoder will call for every decoded event. Mode 2027 reports
        with value set(1)/reset(2)/permanently-set(3) enable grapheme
        width; 0/4 do not."""
        var copy = ev.copy()
        if copy.isa[ModeReport]():
            var mr = copy^.unwrap[ModeReport]()
            if (
                mr.mode == MODE_UNICODE_CORE
                and (mode_setting_is_set(mr.value) or mr.value == MODE_RESET)
            ):
                self.scr.enable_grapheme_width()

    def poll_event(mut self, timeout_ms: Int) raises -> List[Event]:
        """One event-loop step (the reactor step from the spec's API sketch):
        drain input chunks into the private accumulation buffer (a copy —
        TERM-020), apply the escape timeout (TERM-021), and return every
        immediately-available event, waiting up to `timeout_ms` for the
        first one (<=0: no wait).

        While waiting, the loop re-drains every ~20 ms so bytes that arrive
        during the wait are still copied into the accumulation buffer
        before returning (upstream's event loop wakes on its byte channel;
        the W1.3 decoder will convert these buffered bytes into events).
        """
        var out = List[Event](capacity=4)
        self._drain_input_chunks()
        self._apply_escape_timeout()
        self._collect_ready_events(out)
        self._collect_resize_events(out)
        if len(out) > 0 or timeout_ms <= 0:
            return out^
        var deadline = now_ms() + timeout_ms
        while True:
            var remaining = deadline - now_ms()
            if remaining <= 0:
                break
            var nap = remaining if remaining < 20 else 20
            _ = self._sh.events.pop_wait(nap)
            self._drain_input_chunks()
            self._apply_escape_timeout()
            self._collect_ready_events(out)
            self._collect_resize_events(out)
            if len(out) > 0:
                return out^
            if now_ms() >= deadline:
                break
        # Final drain so late bytes and resize flags are still consumed.
        self._drain_input_chunks()
        self._apply_escape_timeout()
        self._collect_ready_events(out)
        self._collect_resize_events(out)
        return out^

    def _drain_input_chunks(mut self):
        """Move every queued read chunk into the private accumulation
        buffer (TERM-020: the stored bytes are a copy; the pool slot goes
        back to the free list)."""
        var drained_any = False
        while True:
            var c = self._sh.chunks.pop_now()
            if not c:
                break
            var ch = c.take()^
            var base = Int(ch.slot) * Int(self._sh.buffer_size)
            var poolp = self._sh.pool
            var i = 0
            while i < Int(ch.n):
                self._input_buf.append(poolp[unsafe_offset=base + i])
                i += 1
            self._sh._free_slot(ch.slot)
            drained_any = True
        if drained_any:
            self._esc_deadline_ms = now_ms() + self.opts.event_timeout_ms

    def _apply_escape_timeout(mut self):
        """TERM-021 seam: incomplete bytes are kept until the deadline,
        then flushed as expired. Decoding them (lone ESC -> Escape, partial
        CSI -> Unknown) arrives with the W1.3 decoder, which will consume
        this buffer through the same path."""
        if len(self._input_buf) > 0 and now_ms() >= self._esc_deadline_ms:
            self._input_buf = List[UInt8](capacity=self.opts.buffer_size)
            self._last_expired = True

    def _collect_resize_events(mut self, mut out: List[Event]):
        """Turn the watcher's `resize_dirty` publication into the same
        events upstream's winch goroutine emits (TERM-016): cells when
        both dimensions are positive, pixels when both pixel dimensions
        are positive."""
        if self._sh.resize_dirty == 0:
            return
        self._sh.resize_dirty = 0
        var row = Int(self._sh.cur_row)
        var col = Int(self._sh.cur_col)
        var xp = Int(self._sh.cur_xpixel)
        var yp = Int(self._sh.cur_ypixel)
        if col > 0 and row > 0:
            out.append(Event(WindowSize(width=col, height=row)))
        if xp > 0 and yp > 0:
            out.append(Event(PixelSize(width=xp, height=yp)))

    def _collect_ready_events(mut self, mut out: List[Event]):
        while True:
            var e = self._sh.events.pop_now()
            if not e:
                break
            out.append(e.take())

    # ---- W1.3 decoder seams / test hooks (documented, minimal) ----------

    def feed_bytes(mut self, mut data: List[UInt8]):
        """Append bytes to the accumulation buffer as a private copy
        (the exact path poll_event uses for read chunks — TERM-020)."""
        var i = 0
        while i < len(data):
            self._input_buf.append(data[i])
            i += 1
        self._esc_deadline_ms = now_ms() + self.opts.event_timeout_ms

    def buffered_bytes(self) -> Int:
        """How many raw bytes are held pending (TERM-021)."""
        return len(self._input_buf)

    def take_buffered(mut self) -> List[UInt8]:
        """Consume the pending bytes (TERM-020 assertion seam: the caller
        proves the stored bytes are a private copy)."""
        var out = self._input_buf.copy()
        self._input_buf = List[UInt8](capacity=self.opts.buffer_size)
        return out^

    def last_expired(mut self) -> Bool:
        """True once the escape timeout flushed incomplete bytes (the
        expiry half of TERM-021; W1.3 turns the flushed bytes into
        events)."""
        return self._last_expired

    def write_direct(mut self, mut data: List[UInt8]) raises:
        """terminal.go Write: bypass the screen and write to the console."""
        self.con.write_all(data)



