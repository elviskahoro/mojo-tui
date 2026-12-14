"""tui.tea.cmd: commands as data (README D2; 02-runtime §3.2/§4.3, W3.2).

A `Cmd[A]` is pure data describing an effect the runtime performs, never a
closure: Mojo 1.2 lambdas capture by reference only, so a closure that
captured model state could not soundly escape into another thread, and
callable trait types are generic constraints, not storable fields (W0.2
findings, docs/decisions/w0-2-commands-callbacks-threads.md). Commands-as-
data also keeps commands inspectable in unit tests without running them —
the property the upstream cursor race test depends on (03-components §3.2).

W3.2 (02-runtime §4.3) on top of the W0.2 spike:

- **Compaction** (RT-036, RT-037): `batch()`/`sequence()` drop `none`
  commands; 0 valid children compact to `none()`, exactly 1 valid child
  compacts to that command itself, anything else becomes a
  `BatchCmd`/`SequenceCmd`. Mirrors upstream `compactCmds` exactly.
- **Nested groups** (RT-040, RT-041): a nested batch/sequence child is
  kept as a *group* in the parent's item list (begin/end markers), so a
  sequence inside a batch still runs its children in order and a batch
  inside a sequence still completes before the next sequence child. A
  `List[Cmd[A]]` field is not expressible directly (a Cmd variant member
  holding `List[Cmd[A]]` is mutually recursive and the compiler cannot
  prove `Deinitable`), so groups are encoded as flat token lists with
  `GroupCmd`/`EndCmd` markers; see docs/decisions/w3-2-commands.md.
- **Timers** (RT-043..RT-046): `tick(d)` records its fire deadline at
  *construction* (monotonic `now_ns()` clock) — the timer starts when the
  command is created, not when it is executed. `every(d)` records the next
  wall-clock multiple of `d` (epoch `wall_ns()` clock) at construction.
  Both fire exactly once; repetition is the app returning a new command
  from `update` (RT-045).
- **Execution** (`run_cmd`): the canonical executor — `none` is a no-op
  (RT-034), `emit`/`quit` deliver their message through the message queue
  (`send`, RT-035's delivery leg), timers wait until their recorded
  deadline and then deliver one `TickMsg`, and batch/sequence execute
  their children (nested groups recursively, never delivered as messages,
  RT-041/RT-042). It is sequential: the *threading* of command execution
  (each command off the event-loop thread, batch children concurrently,
  RT-035/RT-038) is assembled by the runtime around it — spawn sites must
  live in the application module on this toolchain (W0.2 finding:
  `pthread_create` entries through generic parameters SIGBUS), and the
  W3.2 tests prove the threaded shapes with app-local workers.
"""

from std.collections import List
from std.time import sleep
from std.utils import Variant

from tui.tea.ffi import now_ns, wall_ns
from tui.tea.messages import Msg
from tui.tea.queue import MsgQueue
from tui.tea.terminal import (
    set_clipboard_seq,
    read_clipboard_seq,
    request_background_color_seq,
    request_foreground_color_seq,
    request_cursor_color_seq,
    request_cursor_position_seq,
    request_terminal_version_seq,
    request_capability_seq,
)


struct NoCmd(Copyable, Movable):
    """The inert command (a unit) — skipped everywhere (RT-034)."""

    def __init__(out self):
        pass


@fieldwise_init
struct EmitCmd[A: Copyable & Deinitable](Copyable, Movable):
    """Deliver a fixed message via `send`."""

    var msg: Msg[Self.A]


@fieldwise_init
struct TickCmd(Copyable, Movable):
    """One-shot timer (RT-043): fire `delay_s` after *construction*.

    `deadline_ns` is captured when `Cmd.tick` builds the command (the
    monotonic `now_ns()` clock), so the timer starts at construction, not
    at execution; `run_cmd` waits until that deadline whatever the
    execution delay was.
    """

    var delay_s: Float64
    var deadline_ns: Int


@fieldwise_init
struct EveryCmd(Copyable, Movable):
    """One-shot wall-clock-aligned timer (RT-044).

    `deadline_ns` is the next wall-clock multiple of `interval_s` (epoch
    `wall_ns()` clock), captured at construction. Alignment matches
    upstream `Every` for intervals that divide a day evenly (the Go
    `Truncate` base differs from the Unix epoch only by a whole number of
    days); see docs/decisions/w3-2-commands.md for the divergence note.
    """

    var interval_s: Float64
    var deadline_ns: Int


