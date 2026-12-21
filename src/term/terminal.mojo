"""tui.term.terminal: terminal lifecycle and event loop (task W1.1,
spec 00 §4.2; port of ultraviolet terminal.go under decisions D4/D7).

One `Terminal` owns a `Console`, a `TerminalScreen` (the W1.1 slice),
and two threads, mirroring upstream's goroutines (README D4):

- an **input thread** that blocks in the W1.2 cancelable reader
  (`tui.term.poll.PollReader`: epoll on Linux / poll(2) elsewhere, over
  [console.in_fd, cancel pipe]), reads each readiness in chunks of up to
  `READ_CHUNK` bytes and hands them to the main side through a **data pipe** (TERM-020: main receives its own
  private copy — the kernel copies the bytes; no buffer is ever aliased
  across reads). This is the minimal seed of the cancelable reader;
  W1.2 (00 §4.3) is that formalized pollReader (the input thread waits
  inside it and `stop` wakes it through `Cancel`); `start` re-arms the
  reader fresh at every restart.
- a **winch thread** that re-queries the winsize on a 50 ms cadence and,
  whenever it changed from the baseline captured at `start`, writes the
  new (row, col, xpixel, ypixel) quad through a **resize pipe**; the
  main side turns each quad into WindowSize/PixelSize events like
  upstream's winch goroutine (TERM-016). Upstream is woken by SIGWINCH;
  Mojo cannot install stateful C signal handlers (W0.2 finding) and POSIX
  sigwait is unusable here (Darwin does not wake sigwait for
  thread-directed signals, and process-directed signals are consumed by
  the Mojo runtime's pre-existing, unblocked threads before they can
  pend), so the port watches the size on the same 50 ms cadence mojotui
  uses.

Cross-thread communication is **entirely kernel-mediated** (pipes), a
W1.1 finding that supersedes the shared-memory design this module
started with: on Mojo 1.2.0 `external_call` has no memory-clobber
semantics, so LLVM hoists loop-invariant loads and eliminates stores
across poll(2)/ioctl(2)/pthread calls nondeterministically — the exact
code shape decides whether a plain cross-thread load or store works.
Verified failure modes include: `Pointer(to=<field expression>)` taking
the address of a *temporary copy*; free-function `mut` parameters
receiving a copy on foreign pthreads while *method* receivers alias; and
whole-struct copies made by `ptr[]` expressions going stale in loops.
Kernel copies (write(2)/read(2)) are beyond the optimizer's reach and
make every transfer explicit; the two threads therefore never touch
shared memory at all — each holds its configuration in a dedicated
heap-allocated POD (`_InputArg`/`_WinchArg`, read once at entry, before
any loop) and its loop-carried state in stack locals. See
docs/decisions/w1-1-console-lifecycle.md.

Lifecycle (Start/Stop/poll/SendEvent) follows terminal.go:
- `start` enters raw mode first and wraps a failure (TERM-014), emits the
  initial size events only for non-zero dimensions (TERM-015), writes the
  screen Restore sequence plus the DECRQM 2027 query and flushes
  (TERM-017), and `start` after `stop` resumes with fresh threads and
  re-raw (TERM-023; the reader is reset — upstream's new-reader-at-Start —
  so a stale cancel byte cannot kill the new generation).
- `poll_event` collects queued ring events, drains the data and resize
  pipes into the private accumulation buffer (copy, TERM-020), applies
  the escape timeout (bytes that do not yet form a complete event are
  kept until the deadline, then flushed as expired — TERM-021; the
  actual decoding of expired/incomplete sequences is the W1.3 decoder
  seam), and waits up to `timeout_ms` for the first new event, waking
  immediately when either pipe delivers.
- `stop` is idempotent and safe before `start` (TERM-022): it cancels
  the W1.2 reader (both threads exit on the cancel pipe; their joins are
  immediate/bounded by the 50 ms tick), drains the data and resize pipes
  so a writer blocked on a full pipe can exit, writes Reset, flushes,
  and restores the console even when the flush fails. `send_event` never
  blocks and drops after stop (TERM-025).
- `handle_event` negotiates Unicode core mode 2027 (TERM-018) and is the
  hook the W1.3 decoder will call before forwarding events.
- D7: `__deinit__` restores the console on every exit path (including
  unwinding through an error), best-effort; abort() cannot be caught.

Pinning: a Terminal holds live pthread objects, pipe fds and shared
storage, so it must be constructed where it lives and never copied or
moved afterwards (same rule as the W0.2 spike queues). The thread entry
points and their `pthread_create` call sites live together in this
module (W0.2 cross-module spawn rule).

Mojo destroys values at their *last use*, not at scope end: a Terminal
that is never touched again is torn down (stopped, console restored)
immediately after its last call. Callers that need it alive across a
quiet stretch — or until an error unwinds — must keep using it (the
error path can name it in the `raise Error(...)` arguments, like the
W1.1 pty child does) or call `stop()` explicitly when done.
"""

from std.ffi import external_call, c_int
from std.memory import stack_allocation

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
from tui.term.screen import Environ as ScreenEnviron
from std.ffi import get_errno
from std.memory import Allocation, alloc, dealloc, Layout

