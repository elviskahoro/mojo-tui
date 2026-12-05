"""tui.tea.signals — POSIX signal handling (task W3.4, spec 02 §4.5).

Upstream (read for behaviour only): bubbletea@6b30ecf tea.go `handleSignals`
(RT-064..RT-067), signals_unix.go `listenForResize` (RT-068), tty.go
`suspendProcess` (RT-061), and screen.go `isPlausibleWindowSize` (RT-072,
re-exported for the runtime loop from tui.tea.terminal).

Go maps signals onto channels with `os/signal.Notify`. Mojo 1.2 has no
@cfunc (no way to compile a C-callable callback) and `sigwait` is
unreliable here because the Mojo runtime keeps unblocked helper threads
that eat process-directed signals before any single thread can sigwait
them. The design that works on both macOS (dev) and Linux (RWX CI):

- One machine-code trampoline, written into an anonymous mapping, is
  installed as the handler for every watched signal via `signal(2)`.
  The trampoline is assembler-generated (arm64 and x86-64 encodings are
  in `ARM_TRAMPOLINE`/`X86_TRAMPOLINE`, produced by clang; see
  docs/decisions/w3-4-signals-exec.md) and does exactly two things:
  increment a per-signal counter and a total epoch counter in a separate
  read-write page. It touches no Mojo runtime state, so it is
  async-signal-safe by construction.
- The code page is mapped MAP_JIT on macOS (arm64 W^X: plain RWX mmap
  fails, and `pthread_jit_write_protect_np` must be off while writing);
  on Linux a plain RWX anonymous mapping is used. The counter page is
  ordinary RW memory, so the handler can write it from any thread no
  matter which thread the kernel picks to run it on.
- A Mojo-side broker polls the counter page. Polling uses
  `sched_yield` plus short sleeps, so a cancelled broker returns
  promptly even while a wait is in flight (RT-066: upstream's
  "returns promptly on cancellation even when blocked on sending" —
  the spike's bounded `MsgQueue.push` never blocks, so a pending send
  cannot delay cancellation either).

Semantics carried over from upstream:

- RT-064: one SIGINT -> InterruptMsg / SIGTERM -> QuitMsg message, then
  the signal handler exits (`SignalBroker.poll` reports at most one
  INT/TERM event and restores the default disposition, so a second real
  kill(1) terminates like Go's unregistered handler).
- RT-065: while ignore-signals is set (WithoutSignals, or during
  terminal release), received signals are dropped (`set_ignore_signals`);
  the handler stays installed, exactly like Go's looping-but-not-sending
  goroutine.
- RT-067: in raw mode ctrl+c arrives as a keystroke, not a signal —
  `make_raw` clears ISIG (asserted in tests/test_w34_signals.mojo); the
  handler here only ever sees a real kill(1).
- RT-061: `suspend_process` sends SIGTSTP to the process group and
  blocks until SIGCONT is observed by the trampoline (the group must be
  stoppable: callers run it from an isolated process group — see
  cmd/w34suspend). SIGTSTP keeps its default stop disposition; SIGCONT
  is watched so the resume is observable.

Signal numbers: SIGINT/SIGTERM/SIGWINCH agree on macOS and Linux;
SIGTSTP/SIGCONT differ and are selected with `CompilationTarget`
(mojotui precedent). This port is POSIX-only: RT-062 (SuspendMsg ignored
on platforms without suspend) is vacuous — there is no Windows target
(see docs/decisions/w3-4-signals-exec.md).
"""

from std.ffi import c_int, external_call
from std.memory import Pointer
from std.sys import CompilationTarget
from std.time import perf_counter_ns, sleep

from tui.tea.ffi import RawMutex, VoidPtr

comptime I64 = Scalar[DType.int64]
comptime U8 = Scalar[DType.uint8]
comptime I32 = Scalar[DType.int32]
comptime C_NULL = Optional[VoidPtr](None)

# --- signal numbers --------------------------------------------------------
# SIGINT/SIGTERM/SIGWINCH are identical on macOS and Linux; the job-control
# pair is not (macOS: TSTP 18 / CONT 19, Linux: TSTP 20 / CONT 18).

