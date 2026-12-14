"""tui.tea.messages: the closed message union (README D1; 02-runtime §3.1).

The closed message union. Go's `tea.Msg = any` becomes, per decision D1, one
closed `Variant` of terminal events plus a single app-defined type `A`
(components nest their own unions inside `A`, Elm-style).

Wave 3 (task W3.1, 02-runtime §4.1/§4.2) extends the W0.2 spike union with
the system messages the program loop itself produces or consumes:
`InterruptMsg` (RT-024), `ColorProfileMsg` (RT-007), and `EnvMsg` (RT-007,
RT-015). Key presses stay `Int` key codes until W3.6 ports the full input
translation (the spike's POD rule — see the W0.2 decision doc — is kept for
the `KeyMsg` payload; probes for W3.1 showed heap-owning payloads survive
the generic loop, so `EnvMsg.environ` is a real `List[String]`).

Spike findings baked in here (see docs/decisions/w0-2-commands-callbacks-threads.md):

- `Variant` lives in `std.utils` (not `std.collections`), with `isa[T]()`,
  a consuming `unwrap[T]()`, `set`, `replace` and borrowing `unsafe_get[T]()`.
- `match` does not support Variant alternation (`case KeyMsg(k):` is
  rejected); dispatch is `isa` + consuming `unwrap`, so accessors here come
  in two shapes: borrowing `is_*` checks and consuming `take_*` moves.
- `Variant` is `Copyable` but not `ImplicitlyCopyable`, which is exactly the
  owned-message style the Elm-architecture loop wants: each popped message
  is moved into `Model.update` with `^`.
- `alias` is gone; package-level type aliases are `comptime` declarations.
"""

from std.collections import List
from std.utils import Variant

# Key codes are plain ints (POD) on purpose: see the module docstring —
# heap-owning payloads were corrupted when a message moved through a
# *generic* function instantiated in a different module during the W0.2
# spike, so the spike kept message payloads POD. W3.1 probes re-verified
# the shapes this module actually uses; the full decoded key type (W1.3's
# `Key`) lands with W3.6's input translation.
comptime KEY_UP = 1
comptime KEY_DOWN = 2
comptime KEY_RESET = 3
comptime KEY_QUIT = 4


@fieldwise_init
struct KeyMsg(Copyable, Movable):
    """A decoded key press (02-runtime §3.1; full decoding is W3.6)."""

    var key_code: Int


@fieldwise_init
struct WindowSizeMsg(Copyable, Movable):
    var width: Int
    var height: Int


@fieldwise_init
struct TickMsg(Copyable, Movable):
    """Timer fire (02-runtime §4.3): `at_ns` is the *scheduled* fire time
    on the clock the arming command used — the monotonic `now_ns()` clock
    for `Cmd.tick` (deadline = construction + delay, RT-043) and the
    epoch `wall_ns()` clock for `Cmd.every` (deadline = next wall-clock
    multiple of the interval, RT-044). Delivered exactly once per
    command; repetition is the app re-arming from `update` (RT-045)."""

    var at_ns: Int


@fieldwise_init
struct QuitMsg(Copyable, Movable):
    var code: Int


@fieldwise_init
struct InterruptMsg(Copyable, Movable):
    """SIGINT-style interruption (RT-024): ends the loop with an error that
    is both ErrProgramKilled and ErrInterrupted; consumed without reaching
    `update` (RT-006)."""

    pass


@fieldwise_init
struct ColorProfileMsg(Copyable, Movable):
    """The program's colour profile, sent at startup (RT-007) and on
    capability upgrades. `profile` uses tui.term.cellcolor's constants
    (PROFILE_NO_TTY..PROFILE_TRUE_COLOR)."""

    var profile: Int


def profile_after_capability(profile: Int, capability: String) -> Int:
    """RT-103: a CapabilityMsg "RGB" or "Tc" upgrades the profile to
    TrueColor; anything else (or already TrueColor) leaves it alone. The
    caller sends a ColorProfileMsg when the result differs."""
    if (capability == "RGB" or capability == "Tc") and profile != 5:
        return 5  # PROFILE_TRUE_COLOR
    return profile


@fieldwise_init
struct KeyboardEnhancementsMsg(Copyable, Movable):
    """RT-108: the terminal's keyboard-enhancement flags (kitty bits
    1/2/4/8/16)."""

    var flags: Int

    def supports_key_disambiguation(self) -> Bool:
        return self.flags > 0

    def supports_event_types(self) -> Bool:
        return self.flags & 2 != 0

    def supports_alternate_keys(self) -> Bool:
        return self.flags & 4 != 0

    def supports_all_keys_as_escape_codes(self) -> Bool:
        return self.flags & 8 != 0

    def supports_associated_text(self) -> Bool:
        return self.flags & 16 != 0


