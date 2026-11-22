"""tui.tea.messages: W0.2 spike (README D1; 02-runtime §3.1; 03-components §3.1).

The closed message union. Go's `tea.Msg = any` becomes, per decision D1, one
closed `Variant` of terminal events plus a single app-defined type `A`
(components nest their own unions inside `A`, Elm-style).

Spike findings baked in here:

- `Variant` lives in `std.utils` (not `std.collections`), with `isa[T]()`,
  a consuming `unwrap[T]()`, `set`, `replace` and borrowing `unsafe_get[T]()`.
- `match` does not support Variant alternation (`case KeyMsg(k):` is
  rejected); dispatch is `isa` + consuming `unwrap`, so accessors here come
  in two shapes: borrowing `is_*` checks and consuming `take_*` moves.
- `Variant` is `Copyable` but not `ImplicitlyCopyable`, which is exactly the
  owned-message style the Elm-architecture loop wants: each popped message
  is moved into `Model.update` with `^`.
- `alias` is gone; package-level type aliases are `comptime` declarations.
- **Non-POD payloads are corrupted across generic boundaries:** a message
  whose fields own heap data (e.g. `String`) is silently corrupted when it
  is moved through a *generic* function instantiated elsewhere — the
  length survives, the data pointer is garbage, and any read of the data
  (equality, `codepoints()`, ...) SIGBUSes, even after the value is handed
  back to a non-generic caller. The spike therefore keeps message payloads
  POD (key presses are `Int` key codes); the wave-3 runtime must either
  keep the closed union POD, own per-app concrete loops, or require an
  upstream fix before allowing heap-owning payloads.
"""

from std.utils import Variant

# Key codes are plain ints (POD) on purpose: see the module docstring —
# heap-owning payloads (String) are corrupted when a message is moved
# across a generic-function boundary, so the spike keeps messages POD.
# The real key type (wave 1) is an enum anyway, which is POD too.
comptime KEY_UP = 1
comptime KEY_DOWN = 2
comptime KEY_RESET = 3
comptime KEY_QUIT = 4


@fieldwise_init
struct KeyMsg(Copyable, Movable):
    """A decoded key press (02-runtime §3.1; full decoding is wave 1)."""

    var key_code: Int


@fieldwise_init
struct WindowSizeMsg(Copyable, Movable):
    var width: Int
    var height: Int


@fieldwise_init
struct TickMsg(Copyable, Movable):
    """Timer fire; `at_ns` is the scheduled fire time (perf_counter_ns clock)."""

    var at_ns: Int


@fieldwise_init
struct QuitMsg(Copyable, Movable):
    var code: Int


struct InterruptMsg(Copyable, Movable):
    """SIGINT reached the program (RT-064); the loop turns it into an
    interrupt exit like upstream's ErrInterrupted."""

    def __init__(out self):
        pass


struct SuspendMsg(Copyable, Movable):
    """Ask the program to suspend (RT-061); POSIX-only — on a platform
    without suspend it is ignored (RT-062, vacuous in this port)."""

    def __init__(out self):
        pass


struct ResumeMsg(Copyable, Movable):
    """The program resumed after a suspend (RT-061)."""

    def __init__(out self):
        pass


comptime SystemMsg = Variant[
    KeyMsg, WindowSizeMsg, TickMsg, QuitMsg, InterruptMsg, SuspendMsg, ResumeMsg
]


@fieldwise_init
struct Msg[A: Copyable & Deinitable](Copyable, Movable):
    """One closed message: a terminal/system event or an app-defined value.

    Components embed their message unions inside `A` (03-components §3.1):
    an app defines e.g. `comptime AppMsg = Variant[BubblesMsg, MyMsg]` and
    every component message stays inside the closed world — no `any`, no
    type erasure.
    """

    var _v: Variant[SystemMsg, Self.A]

    def __init__(out self, var m: SystemMsg):
        self._v = Variant[SystemMsg, Self.A](m^)

    def __init__(out self, var a: Self.A):
        self._v = Variant[SystemMsg, Self.A](a^)

    @staticmethod
    def key(key_code: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(KeyMsg(key_code=key_code)))

    @staticmethod
    def window(width: Int, height: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(WindowSizeMsg(width=width, height=height)))

    @staticmethod
    def tick(at_ns: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(TickMsg(at_ns=at_ns)))

    @staticmethod
    def quit(code: Int = 0) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(QuitMsg(code=code)))

    @staticmethod
    def interrupt() -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(InterruptMsg()))

    @staticmethod
    def suspend() -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(SuspendMsg()))

    @staticmethod
    def resume() -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(ResumeMsg()))

    @staticmethod
    def app(var a: Self.A) -> Msg[Self.A]:
        return Msg[Self.A](a^)

    # ---- borrowing checks -------------------------------------------------

    def is_system(self) -> Bool:
        return self._v.isa[SystemMsg]()

    def is_app(self) -> Bool:
        return self._v.isa[Self.A]()

    def is_key(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[KeyMsg]()

    def is_window(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[WindowSizeMsg]()

    def is_tick(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[TickMsg]()

    def is_quit(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[QuitMsg]()

    def is_interrupt(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[InterruptMsg]()

    def is_suspend(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[SuspendMsg]()

    def is_resume(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[ResumeMsg]()

    # ---- consuming accessors (move the message out) -----------------------

    def take_system(deinit self) -> SystemMsg:
        return self._v^.unwrap[SystemMsg]()

    def take_app(deinit self) -> Self.A:
        return self._v^.unwrap[Self.A]()

    def take_key(deinit self) raises -> KeyMsg:
        var sys = self._v^.unwrap[SystemMsg]()
        if not sys.isa[KeyMsg]():
            raise Error("Msg.take_key on a non-KeyMsg message")
        return sys^.unwrap[KeyMsg]()

    def take_tick(deinit self) raises -> TickMsg:
        var sys = self._v^.unwrap[SystemMsg]()
        if not sys.isa[TickMsg]():
            raise Error("Msg.take_tick on a non-TickMsg message")
        return sys^.unwrap[TickMsg]()