comptime SIGINT = 2
comptime SIGTERM = 15
comptime SIGWINCH = 28
comptime SIGTSTP = 18 if CompilationTarget.is_macos() else 20
comptime SIGSTOP = 17 if CompilationTarget.is_macos() else 19
comptime SIGCONT = 19 if CompilationTarget.is_macos() else 18

comptime IS_MACOS = True if CompilationTarget.is_macos() else False
comptime IS_ARM = True if CompilationTarget.is_arm() else False

# RT-062: suspend exists on every platform this port targets (POSIX
# only); on a platform without suspend upstream ignores SuspendMsg, which
# here is vacuous (see docs/spec-corrections.md).
comptime SUSPEND_SUPPORTED = True

# --- mmap constants --------------------------------------------------------

comptime PROT_READ = 1
comptime PROT_WRITE = 2
comptime PROT_EXEC = 4
comptime PROT_RW = PROT_READ | PROT_WRITE
comptime PROT_RWX = PROT_READ | PROT_WRITE | PROT_EXEC
comptime MAP_PRIVATE = 0x02
comptime MAP_ANON = 0x1000 if CompilationTarget.is_macos() else 0x20
comptime MAP_JIT = 0x800  # macOS only; not passed on Linux
comptime PAGE_BYTES = 4096

# --- trampolines (clang-assembled; see module docstring) -------------------
#
# arm64 (handler signo in w0):
#     ldr  x1, .Lcounters      ; 58000161  literal at +0x2c
#     lsl  w2, w0, #2          ; 531e7402
#     ubfx x2, x2, #0, #32     ; d3407c42   (uxtw)
#     add  x3, x1, x2          ; 8b020023
#     ldr  w4, [x3]            ; b9400064
#     add  w4, w4, #1          ; 11000484
#     str  w4, [x3]            ; b9000064
#     ldr  w4, [x1]            ; b9400024
#     add  w4, w4, #1          ; 11000484
#     str  w4, [x1]            ; b9000024
#     ret                      ; d65f03c0
#     .quad <counter address patched at runtime>   at +0x2c
# x86-64 (System V, signo in edi):
#     movabs rax, <counter address patched at runtime>   48 b8 ..
#     lea    rcx, [rax + rdi*4]                          48 8d 0c b8
#     inc    dword ptr [rcx]                             ff 01
#     inc    dword ptr [rax]                             ff 00
#     ret                                               c3
#
# Counter page layout (i32 slots): slot 0 is the total epoch, slot `signo`
# (1..31) is that signal's count.

comptime ARM_LEN = 44
comptime ARM_LITERAL_OFF = 44  # .quad slot, patched with the counter address

comptime X86_LEN = 19
comptime X86_LITERAL_OFF = 2  # imm64 inside movabs, patched at runtime


@fieldwise_init
struct SignalEvent(Copyable, Movable):
    """One observed signal: `signo` is the POSIX signal number."""

    var signo: Int


def self_pid() -> Int:
    """`getpid(2)` — signal tests and suspend drive the own process."""
    return Int(external_call["getpid", c_int]())


def raise_signal(pid: Int, sig: Int):
    """`kill(2)`, best effort; used by tests and `suspend_process`."""
    _ = external_call["kill", c_int](c_int(pid), c_int(sig))


def _yield_slice():
    """Give the handler a chance to run on whichever thread holds it."""
    _ = external_call["sched_yield", c_int]()