@fieldwise_init
struct EnvMsg(Copyable, Movable):
    """The program environment, sent at startup (RT-007).

    RT-015: exposes `getenv(key)` and `lookup_env(key)` over the program's
    environment. Semantics pinned by tests/goldens/bubbletea/unit/env_msg.json
    (upstream environ.go): the last occurrence of a duplicated key wins
    (`DUP=first`,`DUP=second` -> `second`); the value is everything after
    the *first* `=` (`EQ=a=b` -> `a=b`); entries without `=` never match;
    lookups are case-sensitive; a missing key yields `("", False)` and
    `getenv` returns `""`.
    """

    var environ: List[String]

    def getenv(self, key: String) -> String:
        var result = self.lookup_env(key)
        return result[0]

    def lookup_env(self, key: String) -> Tuple[String, Bool]:
        var value = ""
        var found = False
        for entry in self.environ:
            if entry.startswith(key + "="):
                var parts = entry.split("=", maxsplit=1)
                value = String(parts[1])
                found = True
        if found:
            return (value, True)
        return ("", False)


@fieldwise_init
struct ModeReportMsg(Copyable, Movable):
    """A DECRPM reply converted from the term ModeReport event (RT-100).
    `value` is one of tui.term.events' MODE_* settings."""

    var mode: Int
    var value: Int
    var is_private: Bool


@fieldwise_init
struct FocusMsg(Copyable, Movable):
    """Terminal focus gained (`focused`) or lost (RT-100)."""

    var focused: Bool


@fieldwise_init
struct MouseMsg(Copyable, Movable):
    """A mouse event converted from the term event (RT-100). `action` is
    one of MOUSE_PRESS/RELEASE/MOTION/WHEEL."""

    var x: Int
    var y: Int
    var button: Int
    var action: Int


@fieldwise_init
struct CursorPositionMsg(Copyable, Movable):
    """A cursor position report (RT-100), 0-based."""

    var x: Int
    var y: Int


comptime MOUSE_PRESS = 0
comptime MOUSE_RELEASE = 1
comptime MOUSE_MOTION = 2
comptime MOUSE_WHEEL = 3


@fieldwise_init
struct PasteMsg(Copyable, Movable):
    """Bracketed-paste content (RT-100)."""

    var content: String


@fieldwise_init
struct ClipboardMsg(Copyable, Movable):
    """An OSC 52 clipboard reply (RT-110): `selection` is 'c' (system) or
    'p' (primary)."""

    var content: String
    var selection: String


def _rgb_is_dark(r: Int, g: Int, b: Int) -> Bool:
    """HSL lightness < 0.5 (TERM-088 / RT-111)."""
    var ma = max(r, max(g, b))
    var mi = min(r, min(g, b))
    return Float64(ma + mi) / 510.0 < 0.5


@fieldwise_init
struct BackgroundColorMsg(Copyable, Movable):
    """OSC 11 reply (RT-111)."""

    var r: Int
    var g: Int
    var b: Int

    def is_dark(self) -> Bool:
        return _rgb_is_dark(self.r, self.g, self.b)


@fieldwise_init
struct ForegroundColorMsg(Copyable, Movable):
    """OSC 10 reply (RT-111)."""

    var r: Int
    var g: Int
    var b: Int

    def is_dark(self) -> Bool:
        return _rgb_is_dark(self.r, self.g, self.b)


@fieldwise_init
struct CursorColorMsg(Copyable, Movable):
    """OSC 12 reply (RT-111)."""

    var r: Int
    var g: Int
    var b: Int

    def is_dark(self) -> Bool:
        return _rgb_is_dark(self.r, self.g, self.b)


@fieldwise_init
struct CapabilityMsg(Copyable, Movable):
    """An XTGETTCAP reply (RT-114)."""

    var content: String


@fieldwise_init
struct TerminalVersionMsg(Copyable, Movable):
    """An XTVERSION reply (RT-113)."""

    var name: String


@fieldwise_init
struct ProgramStatusSupportMsg(Copyable, Movable):
    """An OSC 7501 support reply (RT-115)."""

    var supported: Bool


@fieldwise_init
struct SuspendMsg(Copyable, Movable):
    """Ask the program to suspend (RT-061); POSIX-only — on a platform
    without suspend it is ignored (RT-062, vacuous in this port)."""

    pass


@fieldwise_init
struct ResumeMsg(Copyable, Movable):
    """The program resumed after a suspend (RT-061)."""

    pass