from tui.term.ffi import (
    CUInt,
    EAGAIN,
    EINTR,
    POLLIN,
    TIOCGWINSZ,
    c_int,
    fd_read,
    fd_write_all,
    is_tty,
    join_thread,
    make_pipe_pair,
    now_ms,
    try_winsize,
)
from tui.term.poll import PollReader, WAIT_CANCELED, WAIT_DATA


comptime DEFAULT_BUFFER_SIZE = 4096
comptime DEFAULT_EVENT_TIMEOUT_MS = 100

# Event ring capacity (bounded; main-thread only — the ring is written by
# start (initial events) and send_event, and read by poll_event, all on
# the main thread; the threads publish exclusively through pipes).
comptime EVENT_RING_CAPACITY = 1024

comptime U8 = Scalar[DType.uint8]
comptime U16 = Scalar[DType.uint16]
comptime U32 = Scalar[DType.uint32]

comptime MUTEX_BYTES = 128
comptime COND_BYTES = 128

# Pty read chunk. 512 is PIPE_BUF on every supported target, so each
# write into the data pipe is atomic and a non-full pipe accepts it in
# one piece (partial-write handling reduces to EINTR retries).
comptime READ_CHUNK = 512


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


# ---- pthread primitives over raw storage -----------------------------------
#
# Mutexes/condvars are raw byte storage reached through pointers, not
# List-backed structs: expressions like `ptr[].field` can make the codegen
# copy the pointee, and a copy of a heap-owning struct allocates — on a
# foreign pthread that crashes tcmalloc (W0.2 finding: the runtime's
# memory management is not foreign-thread-safe). Every struct a thread
# touches below is plain-old-data (scalars and raw pointers), so such
# copies are harmless byte copies.


comptime _RAW_PTR = Pointer[mut=True, I64, MutUntrackedOrigin]


def _rawp(p: Pointer[mut=True, U8, MutUntrackedOrigin]) -> _RAW_PTR:
    return p.unsafe_bitcast[I64]()


def _mtx_lock(p: Pointer[mut=True, U8, MutUntrackedOrigin]):
    _ = external_call["pthread_mutex_lock", Int](_rawp(p))


def _mtx_unlock(p: Pointer[mut=True, U8, MutUntrackedOrigin]):
    _ = external_call["pthread_mutex_unlock", Int](_rawp(p))


def _cond_signal(p: Pointer[mut=True, U8, MutUntrackedOrigin]):
    _ = external_call["pthread_cond_signal", Int](_rawp(p))