def _now_ms() -> Int:
    return Int(perf_counter_ns() // 1_000_000)


def _mmap_failed() -> VoidPtr:
    """MAP_FAILED: a guaranteed-invalid mapping (length 0 always fails)."""
    return external_call["mmap", VoidPtr](
        C_NULL,
        c_int(0),
        c_int(PROT_RW),
        c_int(MAP_PRIVATE | MAP_ANON),
        c_int(-1),
        c_int(0),
    )


struct SignalPage:
    """The trampoline plus its counter page, installed for watched signals.

    Owns two mappings, so it is pinned where it was created (no
    Copyable/Movable conformances, like the spike's `MsgQueue`).
    """

    var _counters: VoidPtr
    var _code: VoidPtr
    var _watched: List[Int]

    def __init__(out self) raises:
        self._watched = List[Int]()
        self._counters = external_call["mmap", VoidPtr](
            C_NULL,
            c_int(PAGE_BYTES),
            c_int(PROT_RW),
            c_int(MAP_PRIVATE | MAP_ANON),
            c_int(-1),
            c_int(0),
        )
        if self._counters == _mmap_failed():
            raise Error("tui.tea.signals: counter page mmap failed")
        self._code = _mmap_code()
        var counters = self._counters.unsafe_bitcast[U8]()
        for i in range(PAGE_BYTES):
            counters[unsafe_offset=i] = UInt8(0)
        self._install_trampoline()

    def _install_trampoline(mut self):
        var code_bytes = self._code.unsafe_bitcast[U8]()
        var counters_addr = Int(self._counters.unsafe_bitcast[Int]())
        if IS_MACOS and IS_ARM:
            # arm64 W^X: the JIT region is write-protected until toggled
            # per thread (see module docstring).
            _ = external_call["pthread_jit_write_protect_np", c_int](c_int(0))
        if IS_ARM:
            var code = _arm_trampoline()
            for i in range(len(code)):
                code_bytes[unsafe_offset=i] = code[i]
            _patch64(code_bytes, ARM_LITERAL_OFF, counters_addr)
        else:
            var code = _x86_trampoline()
            for i in range(len(code)):
                code_bytes[unsafe_offset=i] = code[i]
            _patch64(code_bytes, X86_LITERAL_OFF, counters_addr)
        if IS_MACOS and IS_ARM:
            _ = external_call["pthread_jit_write_protect_np", c_int](c_int(1))

    def counters_address(self) -> Int:
        """The address of the counter page (slot `sig` is an Int32 at
        `address + 4 * sig`), for readers outside this module such as
        cancellation tokens."""
        return Int(self._counters.unsafe_bitcast[Int]())

    def handler(mut self) -> VoidPtr:
        """The trampoline address, for `signal(2)`."""
        return self._code

    def arm(mut self, sig: Int):
        """Install the trampoline as `sig`'s handler (`signal(2)`, BSD
        semantics: the handler stays installed across deliveries)."""
        var already = False
        for i in range(len(self._watched)):
            if self._watched[i] == sig:
                already = True
        if not already:
            self._watched.append(sig)
        # one declaration of `signal` for the whole module: the handler
        # slot is Optional (a NULL-able pointer) so arm() and
        # restore_default() share the same external signature
        _ = external_call["signal", VoidPtr](c_int(sig), Optional[VoidPtr](self._code))

    def restore_default(mut self, sig: Int):
        """Restore `sig`'s default disposition (SIG_DFL) — used by the
        broker after the one-shot INT/TERM message (RT-064), so a second
        real kill(1) terminates the process like Go's unregistered
        handler."""
        _ = external_call["signal", VoidPtr](c_int(sig), C_NULL)

    def epoch(mut self) -> Int:
        """Total handler deliveries since page creation (slot 0)."""
        var counters = self._counters.unsafe_bitcast[I32]()
        _yield_slice()
        return Int(counters[unsafe_offset=0])

    def count(mut self, sig: Int) -> Int:
        """Deliveries of `sig` so far (slot `sig`; cumulative)."""
        var counters = self._counters.unsafe_bitcast[I32]()
        _yield_slice()
        return Int(counters[unsafe_offset=sig])


def _arm_trampoline() -> List[UInt8]:
    var c = List[UInt8]()
    c.append(UInt8(97))
    c.append(UInt8(1))
    c.append(UInt8(0))
    c.append(UInt8(88))
    c.append(UInt8(2))
    c.append(UInt8(116))
    c.append(UInt8(30))
    c.append(UInt8(83))
    c.append(UInt8(66))
    c.append(UInt8(124))
    c.append(UInt8(64))
    c.append(UInt8(211))
    c.append(UInt8(35))
    c.append(UInt8(0))
    c.append(UInt8(2))
    c.append(UInt8(139))
    c.append(UInt8(100))
    c.append(UInt8(0))
    c.append(UInt8(64))
    c.append(UInt8(185))
    c.append(UInt8(132))
    c.append(UInt8(4))
    c.append(UInt8(0))
    c.append(UInt8(17))
    c.append(UInt8(100))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(185))
    c.append(UInt8(36))
    c.append(UInt8(0))
    c.append(UInt8(64))
    c.append(UInt8(185))
    c.append(UInt8(132))
    c.append(UInt8(4))
    c.append(UInt8(0))
    c.append(UInt8(17))
    c.append(UInt8(36))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(185))
    c.append(UInt8(192))
    c.append(UInt8(3))
    c.append(UInt8(95))
    c.append(UInt8(214))
    return c^


