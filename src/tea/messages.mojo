"""tui.tea.messages: the closed message union (README D1; 02-runtime §3.1).

Go's `tea.Msg = any` becomes, per decision D1, one closed `Variant` of
terminal events plus a single app-defined type `A` (components nest their
own unions inside `A`, Elm-style).

W3.6 (02 §4.9) grows the spike union to the full re-exported message set of
upstream `input.go`'s translation table: keys (press/release), the four
mouse kinds, paste (start/data/end), focus/blur, window size, clipboard,
foreground/background/cursor colour, cursor position, capability, terminal
version, keyboard enhancements, mode report, program-status support,
colour profile, plus unknown-event pass-through (RT-100). Message payload
types mirror `tui.term` where it already has them (`Key`) and are defined
here where the term-side event does not exist yet (mouse, colour replies;
W1.5/W1.6 will own the term-side decoders).

Spike finding that still constrains this module (W0.2): heap-owning
payloads (e.g. `String`) are silently corrupted when a message is moved
through a *generic* function instantiated in another module. The union
therefore carries `String` payloads only on message kinds that the
translation layer produces and the (per-app instantiated) event loop
consumes; keep construction, queueing and consumption of a given message
in modules that are instantiated together, as the W0.2 examples do, until
the compiler issue is fixed. `KeyPressMsg`/`KeyReleaseMsg` wrap
`tui.term.Key` (which owns its `text`); the W0.2 examples feed them
code-only keys and stay on the safe side of the finding.
"""

from std.utils import Variant

from tui.term.key import Key, KeyMod, MOD_CTRL, MOD_ALT, MOD_SHIFT

# ---------------------------------------------------------------------------
# Spike-era app key codes (W0.2). Plain ints on purpose: the W0.2 examples
# drive the loop with synthetic codes; real decoded keys arrive inside
# `Key` via KeyPressMsg (W3.6).
# ---------------------------------------------------------------------------

comptime KEY_UP = 1
comptime KEY_DOWN = 2
comptime KEY_RESET = 3
comptime KEY_QUIT = 4


# ---------------------------------------------------------------------------
# Mouse model (upstream tea mouse.go / uv mouse.go; the term-side W1.5
# decoder does not exist yet, so the payload type lives here).
# ---------------------------------------------------------------------------

# X11 mouse button codes (x/ansi mouse.go).
comptime MOUSE_NONE = 0
comptime MOUSE_LEFT = 1
comptime MOUSE_MIDDLE = 2
comptime MOUSE_RIGHT = 3
comptime MOUSE_WHEEL_UP = 4
comptime MOUSE_WHEEL_DOWN = 5
comptime MOUSE_WHEEL_LEFT = 6
comptime MOUSE_WHEEL_RIGHT = 7
comptime MOUSE_BACKWARD = 8
comptime MOUSE_FORWARD = 9
comptime MOUSE_BUTTON10 = 10
comptime MOUSE_BUTTON11 = 11


def mouse_button_name(button: Int) -> String:
    """MouseButton.String (x/ansi mouse.go): known buttons name, 0 is
    "none", anything else is "" (which uv's Mouse.String renders as
    "unknown")."""
    if button == MOUSE_NONE:
        return "none"
    if button == MOUSE_LEFT:
        return "left"
    if button == MOUSE_MIDDLE:
        return "middle"
    if button == MOUSE_RIGHT:
        return "right"
    if button == MOUSE_WHEEL_UP:
        return "wheelup"
    if button == MOUSE_WHEEL_DOWN:
        return "wheeldown"
    if button == MOUSE_WHEEL_LEFT:
        return "wheelleft"
    if button == MOUSE_WHEEL_RIGHT:
        return "wheelright"
    if button == MOUSE_BACKWARD:
        return "backward"
    if button == MOUSE_FORWARD:
        return "forward"
    if button == MOUSE_BUTTON10:
        return "button10"
    if button == MOUSE_BUTTON11:
        return "button11"
    return ""


def is_wheel(button: Int) -> Bool:
    """isWheel: wheel buttons are 4..7."""
    return button >= MOUSE_WHEEL_UP and button <= MOUSE_WHEEL_RIGHT


