"""tui.tea.harness: W3.3 — the headless test harness (02-runtime §4.15).

In-memory input and output for tea programs, so tests and goldens run
without a terminal (RT-160), byte-deterministically under a fixed
environment and size (RT-161), and through a `teatest`-equivalent
`TestProgram` surface: `send`, `type_text`, `wait_for(predicate,
timeout)`, `final_model`, `final_output`, `quit` and the initial term size
(RT-162).

Shape forced by the W0.2 toolchain findings (see
docs/decisions/w0-2-commands-callbacks-threads.md and
docs/decisions/w3-3-headless-harness.md):

- **Cooperative, single-threaded stepping.** Foreign pthreads cannot
  reliably pop from the message queue, so the app loop runs on the test's
  main thread; instead of real threads and real time, `step`/`run`/
  `wait_for` interleave the scripted input, sent messages and timers in a
  fixed order: queued messages first (FIFO), then the next scripted key.
  Determinism is the feature (RT-161), so the harness never sleeps and
  never spawns a thread; the wall-clock `timeout_s` on `wait_for` is only
  a safety valve.
- **POD-only generic flow.** Values of generic types are corrupted when
  non-POD payloads cross module instantiation boundaries (W0.2 spike
  finding), so the harness only moves `Msg[A]`/`Cmd[A]` with POD payloads,
  and the model must be POD too (it is copied into `final_model`). Apps
  with heap-owning models keep the per-application loop pattern from
  examples/counter.mojo and use `MemoryInput`/`MemoryOutput`/
  `HeadlessOptions` directly.
- **No terminal setup.** Memory I/O is never a tty (`tty_input`/
  `tty_output` return False), so the raw-mode hook is never taken
  (RT-160); the harness contains no termios path at all.
- **Timers fire in order.** A `TickCmd` returned by `update` fires as the
  next queued message (a deterministic stand-in); real `tick`/`every`
  timing is W3.2 and real frame pacing is W3.7.
- **Frame encoding.** One rendered frame is recorded as the view bytes
  followed by a newline — the headless stand-in for the renderer byte
  stream. W3.7's view-to-terminal renderer replaces it; the upstream
  bubbletea program goldens (tests/goldens/bubbletea/program/) apply from
  that task on (see docs/decisions/w3-3-headless-harness.md).

Startup message order, as far as the spike's closed union allows
(02-runtime §4.1/§4.2): the initial view is rendered once before any
message (RT-003), then a `WindowSizeMsg` with the configured size — the
`WithWindowSize` hook (RT-160) — is delivered like a normal message.
`ColorProfileMsg` and `EnvMsg` do not exist in the closed union yet; they
land with W3.1/W3.6, which will deliver them at startup then. `QuitMsg`
is consumed by the runtime without reaching `update` (RT-006) and the
final model is rendered once more before the run ends (RT-009).
"""

from std.collections import List
from std.utils import Variant

from tui.tea.ffi import now_ns
from tui.tea.messages import Msg
from tui.tea.cmd import Cmd, NoCmd, EmitCmd, TickCmd, QuitCmd
from tui.tea.queue import MsgQueue
from tui.term.key import KEY_ENTER


# ---- fixed environment -----------------------------------------------------


@fieldwise_init
struct HeadlessOptions(Copyable, Movable):
    """Headless run configuration: the initial term size (the
    `WithWindowSize` hook, RT-160/RT-162) and the fixed TERM environment
    (RT-161). No other env keys exist headlessly; `TestProgram.getenv`
    answers from here."""

    var width: Int
    var height: Int
    var term: String

    @staticmethod
    def defaults() -> HeadlessOptions:
        return HeadlessOptions(width=80, height=24, term="xterm-256color")

    @staticmethod
    def with_window_size(
        width: Int, height: Int, term: String = "xterm-256color"
    ) -> HeadlessOptions:
        return HeadlessOptions(width=width, height=height, term=term)


# ---- in-memory input and output ---------------------------------------------


def _decode_rune(buf: List[UInt8], i: Int, n: Int) -> Tuple[Int, Int]:
    """Strict UTF-8 decode at buf[i] -> (codepoint, size).

    Invalid input decodes as U+FFFD with size 1 (Go utf8.DecodeRune
    semantics, as in tui.term.mode_encoders).
    """
    var b0 = Int(buf[i])
    if b0 < 0x80:
        return (b0, 1)
    var need: Int
    var cp: Int
    var lo: Int
    if b0 < 0xC2:
        return (0xFFFD, 1)
    if b0 < 0xE0:
        need = 1
        cp = b0 & 0x1F
        lo = 0x80
    elif b0 < 0xF0:
        need = 2
        cp = b0 & 0x0F
        lo = 0x800
    elif b0 < 0xF5:
        need = 3
        cp = b0 & 0x07
        lo = 0x10000
    else:
        return (0xFFFD, 1)
    if i + need >= n:
        return (0xFFFD, 1)
    var k = 1
    while k <= need:
        var b = Int(buf[i + k])
        if b < 0x80 or b >= 0xC0:
            return (0xFFFD, 1)
        cp = (cp << 6) | (b & 0x3F)
        k += 1
    if cp < lo or (cp >= 0xD800 and cp <= 0xDFFF) or cp > 0x10FFFF:
        return (0xFFFD, 1)
    return (cp, 1 + need)