def _x86_trampoline() -> List[UInt8]:
    var c = List[UInt8]()
    c.append(UInt8(72))
    c.append(UInt8(184))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(0))
    c.append(UInt8(72))
    c.append(UInt8(141))
    c.append(UInt8(12))
    c.append(UInt8(184))
    c.append(UInt8(255))
    c.append(UInt8(1))
    c.append(UInt8(255))
    c.append(UInt8(0))
    c.append(UInt8(195))
    return c^


def _mmap_code() raises -> VoidPtr:
    """The executable page for the trampoline: MAP_JIT on macOS (arm64
    W^X forbids plain RWX mappings), plain RWX on Linux."""
    var flags = MAP_PRIVATE | MAP_ANON
    if IS_MACOS:
        flags |= MAP_JIT
    var page = external_call["mmap", VoidPtr](
        C_NULL,
        c_int(PAGE_BYTES),
        c_int(PROT_RWX),
        c_int(flags),
        c_int(-1),
        c_int(0),
    )
    if page == _mmap_failed():
        raise Error("tui.tea.signals: code page mmap failed")
    return page


def _patch64(
    code_bytes: Pointer[mut=True, U8, MutUntrackedOrigin], off: Int, value: Int
):
    for k in range(8):
        code_bytes[unsafe_offset=off + k] = UInt8((value >> (8 * k)) & 0xFF)