comptime SystemMsg = Variant[
    KeyMsg,
    WindowSizeMsg,
    TickMsg,
    QuitMsg,
    InterruptMsg,
    ColorProfileMsg,
    EnvMsg,
    SuspendMsg,
    ResumeMsg,
    ModeReportMsg,
    FocusMsg,
    MouseMsg,
    CursorPositionMsg,
    KeyboardEnhancementsMsg,
    PasteMsg,
    ClipboardMsg,
    BackgroundColorMsg,
    ForegroundColorMsg,
    CursorColorMsg,
    CapabilityMsg,
    TerminalVersionMsg,
    ProgramStatusSupportMsg,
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
    def color_profile(profile: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(ColorProfileMsg(profile=profile)))

    @staticmethod
    def mode_report(mode: Int, value: Int, is_private: Bool = True) -> Msg[Self.A]:
        return Msg[Self.A](
            SystemMsg(ModeReportMsg(mode=mode, value=value, is_private=is_private))
        )

    @staticmethod
    def focus(focused: Bool) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(FocusMsg(focused=focused)))

    @staticmethod
    def mouse(x: Int, y: Int, button: Int, action: Int) -> Msg[Self.A]:
        return Msg[Self.A](
            SystemMsg(MouseMsg(x=x, y=y, button=button, action=action))
        )

    @staticmethod
    def cursor_position(x: Int, y: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(CursorPositionMsg(x=x, y=y)))

    @staticmethod
    def keyboard_enhancements(flags: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(KeyboardEnhancementsMsg(flags=flags)))

    @staticmethod
    def paste(var content: String) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(PasteMsg(content=content^)))

    @staticmethod
    def clipboard(var content: String, var selection: String) -> Msg[Self.A]:
        return Msg[Self.A](
            SystemMsg(ClipboardMsg(content=content^, selection=selection^))
        )

    @staticmethod
    def background_color(r: Int, g: Int, b: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(BackgroundColorMsg(r=r, g=g, b=b)))

    @staticmethod
    def foreground_color(r: Int, g: Int, b: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(ForegroundColorMsg(r=r, g=g, b=b)))

    @staticmethod
    def cursor_color(r: Int, g: Int, b: Int) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(CursorColorMsg(r=r, g=g, b=b)))

    @staticmethod
    def capability(var content: String) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(CapabilityMsg(content=content^)))

    @staticmethod
    def terminal_version(var name: String) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(TerminalVersionMsg(name=name^)))

    @staticmethod
    def program_status_support(supported: Bool) -> Msg[Self.A]:
        return Msg[Self.A](
            SystemMsg(ProgramStatusSupportMsg(supported=supported))
        )

    @staticmethod
    def env(var environ: List[String]) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(EnvMsg(environ=environ^)))

    @staticmethod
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

    def key_code(self) -> Int:
        """The key code of a KeyMsg (-1 for any other message)."""
        if not self.is_key():
            return -1
        return self._v.unsafe_get[SystemMsg]().unsafe_get[KeyMsg]().key_code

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

    def is_color_profile(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[ColorProfileMsg]()

    def is_mode_report(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[ModeReportMsg]()

    def is_focus(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[FocusMsg]()

    def is_mouse(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[MouseMsg]()

    def is_cursor_position(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[CursorPositionMsg]()

    def is_keyboard_enhancements(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[KeyboardEnhancementsMsg]()

    def is_paste(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[PasteMsg]()

    def is_clipboard(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[ClipboardMsg]()

    def is_background_color(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[BackgroundColorMsg]()

    def is_foreground_color(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[ForegroundColorMsg]()

    def is_cursor_color(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[CursorColorMsg]()

    def is_capability(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[CapabilityMsg]()

    def is_terminal_version(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[TerminalVersionMsg]()

    def is_program_status_support(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[ProgramStatusSupportMsg]()

    def is_env(self) -> Bool:
        if not self._v.isa[SystemMsg]():
            return False
        return self._v.unsafe_get[SystemMsg]().isa[EnvMsg]()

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

    def take_quit(deinit self) raises -> QuitMsg:
        var sys = self._v^.unwrap[SystemMsg]()
        if not sys.isa[QuitMsg]():
            raise Error("Msg.take_quit on a non-QuitMsg message")
        return sys^.unwrap[QuitMsg]()

    def take_interrupt(deinit self) raises -> InterruptMsg:
        var sys = self._v^.unwrap[SystemMsg]()
        if not sys.isa[InterruptMsg]():
            raise Error("Msg.take_interrupt on a non-InterruptMsg message")
        return sys^.unwrap[InterruptMsg]()

    def take_window(deinit self) raises -> WindowSizeMsg:
        var sys = self._v^.unwrap[SystemMsg]()
        if not sys.isa[WindowSizeMsg]():
            raise Error("Msg.take_window on a non-WindowSizeMsg message")
        return sys^.unwrap[WindowSizeMsg]()

    def take_env(deinit self) raises -> EnvMsg:
        var sys = self._v^.unwrap[SystemMsg]()
        if not sys.isa[EnvMsg]():
            raise Error("Msg.take_env on a non-EnvMsg message")
        return sys^.unwrap[EnvMsg]()


def is_plausible_window_size(width: Int, height: Int) -> Bool:
    """screen.go isPlausibleWindowSize (referenced by RT-004's drop step;
    the full RT-072 golden table is W3.4's to pin): negative dims, any dim
    over 4096, or width*height over 1<<20 are implausible and dropped
    before the filter and `update` (RT-099's clause). 4096*256 == 1<<20 is
    plausible (the comparison is strict)."""

    if width < 0 or height < 0:
        return False
    if width > 4096 or height > 4096:
        return False
    if width * height > 1 << 20:
        return False
    return True