@fieldwise_init
struct Mouse(Copyable, ImplicitlyCopyable, Movable):
    """A mouse event payload: zero-based cell coordinates, button, mods."""

    var x: Int
    var y: Int
    var button: Int
    var mod: KeyMod

    def string(self) -> String:
        """uv Mouse.String: "ctrl+alt+shift+" prefixes (that order), then
        the button name; 0 renders as nothing, an out-of-table button as
        "unknown"."""
        var s = String()
        if self.mod.contains(KeyMod(MOD_CTRL)):
            s += "ctrl+"
        if self.mod.contains(KeyMod(MOD_ALT)):
            s += "alt+"
        if self.mod.contains(KeyMod(MOD_SHIFT)):
            s += "shift+"
        var name = mouse_button_name(self.button)
        if name == "":
            s += "unknown"
        elif name != "none":
            s += name
        return s


# ---------------------------------------------------------------------------
# Terminal colour replies (uv event.go Foreground/Background/CursorColor).
# ---------------------------------------------------------------------------


def _shift_channel(v: Int) -> Int:
    """uv shift(): 16-bit channel values are scaled to 8 bits."""
    if v > 0xFF:
        return v >> 8
    return v


def _hex2(v: Int) -> String:
    """Two lowercase hex digits."""
    var hi = (v >> 4) & 0xF
    var lo = v & 0xF
    var out = String()
    out += chr(hi + 48) if hi < 10 else chr(hi + 87)
    out += chr(lo + 48) if lo < 10 else chr(lo + 87)
    return out


@fieldwise_init
struct TerminalColor(Copyable, ImplicitlyCopyable, Movable):
    """An 8-bit RGB colour as reported by OSC 10/11/12 replies."""

    var r: Int
    var g: Int
    var b: Int

    def string(self) -> String:
        """colorToHex: "#%02x%02x%02x"."""
        return "#" + _hex2(self.r) + _hex2(self.g) + _hex2(self.b)

    def is_dark(self) -> Bool:
        """isDarkColor: HSL lightness < 0.5 (uv utils.go rgbToHSL)."""
        var rn = Float64(self.r) / 255.0
        var gn = Float64(self.g) / 255.0
        var bn = Float64(self.b) / 255.0
        var ma = rn
        var mi = rn
        if gn > ma:
            ma = gn
        elif gn < mi:
            mi = gn
        if bn > ma:
            ma = bn
        elif bn < mi:
            mi = bn
        var l = (ma + mi) / 2.0
        return l < 0.5


# DECRPM mode-setting values (x/ansi mode.go).
comptime MODE_UNKNOWN = 0
comptime MODE_SET = 1
comptime MODE_RESET = 2
comptime MODE_PERMANENTLY_SET = 3
comptime MODE_PERMANENTLY_RESET = 4

# DEC modes the runtime listens to (RT-104/RT-105).
comptime MODE_SYNCHRONIZED_OUTPUT = 2026
comptime MODE_UNICODE_CORE = 2027

# Clipboard selections (OSC 52).
comptime CLIPBOARD_SYSTEM = 99  # 'c'
comptime CLIPBOARD_PRIMARY = 112  # 'p'


# ---------------------------------------------------------------------------
# The message types (02-runtime §3.1; RT-100 counterparts).
# ---------------------------------------------------------------------------


@fieldwise_init
struct KeyPressMsg(Copyable, ImplicitlyCopyable, Movable):
    """A decoded key press (tea KeyPressMsg; wraps tui.term.Key)."""

    var key: Key

    def string(self) -> String:
        return self.key.string()


@fieldwise_init
struct KeyReleaseMsg(Copyable, ImplicitlyCopyable, Movable):
    """A decoded key release (tea KeyReleaseMsg; wraps tui.term.Key)."""

    var key: Key

    def string(self) -> String:
        return self.key.string()


@fieldwise_init
struct MouseClickMsg(Copyable, ImplicitlyCopyable, Movable):
    var mouse: Mouse

    def string(self) -> String:
        return self.mouse.string()