struct SignalBroker:
    """Watched signals plus the upstream handler semantics (RT-064..RT-066).

    The broker is the piece the runtime loop polls; it maps raw signal
    deliveries onto `SignalEvent`s following tea.go `handleSignals`:
    SIGINT/SIGTERM are one-shot (after one message the default
    disposition is restored, like Go's signal.Stop), SIGWINCH repeats
    (every delivery re-checks the window size, RT-068), and SIGCONT is
    internal to `suspend_process` and never surfaced. While
    `ignore_signals` is set, deliveries are dropped (RT-065). The W0.2
    spike's generic-message loop lives in the application module
    (cross-module generic value flow is unsafe; see src/tea/program.mojo),
    so the app loop turns `SignalEvent`s into `Msg[A]` itself:
    SIGINT -> `Msg.interrupt()`, SIGTERM -> `Msg.quit()`.

    Contains a `RawMutex`; pin it where it is created.
    """

    var _page: SignalPage
    var _lock: RawMutex
    var _ignore: Bool
    var _cancelled: Bool
    var _finished: Bool
    var _watched: List[Int]
    var _seen: List[Int]

    def __init__(out self, sigs: List[Int]) raises:
        self._page = SignalPage()
        self._lock = RawMutex()
        self._ignore = False
        self._cancelled = False
        self._finished = False
        self._watched = List[Int]()
        self._seen = List[Int]()
        for i in range(len(sigs)):
            self._page.arm(sigs[i])
            self._watched.append(sigs[i])
            self._seen.append(self._page.count(sigs[i]))

    def set_ignore_signals(mut self, v: Bool):
        """RT-058/RT-059/RT-065: the ignore-signals latch, set around
        release/restore and by WithoutSignals."""
        self._lock.lock()
        self._ignore = v
        self._lock.unlock()

    def ignoring_signals(mut self) -> Bool:
        self._lock.lock()
        var v = self._ignore
        self._lock.unlock()
        return v

    def cancel(mut self):
        """RT-066: cancellation latch; `poll`/`wait_event` exit promptly."""
        self._lock.lock()
        self._cancelled = True
        self._lock.unlock()

    def cancelled(mut self) -> Bool:
        self._lock.lock()
        var v = self._cancelled
        self._lock.unlock()
        return v

    def finished(mut self) -> Bool:
        """RT-064: True once the one-shot INT/TERM message was delivered
        (the upstream handler goroutine has exited)."""
        self._lock.lock()
        var v = self._finished
        self._lock.unlock()
        return v

    def cont_count(mut self) -> Int:
        """Current SIGCONT delivery count (for `suspend_process`)."""
        return self._page.count(SIGCONT)

    def poll(mut self) -> Optional[SignalEvent]:
        """Non-blocking check for a new signal delivery.

        Returns None when nothing new arrived, when signals are ignored
        (RT-065: dropped), when the broker is cancelled or finished, or
        when the delivery was SIGCONT (internal to suspend). A SIGINT or
        SIGTERM event is reported at most once (RT-064); afterwards the
        default disposition is restored so a second real kill terminates
        the process, exactly like Go's unregistered handler.
        """
        var moved = List[Int]()
        for i in range(len(self._watched)):
            var sig = self._watched[i]
            var now = self._page.count(sig)
            if now > self._seen[i]:
                moved.append(sig)
            self._seen[i] = now
        if len(moved) == 0:
            return Optional[SignalEvent](None)
        var last = moved[len(moved) - 1]
        if last == SIGCONT:
            # SIGCONT is suspend-internal: swallow it silently
            return Optional[SignalEvent](None)
        self._lock.lock()
        var ignored = self._ignore
        var cancelled = self._cancelled
        var finished = self._finished
        if (
            (last == SIGINT or last == SIGTERM)
            and not ignored
            and not cancelled
            and not finished
        ):
            self._finished = True  # one message, then the handler exits
        self._lock.unlock()
        if ignored or cancelled or finished:
            return Optional[SignalEvent](None)
        if last == SIGINT or last == SIGTERM:
            self._page.restore_default(last)
        return Optional[SignalEvent](SignalEvent(signo=last))

    def wait_event(mut self, timeout_s: Float64) -> Optional[SignalEvent]:
        """Bounded wait for the next signal event (RT-066: returns
        promptly on cancellation; the underlying waits are slices of at
        most 10 ms)."""
        var deadline = _now_ms() + Int(timeout_s * 1000.0)
        var spins = 0
        while True:
            var ev = self.poll()
            if ev is not None:
                return ev^
            if self.cancelled() or self.finished():
                return Optional[SignalEvent](None)
            if _now_ms() >= deadline:
                return Optional[SignalEvent](None)
            # a few yield-only spins first: a signal raised by our own
            # kill(2) is usually delivered (and recorded) within them;
            # sleeping only bounds the rare late-delivery case (Mojo's
            # sleep has tens-of-ms granularity on macOS)
            if spins < 20:
                _yield_slice()
                spins += 1
            else:
                sleep(0.01)

    def wait_cont(mut self, before: Int, timeout_s: Float64) -> Bool:
        """Block until a SIGCONT delivery is observed (RT-061), i.e. the
        counter grew past `before`. Bounded by `timeout_s`."""
        var deadline = _now_ms() + Int(timeout_s * 1000.0)
        var spins = 0
        while True:
            if self._page.count(SIGCONT) > before:
                return True
            if _now_ms() >= deadline:
                return False
            if spins < 20:
                _yield_slice()
                spins += 1
            else:
                sleep(0.01)


def suspend_process(mut broker: SignalBroker) raises -> Bool:
    """RT-061: SIGTSTP to the process group, block until SIGCONT.

    The caller's process group must be isolated (the stop hits every
    member); cmd/w34suspend (setsid) is the canonical isolated caller
    and tests/test_w34_suspend.mojo drives it. SIGTSTP keeps its default
    stop disposition (the broker never arms it); SIGCONT must be armed
    so the resume is observable. Returns True if SIGCONT was observed.

    Robustness deviation from upstream (documented in
    docs/decisions/w3-4-signals-exec.md): in an *orphaned* process group — any
    headless environment, where no parent session owns a controlling
    terminal — the kernel discards job-control stop signals, so the
    SIGTSTP above would never stop the process (upstream Go has the
    same failure mode there). If we are still running after a grace
    window (a real stop would have paused us inside it, and a resume
    during the window is already visible in the counter), we send
    SIGSTOP, which is not subject to the orphan rule, to make the stop
    real. In an interactive terminal the fallback never fires.
    """
    var before = broker.cont_count()
    raise_signal(0, SIGTSTP)
    sleep(0.1)
    if broker.cont_count() == before:
        # still running: the group was orphaned and discarded the TSTP
        raise_signal(0, SIGSTOP)
    # The group is now stopped (one way or the other); an external
    # SIGCONT resumes us and the trampoline records it. Poll until then.
    return broker.wait_cont(before, 60.0)
