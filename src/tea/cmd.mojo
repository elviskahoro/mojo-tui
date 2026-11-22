"""tui.tea.cmd: W0.2 spike (README D2; 02-runtime §3.2; 03-components §3.2).

Commands as data — the D2 default, now confirmed by the spike:

- Mojo 1.2 lambdas capture **by reference only** (no capture lists, no
  by-value/owned captures), so a closure that captured model state could
  not soundly escape into another thread. `Cmd` therefore carries its whole
  behaviour as data (`emit`, `tick`, `batch`, `sequence`, `quit`), which
  also keeps commands inspectable in unit tests without running them —
  the property the upstream cursor race test depends on (03 §3.2).
- Callable trait types (`def(A) -> R`) are generic *constraints*, not
  storable value types: struct fields cannot hold them (09-cobra §3.1
  callback slots must become generic parameters or stay data).
- `@staticmethod` works on generic structs with `Self.A` returns, so the
  sketch's `Cmd[A].none()` constructor style survives.
- `comptime` declarations cannot take parameters, so there are no generic
  type aliases: the leaf-command union is spelled out wherever used.
- **Recursion limit:** a `Cmd` variant member that itself holds
  `List[Cmd[A]]` is mutually recursive and the compiler can no longer prove
  `Deinitable` for the field ("field has non-Deinitable type"). The spike
  therefore flattens one level: `batch`/`sequence` hold lists of *leaf*
  commands (no nested batches). Deeper trees need heap boxing in wave 3.
"""

from std.utils import Variant
from std.collections import List

from tui.tea.messages import Msg


struct NoCmd(Copyable, Movable):
    """The inert command (a unit)."""

    def __init__(out self):
        pass


@fieldwise_init
struct EmitCmd[A: Copyable & Deinitable](Copyable, Movable):
    var msg: Msg[Self.A]


@fieldwise_init
struct TickCmd(Copyable, Movable):
    """One-shot timer: fire a TickMsg after `delay_s` seconds."""

    var delay_s: Float64


@fieldwise_init
struct QuitCmd(Copyable, Movable):
    var code: Int


@fieldwise_init
struct BatchCmd[A: Copyable & Deinitable](Copyable, Movable):
    """Run the leaf commands (order preserved by queue FIFO; parallelism
    between children is a wave-3 worker-pool concern)."""

    var items: List[Variant[NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd]]


@fieldwise_init
struct SequenceCmd[A: Copyable & Deinitable](Copyable, Movable):
    """Run the leaf commands serially, in order."""

    var items: List[Variant[NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd]]


