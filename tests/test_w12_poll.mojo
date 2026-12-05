"""W1.2 tests — the cancelable poll-based reader (spec 00 §4.3; ultraviolet
poll.go / poll_linux.go / poll_fallback.go ported under decision D4).

Every test names the requirement IDs it covers. The fd-based reader is
driven over real ptys (posix_openpt), like the W1.1 suite: a pty gives the
reader a real file descriptor with real readiness semantics. Concurrent
cancellation is exercised with helper pthreads spawned in this module (the
W0.2 rule keeps a thread's entry def and its pthread_create call site in
the same module); the helpers only touch preallocated state and plain
syscalls — poll(NULL, 0, ms) is the delay, write(2) the delivery — because
foreign pthreads must not allocate or call into the Mojo runtime.

Goldens: the pinned corpus does not cover this area ("anything that needs
a real terminal or real time ... concurrency" is excluded), so the tests
below are the headless/pty tests the task writes itself.

Covered:
- TERM-027 poll/read/cancel/close + negative timeout = forever +
  cancel waking a blocked forever-poll (ErrCanceled).
- TERM-028 Linux arms epoll on the input fd plus a cancel pipe (the pty
  tests run that path on Linux; the backend selection is pinned).
- TERM-029 the fallback reader for non-file sources, including safety
  under concurrent Cancel (blocked read and forever-poll are woken).
- TERM-030 macOS/other Unix use poll(2) — the spec's explicit MAY for the
  Mojo port (upstream SHOULD: kqueue/select, superseded there).

TERM-026 (StreamEvents, SHOULD) is deferred to W1.3's decoder, which
produces the events StreamEvents yields; the reader primitives it drives
are what this file covers. The last test re-runs the W1.1 terminal
lifecycle against the formalized reader and pins the restart fix (a
pre-W1.2 stale wake byte used to kill the restarted input thread).
"""

from std.ffi import external_call, c_int, get_errno
from std.memory import stack_allocation
from std.sys import CompilationTarget
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.console import Console
from tui.term.ffi import (
    CUInt,
    EINTR,
    I32,
    I64,
    OptPtr,
    Termios,
    U8,
    c_int,
    fd_close,
    fd_write_slice,
    join_thread,
    now_ms,
    open_pty,
    set_winsize_raw,
    termios_get,
    termios_set,
)
from tui.term.poll import (
    POLL_READER_BACKEND,
    POLL_READER_USES_EPOLL,
    FallbackReader,
    PollReader,
    is_canceled,
)
from tui.term.terminal import Terminal, default_terminal_options


# ---- helpers --------------------------------------------------------------


def _bytes_to_string(mut b: List[UInt8]) -> String:
    var s = String()
    for x in b:
        s += chr(Int(x))
    return s


def _string_to_bytes(s: String) -> List[UInt8]:
    var b = List[UInt8](capacity=s.byte_length())
    for x in s.bytes():
        b.append(x)
    return b^


def _raw_slave(slave: Int32) raises:
    """Put a fresh pty slave into raw mode, like Console.make_raw does in
    production: a canonical-mode slave line-buffers input, so byte-sized
    reads (the reader's contract) would hang on a never-finished line."""
    var t = termios_get(slave)
    t.make_raw_bits()
    termios_set(slave, t)


def _delay_ms(ms: Int):
    """Timed wait on any thread: usleep(3) is a plain syscall (no
    allocation, no Mojo runtime calls — W0.2 foreign-pthread rule). poll
    is deliberately avoided here: the stdlib already declares it, and a
    NULL-first-argument call site would add a second, conflicting
    declaration (every other poll call in the tree passes a real
    pointer)."""
    _ = external_call["usleep", Int](CUInt(ms * 1000))


# ---- helper-thread states (preallocated; no allocation inside threads) ---


@fieldwise_init
struct _WriteLaterState(Copyable, Movable):
    var fd: Int32
    var delay_ms: Int32
    var byte: Int32


struct _CancelPollLaterState:
    var reader_ptr: Pointer[mut=True, I64, MutUntrackedOrigin]
    var delay_ms: Int32

    def __init__(
        out self,
        reader_ptr: Pointer[mut=True, I64, MutUntrackedOrigin],
        delay_ms: Int32,
    ):
        self.reader_ptr = reader_ptr
        self.delay_ms = delay_ms


