"""tui.term.mouse: the mouse model and its mode encoders (task W1.5; 00 §4.7).

Ports ultraviolet's `mouse.go` and the mouse/paste mode encoders from
`uv.go` (pinned commit a45b7c86333f9dfedb95f81064e80259b02937f0). Bytes are
pinned exactly by `tests/goldens/ultraviolet/encode/mode_encoders.json`
(decision D16); the mouse model itself (buttons, `Mouse.String()`,
`MousePixelToCell`) is pinned by `keys/mouse_string.json`,
`keys/mouse_pixel_to_cell.json` and the mouse rows of
`events/event_methods.json`.

Requirements covered:

- TERM-071 (MUST, shared with the decoder): the button-byte bit layout —
  bits 0-1 button, 4 shift, 8 alt, 16 ctrl, 32 motion, 64 wheel, 128 extra
  buttons. `parse_mouse_button` lives in `tui.term.decoder` (it is decode
  side); the button constants and names are here.
- TERM-074 (MUST): mouse tracking modes — None resets 9/1000/1002/1003,
  Press=9, Click=1000, Drag=1002, Motion=1003.
- TERM-075 (MUST): mouse encodings — Legacy resets 1006/1015/1016,
  SGR=1006, SGRPixel=1016.
- TERM-076 (MUST): `mouse_pixel_to_cell` scales by col/xpixel and
  row/ypixel (integer division), yielding 0 when a pixel dimension is 0;
  button and modifiers are preserved.
- TERM-077 (SHOULD): `Mouse.string()` renders `ctrl+alt+shift+left`,
  `wheelup`, `motion` (no button) and `unknown` (unnamed button); only
  ctrl/alt/shift print, in that order.

The mouse *events* (click/release/wheel/motion) are produced by
`tui.term.decoder`; their `String()` delegates to `Mouse.string()` plus the
`+motion` suffix rule, so the rendering lives here as
`mouse_event_string`.
"""

from tui.term.key import KeyMod, MOD_ALT, MOD_CTRL, MOD_SHIFT


# --- TERM-074: mouse tracking modes (upstream mouse.go MouseMode) ---


comptime MOUSE_MODE_NONE = 0
comptime MOUSE_MODE_PRESS = 1  # DEC mode 9
comptime MOUSE_MODE_CLICK = 2  # DEC mode 1000
comptime MOUSE_MODE_DRAG = 3  # DEC mode 1002
comptime MOUSE_MODE_MOTION = 4  # DEC mode 1003


def encode_mouse_mode(mode: Int) -> String:
    """TERM-074: the DECSET/DECRST bytes for a tracking mode.

    None resets every tracking mode (9, 1000, 1002, 1003); the other modes
    set exactly their own. Golden: encode/mode_encoders.json
    "EncodeMouseMode none/press/click/drag/motion".
    """
    if mode == MOUSE_MODE_NONE:
        return "\x1b[?9l\x1b[?1000l\x1b[?1002l\x1b[?1003l"
    if mode == MOUSE_MODE_PRESS:
        return "\x1b[?9h"
    if mode == MOUSE_MODE_CLICK:
        return "\x1b[?1000h"
    if mode == MOUSE_MODE_DRAG:
        return "\x1b[?1002h"
    if mode == MOUSE_MODE_MOTION:
        return "\x1b[?1003h"
    return ""


# --- TERM-075: mouse encodings (upstream mouse.go MouseEncoding) ---


comptime MOUSE_ENCODING_LEGACY = 0
comptime MOUSE_ENCODING_SGR = 1  # DEC mode 1006
comptime MOUSE_ENCODING_SGR_PIXEL = 2  # DEC mode 1016


def encode_mouse_encoding(enc: Int) -> String:
    """TERM-075: the encoding mode bytes.

    Legacy resets every extended encoding (1006, 1015, 1016); SGR sets 1006;
    SGRPixel sets 1016. Golden: encode/mode_encoders.json
    "EncodeMouseEncoding legacy/sgr/sgr-pixel".
    """
    if enc == MOUSE_ENCODING_LEGACY:
        return "\x1b[?1006l\x1b[?1015l\x1b[?1016l"
    if enc == MOUSE_ENCODING_SGR:
        return "\x1b[?1006h"
    if enc == MOUSE_ENCODING_SGR_PIXEL:
        return "\x1b[?1016h"
    return ""