@fieldwise_init
struct MouseReleaseMsg(Copyable, ImplicitlyCopyable, Movable):
    var mouse: Mouse

    def string(self) -> String:
        return self.mouse.string()


@fieldwise_init
struct MouseWheelMsg(Copyable, ImplicitlyCopyable, Movable):
    var mouse: Mouse

    def string(self) -> String:
        return self.mouse.string()


@fieldwise_init
struct MouseMotionMsg(Copyable, ImplicitlyCopyable, Movable):
    var mouse: Mouse

    def string(self) -> String:
        """tea MouseMotionMsg.String: the mouse string plus "motion"
        ("+motion" when a button is held)."""
        if self.mouse.button != 0:
            return self.mouse.string() + "+motion"
        return self.mouse.string() + "motion"


@fieldwise_init
struct PasteStartMsg(Copyable, ImplicitlyCopyable, Movable):
    """Bracketed paste started (CSI 200~)."""

    var _pad: Int


@fieldwise_init
struct PasteEndMsg(Copyable, ImplicitlyCopyable, Movable):
    """Bracketed paste ended (CSI 201~)."""

    var _pad: Int


@fieldwise_init
struct PasteMsg(Copyable, Movable):
    """Pasted text (between the CSI 200~/201~ markers)."""

    var text: String

    def string(self) -> String:
        return self.text


@fieldwise_init
struct FocusMsg(Copyable, ImplicitlyCopyable, Movable):
    """Terminal focus gained (CSI I)."""

    var _pad: Int


@fieldwise_init
struct BlurMsg(Copyable, ImplicitlyCopyable, Movable):
    """Terminal focus lost (CSI O)."""

    var _pad: Int


@fieldwise_init
struct WindowSizeMsg(Copyable, ImplicitlyCopyable, Movable):
    var width: Int
    var height: Int


@fieldwise_init
struct ClipboardMsg(Copyable, Movable):
    """An OSC 52 clipboard read reply (tea ClipboardMsg)."""

    var content: String
    var selection: UInt8

    def clipboard(self) -> UInt8:
        """The selection: 'c' system, 'p' primary."""
        return self.selection

    def string(self) -> String:
        return self.content


@fieldwise_init
struct ForegroundColorMsg(Copyable, ImplicitlyCopyable, Movable):
    var color: TerminalColor

    def string(self) -> String:
        return self.color.string()

    def is_dark(self) -> Bool:
        return self.color.is_dark()


@fieldwise_init
struct BackgroundColorMsg(Copyable, ImplicitlyCopyable, Movable):
    var color: TerminalColor

    def string(self) -> String:
        return self.color.string()

    def is_dark(self) -> Bool:
        return self.color.is_dark()


@fieldwise_init
struct CursorColorMsg(Copyable, ImplicitlyCopyable, Movable):
    var color: TerminalColor

    def string(self) -> String:
        return self.color.string()

    def is_dark(self) -> Bool:
        return self.color.is_dark()


@fieldwise_init
struct CursorPositionMsg(Copyable, ImplicitlyCopyable, Movable):
    """A DSR 6 (CPR) reply; zero-based column/row."""

    var x: Int
    var y: Int


@fieldwise_init
struct CapabilityMsg(Copyable, Movable):
    """An XTGETTCAP reply (tea CapabilityMsg)."""

    var content: String

    def string(self) -> String:
        return self.content


@fieldwise_init
struct TerminalVersionMsg(Copyable, Movable):
    """An XTVERSION reply (tea TerminalVersionMsg)."""

    var name: String

    def string(self) -> String:
        return self.name


@fieldwise_init
struct KeyboardEnhancementsMsg(Copyable, ImplicitlyCopyable, Movable):
    """Kitty keyboard-enhancement flags report (RT-108; tea keyboard.go)."""

    var flags: Int

    def supports_key_disambiguation(self) -> Bool:
        """A non-zero value means at least key disambiguation support."""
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
struct ModeReportMsg(Copyable, ImplicitlyCopyable, Movable):
    """A DECRPM reply (mode number + setting)."""

    var mode: Int
    var value: Int


