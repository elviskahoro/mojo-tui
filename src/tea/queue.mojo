"""tui.tea.queue: W0.2 spike (README D4; 02-runtime §3.4).

The thread-safe message queue: one `pthread_mutex_t` + `pthread_cond_t`
pair (see src/tea/ffi.mojo for why raw pthreads) guarding a **bounded ring
buffer** whose slot storage is allocated exactly once, on creation.

Every method is safe to call from any thread: the input reader, the ticker,
the command workers and the main loop all push and pop through the same
lock, and `close()` wakes every blocked popper.

Spike findings baked into this design:

- Mojo 1.2's `Deque.popleft` **crashes (SIGBUS) when called from a foreign
  pthread** — the runtime's memory management is not foreign-thread-safe
  on the deallocation path. A ring buffer never allocates or frees on push
  or pop, so worker threads stay off the allocator entirely. (The sketch's
  "bounded MPSC" is thereby not just desirable but required.)
- `push` drops the item and returns `False` if the queue is full (bounded
  by design; capacity is set at construction and never grows).
- Ownership: `push` takes the item by owned `var`, `pop_*` hand the item
  back owned — messages move thread-to-thread without copies.
- The queue deliberately has no `Copyable`/`Movable` conformances: it owns
  live pthread objects and the slot storage, and must stay pinned where it
  was created.
"""

from std.memory import Pointer, Allocation, alloc, dealloc, Layout
from std.sys import size_of

from tui.tea.ffi import RawMutex, RawCond, now_ns


struct MsgQueue[A: Copyable & Deinitable]:
    """Bounded MPSC-in-practice ring buffer (any thread may push or pop;
    the runtime uses it with many producers and one consumer per loop)."""

    var _mutex: RawMutex
    var _cond: RawCond
    var _alloc: Allocation[Scalar[DType.int64]]
    var _slots: Pointer[mut=True, Optional[Self.A], MutUntrackedOrigin]
    var _capacity: Int
    var _head: Int
    var _count: Int
    var _closed: Bool
    var _dropped: Int

    def __init__(out self, capacity: Int = 1024):
        self._mutex = RawMutex()
        self._cond = RawCond()
        self._capacity = capacity
        self._head = 0
        self._count = 0
        self._closed = False
        self._dropped = 0
        # Slot storage as raw 8-byte words: `Allocation[T]` is not provably
        # `Deinitable` for a generic `T`, but trivial word storage is, so the
        # queue can own its allocation. Alignment is 8, which covers every
        # spike message type (POD structs of ints).
        comptime Slot = Optional[Self.A]
        var words = (capacity * size_of[Slot]() + 7) // 8
        self._alloc = alloc(Layout[Scalar[DType.int64]](length=words))
        self._slots = (
            self._alloc.unsafe_ptr()
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[Slot]()
        )
        for i in range(capacity):
            self._slots[unsafe_offset=i] = Optional[Self.A](None)

    def __deinit__(deinit self):
        # Runs on the creating thread (the queue is pinned): destroy any
        # leftover messages, then release the slot storage.
        for i in range(self._count):
            var idx = (self._head + i) % self._capacity
            _ = self._slots[unsafe_offset=idx].take()
            self._slots[unsafe_offset=idx] = Optional[Self.A](None)
        dealloc(self._alloc^)

    def push(mut self, var item: Self.A) -> Bool:
        """Enqueue one item; returns False (and drops the item) if full."""
        self._mutex.lock()
        if self._count == self._capacity:
            self._dropped += 1
            self._mutex.unlock()
            return False
        var idx = (self._head + self._count) % self._capacity
        self._slots[unsafe_offset=idx] = Optional[Self.A](item^)
        self._count += 1
        self._cond.signal()
        self._mutex.unlock()
        return True

    def try_pop(mut self) raises -> Optional[Self.A]:
        """Non-blocking pop; `None` when empty (even if closed)."""
        self._mutex.lock()
        if self._count > 0:
            var item = self._slots[unsafe_offset=self._head].take()
            self._slots[unsafe_offset=self._head] = Optional[Self.A](None)
            self._head = (self._head + 1) % self._capacity
            self._count -= 1
            self._mutex.unlock()
            return Optional[Self.A](item^)
        self._mutex.unlock()
        return Optional[Self.A](None)

    def pop_wait(mut self, timeout_s: Float64) raises -> Optional[Self.A]:
        """Blocking pop with timeout.

        Returns `None` on timeout, or when the queue is closed and drained.
        """
        var deadline_ns = now_ns() + Int(timeout_s * 1_000_000_000.0)
        self._mutex.lock()
        while True:
            if self._count > 0:
                var item = self._slots[unsafe_offset=self._head].take()
                self._slots[unsafe_offset=self._head] = Optional[Self.A](None)
                self._head = (self._head + 1) % self._capacity
                self._count -= 1
                self._mutex.unlock()
                return Optional[Self.A](item^)
            if self._closed:
                self._mutex.unlock()
                return Optional[Self.A](None)
            var remaining_ns = deadline_ns - now_ns()
            if remaining_ns <= 0:
                self._mutex.unlock()
                return Optional[Self.A](None)
            self._cond.wait_timeout(
                self._mutex, Float64(remaining_ns) / 1_000_000_000.0
            )

    def close(mut self):
        """Mark the queue closed and wake every blocked consumer."""
        self._mutex.lock()
        self._closed = True
        self._mutex.unlock()
        self._cond.broadcast()

    def is_closed(mut self) -> Bool:
        self._mutex.lock()
        var closed = self._closed
        self._mutex.unlock()
        return closed

    def size(mut self) -> Int:
        self._mutex.lock()
        var n = self._count
        self._mutex.unlock()
        return n

    def dropped(mut self) -> Int:
        """How many items were dropped because the queue was full."""
        self._mutex.lock()
        var n = self._dropped
        self._mutex.unlock()
        return n