def _key_code_for_rune(cp: Int) -> Int:
    """Map one typed code point to its key code: LF and CR both mean Enter
    (KEY_ENTER, 0x0D, the wave-1 key model); everything else maps to
    itself. Full input translation (escape sequences, kitty, dead keys)
    is W3.6's task; headless typing stays on this minimal, documented
    mapping (RT-162 type_text)."""
    if cp == 0x0A or cp == 0x0D:
        return KEY_ENTER
    return cp


def text_key_codes(text: String) -> List[Int]:
    """The key codes for typing `text` (RT-162 `type_text`), one per code
    point, via `_key_code_for_rune`."""
    var buf = List[UInt8]()
    for b in text.bytes():
        buf.append(b)
    var codes = List[Int]()
    var i = 0
    var n = len(buf)
    while i < n:
        var r = _decode_rune(buf, i, n)
        codes.append(_key_code_for_rune(r[0]))
        i += r[1]
    return codes^


struct MemoryInput(Copyable, Movable):
    """In-memory scripted input (the `WithInput(bytes)` hook, RT-160): the
    script's code points are consumed one per step, as key presses, when
    the message queue is empty. Never a tty."""

    var _bytes: List[UInt8]
    var _pos: Int

    def __init__(out self, script: String):
        self._bytes = List[UInt8]()
        for b in script.bytes():
            self._bytes.append(b)
        self._pos = 0

    @staticmethod
    def from_string(script: String) -> MemoryInput:
        return MemoryInput(script)

    def is_tty(self) -> Bool:
        return False

    def remaining(self) -> Int:
        return len(self._bytes) - self._pos

    def next_key(mut self) -> Optional[Int]:
        """The next scripted key code, or None when the script is
        exhausted."""
        var n = len(self._bytes)
        if self._pos >= n:
            return Optional[Int](None)
        var r = _decode_rune(self._bytes, self._pos, n)
        self._pos += r[1]
        return Optional[Int](_key_code_for_rune(r[0]))


struct MemoryOutput(Copyable, Movable):
    """In-memory output capture (the `WithOutput(writer)` hook, RT-160):
    every byte the program writes, in order — the exact stream golden
    tests compare (RT-161). Never a tty."""

    var _buf: String
    var _writes: Int

    def __init__(out self):
        self._buf = String()
        self._writes = 0

    def is_tty(self) -> Bool:
        return False

    def write(mut self, chunk: String):
        self._buf += chunk
        self._writes += 1

    def write_frame(mut self, frame: String):
        """Record one rendered frame: the view bytes then a newline (the
        headless frame encoding; W3.7's renderer replaces it)."""
        self._buf += frame
        self._buf += "\n"
        self._writes += 1

    def buffer(self) -> String:
        return self._buf

    def byte_length(self) -> Int:
        var n = 0
        for _ in self._buf.bytes():
            n += 1
        return n

    def writes(self) -> Int:
        return self._writes

    def contains(self, needle: String) -> Bool:
        return output_contains(self._buf, needle)

    def escaped(self) -> String:
        """A readable form of the captured bytes (newlines, tabs, ESC and
        other non-printables escaped) for assertion messages."""
        var out = String()
        for b in self._buf.bytes():
            var v = Int(b)
            if v == 0x0A:
                out += "\\n"
            elif v == 0x09:
                out += "\\t"
            elif v == 0x0D:
                out += "\\r"
            elif v == 0x1B:
                out += "\\e"
            elif v >= 0x20 and v < 0x7F:
                out += chr(v)
            else:
                out += "\\x" + String(v)
        return out


def output_contains(haystack: String, needle: String) -> Bool:
    """Substring test on raw bytes (std String has no contains on this
    toolchain); the shape `wait_for` predicates use."""
    var h = List[UInt8](capacity=haystack.byte_length())
    for b in haystack.bytes():
        h.append(b)
    var nd = List[UInt8](capacity=needle.byte_length())
    for b in needle.bytes():
        nd.append(b)
    var hn = len(h)
    var nn = len(nd)
    if nn == 0:
        return True
    if nn > hn:
        return False
    for i in range(hn - nn + 1):
        var hit = True
        for j in range(nn):
            if Int(h[i + j]) != Int(nd[j]):
                hit = False
                break
        if hit:
            return True
    return False