@fieldwise_init
struct QuitCmd(Copyable, Movable):
    """Ask the runtime to quit; delivers a `QuitMsg` via `send`."""

    var code: Int


@fieldwise_init
struct RawCmd(Copyable, Movable):
    """Queue raw terminal output (RT-116 as a Cmd value): a query or other
    escape sequence the Program writes before the next frame. Data only;
    no terminal is touched until the Program executes it. The standalone
    `run_cmd` executor has no terminal and ignores it."""

    var seq: String


@fieldwise_init
struct GroupCmd(Copyable, Movable):
    """Begin-marker for a nested batch/sequence group (RT-040, RT-041).

    The group's child tokens follow until the matching `EndCmd`. Kept as a
    marker pair because a recursive `List[Cmd[A]]` member cannot satisfy
    `Deinitable` on this toolchain (W0.2 finding).
    """

    var is_batch: Bool


struct EndCmd(Copyable, Movable):
    """End-marker matching the most recent open `GroupCmd`."""

    def __init__(out self):
        pass


@fieldwise_init
struct BatchCmd[A: Copyable & Deinitable](Copyable, Movable):
    """Run the child commands; no ordering guarantee between children
    (RT-038) — the sequential executor runs them in list order, which is
    one valid order; the runtime provides real concurrency."""

    var items: List[
        Variant[
            NoCmd,
            EmitCmd[Self.A],
            TickCmd,
            EveryCmd,
            QuitCmd,
            RawCmd,
            GroupCmd,
            EndCmd,
        ]
    ]


@fieldwise_init
struct SequenceCmd[A: Copyable & Deinitable](Copyable, Movable):
    """Run the child commands serially, in order (RT-039); a nested batch
    child completes before the next child runs (RT-040)."""

    var items: List[
        Variant[
            NoCmd,
            EmitCmd[Self.A],
            TickCmd,
            EveryCmd,
            QuitCmd,
            RawCmd,
            GroupCmd,
            EndCmd,
        ]
    ]