struct _CancelFallbackLaterState:
    var fallback_ptr: Pointer[mut=True, I64, MutUntrackedOrigin]
    var delay_ms: Int32

    def __init__(
        out self,
        fallback_ptr: Pointer[mut=True, I64, MutUntrackedOrigin],
        delay_ms: Int32,
    ):
        self.fallback_ptr = fallback_ptr
        self.delay_ms = delay_ms


def _write_later_thread(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    """Sleep `delay_ms`, then write one byte to `fd` (a producer landing
    input on the pty master)."""
    var st = arg.unsafe_bitcast[_WriteLaterState]()
    _delay_ms(Int(st[].delay_ms))
    var b = stack_allocation[1, U8]()
    b[unsafe_offset=0] = UInt8(st[].byte)
    while True:
        var n = external_call["write", Int](c_int(st[].fd), b, 1)
        if n >= 0:
            return arg
        if get_errno().value != EINTR:
            return arg


def _cancel_poll_later_thread(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    """Sleep `delay_ms`, then Cancel the pointed-at PollReader — the
    concurrent-cancel case: the main thread is blocked in poll(-1)."""
    var st = arg.unsafe_bitcast[_CancelPollLaterState]()
    _delay_ms(Int(st[].delay_ms))
    var rd = st[].reader_ptr.unsafe_bitcast[PollReader]()
    _ = rd[].cancel()
    return arg


def _cancel_fallback_later_thread(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) -> Pointer[mut=True, I64, MutUntrackedOrigin]:
    """Sleep `delay_ms`, then Cancel the pointed-at FallbackReader while
    the main thread is blocked on the empty queue (TERM-029)."""
    var st = arg.unsafe_bitcast[_CancelFallbackLaterState]()
    _delay_ms(Int(st[].delay_ms))
    var fb = st[].fallback_ptr.unsafe_bitcast[FallbackReader]()
    _ = fb[].cancel()
    return arg


def _spawn_write_later(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) raises -> I64:
    var tid = List[I64](capacity=1)
    tid.append(0)
    var rc = external_call["pthread_create", c_int](
        Pointer(to=tid[0]), OptPtr(None), _write_later_thread, arg
    )
    if rc != 0:
        raise Error("pthread_create failed with code " + String(rc))
    return tid[0]


def _spawn_cancel_poll_later(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) raises -> I64:
    var tid = List[I64](capacity=1)
    tid.append(0)
    var rc = external_call["pthread_create", c_int](
        Pointer(to=tid[0]), OptPtr(None), _cancel_poll_later_thread, arg
    )
    if rc != 0:
        raise Error("pthread_create failed with code " + String(rc))
    return tid[0]


def _spawn_cancel_fallback_later(
    arg: Pointer[mut=True, I64, MutUntrackedOrigin],
) raises -> I64:
    var tid = List[I64](capacity=1)
    tid.append(0)
    var rc = external_call["pthread_create", c_int](
        Pointer(to=tid[0]), OptPtr(None), _cancel_fallback_later_thread, arg
    )
    if rc != 0:
        raise Error("pthread_create failed with code " + String(rc))
    return tid[0]


# ---- TERM-027: poll reader Read/Poll/Cancel/Close ------------------------


def test_w12_term_027_poll_reader_cycle() raises:
    var (master, slave) = open_pty()
    _raw_slave(slave)
    var rd = PollReader(fd=slave)
    # No data: Poll times out False (TERM-027 Poll(timeout)).
    assert_true(not rd.poll(50))
    # Data lands on the pty: Poll reports ready and Read returns the bytes.
    var hi = _string_to_bytes("hi")
    _ = fd_write_slice(master, hi, 0, 2)
    assert_true(rd.poll(200))
    var got = rd.read_bytes(16)
    assert_equal(_bytes_to_string(got), "hi")
    # Consumed: the next poll times out again.
    assert_true(not rd.poll(50))
    # Cancel: the first call cancels (True), repeats return False (the
    # poll.go interface contract).
    assert_true(rd.cancel())
    assert_true(not rd.cancel())
    # A canceled poll and a canceled read raise ErrCanceled.
    var raised = False
    try:
        _ = rd.poll(100)
    except e:
        raised = is_canceled(e)
    assert_true(raised)
    raised = False
    try:
        _ = rd.read_bytes(16)
    except e:
        raised = is_canceled(e)
    assert_true(raised)
    # Close is idempotent and never closes the polled fd itself.
    rd.close()
    rd.close()
    fd_close(master)
    fd_close(slave)


def test_w12_term_027_negative_timeout_waits_forever() raises:
    var (master, slave) = open_pty()
    _raw_slave(slave)
    var rd = PollReader(fd=slave)
    # A helper thread lands one byte after 150 ms; poll(-1) must block the
    # whole time and return True only when the byte arrives (negative
    # timeout = wait forever, TERM-027).
    var st = _WriteLaterState(fd=master, delay_ms=I32(150), byte=I32(122))
    var stp = (
        Pointer(to=st).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = _spawn_write_later(stp)
    var t0 = now_ms()
    assert_true(rd.poll(-1))
    var elapsed = now_ms() - t0
    assert_true(elapsed >= 100)
    var z = rd.read_bytes(16)
    assert_equal(_bytes_to_string(z), "z")
    join_thread(tid)
    # Keep the shared state live across the blocked poll: a local that is
    # never read again can have its stack slot reused while the thread is
    # running (the W0.2 spike's tests read shared state after join for
    # exactly this reason).
    assert_equal(Int(st.byte), 122)
    rd.close()
    fd_close(master)
    fd_close(slave)


def test_w12_term_027_cancel_wakes_blocked_forever_poll() raises:
    var (master, slave) = open_pty()
    _raw_slave(slave)
    var rd = PollReader(fd=slave)
    # The input-thread shape: blocked in poll(-1) with no data, then
    # Cancel lands from another thread — the poll must wake and raise
    # ErrCanceled (this is how stop() stops the input thread).
    var stp_local = Pointer(to=rd).unsafe_origin_cast[MutUntrackedOrigin]()
    var st = _CancelPollLaterState(
        reader_ptr=stp_local.unsafe_bitcast[I64](), delay_ms=I32(120)
    )
    var stp = (
        Pointer(to=st).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = _spawn_cancel_poll_later(stp)
    var t0 = now_ms()
    var raised = False
    try:
        _ = rd.poll(-1)
    except e:
        raised = is_canceled(e)
    var elapsed = now_ms() - t0
    assert_true(raised)
    # Woken by the cancel pipe around the 120 ms mark — not by a timeout
    # (there is none) and not a hang.
    assert_true(elapsed >= 100)
    assert_true(elapsed < 3000)
    join_thread(tid)
    assert_equal(Int(st.delay_ms), 120)
    rd.close()
    fd_close(master)
    fd_close(slave)


# ---- TERM-028: Linux epoll + cancel pipe ----------------------------------


def test_w12_term_028_linux_arms_epoll() raises:
    # TERM-028 (MUST): on Linux the reader is epoll over the input fd plus
    # a cancel pipe. The pty tests above exercise that path on Linux CI;
    # this pins the backend selection itself.
    assert_equal(POLL_READER_USES_EPOLL, CompilationTarget.is_linux())
    if CompilationTarget.is_linux():
        assert_equal(POLL_READER_BACKEND, "epoll(7) + cancel pipe")


# ---- TERM-029: fallback reader, concurrent-Cancel-safe --------------------


def test_w12_term_029_fallback_reader_cycle() raises:
    var fb = FallbackReader()
    # Empty and not canceled: a zero-timeout poll is False and a bounded
    # wait times out False.
    assert_true(not fb.poll(0))
    assert_true(not fb.poll(80))
    assert_equal(fb.available(), 0)
    # Producers push; consumers see and read the bytes.
    var hello = _string_to_bytes("hello")
    assert_true(fb.push(hello))
    assert_true(fb.poll(0))
    var got = fb.read(8)
    assert_equal(_bytes_to_string(got), "hello")
    assert_equal(fb.available(), 0)
    # Partial reads keep the remainder queued.
    var abcd = _string_to_bytes("abcd")
    _ = fb.push(abcd)
    var first = fb.read(2)
    assert_equal(_bytes_to_string(first), "ab")
    assert_true(fb.poll(0))
    var rest = fb.read(8)
    assert_equal(_bytes_to_string(rest), "cd")
    # Cancel: first True, repeat False; poll and read raise ErrCanceled;
    # pushes after cancel are dropped.
    assert_true(fb.cancel())
    assert_true(not fb.cancel())
    var raised = False
    try:
        _ = fb.poll(50)
    except e:
        raised = is_canceled(e)
    assert_true(raised)
    raised = False
    try:
        _ = fb.read(4)
    except e:
        raised = is_canceled(e)
    assert_true(raised)
    var dropped = _string_to_bytes("x")
    assert_true(not fb.push(dropped))
    fb.close()


def test_w12_term_029_fallback_cancel_is_concurrency_safe() raises:
    # TERM-029 (MUST): the fallback reader must be safe under concurrent
    # Cancel. A blocked read on the empty queue and a blocked forever-poll
    # are both woken by a Cancel from another thread, promptly and with
    # ErrCanceled — no crash, no hang.
    var fb = FallbackReader()
    var fbp_local = Pointer(to=fb).unsafe_origin_cast[MutUntrackedOrigin]()
    var st = _CancelFallbackLaterState(
        fallback_ptr=fbp_local.unsafe_bitcast[I64](), delay_ms=I32(120)
    )
    var stp = (
        Pointer(to=st).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = _spawn_cancel_fallback_later(stp)
    var t0 = now_ms()
    var raised = False
    try:
        _ = fb.read(8)  # blocks on the empty queue until Cancel lands
    except e:
        raised = is_canceled(e)
    var elapsed = now_ms() - t0
    assert_true(raised)
    assert_true(elapsed >= 100)
    assert_true(elapsed < 3000)
    join_thread(tid)
    assert_equal(Int(st.delay_ms), 120)
    fb.close()

    # Same shape for a blocked forever-poll.
    var fb2 = FallbackReader()
    var fbp2 = Pointer(to=fb2).unsafe_origin_cast[MutUntrackedOrigin]()
    var st2 = _CancelFallbackLaterState(
        fallback_ptr=fbp2.unsafe_bitcast[I64](), delay_ms=I32(120)
    )
    var stp2 = (
        Pointer(to=st2).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid2 = _spawn_cancel_fallback_later(stp2)
    var raised2 = False
    try:
        _ = fb2.poll(-1)  # forever, empty queue, canceled from the thread
    except e:
        raised2 = is_canceled(e)
    assert_true(raised2)
    join_thread(tid2)
    assert_equal(Int(st2.delay_ms), 120)
    fb2.close()


# ---- TERM-030: poll(2) everywhere except Linux's epoll MUST ---------------


def test_w12_term_030_poll2_backend_elsewhere() raises:
    # TERM-030 (SHOULD upstream: kqueue on BSD/macOS, select elsewhere):
    # the spec explicitly allows the Mojo port to use poll(2) everywhere,
    # which the port does — except on Linux, where TERM-028's epoll MUST
    # applies. The whole suite exercises the poll(2) path on macOS.
    if CompilationTarget.is_macos():
        assert_true(not POLL_READER_USES_EPOLL)
        assert_equal(POLL_READER_BACKEND, "poll(2) + cancel pipe")
    else:
        assert_equal(POLL_READER_USES_EPOLL, CompilationTarget.is_linux())


# ---- Terminal integration: the input thread runs on the reader ------------


def test_w12_reader_wires_terminal_input_thread() raises:
    # The W1.1 Terminal now blocks its input thread in the W1.2 reader and
    # stops it through Cancel (TERM-022, TERM-024). Restart regression: before
    # the reader, the stop-wake byte stayed in the pipe and killed the
    # restarted input thread instantly; now start() re-arms a fresh
    # reader (TERM-023) and input keeps flowing after a restart.
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    _ = tm.poll_event(100)
    tm.stop()
    tm.start()
    # Consume the initial size events the restart re-emits (TERM-015)
    # before feeding: poll_event returns as soon as any event is ready,
    # and a pending WindowSize would return it before the input thread
    # has delivered the fed bytes to the data pipe (a drain race, not a
    # reader defect — the bytes arrive on the next poll either way).
    _ = tm.poll_event(100)
    # Feed input through the pty: the restarted input thread must read it
    # into the terminal's accumulation buffer (drained by poll_event).
    var abc = _string_to_bytes("abc")
    _ = fd_write_slice(master, abc, 0, 3)
    # Poll inside the escape-timeout window (100 ms default): incomplete
    # bytes are held until the timeout, then flushed as expired
    # (TERM-021), so a longer wait would observe 0 buffered bytes by
    # design (the W1.1 suite's TERM-020 test polls at 80 ms for the
    # same reason).
    _ = tm.poll_event(80)
    assert_equal(tm.buffered_bytes(), 3)
    tm.stop()
    fd_close(master)
    fd_close(slave)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