def _cond_wait_timeout(
    cond: Pointer[mut=True, U8, MutUntrackedOrigin],
    mtx: Pointer[mut=True, U8, MutUntrackedOrigin],
    timeout_ms: Int,
):
    """Bounded wait; returns on timeout, signal or spurious wake.

    struct timespec is tv_sec (I64) then tv_nsec (I64); both words are
    written because stack_allocation is uninitialized (a 4-byte store into
    tv_nsec leaves garbage in the upper half and the wait never times
    out). The deadline comes from gettimeofday (Darwin's default condattr
    interprets pthread_cond_timedwait against the realtime clock)."""
    var ts = stack_allocation[2, I64]()
    _ = external_call["gettimeofday", Int](ts, OptPtr(None))
    var t32 = ts.unsafe_bitcast[I32]()
    var sec = ts[unsafe_offset=0]
    var usec = Int(t32[unsafe_offset=2])
    var total_us = usec + timeout_ms * 1000
    ts[unsafe_offset=0] = sec + I64(total_us // 1_000_000)
    ts[unsafe_offset=1] = I64((total_us % 1_000_000) * 1000)
    _ = external_call["pthread_cond_timedwait", Int](_rawp(cond), _rawp(mtx), ts)


# ---- kernel-mediated copies (the W1.1 compiler-barrier finding) ------------
#
# `external_call` has no memory-clobber semantics on Mojo 1.2.0: LLVM is
# free to hoist loop-invariant loads (and eliminate stores) across
# poll(2), ioctl(2) and even pthread_mutex_lock, so state read or written
# with plain loads/stores goes stale nondeterministically — the exact
# code shape decides (verified: the same loop passed with probe writes
# present and failed without them). Routing the bytes through a pipe
# (write(2) then read(2)) makes the kernel the only writer the compiler
# cannot see through, which pins every access. All transfers are far
# below PIPE_BUF, so each pipe write is atomic.


def _kxfer(
    bw: Int32,
    br: Int32,
    src: Pointer[mut=True, U8, MutUntrackedOrigin],
    src_off: Int,
    dst: Pointer[mut=True, U8, MutUntrackedOrigin],
    dst_off: Int,
    n: Int,
):
    """Copy n bytes src[src_off..] -> dst[dst_off..] through a pipe
    (kernel barrier; see above).

    n must be <= 64 (every transfer in this module is). Only base
    pointers are passed (pointer *values* always copy correctly) and the
    staging uses plain indexed loads/stores inside this function — never
    `Pointer(to=<element expression>)` at the call sites, which can take
    the address of a *temporary copy* of the element (the same W1.1
    finding that bit an earlier IO-POD pointer) and silently read or
    write a dead stack slot instead of the intended buffer.

    Best-effort: on an unrecoverable write/read error the copy is
    abandoned (callers treat the destination as unchanged)."""
    var tmp = stack_allocation[64, U8]()
    var i = 0
    while i < n:
        var k = 0
        while k < n - i:
            tmp[unsafe_offset=k] = src[unsafe_offset=src_off + i + k]
            k += 1
        var w = external_call["write", Int](c_int(bw), tmp.unsafe_bitcast[I64](), n - i)
        if w <= 0:
            return
        i += w
    i = 0
    while i < n:
        var r = fd_read(br, tmp.unsafe_bitcast[I64](), n - i)
        if r <= 0:
            return
        var k = 0
        while k < r:
            dst[unsafe_offset=dst_off + i + k] = tmp[unsafe_offset=k]
            k += 1
        i += r


def _pipe_write_all(wfd: Int32, buf: Pointer[mut=True, U8, MutUntrackedOrigin], n: Int):
    """One logical write of n <= PIPE_BUF bytes into a pipe, retrying
    EINTR with the same base pointer (a single-writer pipe with room
    accepts an atomic <= PIPE_BUF write in one piece)."""
    while True:
        var w = external_call["write", Int](c_int(wfd), buf.unsafe_bitcast[I64](), n)
        if w == n:
            return
        if w >= 0:
            return  # short write on an atomic size: give up (bounded design)
        if get_errno().value != EINTR:
            return


# ---- per-thread configuration PODs (heap; read once at thread entry) -------


@fieldwise_init
struct _InputArg(Copyable, Movable):
    """Everything the input thread needs, as plain old data. Allocated on
    the heap by `_TermShared` (stable for the thread's lifetime) and read
    exactly once at thread entry, before any loop — entry reads of
    immutable fields were reliable in every probe, loop-carried reads
    were not."""

    var in_fd: Int32
    # The W1.2 reader's cancel-pipe read end: the thread's stack pollfds
    # watch [in_fd, cancel_r] — stop() cancels the reader, the cancel
    # byte wakes this thread (an fd value, plain POD).
    var cancel_r: Int32
    var data_w: Int32
    var bar_r: Int32
    var bar_w: Int32


@fieldwise_init
struct _WinchArg(Copyable, Movable):
    """Everything the winch thread needs (see `_InputArg`). The baseline
    quad is captured by start() before the thread exists, so the first
    change it reports is a real resize (no start race)."""

    var in_fd: Int32
    # The W1.2 reader's cancel-pipe read end: the watcher wakes the
    # moment stop cancels the reader, and otherwise times out every
    # 50 ms (an fd value, not a pointer — plain POD).
    var cancel_r: Int32
    var resize_w: Int32
    var bar_r: Int32
    var bar_w: Int32
    var base_row: Int32
    var base_col: Int32
    var base_xpixel: Int32
    var base_ypixel: Int32


# ---- the owning side (main thread only) -------------------------------------


struct _TermShared:
    """Owns the pipe fds, the two thread-argument PODs and the event ring
    storage. Constructed and destroyed on the main thread only; the
    threads never touch this struct — they receive their own arg PODs.

    Pipe map: data (input bytes, input thread -> main), resize (size
    quads, winch thread -> main), in_bar / wi_bar (per-thread
    kernel-barrier round-trips for the input pollfds and the winsize
    scratch — see `_kxfer`). The stop wake is the W1.2 reader's cancel
    pipe: stop() cancels the reader and both threads watch the cancel
    pipe's read end — the input thread in its pollfds, the winch thread
    in its own)."""

    var in_fd: Int32
    var out_fd: Int32
    var data_r: Int32
    var data_w: Int32
    var resize_r: Int32
    var resize_w: Int32
    var in_bar_r: Int32
    var in_bar_w: Int32
    var wi_bar_r: Int32
    var wi_bar_w: Int32

    # The W1.2 cancelable reader (epoll on Linux / poll(2) elsewhere,
    # over [in_fd, cancel pipe]), owned inline: it owns the cancel pipe
    # both threads use as their stop wake (main cancels it in stop(),
    # re-arms it in start()). Main-thread-only object — the threads get
    # the cancel pipe's fd as a plain value in their arg PODs.
    var reader: PollReader

    var input_arg_alloc: Allocation[_InputArg]
    var winch_arg_alloc: Allocation[_WinchArg]

    var event_alloc: Allocation[Optional[Event]]
    var event_mtx_alloc: Allocation[U8]
    var event_cond_alloc: Allocation[U8]
    var event_slots: Pointer[mut=True, Optional[Event], MutUntrackedOrigin]
    var event_mtx: Pointer[mut=True, U8, MutUntrackedOrigin]
    var event_cond: Pointer[mut=True, U8, MutUntrackedOrigin]
    var event_head: Int
    var event_count: Int
    var event_closed: Int32

    def __init__(out self, in_fd: Int32, out_fd: Int32) raises:
        comptime U8L = Scalar[DType.uint8]
        comptime EventOpt = Optional[Event]

        # Pipes first: created before any allocation, so a failure cannot
        # leak storage.
        var (data_r, data_w) = make_pipe_pair()
        var (resize_r, resize_w) = make_pipe_pair()
        var (in_bar_r, in_bar_w) = make_pipe_pair()
        var (wi_bar_r, wi_bar_w) = make_pipe_pair()

        self.in_fd = in_fd
        self.out_fd = out_fd
        self.data_r = data_r
        self.data_w = data_w
        self.resize_r = resize_r
        self.resize_w = resize_w
        self.in_bar_r = in_bar_r
        self.in_bar_w = in_bar_w
        self.wi_bar_r = wi_bar_r
        self.wi_bar_w = wi_bar_w

        # The cancelable reader over the console's input fd (W1.2, 00
        # §4.3). Its raising __init__ runs before the allocs below (the
        # raising-before-storage ordering rule); on failure it closes its
        # own fds, so nothing leaks.
        self.reader = PollReader(fd=in_fd)

        self.input_arg_alloc = alloc(Layout[_InputArg](length=1))
        self.winch_arg_alloc = alloc(Layout[_WinchArg](length=1))

        self.event_alloc = alloc(Layout[EventOpt](length=EVENT_RING_CAPACITY))
        self.event_mtx_alloc = alloc(Layout[U8L](length=MUTEX_BYTES))
        self.event_cond_alloc = alloc(Layout[U8L](length=COND_BYTES))
        self.event_slots = self.event_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        self.event_mtx = self.event_mtx_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        self.event_cond = self.event_cond_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        _ = external_call["pthread_mutex_init", Int](
            _rawp(self.event_mtx), OptPtr(None)
        )
        _ = external_call["pthread_cond_init", Int](
            _rawp(self.event_cond), OptPtr(None)
        )
        self.event_head = 0
        self.event_count = 0
        self.event_closed = 0

    def __deinit__(deinit self):
        """Release the raw allocations. Runs only when the owning Terminal
        dies, after its __deinit__ has stopped and joined both threads."""
        dealloc(self.input_arg_alloc^)
        dealloc(self.winch_arg_alloc^)
        dealloc(self.event_alloc^)
        dealloc(self.event_mtx_alloc^)
        dealloc(self.event_cond_alloc^)

    # ---- event ring (main thread only) ------------------------------------

    def push_event(mut self, var item: Event) -> Bool:
        """Queue one event; False (dropped) when full or closed — SendEvent
        never blocks (TERM-025)."""
        _mtx_lock(self.event_mtx)
        if self.event_closed != 0 or self.event_count == EVENT_RING_CAPACITY:
            _mtx_unlock(self.event_mtx)
            return False
        var idx = (self.event_head + self.event_count) % EVENT_RING_CAPACITY
        self.event_slots[unsafe_offset=idx] = Optional[Event](item^)
        self.event_count += 1
        _mtx_unlock(self.event_mtx)
        _cond_signal(self.event_cond)
        return True

    def pop_event_now(mut self) -> Optional[Event]:
        _mtx_lock(self.event_mtx)
        if self.event_count == 0:
            _mtx_unlock(self.event_mtx)
            return Optional[Event](None)
        var idx = self.event_head
        self.event_head = (self.event_head + 1) % EVENT_RING_CAPACITY
        self.event_count -= 1
        var item = self.event_slots[unsafe_offset=idx].take()
        self.event_slots[unsafe_offset=idx] = Optional[Event](None)
        _mtx_unlock(self.event_mtx)
        return Optional[Event](item^)

    def close_events(mut self):
        _mtx_lock(self.event_mtx)
        self.event_closed = 1
        _mtx_unlock(self.event_mtx)

    def reopen_events(mut self):
        """Reset the event ring for a restart (TERM-023): Stop closed
        the queue; Start reopens it with a fresh, empty ring, discarding
        any undelivered events from the previous generation — exactly
        like upstream's Stop closing and Start recreating the events
        channel."""
        _mtx_lock(self.event_mtx)
        self.event_closed = 0
        while self.event_count > 0:
            # Drop stale slots through Optional's owning overwrite so
            # any payload is destroyed, not leaked.
            self.event_slots[unsafe_offset=self.event_head] = Optional[Event](None)
            self.event_head = (self.event_head + 1) % EVENT_RING_CAPACITY
            self.event_count -= 1
        _mtx_unlock(self.event_mtx)


# ---- thread bodies (same module as their pthread_create call sites) --------


def _input_thread(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    """Input loop: poll [in_fd, the W1.2 reader's cancel pipe]; on
    input, read up to READ_CHUNK bytes and hand them to the main side
    through the data pipe (the kernel copies the bytes — TERM-020).
    Exits when the cancel pipe is readable (stop cancels the reader) or
    at a real EOF/error — a spurious wakeup (poll ready, read EAGAIN)
    just polls again.

    The wait is the W1.2 cancelable reader's ([in_fd, cancel pipe]
    epoll/poll) expressed in the thread-local, kernel-mediated shapes
    the W1.1 finding requires: the pollfds are stack locals, the
    revents come back through the barrier pipe, and the only shared
    resource — the data pipe — is written through the kernel. No
    allocation, no shared-memory loads or stores (see the module
    docstring)."""
    var cfg = arg.unsafe_bitcast[_InputArg]()
    var in_fd = cfg[].in_fd
    var cancel_r = cfg[].cancel_r
    var data_w = cfg[].data_w
    var bar_r = cfg[].bar_r
    var bar_w = cfg[].bar_w
    # pollfds [in_fd, cancel_r] as two packed 32-bit words each: fd, then
    # events (low 16) | revents (high 16). Both words must be written —
    # the events word comes from uninitialized stack, and events=0 means
    # poll(2) watches nothing, so a timeout=-1 poll never returns.
    var pfds = stack_allocation[4, U32]()
    pfds[unsafe_offset=0] = UInt32(Int(in_fd))
    pfds[unsafe_offset=1] = UInt32(Int(POLLIN))
    pfds[unsafe_offset=2] = UInt32(Int(cancel_r))
    pfds[unsafe_offset=3] = UInt32(Int(POLLIN))
    var pfds8 = pfds.unsafe_bitcast[U8]()
    # The revents are read back through the barrier pipe: plain loads of
    # pfds after poll(2) would be hoisted out of the loop (see _kxfer).
    var snap = stack_allocation[4, U32]()
    var snap8 = snap.unsafe_bitcast[U8]()
    var rbuf = stack_allocation[READ_CHUNK, U8]()
    while True:
        var rc = external_call["poll", Int](pfds, CUInt(2), c_int(-1))
        if rc < 0:
            if get_errno().value == EINTR:
                continue
            return arg
        _kxfer(bar_w, bar_r, pfds8, 0, snap8, 0, 16)
        var fd_ready = (snap[unsafe_offset=1] >> 16 & 1) != 0
        var cancel_ready = (snap[unsafe_offset=3] >> 16 & 1) != 0
        if cancel_ready:
            # The cancel pipe's only writer is stop() (through the
            # reader's Cancel).
            return arg
        if not fd_ready:
            continue
        var n = fd_read(in_fd, rbuf.unsafe_bitcast[I64](), READ_CHUNK)
        if n <= 0:
            # EAGAIN: the pty reported readable but has no data yet
            # (spurious wakeup) — poll again instead of dying.
            if get_errno().value == EAGAIN:
                continue
            return arg
        _pipe_write_all(data_w, rbuf.unsafe_bitcast[U8](), n)


def _winch_thread(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    """Resize watcher (TERM-016): poll the reader's cancel pipe with a
    50 ms timeout; each tick, re-query the winsize and, when it changed
    from the baseline (thread-local, captured by start() before this
    thread existed), write the new quad through the resize pipe — the
    main side's poll_event turns each quad into WindowSize/PixelSize
    events like upstream's winch goroutine. The watcher wakes the moment
    stop cancels the reader.

    The winsize scratch is read back through the barrier pipe (plain
    loads after ioctl(2) would be hoisted — see _kxfer). Everything else
    this thread touches is stack-local."""
    var cfg = arg.unsafe_bitcast[_WinchArg]()
    var in_fd = cfg[].in_fd
    var cancel_r = cfg[].cancel_r
    var resize_w = cfg[].resize_w
    var bar_r = cfg[].bar_r
    var bar_w = cfg[].bar_w
    var last_row = Int(cfg[].base_row)
    var last_col = Int(cfg[].base_col)
    var last_xpixel = Int(cfg[].base_xpixel)
    var last_ypixel = Int(cfg[].base_ypixel)
    var pfds = stack_allocation[2, U32]()
    pfds[unsafe_offset=0] = UInt32(Int(cancel_r))
    pfds[unsafe_offset=1] = UInt32(Int(POLLIN))
    var ws = stack_allocation[4, U16]()
    var ws8 = ws.unsafe_bitcast[U8]()
    var snap = stack_allocation[4, U16]()
    var snap8 = snap.unsafe_bitcast[U8]()
    while True:
        var prc = external_call["poll", Int](pfds, CUInt(1), c_int(50))
        if prc < 0:
            if get_errno().value == EINTR:
                continue
            return arg
        if prc > 0:
            # The cancel pipe's only writer is stop() (through the
            # reader's Cancel).
            return arg
        # 50 ms tick: re-query and publish on change.
        var qrc = external_call["ioctl", Int, num_fixed_args=2](
            c_int(in_fd), TIOCGWINSZ, ws
        )
        if qrc != 0:
            continue
        _kxfer(bar_w, bar_r, ws8, 0, snap8, 0, 8)
        var row = Int(snap[unsafe_offset=0])
        var col = Int(snap[unsafe_offset=1])
        var xp = Int(snap[unsafe_offset=2])
        var yp = Int(snap[unsafe_offset=3])
        if row != last_row or col != last_col or xp != last_xpixel or yp != last_ypixel:
            last_row = row
            last_col = col
            last_xpixel = xp
            last_ypixel = yp
            # (row, col, xpixel, ypixel) quad — same order as the
            # TIOCGWINSZ layout the main side parses.
            snap[unsafe_offset=0] = U16(row)
            snap[unsafe_offset=1] = U16(col)
            snap[unsafe_offset=2] = U16(xp)
            snap[unsafe_offset=3] = U16(yp)
            _pipe_write_all(resize_w, snap8, 8)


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


def _poll2_readable(fd1: Int32, fd2: Int32) -> Tuple[Bool, Bool]:
    """poll([fd1, fd2], 0): which pipes have data right now. Main-side
    drain guard — a readable pipe's read(2) returns immediately, so reads
    are only issued for fds poll reported readable (fcntl/O_NONBLOCK is
    avoided: variadic-shape external calls proved unreliable on this
    toolchain — see the pthread_join finding)."""
    var pfds = stack_allocation[4, U32]()
    pfds[unsafe_offset=0] = UInt32(Int(fd1))
    pfds[unsafe_offset=1] = UInt32(Int(POLLIN))
    pfds[unsafe_offset=2] = UInt32(Int(fd2))
    pfds[unsafe_offset=3] = UInt32(Int(POLLIN))
    while True:
        var rc = external_call["poll", Int](pfds, CUInt(2), c_int(0))
        if rc >= 0:
            break
        if get_errno().value != EINTR:
            return (False, False)
    var r1 = (pfds[unsafe_offset=1] >> 16 & 1) != 0
    var r2 = (pfds[unsafe_offset=3] >> 16 & 1) != 0
    return (r1, r2)


def _drain_readable_fd(
    fd: Int32, buf: Pointer[mut=True, U8, MutUntrackedOrigin], cap: Int
) -> Int:
    """One read from a pipe poll just reported readable; returns n (0 when
    nothing was available after all, negative on error)."""
    var n = fd_read(fd, buf.unsafe_bitcast[I64](), cap)
    if n < 0 and get_errno().value == EAGAIN:
        return 0
    return n


# ---- Terminal -------------------------------------------------------------


struct Terminal:
    """The W1.1 terminal (see the module docstring for the lifecycle
    contract). PINNED: construct it where it lives; never copy or move a
    Terminal after construction (it owns live pthread objects, pipe fds
    and shared storage)."""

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
    # Partial resize quad buffered across non-blocking reads.
    var _resize_part: List[UInt8]

    def __init__(out self, var opts: TerminalOptions) raises:
        """NewTerminal(nil, opts): the default console is stdin/stdout."""
        self.con = Console()
        self.opts = normalized_terminal_options(opts^)
        self.scr = TerminalScreen(
            env=ScreenEnviron(
                term=self.con.getenv("TERM"),
                no_color=self.con.getenv("NO_COLOR"),
                clicolor=self.con.getenv("CLICOLOR"),
                clicolor_force=self.con.getenv("CLICOLOR_FORCE"),
                colorterm=self.con.getenv("COLORTERM"),
                tty_force=self.con.getenv("TTY_FORCE"),
                wt_session=self.con.getenv("WT_SESSION"),
                google_cloud_shell=self.con.getenv("GOOGLE_CLOUD_SHELL"),
            ),
            is_tty=is_tty(self.con.out_fd),
            hard_tabs=self.con.hard_tabs_usable(),
        )
        self._sh = _TermShared(in_fd=self.con.in_fd, out_fd=self.con.out_fd)
        self._input_tid = 0
        self._winch_tid = 0
        self._running = False
        self._input_buf = List[UInt8](capacity=self.opts.buffer_size)
        self._esc_deadline_ms = 0
        self._last_expired = False
        # Partial resize quad buffered across non-blocking reads.
        self._resize_part = List[UInt8](capacity=8)

    def __init__(out self, var con: Console, var opts: TerminalOptions) raises:
        """NewTerminal(con, opts): takes ownership of the console."""
        self.con = con^
        self.opts = normalized_terminal_options(opts^)
        self.scr = TerminalScreen(
            env=ScreenEnviron(
                term=self.con.getenv("TERM"),
                no_color=self.con.getenv("NO_COLOR"),
                clicolor=self.con.getenv("CLICOLOR"),
                clicolor_force=self.con.getenv("CLICOLOR_FORCE"),
                colorterm=self.con.getenv("COLORTERM"),
                tty_force=self.con.getenv("TTY_FORCE"),
                wt_session=self.con.getenv("WT_SESSION"),
                google_cloud_shell=self.con.getenv("GOOGLE_CLOUD_SHELL"),
            ),
            is_tty=is_tty(self.con.out_fd),
            hard_tabs=self.con.hard_tabs_usable(),
        )
        self._sh = _TermShared(in_fd=self.con.in_fd, out_fd=self.con.out_fd)
        self._input_tid = 0
        self._winch_tid = 0
        self._running = False
        self._input_buf = List[UInt8](capacity=self.opts.buffer_size)
        self._esc_deadline_ms = 0
        self._last_expired = False
        # Partial resize quad buffered across non-blocking reads.
        self._resize_part = List[UInt8](capacity=8)

    def __deinit__(deinit self):
        """D7: restore on every exit path. If still running, stop
        best-effort; if raw mode is still held without a running loop,
        restore silently."""
        if self._running:
            try:
                self.stop()
            except:
                pass
        elif self.con.is_raw():
            self.con.restore_silently()

    def _flush_screen(mut self) raises:
        """Terminal.Flush on the W1.11 screen: the screen's flush()
        commits its buffer to the writer side; the terminal owns the
        console fd, so the committed bytes are written out here (the W1.1
        slice wrote them from inside the screen)."""
        self.scr.flush()
        var out = self.scr.take_output()
        if out.byte_length() == 0:
            return
        # The raw bytes only — string_to_c_bytes would append the C
        # terminator and the pty byte tests pin exact output.
        var data = List[UInt8](capacity=out.byte_length())
        for b in out.bytes():
            data.append(b)
        fd_write_all(self.con.out_fd, data)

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
        # TERM-023: Stop canceled the reader; a restart re-arms it fresh
        # (upstream builds a new pollReader at Start) so no stale cancel
        # byte can kill the restarted input thread instantly.
        self._sh.reader.reset()
        # TERM-023: Stop closed the event ring; a restart reopens it
        # fresh (undelivered events from the previous generation are
        # dropped, like upstream's channel replacement).
        self._sh.reopen_events()
        # Publish the thread configuration into the heap arg PODs (main
        # writes; the threads read exactly once at entry).
        var iarg = self._sh.input_arg_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        iarg[] = _InputArg(
            in_fd=self._sh.in_fd,
            cancel_r=self._sh.reader.cancel_r,
            data_w=self._sh.data_w,
            bar_r=self._sh.in_bar_r,
            bar_w=self._sh.in_bar_w,
        )
        # Capture the size-watcher baseline before the thread exists, so
        # the first change it reports is a real resize (no start race).
        var bl = try_winsize(self._sh.in_fd)
        if not bl:
            bl = try_winsize(self._sh.out_fd)
        var brow = -1
        var bcol = -1
        var bxp = -1
        var byp = -1
        if bl:
            var (r0, c0, x0, y0) = bl.value()
            brow = Int(r0)
            bcol = Int(c0)
            bxp = Int(x0)
            byp = Int(y0)
        var warg = self._sh.winch_arg_alloc.unsafe_ptr().unsafe_origin_cast[
            MutUntrackedOrigin
        ]()
        warg[] = _WinchArg(
            in_fd=self._sh.in_fd,
            cancel_r=self._sh.reader.cancel_r,
            resize_w=self._sh.resize_w,
            bar_r=self._sh.wi_bar_r,
            bar_w=self._sh.wi_bar_w,
            base_row=I32(brow),
            base_col=I32(bcol),
            base_xpixel=I32(bxp),
            base_ypixel=I32(byp),
        )
        self._input_tid = _spawn_input(iarg.unsafe_bitcast[I64]())
        self._winch_tid = _spawn_winch(warg.unsafe_bitcast[I64]())
        self._running = True
        # TERM-015: initial size events (from this thread, like upstream's
        # init goroutine).
        if bcol > 0 and brow > 0:
            _ = self._sh.push_event(Event(WindowSize(width=bcol, height=brow)))
        if bxp > 0 and byp > 0:
            _ = self._sh.push_event(Event(PixelSize(width=bxp, height=byp)))
        # TERM-017/019: Restore sequence + DECRQM 2027 query, then flush.
        self.scr.restore()
        if not self.scr.width_method_override:
            self.scr.request_grapheme_width()
        try:
            self._flush_screen()
        except e:
            raise Error("failed to flush terminal screen: ", String(e))

    def stop(mut self) raises:
        """terminal.go Stop (TERM-022/024): idempotent and safe before
        start. Cancels the W1.2 reader (both threads exit on the cancel
        pipe — the input join is immediate, the winch join bounded by its
        50 ms tick),
        drains the data and resize pipes so a writer blocked on a full
        pipe can exit, joins both threads, writes Reset, flushes, and
        restores the console — restoring even when the flush fails."""
        # Wake both threads deterministically: Cancel writes the reader's
        # cancel pipe (the input thread waits inside the reader, the
        # winch thread polls the same pipe).
        _ = self._sh.reader.cancel()
        if self._running:
            # Unblock a possibly pipe-full writer before joining
            # (TERM-024: stop with input in flight is safe).
            var scratch = stack_allocation[READ_CHUNK, U8]()
            var rscratch = stack_allocation[8, U8]()
            var (d_ready, r_ready) = _poll2_readable(self._sh.data_r, self._sh.resize_r)
            while d_ready or r_ready:
                if d_ready:
                    _ = _drain_readable_fd(self._sh.data_r, scratch, READ_CHUNK)
                if r_ready:
                    _ = _drain_readable_fd(self._sh.resize_r, rscratch, 8)
                var (d2, r2) = _poll2_readable(self._sh.data_r, self._sh.resize_r)
                d_ready = d2
                r_ready = r2
            if self._input_tid != 0:
                join_thread(self._input_tid)
            if self._winch_tid != 0:
                join_thread(self._winch_tid)
            self._input_tid = 0
            self._winch_tid = 0
        self._running = False
        self._sh.close_events()
        # Reset + flush; on flush failure restore anyway, then surface the
        # flush error (upstream Stop).
        self.scr.reset()
        try:
            self._flush_screen()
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
        """Point the console at a different output fd (the
        Stop-with-failing-flush test breaks only the output side; the
        terminal owns the fd the screen's writer side drains to)."""
        self.con.out_fd = fd

    def send_event(mut self, var ev: Event) -> Bool:
        """terminal.go SendEvent (TERM-025): inject into the event queue;
        never blocks, and drops (returns False) once stopped."""
        return self._sh.push_event(ev^)

    def handle_event(mut self, var ev: Event) raises:
        """terminal.go handleEvent (TERM-018): the pre-forward hook the
        W1.3 decoder will call for every decoded event. Mode 2027 reports
        with value set(1)/reset(2)/permanently-set(3) enable grapheme
        width; 0/4 do not."""
        var copy = ev.copy()
        if copy.isa[ModeReport]():
            var mr = copy^.unwrap[ModeReport]()
            if mr.mode == MODE_UNICODE_CORE and (
                mode_setting_is_set(mr.value) or mr.value == MODE_RESET
            ):
                self.scr.enable_grapheme_width()
                # Upstream commits the mode byte immediately (Flush).
                self._flush_screen()

    def poll_event(mut self, timeout_ms: Int) raises -> List[Event]:
        """One event-loop step (the reactor step from the spec's API sketch):
        collect ring events, drain the data and resize pipes into the
        private accumulation buffer (a kernel copy — TERM-020), apply the
        escape timeout (TERM-021), and return every
        immediately-available event, waiting up to `timeout_ms` for the
        first one (<=0: no wait). While waiting, the loop wakes as soon as
        either pipe delivers (poll(2) over the two pipe fds) and re-drains
        every ~20 ms as a safety net."""
        var out = List[Event](capacity=4)
        self._drain_pipes()
        self._apply_escape_timeout()
        self._collect_ready_events(out)
        if len(out) > 0 or timeout_ms <= 0:
            return out^
        var pfds = stack_allocation[4, U32]()
        pfds[unsafe_offset=0] = UInt32(Int(self._sh.data_r))
        pfds[unsafe_offset=1] = UInt32(Int(POLLIN))
        pfds[unsafe_offset=2] = UInt32(Int(self._sh.resize_r))
        pfds[unsafe_offset=3] = UInt32(Int(POLLIN))
        var deadline = now_ms() + timeout_ms
        while True:
            var remaining = deadline - now_ms()
            if remaining <= 0:
                break
            var nap = remaining if remaining < 20 else 20
            _ = external_call["poll", Int](pfds, CUInt(2), c_int(Int(nap)))
            self._drain_pipes()
            self._apply_escape_timeout()
            self._collect_ready_events(out)
            if len(out) > 0:
                return out^
            if now_ms() >= deadline:
                break
        # Final drain so late bytes and resize quads are still consumed.
        self._drain_pipes()
        self._apply_escape_timeout()
        self._collect_ready_events(out)
        return out^

    def _collect_ready_events(mut self, mut out: List[Event]):
        while True:
            var e = self._sh.pop_event_now()
            if not e:
                break
            out.append(e.take())

    def _drain_pipes(mut self):
        """Move everything the threads delivered into main-side state:
        data-pipe bytes into the private accumulation buffer (the kernel
        already made them a private copy — TERM-020), and complete
        resize quads into pending WindowSize/PixelSize event emissions
        (collected by the caller from the event ring)."""
        var buf = stack_allocation[READ_CHUNK, U8]()
        var rbuf = stack_allocation[8, U8]()
        var (d_ready, r_ready) = _poll2_readable(self._sh.data_r, self._sh.resize_r)
        while d_ready or r_ready:
            if d_ready:
                var n = _drain_readable_fd(self._sh.data_r, buf, READ_CHUNK)
                var i = 0
                while i < n:
                    self._input_buf.append(buf[unsafe_offset=i])
                    i += 1
                if n > 0:
                    self._esc_deadline_ms = now_ms() + self.opts.event_timeout_ms
            if r_ready:
                var rn = _drain_readable_fd(self._sh.resize_r, rbuf, 8)
                var j = 0
                while j < rn:
                    self._resize_part.append(rbuf[unsafe_offset=j])
                    j += 1
                while len(self._resize_part) >= 8:
                    self._emit_resize_quad()
            var (d2, r2) = _poll2_readable(self._sh.data_r, self._sh.resize_r)
            d_ready = d2
            r_ready = r2
        # Any buffered (possibly partial) input starts the escape clock.
        if len(self._input_buf) > 0 and self._esc_deadline_ms == 0:
            self._esc_deadline_ms = now_ms() + self.opts.event_timeout_ms

    def _emit_resize_quad(mut self):
        """Consume the first 8 buffered resize bytes and emit the size
        events exactly like upstream's winch goroutine (TERM-016): cells
        when both dimensions are positive, pixels when both pixel
        dimensions are positive."""
        var quad = self._resize_part.copy()
        self._resize_part = List[UInt8](capacity=8)
        var skip = 0
        if len(quad) > 8:
            skip = len(quad) - 8
        var row = Int(quad[skip]) | Int(quad[skip + 1]) << 8
        var col = Int(quad[skip + 2]) | Int(quad[skip + 3]) << 8
        var xp = Int(quad[skip + 4]) | Int(quad[skip + 5]) << 8
        var yp = Int(quad[skip + 6]) | Int(quad[skip + 7]) << 8
        if col > 0 and row > 0:
            _ = self._sh.push_event(Event(WindowSize(width=col, height=row)))
        if xp > 0 and yp > 0:
            _ = self._sh.push_event(Event(PixelSize(width=xp, height=yp)))

    def _apply_escape_timeout(mut self):
        """TERM-021 seam: incomplete bytes are kept until the deadline,
        then flushed as expired. Decoding them (lone ESC -> Escape, partial
        CSI -> Unknown) arrives with the W1.3 decoder, which will consume
        this buffer through the same path."""
        if len(self._input_buf) > 0 and now_ms() >= self._esc_deadline_ms:
            self._input_buf = List[UInt8](capacity=self.opts.buffer_size)
            self._last_expired = True
            self._esc_deadline_ms = 0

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
        """How many raw bytes are held pending (TERM-020)."""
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
