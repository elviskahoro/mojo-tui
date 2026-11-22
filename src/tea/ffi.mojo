"""tui.tea.ffi: W0.2 spike (README D4) — thin libc/pthread FFI layer.

Mojo 1.2.0 ships no Thread/Mutex/CondVar in the standard library, so the
runtime spike proves the D4 thread design on raw pthreads via
`std.ffi.external_call`. Everything here is unsafe-by-design plumbing that
the real runtime (wave 3) will wrap safely.

Spike findings baked into this file (see
docs/decisions/w0-2-commands-callbacks-threads.md):

- `fn` is gone from the language; thread entry points are `def`.
- Function values exist only as *concrete* compile-time values: the
  `def(VoidPtr) -> VoidPtr` spelling is a callable-trait *constraint* for
  generic parameters, not a storable first-class type. Struct fields cannot
  hold trait types.
- **Cross-module bug:** passing a function value through a generic into
  `external_call["pthread_create", ...]` crashes the spawned thread whenever
  the `external_call` call site is compiled in a different module from the
  one that worked (same-file usage is fine). `spawn_thread` therefore lives
  *locally in each application/test module* (see examples/counter.mojo);
  this library only exports the pieces that are safe cross-module.
- `Pointer[mut=..., T, origin]` is non-nullable; `Optional[Pointer]` is the
  nullable shape and `external_call` accepts it as a C `NULL`.
- pthread opaque types are held as 128 inline bytes, which covers
  `sizeof(pthread_mutex_t)`/`sizeof(pthread_cond_t)` on Linux and macOS.
"""

from std.collections import List
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.time import perf_counter_ns

comptime I64 = Scalar[DType.int64]
comptime VoidPtr = Pointer[mut=True, I64, MutUntrackedOrigin]
comptime U8 = Scalar[DType.uint8]
comptime CharPtr = Pointer[mut=True, U8, MutUntrackedOrigin]

comptime PTHREAD_MUTEX_BYTES = 128
comptime PTHREAD_COND_BYTES = 128

comptime NULL = Optional[VoidPtr](None)


def now_ns() -> Int:
    """Nanosecond monotonic clock (tick deadlines and loop timeouts)."""
    return perf_counter_ns()


def wall_ns() -> Int:
    """Wall-clock nanoseconds since the Unix epoch (gettimeofday).

    Used by `every` (02-runtime §4.3 RT-044), which aligns its fire time
    to a wall-clock multiple of the interval; `now_ns()` is monotonic and
    has no epoch, so it cannot express that alignment. `gettimeofday` is
    called through the same 32-bit `tv_usec` view as `RawCond.wait_timeout`
    (Darwin's `struct timeval` packs a 32-bit usec after the 64-bit sec;
    reading the whole slot drags in padding garbage).
    """
    comptime I32 = Scalar[DType.int32]
    var ts = stack_allocation[2, I64]()
    _ = external_call["gettimeofday", c_int](ts, NULL)
    var t32 = ts.unsafe_bitcast[I32]()
    var sec = ts[unsafe_offset=0]
    var usec = Int(t32[unsafe_offset=2])
    return Int(sec) * 1_000_000_000 + usec * 1_000


# ---------------------------------------------------------------------------
# libc environment / clock helpers (W3.5: RT-078, RT-088)


def getenv(name: String) -> Optional[String]:
    """`getenv(3)`; `None` when unset (RT-088 default-environ lookups)."""
    var name_mut = name  # as_c_string_span is a mutating method
    var p: Optional[CharPtr] = external_call["getenv", Optional[CharPtr]](
        name_mut.as_c_string_span()
    )
    if p is None:
        return Optional[String](None)
    var q = p.value()
    var n = 0
    while q[unsafe_offset=n] != 0:
        n += 1
    var v = List[UInt8](capacity=n)
    for i in range(n):
        v.append(q[unsafe_offset=i])
    return Optional[String](String(unsafe_from_utf8=Span[UInt8](v)))


def setenv(name: String, value: String):
    """`setenv(3)` with overwrite (test fixture; RT-078/RT-088 tests)."""
    var name_mut = name
    var value_mut = value
    _ = external_call["setenv", c_int](
        name_mut.as_c_string_span(), value_mut.as_c_string_span(), c_int(1)
    )


def unsetenv(name: String):
    """`unsetenv(3)` (test fixture)."""
    var name_mut = name
    _ = external_call["unsetenv", c_int](name_mut.as_c_string_span())