@fieldwise_init
struct Cmd[A: Copyable & Deinitable](Copyable, Movable):
    """A command: pure data describing an effect the runtime performs."""

    var _v: Variant[
        NoCmd,
        EmitCmd[Self.A],
        TickCmd,
        QuitCmd,
        BatchCmd[Self.A],
        SequenceCmd[Self.A],
    ]

    comptime LeafCmd = Variant[NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd]

    def __init__(out self, var n: NoCmd):
        self._v = Self.VariantOf(n^)

    def __init__(out self, var e: EmitCmd[Self.A]):
        self._v = Self.VariantOf(e^)

    def __init__(out self, var t: TickCmd):
        self._v = Self.VariantOf(t^)

    def __init__(out self, var q: QuitCmd):
        self._v = Self.VariantOf(q^)

    def __init__(out self, var b: BatchCmd[Self.A]):
        self._v = Self.VariantOf(b^)

    def __init__(out self, var s: SequenceCmd[Self.A]):
        self._v = Self.VariantOf(s^)

    comptime VariantOf = Variant[
        NoCmd,
        EmitCmd[Self.A],
        TickCmd,
        QuitCmd,
        BatchCmd[Self.A],
        SequenceCmd[Self.A],
    ]

    @staticmethod
    def none() -> Cmd[Self.A]:
        var n = NoCmd()
        return Cmd[Self.A](n^)

    @staticmethod
    def emit(var msg: Msg[Self.A]) -> Cmd[Self.A]:
        return Cmd[Self.A](EmitCmd[Self.A](msg=msg^))

    @staticmethod
    def tick(delay_s: Float64) -> Cmd[Self.A]:
        return Cmd[Self.A](TickCmd(delay_s=delay_s))

    @staticmethod
    def quit(code: Int = 0) -> Cmd[Self.A]:
        return Cmd[Self.A](QuitCmd(code=code))

    @staticmethod
    def from_leaf(
        var leaf: Variant[NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd]
    ) -> Cmd[Self.A]:
        if leaf.isa[NoCmd]():
            var n = leaf^.unwrap[NoCmd]()
            return Cmd[Self.A](n^)
        if leaf.isa[EmitCmd[Self.A]]():
            var e = leaf^.unwrap[EmitCmd[Self.A]]()
            return Cmd[Self.A](e^)
        if leaf.isa[TickCmd]():
            var t = leaf^.unwrap[TickCmd]()
            return Cmd[Self.A](t^)
        var q = leaf^.unwrap[QuitCmd]()
        return Cmd[Self.A](q^)

    @staticmethod
    def batch(
        var items: List[Variant[NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd]]
    ) -> Cmd[Self.A]:
        return Cmd[Self.A](BatchCmd[Self.A](items=items^))

    @staticmethod
    def sequence(
        var items: List[Variant[NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd]]
    ) -> Cmd[Self.A]:
        return Cmd[Self.A](SequenceCmd[Self.A](items=items^))

    # ---- consuming accessors ----------------------------------------------

    def take_emit(deinit self) raises -> EmitCmd[Self.A]:
        if not self._v.isa[EmitCmd[Self.A]]():
            raise Error("Cmd.take_emit on a non-emit command")
        return self._v^.unwrap[EmitCmd[Self.A]]()

    def take_tick(deinit self) raises -> TickCmd:
        if not self._v.isa[TickCmd]():
            raise Error("Cmd.take_tick on a non-tick command")
        return self._v^.unwrap[TickCmd]()

    def take_quit(deinit self) raises -> QuitCmd:
        """Consuming quit accessor (pairs with take_emit/take_tick; the
        W3.3 headless harness executes quit commands inline and needs the
        exit code)."""
        if not self._v.isa[QuitCmd]():
            raise Error("Cmd.take_quit on a non-quit command")
        return self._v^.unwrap[QuitCmd]()

    def take_batch(deinit self) raises -> BatchCmd[Self.A]:
        if not self._v.isa[BatchCmd[Self.A]]():
            raise Error("Cmd.take_batch on a non-batch command")
        return self._v^.unwrap[BatchCmd[Self.A]]()

    def take_sequence(deinit self) raises -> SequenceCmd[Self.A]:
        if not self._v.isa[SequenceCmd[Self.A]]():
            raise Error("Cmd.take_sequence on a non-sequence command")
        return self._v^.unwrap[SequenceCmd[Self.A]]()

    # ---- inspection without execution (03-components §3.2) ----------------

    def is_none(self) -> Bool:
        return self._v.isa[NoCmd]()

    def is_emit(self) -> Bool:
        return self._v.isa[EmitCmd[Self.A]]()

    def is_tick(self) -> Bool:
        return self._v.isa[TickCmd]()

    def is_quit(self) -> Bool:
        return self._v.isa[QuitCmd]()

    def is_batch(self) -> Bool:
        return self._v.isa[BatchCmd[Self.A]]()

    def is_sequence(self) -> Bool:
        return self._v.isa[SequenceCmd[Self.A]]()

    def kind(self) -> String:
        """Human-readable tag; lets tests assert command shape without running it."""
        if self.is_none():
            return "none"
        if self.is_emit():
            return "emit"
        if self.is_tick():
            return "tick"
        if self.is_quit():
            return "quit"
        if self.is_batch():
            return "batch"
        return "sequence"