# --- TERM-082: bracketed paste mode (upstream uv.go EncodeBracketedPaste) ---


def encode_bracketed_paste(enable: Bool) -> String:
    """TERM-082: `CSI ? 2004 h` enables bracketed paste, `l` disables it.

    Golden: encode/mode_encoders.json "EncodeBracketedPaste true/false".
    """
    if enable:
        return "\x1b[?2004h"
    return "\x1b[?2004l"


# --- TERM-071: buttons (upstream mouse.go MouseButton, X11 numbering) ---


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
comptime MOUSE_BUTTON_10 = 10
comptime MOUSE_BUTTON_11 = 11


def is_wheel(button: Int) -> Bool:
    """Upstream isWheel: the four wheel buttons, 4..7."""
    return button >= MOUSE_WHEEL_UP and button <= MOUSE_WHEEL_RIGHT


def mouse_button_string(button: Int) -> String:
    """The bare button name (upstream ansi.MouseButton.String): `none` for
    0, the X11 names for 1..11, empty for anything else."""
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
    if button == MOUSE_BUTTON_10:
        return "button10"
    if button == MOUSE_BUTTON_11:
        return "button11"
    return ""


@fieldwise_init
struct Mouse(Copyable, ImplicitlyCopyable, Movable):
    """A mouse report payload (upstream mouse.go Mouse).

    `x`/`y` are zero-based cell coordinates — pixel coordinates under
    SGRPixel encoding, where `mouse_pixel_to_cell` converts them. `mod`
    is a KeyMod (upstream Mouse carries KeyMod; only ctrl/alt/shift can
    arrive on the wire).
    """

    var x: Int
    var y: Int
    var button: Int
    var mod: KeyMod

    def string(self) -> String:
        """TERM-077 (SHOULD): `ctrl+alt+shift+<button>`.

        Modifier order ctrl, alt, shift (the only mouse modifiers); the
        button name is skipped when it is `none` (motion with no button) and
        rendered `unknown` when the button has no name. Golden:
        keys/mouse_string.json (13 buttons x 14 modifier sets).
        """
        var s = String()
        if self.mod.contains(KeyMod(MOD_CTRL)):
            s += "ctrl+"
        if self.mod.contains(KeyMod(MOD_ALT)):
            s += "alt+"
        if self.mod.contains(KeyMod(MOD_SHIFT)):
            s += "shift+"

        var name = mouse_button_string(self.button)
        if name.byte_length() == 0:
            s += "unknown"
        elif name != "none":
            s += name
        return s


def mouse_motion_string(m: Mouse) -> String:
    """The motion-event `String()` (upstream event.go MouseMotionEvent):
    `Mouse.string()` plus `motion` — `left+motion` with a button, bare
    `motion` without one. The other mouse events render `Mouse.string()`
    directly. Golden: events/event_methods.json rows "mouse click/release/
    wheel/motion no button/motion with button".
    """
    if m.button != 0:
        return m.string() + "+motion"
    return m.string() + "motion"


# --- TERM-076: pixel to cell conversion (upstream mouse.go MousePixelToCell) ---


@fieldwise_init
struct Winsize(Copyable, ImplicitlyCopyable, Movable):
    """Terminal geometry as `ioctl(TIOCGWINSZ)` reports it: cells and
    pixels. Pixel fields are 0 where the platform does not report them."""

    var col: Int
    var row: Int
    var xpixel: Int
    var ypixel: Int


def mouse_pixel_to_cell(m: Mouse, ws: Winsize) -> Mouse:
    """TERM-076 (MUST): scale pixel coordinates into cell coordinates.

    `col = x * ws.col / ws.xpixel` and `row = y * ws.row / ws.ypixel` with
    integer division; a zero pixel dimension yields 0 (nothing to scale
    by). Button and modifiers pass through untouched. Golden:
    keys/mouse_pixel_to_cell.json.
    """
    var col = 0
    var row = 0
    if ws.xpixel > 0:
        col = m.x * ws.col // ws.xpixel
    if ws.ypixel > 0:
        row = m.y * ws.row // ws.ypixel
    return Mouse(col, row, m.button, m.mod)