# ---- the TestProgram facade (RT-162) ----------------------------------------


struct TestProgram[M: Copyable & Deinitable, A: Copyable & Deinitable]:
    """The teatest-equivalent program facade: configuration, scripted
    input, captured output and the message queue, driven cooperatively by
    `step`/`run`/`wait_for`.

    `M` is the app model type and `A` the app message union; both must be
    POD while the cross-module generic-instantiation bug stands (W0.2; the
    model is copied for `final_model`).
    """

    var options: HeadlessOptions
    var input: MemoryInput
    var output: MemoryOutput
    var msg_queue: MsgQueue[Msg[Self.A]]
    var _started: Bool
    var _finished: Bool
    var _final: Optional[Self.M]

    def __init__(out self, var options: HeadlessOptions, var input: MemoryInput):
        self.options = options^
        self.input = input^
        self.output = MemoryOutput()
        self.msg_queue = MsgQueue[Msg[Self.A]]()
        self._started = False
        self._finished = False
        self._final = Optional[Self.M](None)

    # -- RT-160 hooks: memory I/O is never a tty, so no raw mode ----------

    def tty_input(self) -> Bool:
        return False

    def tty_output(self) -> Bool:
        return False

    def getenv(self, key: String) -> String:
        """The fixed headless environment (RT-161): TERM comes from the
        options; no other keys exist."""
        if key == "TERM":
            return self.options.term
        return ""

    # -- RT-162 surface ----------------------------------------------------

    def window_size(self) -> Tuple[Int, Int]:
        """The initial term size (the `WithWindowSize` hook)."""
        return (self.options.width, self.options.height)

    def send(mut self, var msg: Msg[Self.A]):
        """Queue one message; a send before the first step is retained and
        delivered when the loop runs (RT-016 shape, cooperatively)."""
        _ = self.msg_queue.push(msg^)

    def send_key(mut self, key_code: Int):
        _ = self.msg_queue.push(Msg[Self.A].key(key_code))

    def type_text(mut self, text: String):
        """Type `text` as one key press per code point (RT-162)."""
        var codes = text_key_codes(text)
        for i in range(len(codes)):
            self.send_key(codes[i])

    def quit(mut self, code: Int = 0):
        """Request a graceful quit (RT-162): queues a QuitMsg, which the
        runtime consumes without reaching update (RT-006) after one final
        render (RT-009)."""
        _ = self.msg_queue.push(Msg[Self.A].quit(code))

    def final_output(self) -> String:
        """Every byte written so far (RT-162)."""
        return self.output.buffer()

    def final_model(mut self) raises -> Self.M:
        """The model as it stood when the run ended (RT-162); raises if the
        program has not run."""
        if self._final is None:
            raise Error("teatest final_model: the program has not finished")
        return self._final.value().copy()

    # -- state --------------------------------------------------------------

    def is_finished(self) -> Bool:
        return self._finished

    def has_pending_work(mut self) -> Bool:
        """Whether stepping can still deliver anything: startup messages,
        queued messages, or scripted input."""
        if self._finished:
            return False
        if not self._started:
            return True
        if self.msg_queue.size() > 0:
            return True
        return self.input.remaining() > 0


# ---- the cooperative loop ---------------------------------------------------


def _enqueue_leaf[
    M: Copyable & Deinitable, A: Copyable & Deinitable
](
    mut program: TestProgram[M, A],
    var leaf: Variant[NoCmd, EmitCmd[A], TickCmd, QuitCmd],
) raises:
    """Execute one leaf command by enqueueing its effect (D2: commands are
    data; the main loop is the only consumer)."""
    if leaf.isa[NoCmd]():
        return
    if leaf.isa[EmitCmd[A]]():
        var e = leaf^.unwrap[EmitCmd[A]]()
        _ = program.msg_queue.push(e.msg.copy())
        return
    if leaf.isa[TickCmd]():
        _ = leaf^.unwrap[TickCmd]()
        # headless timer stand-in: the tick fires as the next message
        # (W3.2 owns real timing)
        _ = program.msg_queue.push(Msg[A].tick(now_ns()))
        return
    var q = leaf^.unwrap[QuitCmd]()
    _ = program.msg_queue.push(Msg[A].quit(q.code))


