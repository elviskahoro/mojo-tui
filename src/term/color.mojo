"""tui.term.color: colour values for terminal control (task W1.7; 00 §4.10,
shared with the cell model of 00 §4.11).

The closed colour union sketched in 00 §2: `Color = Variant[NoColor, Ansi16,
Ansi256, RGB]`. All payloads are POD on purpose (README D1 spike finding:
heap-owning payloads are corrupted across generic boundaries), so the union is
safe to move freely.

Upstream mapping (TERM-102 background). Go feeds arbitrary `color.Color`
values to go-colorful `MakeColor`, which un-premultiplies alpha
(`r16 * 0xffff / a16`) and formats `Hex()` as lowercase `#rrggbb`, dropping
the alpha channel. The port stores *straight* (non-premultiplied) RGB, so a
Go `color.RGBA{0x10, 0x20, 0x30, 0x80}` (alpha-premultiplied at half alpha)
corresponds to `RGB(0x20, 0x40, 0x60)` here: the same OSC bytes result. The
nil colour maps to `NoColor`, which the mode encoders reset (OSC 111/110/112).

Ansi16/Ansi256 resolve through the exact `ansiHex` table of the pinned
charmbracelet/x/ansi v0.11.9 (repo pin faa4adf): entries 0..15 are the 16
VGA values, 16..231 the 6x6x6 cube with levels {0, 95, 135, 175, 215, 255},
232..255 the 8+10i grayscale ramp. A BasicColor index above 15 is black
upstream (`BasicColor.RGBA` clamps), and this port mirrors that.
"""

from std.utils import Variant


@fieldwise_init
struct NoColor(Copyable, Movable):
    """The absent/nil colour: encoders reset the mode instead of setting it."""

    var marker: UInt8


@fieldwise_init
struct Ansi16(Copyable, Movable):
    """One of the 16 basic ANSI colours (0..15)."""

    var index: UInt8


@fieldwise_init
struct Ansi256(Copyable, Movable):
    """One of the 256 xterm colours (0..255)."""

    var index: UInt8


@fieldwise_init
struct RGB(Copyable, Movable):
    """A straight (non-premultiplied) 24-bit colour."""

    var r: UInt8
    var g: UInt8
    var b: UInt8


comptime Color = Variant[NoColor, Ansi16, Ansi256, RGB]


# x/ansi v0.11.9 ansiHex[0..15] as 16 concatenated #rrggbb values.
comptime BASIC16_HEX = (
    "000000"
    "800000"
    "008000"
    "808000"
    "000080"
    "800080"
    "008080"
    "c0c0c0"
    "808080"
    "ff0000"
    "00ff00"
    "ffff00"
    "0000ff"
    "ff00ff"
    "00ffff"
    "ffffff"
)

# 6x6x6 cube levels for xterm palette entries 16..231.
comptime CUBE_LEVELS = "0000005f5f5f878787afafafd7d7d7ffffff"


def _hex_digit(v: Int) -> Int:
    # ASCII hex digit value -> number; anything else is 0 (inputs are our own tables)
    if v >= 0x30 and v <= 0x39:  # '0'..'9'
        return v - 0x30
    if v >= 0x61 and v <= 0x66:  # 'a'..'f'
        return v - 0x61 + 10
    if v >= 0x41 and v <= 0x46:  # 'A'..'F'
        return v - 0x41 + 10
    return 0


def _hex_byte(hex: String, pos: Int) -> UInt8:
    var hi = _hex_digit(Int((hex.as_bytes()[pos])))
    var lo = _hex_digit(Int((hex.as_bytes()[pos + 1])))
    return UInt8(hi * 16 + lo)


def _cube_level(c: Int) -> UInt8:
    # index 0..5 into CUBE_LEVELS: each level is one 6-hex-digit rr gg bb triple
    return _hex_byte(CUBE_LEVELS, c * 6)


def ansi16_rgb(index: Int) -> Tuple[UInt8, UInt8, UInt8]:
    """The RGB value of a basic ANSI colour (x/ansi ansiHex[0..15]).

    An index outside 0..15 is black, mirroring upstream `BasicColor.RGBA`,
    which returns opaque black for any value above 15.
    """
    if index < 0 or index > 15:
        return (0, 0, 0)
    var base = index * 6
    var r = _hex_byte(BASIC16_HEX, base)
    var g = _hex_byte(BASIC16_HEX, base + 2)
    var b = _hex_byte(BASIC16_HEX, base + 4)
    return (r, g, b)


def ansi256_rgb(index: Int) -> Tuple[UInt8, UInt8, UInt8]:
    """The RGB value of an xterm 256-palette index (x/ansi ansiHex).

    0..15 are the basic VGA colours, 16..231 the 6x6x6 cube with levels
    {0, 95, 135, 175, 215, 255}, and 232..255 the 8+10i grayscale ramp.
    Indices outside 0..255 are black (upstream table is 0..255 only; the
    type stores UInt8 so this is defensive).
    """
    if index < 0 or index > 255:
        return (0, 0, 0)
    if index < 16:
        return ansi16_rgb(index)
    if index < 232:
        var i = index - 16
        var r = _cube_level(i // 36)
        var g = _cube_level((i % 36) // 6)
        var b = _cube_level(i % 6)
        return (r, g, b)
    var gray = UInt8(8 + 10 * (index - 232))
    return (gray, gray, gray)


def _hex2(v: UInt8) -> String:
    var digits = "0123456789abcdef"
    var out = String()
    out += digits[byte=Int(v >> 4)]
    out += digits[byte=Int(v & 0xF)]
    return out^


def color_rgb(c: Color) -> Tuple[UInt8, UInt8, UInt8]:
    """The straight RGB components of a colour (NoColor is black)."""
    if c.isa[NoColor]():
        return (0, 0, 0)
    if c.isa[Ansi16]():
        return ansi16_rgb(Int(c.unsafe_get[Ansi16]().index))
    if c.isa[Ansi256]():
        return ansi256_rgb(Int(c.unsafe_get[Ansi256]().index))
    var rgb = c.unsafe_get[RGB]().copy()
    return (rgb.r, rgb.g, rgb.b)


def color_hex(c: Color) -> String:
    """Lowercase `#rrggbb` for a colour (go-colorful `Color.Hex()` format).

    NoColor is the caller's reset signal and never reaches here in the mode
    encoders; if asked directly it formats as black.
    """
    var parts = color_rgb(c)
    return "#" + _hex2(parts[0]) + _hex2(parts[1]) + _hex2(parts[2])