@fieldwise_init
struct ProgramStatusSupportMsg(Copyable, ImplicitlyCopyable, Movable):
    """The terminal replied to the OSC 7501 support query (RT-115)."""

    var _pad: Int


@fieldwise_init
struct ColorProfileMsg(Copyable, ImplicitlyCopyable, Movable):
    """The program colour profile changed (RT-103/RT-107).

    `profile` holds a `tui.style` Profile value; `string` renders the
    colorprofile name ("NoTTY", "Ascii", "ANSI", "ANSI256", "TrueColor").
    """

    var profile: Int

    def string(self) -> String:
        if self.profile == 0:
            return "NoTTY"
        if self.profile == 1:
            return "Ascii"
        if self.profile == 2:
            return "ANSI"
        if self.profile == 3:
            return "ANSI256"
        if self.profile == 4:
            return "TrueColor"
        return "Unknown"


@fieldwise_init
struct UnknownEventMsg(Copyable, Movable):
    """An event with no Msg counterpart passes through unchanged (RT-100),
    carrying its raw bytes."""

    var data: String


@fieldwise_init
struct TickMsg(Copyable, ImplicitlyCopyable, Movable):
    """Timer fire; `at_ns` is the scheduled fire time (perf_counter_ns clock)."""

    var at_ns: Int


@fieldwise_init
struct QuitMsg(Copyable, ImplicitlyCopyable, Movable):
    var code: Int