@fieldwise_init
struct Cmd[A: Copyable & Deinitable](Copyable, Movable):
    """A command: pure data describing an effect the runtime performs."""

    var _v: Variant[
        NoCmd,
        EmitCmd[Self.A],
        TickCmd,
        EveryCmd,
        QuitCmd,
        RawCmd,
        BatchCmd[Self.A],
        SequenceCmd[Self.A],
    ]

    comptime VariantOf = Variant[
        NoCmd,
        EmitCmd[Self.A],
        TickCmd,
        EveryCmd,
        QuitCmd,
        RawCmd,
        BatchCmd[Self.A],
        SequenceCmd[Self.A],
    ]

    comptime Item = Variant[
        NoCmd,
        EmitCmd[Self.A],
        TickCmd,
        EveryCmd,
        QuitCmd,
        RawCmd,
        GroupCmd,
        EndCmd,
    ]

    def __init__(out self, var n: NoCmd):
        self._v = Self.VariantOf(n^)

    def __init__(out self, var e: EmitCmd[Self.A]):
        self._v = Self.VariantOf(e^)

    def __init__(out self, var t: TickCmd):
        self._v = Self.VariantOf(t^)

    def __init__(out self, var ev: EveryCmd):
        self._v = Self.VariantOf(ev^)

    def __init__(out self, var q: QuitCmd):
        self._v = Self.VariantOf(q^)

    def __init__(out self, var r: RawCmd):
        self._v = Self.VariantOf(r^)

    def __init__(out self, var b: BatchCmd[Self.A]):
        self._v = Self.VariantOf(b^)

    def __init__(out self, var s: SequenceCmd[Self.A]):
        self._v = Self.VariantOf(s^)

    # ---- constructors ------------------------------------------------------

    @staticmethod
    def none() -> Cmd[Self.A]:
        var n = NoCmd()
        return Cmd[Self.A](n^)

    @staticmethod
    def emit(var msg: Msg[Self.A]) -> Cmd[Self.A]:
        return Cmd[Self.A](EmitCmd[Self.A](msg=msg^))

    @staticmethod
    def quit(code: Int = 0) -> Cmd[Self.A]:
        return Cmd[Self.A](QuitCmd(code=code))

    @staticmethod
    def raw(seq: String) -> Cmd[Self.A]:
        """RT-116: write `seq` to the terminal output (tea.Raw)."""
        return Cmd[Self.A](RawCmd(seq=seq))

    @staticmethod
    def read_clipboard() -> Cmd[Self.A]:
        return Self.raw(read_clipboard_seq())

    @staticmethod
    def set_clipboard(s: String) -> Cmd[Self.A]:
        return Self.raw(set_clipboard_seq(s))

    @staticmethod
    def request_background_color() -> Cmd[Self.A]:
        return Self.raw(request_background_color_seq())

    @staticmethod
    def request_foreground_color() -> Cmd[Self.A]:
        return Self.raw(request_foreground_color_seq())

    @staticmethod
    def request_cursor_color() -> Cmd[Self.A]:
        return Self.raw(request_cursor_color_seq())

    @staticmethod
    def request_cursor_position() -> Cmd[Self.A]:
        return Self.raw(request_cursor_position_seq())

    @staticmethod
    def request_terminal_version() -> Cmd[Self.A]:
        return Self.raw(request_terminal_version_seq())

    @staticmethod
    def request_capability(name: String) -> Cmd[Self.A]:
        return Self.raw(request_capability_seq(name))

    @staticmethod
    def tick(delay_s: Float64) -> Cmd[Self.A]:
        # RT-043: the timer starts at construction. The deadline is on the
        # monotonic now_ns() clock; run_cmd waits until it.
        var deadline_ns = now_ns() + Int(delay_s * 1_000_000_000.0)
        return Cmd[Self.A](TickCmd(delay_s=delay_s, deadline_ns=deadline_ns))

    @staticmethod
    def every(interval_s: Float64) raises -> Cmd[Self.A]:
        # RT-044: fire at the next wall-clock multiple of the interval.
        # The deadline is on the epoch wall_ns() clock.
        var interval_ns = Int(interval_s * 1_000_000_000.0)
        if interval_ns <= 0:
            raise Error("Cmd.every requires a positive interval")
        var n = wall_ns()
        var deadline_ns = (n // interval_ns) * interval_ns + interval_ns
        return Cmd[Self.A](EveryCmd(interval_s=interval_s, deadline_ns=deadline_ns))

    @staticmethod
    def _valid_children(var items: List[Cmd[Self.A]]) -> List[Cmd[Self.A]]:
        """The non-none children, in order (RT-036/RT-037 nil-drop)."""
        var valid = List[Cmd[Self.A]]()
        for i in range(len(items)):
            var c = items[i].copy()
            if not c.is_none():
                valid.append(c^)
        return valid^

    @staticmethod
    def batch(var items: List[Cmd[Self.A]]) raises -> Cmd[Self.A]:
        # RT-036: drop none children; 0 valid -> none, 1 valid -> that
        # command itself, else a BatchCmd over the remaining children.
        var valid = Self._valid_children(items^)
        if len(valid) == 0:
            return Cmd[Self.A].none()
        if len(valid) == 1:
            return valid[0].copy()
        var tokens = List[Self.Item]()
        for i in range(len(valid)):
            Self._encode(valid[i].copy(), tokens)
        return Cmd[Self.A](BatchCmd[Self.A](items=tokens^))

    @staticmethod
    def sequence(var items: List[Cmd[Self.A]]) raises -> Cmd[Self.A]:
        # RT-037: sequence applies the same compaction as batch.
        var valid = Self._valid_children(items^)
        if len(valid) == 0:
            return Cmd[Self.A].none()
        if len(valid) == 1:
            return valid[0].copy()
        var tokens = List[Self.Item]()
        for i in range(len(valid)):
            Self._encode(valid[i].copy(), tokens)
        return Cmd[Self.A](SequenceCmd[Self.A](items=tokens^))

    @staticmethod
    def _encode(var cmd: Cmd[Self.A], mut tokens: List[Self.Item]) raises:
        """Append `cmd` to `tokens` in its item form: a leaf command
        appends one leaf token; a batch/sequence appends a GroupCmd marker
        of its own kind, its already-encoded child tokens, and an EndCmd
        marker (RT-041: nesting is preserved as a group, never flattened
        into siblings — a sequence inside a batch keeps its ordering
        guarantee)."""
        if cmd.is_none():
            return
        if cmd.is_emit():
            # Borrowing read + explicit copy: consuming accessors on
            # heap-owning members cannot be proven sound in generic
            # context ("field destroyed out of the middle of a value").
            var e = cmd._v.unsafe_get[EmitCmd[Self.A]]().copy()
            tokens.append(Self.Item(e^))
            return
        if cmd.is_tick():
            var t = cmd^.take_tick()
            tokens.append(Self.Item(t^))
            return
        if cmd.is_every():
            var ev = cmd^.take_every()
            tokens.append(Self.Item(ev^))
            return
        if cmd.is_quit():
            var q = cmd^.take_quit()
            tokens.append(Self.Item(q^))
            return
        if cmd.is_raw():
            var r = cmd^.take_raw()
            tokens.append(Self.Item(r^))
            return
        var is_batch = cmd.is_batch()
        var marker = GroupCmd(is_batch=is_batch)
        tokens.append(Self.Item(marker^))
        if is_batch:
            var b = cmd._v.unsafe_get[BatchCmd[Self.A]]().copy()
            for i in range(len(b.items)):
                tokens.append(b.items[i].copy())
        else:
            var s = cmd._v.unsafe_get[SequenceCmd[Self.A]]().copy()
            for i in range(len(s.items)):
                tokens.append(s.items[i].copy())
        var end = EndCmd()
        tokens.append(Self.Item(end^))

    @staticmethod
    def from_leaf(var leaf: Self.Item) raises -> Cmd[Self.A]:
        """Wrap one item token back into a Cmd. Group and end markers are
        rejected: they only occur inside the encoded item lists of a
        batch/sequence, never as standalone commands."""
        if leaf.isa[NoCmd]():
            var n = leaf^.unwrap[NoCmd]()
            return Cmd[Self.A](n^)
        if leaf.isa[EmitCmd[Self.A]]():
            var e = leaf^.unwrap[EmitCmd[Self.A]]()
            return Cmd[Self.A](e^)
        if leaf.isa[TickCmd]():
            var t = leaf^.unwrap[TickCmd]()
            return Cmd[Self.A](t^)
        if leaf.isa[EveryCmd]():
            var ev = leaf^.unwrap[EveryCmd]()
            return Cmd[Self.A](ev^)
        if leaf.isa[QuitCmd]():
            var q = leaf^.unwrap[QuitCmd]()
            return Cmd[Self.A](q^)
        if leaf.isa[RawCmd]():
            var r = leaf^.unwrap[RawCmd]()
            return Cmd[Self.A](r^)
        raise Error("Cmd.from_leaf on a group/end marker token")

    # ---- consuming accessors ----------------------------------------------

    def take_emit(deinit self) raises -> EmitCmd[Self.A]:
        if not self._v.isa[EmitCmd[Self.A]]():
            raise Error("Cmd.take_emit on a non-emit command")
        return self._v^.unwrap[EmitCmd[Self.A]]()

    def take_tick(deinit self) raises -> TickCmd:
        if not self._v.isa[TickCmd]():
            raise Error("Cmd.take_tick on a non-tick command")
        return self._v^.unwrap[TickCmd]()

    def take_every(deinit self) raises -> EveryCmd:
        if not self._v.isa[EveryCmd]():
            raise Error("Cmd.take_every on a non-every command")
        return self._v^.unwrap[EveryCmd]()

    def take_quit(deinit self) raises -> QuitCmd:
        if not self._v.isa[QuitCmd]():
            raise Error("Cmd.take_quit on a non-quit command")
        return self._v^.unwrap[QuitCmd]()

    def take_raw(deinit self) raises -> RawCmd:
        if not self._v.isa[RawCmd]():
            raise Error("Cmd.take_raw on a non-raw command")
        return self._v^.unwrap[RawCmd]()

    def take_batch(deinit self) raises -> BatchCmd[Self.A]:
        if not self._v.isa[BatchCmd[Self.A]]():
            raise Error("Cmd.take_batch on a non-batch command")
        return self._v^.unwrap[BatchCmd[Self.A]]()

    def take_sequence(deinit self) raises -> SequenceCmd[Self.A]:
        if not self._v.isa[SequenceCmd[Self.A]]():
            raise Error("Cmd.take_sequence on a non-sequence command")
        return self._v^.unwrap[SequenceCmd[Self.A]]()

    # ---- borrowing inspection (no execution) ------------------------------

    def is_none(self) -> Bool:
        return self._v.isa[NoCmd]()

    def is_emit(self) -> Bool:
        return self._v.isa[EmitCmd[Self.A]]()

    def is_tick(self) -> Bool:
        return self._v.isa[TickCmd]()

    def is_every(self) -> Bool:
        return self._v.isa[EveryCmd]()

    def is_quit(self) -> Bool:
        return self._v.isa[QuitCmd]()

    def is_raw(self) -> Bool:
        return self._v.isa[RawCmd]()

    def raw_seq(self) raises -> String:
        if not self._v.isa[RawCmd]():
            raise Error("Cmd.raw_seq on a non-raw command")
        return self._v.unsafe_get[RawCmd]().seq

    def is_batch(self) -> Bool:
        return self._v.isa[BatchCmd[Self.A]]()

    def is_sequence(self) -> Bool:
        return self._v.isa[SequenceCmd[Self.A]]()

    def tick_delay_s(self) raises -> Float64:
        if not self._v.isa[TickCmd]():
            raise Error("Cmd.tick_delay_s on a non-tick command")
        return self._v.unsafe_get[TickCmd]().delay_s

    def tick_deadline_ns(self) raises -> Int:
        if not self._v.isa[TickCmd]():
            raise Error("Cmd.tick_deadline_ns on a non-tick command")
        return self._v.unsafe_get[TickCmd]().deadline_ns

    def every_interval_s(self) raises -> Float64:
        if not self._v.isa[EveryCmd]():
            raise Error("Cmd.every_interval_s on a non-every command")
        return self._v.unsafe_get[EveryCmd]().interval_s

    def every_deadline_ns(self) raises -> Int:
        if not self._v.isa[EveryCmd]():
            raise Error("Cmd.every_deadline_ns on a non-every command")
        return self._v.unsafe_get[EveryCmd]().deadline_ns

    def kind(self) -> String:
        """Human-readable tag; lets tests assert command shape without
        running it (03-components §3.2)."""
        if self.is_none():
            return "none"
        if self.is_emit():
            return "emit"
        if self.is_tick():
            return "tick"
        if self.is_every():
            return "every"
        if self.is_quit():
            return "quit"
        if self.is_raw():
            return "raw"
        if self.is_batch():
            return "batch"
        return "sequence"

    def shape(self) raises -> String:
        """Structural description including nested groups, e.g.
        `batch[emit,seq[tick,quit]]`. Leaves are named by kind only; the
        compaction golden (RT-036/RT-037) pins these strings."""
        if self.is_batch():
            var b = self._v.unsafe_get[BatchCmd[Self.A]]().copy()
            return "batch[" + _shape_tokens[Self.A](b.items) + "]"
        if self.is_sequence():
            var s = self._v.unsafe_get[SequenceCmd[Self.A]]().copy()
            return "seq[" + _shape_tokens[Self.A](s.items) + "]"
        return self.kind()


def _shape_tokens[
    A: Copyable & Deinitable
](
    items: List[
        Variant[
            NoCmd,
            EmitCmd[A],
            TickCmd,
            EveryCmd,
            QuitCmd,
            RawCmd,
            GroupCmd,
            EndCmd,
        ]
    ]
) -> String:
    # Comma rules: no comma right after an opening marker; no comma before
    # a closing marker; every other token boundary takes one.
    var out = String()
    var prev_was_open = True
    for i in range(len(items)):
        var tok = items[i].copy()
        if tok.isa[GroupCmd]():
            if not prev_was_open:
                out = out + ","
            var g = tok^.unwrap[GroupCmd]()
            if g.is_batch:
                out = out + "batch["
            else:
                out = out + "seq["
            prev_was_open = True
            continue
        if tok.isa[EndCmd]():
            out = out + "]"
            prev_was_open = False
            continue
        if not prev_was_open:
            out = out + ","
        if tok.isa[NoCmd]():
            out = out + "none"
        elif tok.isa[EmitCmd[A]]():
            out = out + "emit"
        elif tok.isa[TickCmd]():
            out = out + "tick"
        elif tok.isa[EveryCmd]():
            out = out + "every"
        elif tok.isa[RawCmd]():
            out = out + "raw"
        else:
            out = out + "quit"
        prev_was_open = False
    return out


# ---- the canonical executor (02-runtime §4.3) -------------------------------


def _wait_monotonic_ns(deadline_ns: Int):
    """Sleep until `deadline_ns` on the monotonic clock (at least; sleeps
    never undershoot, so the fire time is a lower bound)."""
    var remaining_ns = deadline_ns - now_ns()
    if remaining_ns > 0:
        sleep(Float64(remaining_ns) / 1_000_000_000.0)


def _wait_wall_ns(deadline_ns: Int):
    """Sleep until `deadline_ns` on the wall clock; if the deadline already
    passed (the command was executed late), return immediately — the fire
    time stays the *scheduled* time (upstream reads it from the timer)."""
    var remaining_ns = deadline_ns - wall_ns()
    if remaining_ns > 0:
        sleep(Float64(remaining_ns) / 1_000_000_000.0)


def run_cmd[
    A: Copyable & Deinitable
](
    var cmd: Cmd[A],
    msg_queue: Pointer[mut=True, MsgQueue[Msg[A]], MutUntrackedOrigin],
) raises:
    """Execute one command against the runtime's message queue (`send`).

    - `none` is a no-op (RT-034);
    - `emit`/`quit` deliver their message through the queue (RT-035's
      delivery leg: the message is *sent*, never handed to `update`
      directly);
    - `tick`/`every` wait until their construction-time deadline and then
      deliver one `TickMsg` carrying the scheduled fire time (RT-043,
      RT-044, RT-046);
    - `batch`/`sequence` execute their children; nested groups run
      recursively — in a sequence, a nested batch completes before the
      next child (RT-040) — and are never delivered as messages (RT-041,
      RT-042: batch/sequence structure never reaches `update`).

    This executor is sequential. The runtime is responsible for calling it
    off the event-loop thread (RT-035) and for running batch children
    concurrently (RT-038) — see docs/decisions/w3-2-commands.md; the
    threaded shapes are proven in tests/test_w3_2_commands.mojo.
    """
    if cmd.is_none():
        return
    if cmd.is_emit():
        # Borrowing read + copy (see _encode): a consuming take_* on the
        # heap-owning EmitCmd member is not provable in generic context.
        var e = cmd._v.unsafe_get[EmitCmd[A]]().copy()
        _ = msg_queue[].push(e.msg.copy())
        return
    if cmd.is_quit():
        var q = cmd^.take_quit()
        _ = msg_queue[].push(Msg[A].quit(q.code))
        return
    if cmd.is_raw():
        return  # no terminal here; Program executes raw commands (RT-116)
    if cmd.is_tick():
        var t = cmd^.take_tick()
        _wait_monotonic_ns(t.deadline_ns)
        _ = msg_queue[].push(Msg[A].tick(t.deadline_ns))
        return
    if cmd.is_every():
        var ev = cmd^.take_every()
        _wait_wall_ns(ev.deadline_ns)
        _ = msg_queue[].push(Msg[A].tick(ev.deadline_ns))
        return
    if cmd.is_batch():
        var b = cmd._v.unsafe_get[BatchCmd[A]]().copy()
        _run_items[A](b.items.copy(), msg_queue)
        return
    var s = cmd._v.unsafe_get[SequenceCmd[A]]().copy()
    _run_items[A](s.items.copy(), msg_queue)


def _run_items[
    A: Copyable & Deinitable
](
    var items: List[
        Variant[
            NoCmd,
            EmitCmd[A],
            TickCmd,
            EveryCmd,
            QuitCmd,
            RawCmd,
            GroupCmd,
            EndCmd,
        ]
    ],
    msg_queue: Pointer[mut=True, MsgQueue[Msg[A]], MutUntrackedOrigin],
) raises:
    """Execute one batch/sequence item list. Leaves run in order (batch:
    any order is valid, RT-038; sequence: in order, RT-039); a `GroupCmd`
    marker opens a nested group whose children run to completion before
    the parent continues (RT-040 for a batch inside a sequence) — the
    group itself is executed, never delivered (RT-041)."""
    var i = 0
    while i < len(items):
        var tok = items[i].copy()
        if tok.isa[GroupCmd]():
            # find the matching EndCmd (nesting is arbitrarily deep)
            var depth = 1
            var j = i + 1
            while j < len(items) and depth > 0:
                var probe = items[j].copy()
                if probe.isa[GroupCmd]():
                    depth += 1
                elif probe.isa[EndCmd]():
                    depth -= 1
                j += 1
            if depth != 0:
                raise Error("unbalanced GroupCmd in command items")
            var inner = List[
                Variant[
                    NoCmd,
                    EmitCmd[A],
                    TickCmd,
                    EveryCmd,
                    QuitCmd,
                    RawCmd,
                    GroupCmd,
                    EndCmd,
                ]
            ]()
            for k in range(i + 1, j - 1):
                inner.append(items[k].copy())
            _run_items[A](inner^, msg_queue)
            i = j
            continue
        if tok.isa[EndCmd]():
            raise Error("unmatched EndCmd in command items")
        if tok.isa[NoCmd]():
            # RT-034 (defensive): constructors never store a none token.
            i += 1
            continue
        var leaf_cmd = Cmd[A].from_leaf(tok^)
        run_cmd[A](leaf_cmd^, msg_queue)
        i += 1