def _deliver[
    M: Copyable & Deinitable,
    A: Copyable & Deinitable,
    FUpdate: (def(mut M, var Msg[A]) raises -> Cmd[A]),
    FView: (def(M) raises -> String),
](
    mut model: M,
    mut program: TestProgram[M, A],
    update_fn: FUpdate,
    view_fn: FView,
    var msg: Msg[A],
) raises -> Bool:
    """Deliver one message to the app and execute the returned command;
    False when this message ended the run."""
    # QuitMsg is consumed by the runtime, never delivered to update
    # (RT-006); graceful quit renders the final model once more (RT-009).
    if msg.is_quit():
        program.output.write_frame(view_fn(model))
        program.msg_queue.close()
        program._finished = True
        var quit_snap = model.copy()
        program._final = Optional[M](quit_snap^)
        return False
    var cmd = update_fn(model, msg^)
    # the view runs after every update (RT-005)
    program.output.write_frame(view_fn(model))
    if cmd.is_emit():
        var e = cmd^.take_emit()
        _ = program.msg_queue.push(e.msg.copy())
    elif cmd.is_quit():
        _ = program.msg_queue.push(Msg[A].quit())
    elif cmd.is_tick():
        # headless timer stand-in (see _enqueue_leaf)
        _ = program.msg_queue.push(Msg[A].tick(now_ns()))
    elif cmd.is_batch():
        var b = cmd^.take_batch()
        for i in range(len(b.items)):
            _enqueue_leaf(program, b.items[i].copy())
    elif cmd.is_sequence():
        var s = cmd^.take_sequence()
        for i in range(len(s.items)):
            _enqueue_leaf(program, s.items[i].copy())
    return True


def step[
    M: Copyable & Deinitable,
    A: Copyable & Deinitable,
    FUpdate: (def(mut M, var Msg[A]) raises -> Cmd[A]),
    FView: (def(M) raises -> String),
](
    mut model: M,
    mut program: TestProgram[M, A],
    update_fn: FUpdate,
    view_fn: FView,
) raises -> Bool:
    """Advance the headless program by one message; False once finished.

    First call renders the initial view before any message (RT-003) and
    queues the startup `WindowSizeMsg` from the options (RT-160). After
    that, one step delivers one queued message (FIFO) or, when the queue
    is empty, the next scripted key; an idle program (nothing queued, no
    script left) steps in place.
    """
    if program.is_finished():
        return False
    if not program._started:
        program._started = True
        program.output.write_frame(view_fn(model))
        _ = program.msg_queue.push(
            Msg[A].window(program.options.width, program.options.height)
        )
    var maybe = program.msg_queue.try_pop()
    if maybe is not None:
        var queued = maybe.value().copy()
        return _deliver(model, program, update_fn, view_fn, queued^)
    var key = program.input.next_key()
    if key is None:
        return True
    var typed = Msg[A].key(key.value())
    return _deliver(model, program, update_fn, view_fn, typed^)


def run[
    M: Copyable & Deinitable,
    A: Copyable & Deinitable,
    FUpdate: (def(mut M, var Msg[A]) raises -> Cmd[A]),
    FView: (def(M) raises -> String),
](
    mut model: M,
    mut program: TestProgram[M, A],
    update_fn: FUpdate,
    view_fn: FView,
) raises:
    """Run to completion: until a graceful quit, or until the script and
    queue drain (a headless program with no pending input is idle, not
    finished). The caller's model is the final model; a copy is also kept
    for `TestProgram.final_model`. A step budget bounds runaway emit
    loops."""
    var steps = 0
    while True:
        if program.is_finished():
            break
        if not program.has_pending_work():
            break
        steps += 1
        if steps > 200_000:
            raise Error(
                "headless run exceeded the step budget (update emitting forever?)"
            )
        _ = step(model, program, update_fn, view_fn)
    if program._final is None:
        var snap = model.copy()
        program._final = Optional[M](snap^)


def wait_for[
    M: Copyable & Deinitable,
    A: Copyable & Deinitable,
    FUpdate: (def(mut M, var Msg[A]) raises -> Cmd[A]),
    FView: (def(M) raises -> String),
    FPred: (def(String) raises -> Bool),
](
    mut model: M,
    mut program: TestProgram[M, A],
    update_fn: FUpdate,
    view_fn: FView,
    predicate: FPred,
    timeout_s: Float64,
) raises:
    """Step until `predicate(output_so_far)` holds (teatest's WaitFor).

    Raises when the program finishes first, when no pending input means
    the predicate can never hold, or when the wall-clock timeout expires —
    the timeout is a safety valve only: stepping itself is deterministic.
    """
    var deadline_ns = now_ns() + Int(timeout_s * 1_000_000_000.0)
    while True:
        if predicate(program.output.buffer()):
            return
        if program.is_finished():
            raise Error("teatest wait_for: program finished before the predicate held")
        if not program.has_pending_work():
            raise Error(
                "teatest wait_for: no pending input; the predicate can never hold"
            )
        if now_ns() > deadline_ns:
            raise Error("teatest wait_for: timed out after " + String(timeout_s) + "s")
        _ = step(model, program, update_fn, view_fn)