def unix_seconds() -> Int:
    """`time(NULL)`: seconds since the epoch (RT-078 log filename)."""
    return Int(external_call["time", I64](NULL))


def join_thread(id: I64) raises:
    """Block until the pthread identified by `id` exits."""
    var rc = external_call["pthread_join", c_int](id, NULL)
    if rc != 0:
        raise Error("pthread_join failed with code " + String(rc))


@fieldwise_init
struct ThreadHandle(Copyable, Movable):
    """A pthread identifier (`pthread_t` stored as a raw word), join-once."""

    var _id: I64

    def join(self) raises:
        join_thread(self._id)


struct RawMutex:
    """A `pthread_mutex_t` held as opaque inline storage.

    Once initialized the bytes must never be copied to a second live mutex:
    the queue that owns one must be pinned (allocated once, never moved) —
    true for the spike's stack-resident queues.
    """

    var _bytes: SIMD[DType.uint8, PTHREAD_MUTEX_BYTES]

    def __init__(out self):
        self._bytes = SIMD[DType.uint8, PTHREAD_MUTEX_BYTES]()
        _ = external_call["pthread_mutex_init", c_int](self._ptr(), NULL)

    def _ptr(mut self) -> VoidPtr:
        return (
            Pointer(to=self._bytes)
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )

    def lock(mut self):
        _ = external_call["pthread_mutex_lock", c_int](self._ptr())

    def unlock(mut self):
        _ = external_call["pthread_mutex_unlock", c_int](self._ptr())


struct RawCond:
    """A `pthread_cond_t` held as opaque inline storage (see RawMutex)."""

    var _bytes: SIMD[DType.uint8, PTHREAD_COND_BYTES]

    def __init__(out self):
        self._bytes = SIMD[DType.uint8, PTHREAD_COND_BYTES]()
        _ = external_call["pthread_cond_init", c_int](self._ptr(), NULL)

    def _ptr(mut self) -> VoidPtr:
        return (
            Pointer(to=self._bytes)
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[I64]()
        )

    def wait(mut self, mut mutex: RawMutex):
        """Block until signaled; `mutex` must be locked by the caller."""
        _ = external_call["pthread_cond_wait", c_int](self._ptr(), mutex._ptr())

    def wait_timeout(mut self, mut mutex: RawMutex, timeout_s: Float64):
        """Like wait(), but bounded by `timeout_s` (ETIMEDOUT just returns).

        The absolute deadline is computed from `gettimeofday` (Darwin's
        default condvar attributes interpret `pthread_cond_timedwait`
        deadlines against the realtime clock; `clock_gettime` is avoided
        because its `clockid_t` argument is 64-bit on Darwin and passing a
        32-bit 0 fails, leaving the timespec zeroed and the wait returning
        immediately). The pthread error code is discarded: callers re-check
        their own deadline/predicates on wake.
        """
        comptime I32 = Scalar[DType.int32]
        var ts = stack_allocation[2, I64]()
        _ = external_call["gettimeofday", c_int](ts, NULL)
        # struct timeval on Darwin: tv_sec (64-bit) then tv_usec (32-bit) +
        # padding, so usec must be read/written through a 32-bit view;
        # reading the full 64-bit slot drags in padding garbage and pushes
        # the deadline centuries into the future.
        var t32 = ts.unsafe_bitcast[I32]()
        var sec = ts[unsafe_offset=0]
        var usec = Int(t32[unsafe_offset=2])
        var total_us = usec + Int(timeout_s * 1_000_000.0)
        sec += Int64(total_us // 1_000_000)
        ts[unsafe_offset=0] = sec
        t32[unsafe_offset=2] = I32(total_us % 1_000_000)
        _ = external_call["pthread_cond_timedwait", c_int](
            self._ptr(), mutex._ptr(), ts
        )

    def signal(mut self):
        _ = external_call["pthread_cond_signal", c_int](self._ptr())

    def broadcast(mut self):
        _ = external_call["pthread_cond_broadcast", c_int](self._ptr())


def call_callable[F: (def(Int) -> Int)](f: F, v: Int) -> Int:
    """Probe: call a function value passed through a generic parameter."""
    return f(v)


def fake_view_loop[
    M: Movable & Deinitable,
    FView: (def(M) raises -> String),
](var model: M, view_fn: FView) raises -> String:
    """Probe: mirror run_loop's view call shape (generic M + callable param)."""
    return view_fn(model)