comptime SystemMsg = Variant[
    KeyPressMsg,
    KeyReleaseMsg,
    MouseClickMsg,
    MouseReleaseMsg,
    MouseWheelMsg,
    MouseMotionMsg,
    PasteStartMsg,
    PasteEndMsg,
    PasteMsg,
    FocusMsg,
    BlurMsg,
    WindowSizeMsg,
    ClipboardMsg,
    ForegroundColorMsg,
    BackgroundColorMsg,
    CursorColorMsg,
    CursorPositionMsg,
    CapabilityMsg,
    TerminalVersionMsg,
    KeyboardEnhancementsMsg,
    ModeReportMsg,
    ProgramStatusSupportMsg,
    ColorProfileMsg,
    UnknownEventMsg,
    TickMsg,
    QuitMsg,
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
        """W0.2 spike constructor: a code-only key press."""
        return Msg[Self.A](SystemMsg(KeyPressMsg(key=Key(code=key_code))))

    @staticmethod
    def key_press(key: Key) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(KeyPressMsg(key=key)))

    @staticmethod
    def key_release(key: Key) -> Msg[Self.A]:
        return Msg[Self.A](SystemMsg(KeyReleaseMsg(key=key)))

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
    def app(var a: Self.A) -> Msg[Self.A]:
        return Msg[Self.A](a^)

    # ---- borrowing checks -------------------------------------------------

    def is_system(self) -> Bool:
        return self._v.isa[SystemMsg]()

    def is_app(self) -> Bool:
        return self._v.isa[Self.A]()

    def _sys(self) -> Bool:
        return self._v.isa[SystemMsg]()

    def is_key(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[KeyPressMsg]()

    def is_key_release(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[KeyReleaseMsg]()

    def is_mouse_click(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[MouseClickMsg]()

    def is_mouse_release(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[MouseReleaseMsg]()

    def is_mouse_wheel(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[MouseWheelMsg]()

    def is_mouse_motion(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[MouseMotionMsg]()

    def is_paste_start(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[PasteStartMsg]()

    def is_paste_end(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[PasteEndMsg]()

    def is_paste(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[PasteMsg]()

    def is_focus(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[FocusMsg]()

    def is_blur(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[BlurMsg]()

    def is_window(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[WindowSizeMsg]()

    def is_clipboard(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[ClipboardMsg]()

    def is_foreground_color(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[ForegroundColorMsg]()

    def is_background_color(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[BackgroundColorMsg]()

    def is_cursor_color(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[CursorColorMsg]()

    def is_cursor_position(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[CursorPositionMsg]()

    def is_capability(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[CapabilityMsg]()

    def is_terminal_version(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[TerminalVersionMsg]()

    def is_keyboard_enhancements(self) -> Bool:
        return (
            self._sys()
            and self._v.unsafe_get[SystemMsg]().isa[KeyboardEnhancementsMsg]()
        )

    def is_mode_report(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[ModeReportMsg]()

    def is_program_status_support(self) -> Bool:
        return (
            self._sys()
            and self._v.unsafe_get[SystemMsg]().isa[ProgramStatusSupportMsg]()
        )

    def is_color_profile(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[ColorProfileMsg]()

    def is_unknown_event(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[UnknownEventMsg]()

    def is_tick(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[TickMsg]()

    def is_quit(self) -> Bool:
        return self._sys() and self._v.unsafe_get[SystemMsg]().isa[QuitMsg]()

    # ---- consuming accessors (move the message out) -----------------------

    def take_system(deinit self) -> SystemMsg:
        return self._v^.unwrap[SystemMsg]()

    def take_app(deinit self) -> Self.A:
        return self._v^.unwrap[Self.A]()

    def _take[T: Copyable & Deinitable](deinit self) raises -> T:
        var sys = self._v^.unwrap[SystemMsg]()
        if not sys.isa[T]():
            raise Error("Msg accessor on a wrong-typed message")
        return sys^.unwrap[T]()

    def take_key(deinit self) raises -> KeyPressMsg:
        return self^._take[KeyPressMsg]()

    def take_key_release(deinit self) raises -> KeyReleaseMsg:
        return self^._take[KeyReleaseMsg]()

    def take_mouse_click(deinit self) raises -> MouseClickMsg:
        return self^._take[MouseClickMsg]()

    def take_mouse_release(deinit self) raises -> MouseReleaseMsg:
        return self^._take[MouseReleaseMsg]()

    def take_mouse_wheel(deinit self) raises -> MouseWheelMsg:
        return self^._take[MouseWheelMsg]()

    def take_mouse_motion(deinit self) raises -> MouseMotionMsg:
        return self^._take[MouseMotionMsg]()

    def take_paste_start(deinit self) raises -> PasteStartMsg:
        return self^._take[PasteStartMsg]()

    def take_paste_end(deinit self) raises -> PasteEndMsg:
        return self^._take[PasteEndMsg]()

    def take_paste(deinit self) raises -> PasteMsg:
        return self^._take[PasteMsg]()

    def take_focus(deinit self) raises -> FocusMsg:
        return self^._take[FocusMsg]()

    def take_blur(deinit self) raises -> BlurMsg:
        return self^._take[BlurMsg]()

    def take_window(deinit self) raises -> WindowSizeMsg:
        return self^._take[WindowSizeMsg]()

    def take_clipboard(deinit self) raises -> ClipboardMsg:
        return self^._take[ClipboardMsg]()

    def take_foreground_color(deinit self) raises -> ForegroundColorMsg:
        return self^._take[ForegroundColorMsg]()

    def take_background_color(deinit self) raises -> BackgroundColorMsg:
        return self^._take[BackgroundColorMsg]()

    def take_cursor_color(deinit self) raises -> CursorColorMsg:
        return self^._take[CursorColorMsg]()

    def take_cursor_position(deinit self) raises -> CursorPositionMsg:
        return self^._take[CursorPositionMsg]()

    def take_capability(deinit self) raises -> CapabilityMsg:
        return self^._take[CapabilityMsg]()

    def take_terminal_version(deinit self) raises -> TerminalVersionMsg:
        return self^._take[TerminalVersionMsg]()

    def take_keyboard_enhancements(deinit self) raises -> KeyboardEnhancementsMsg:
        return self^._take[KeyboardEnhancementsMsg]()

    def take_mode_report(deinit self) raises -> ModeReportMsg:
        return self^._take[ModeReportMsg]()

    def take_program_status_support(deinit self) raises -> ProgramStatusSupportMsg:
        return self^._take[ProgramStatusSupportMsg]()

    def take_color_profile(deinit self) raises -> ColorProfileMsg:
        return self^._take[ColorProfileMsg]()

    def take_unknown_event(deinit self) raises -> UnknownEventMsg:
        return self^._take[UnknownEventMsg]()

    def take_tick(deinit self) raises -> TickMsg:
        return self^._take[TickMsg]()
