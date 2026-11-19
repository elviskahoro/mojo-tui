"""tui.style.color: colour values and parsing (01 §4.1), utilities (01 §4.2).

Port of the colour core shared by the style layer (lipgloss @ a79c946) and the
terminal cell layer (00 §4.11): the closed colour sum, `Color(s)` parsing,
Go `color.Color` RGBA semantics, the light/dark and profile choosers, and the
colour utilities (isDark, Alpha, Complementary, Darken, Lighten). The
conversion to 256/16 colours (`Convert256`/`Convert16`) ports the pinned
`charmbracelet/x/ansi` colour.go so the terminal cell layer can downsample
(TERM-112). Colourful (CIELAB/HSV/HSLuv) math is ported from
`lucasb-eyer/go-colorful` @ 315b482 (the transitive dependency both upstream
libraries pin).

The colour sum is a manually tagged struct (Mojo 1.2's Variant has no
public alternative-introspection API); the tag values are stable and
`kind_name()` reports the upstream Go type name for golden comparisons.

Requirement IDs: STY-001..STY-010, STY-015..STY-021 (01 §4.1-§4.2, task W2.2).
TERM-112 uses convert_256/convert_16 from this module.
"""

from std.collections import List, Optional
from std.math import atan2 as _atan2, cbrt as _cbrt, cos as _cos, exp as _exp, log as _log, pow as _pow, sin as _sin, sqrt as _sqrt

from tui.style.palette256 import ansi256_to_16, palette256_rgb


# ---------------------------------------------------------------------------
# Colour profile (colorprofile subset; full detection is W2.3)
# ---------------------------------------------------------------------------


@fieldwise_init
struct ColorProfile(Copyable, Movable, ImplicitlyCopyable):
    """Colour profile tag (charmbracelet/colorprofile subset).

    ``TrueColor`` keeps 24-bit colour, ``ANSI_256`` downsamples to the
    256-colour palette, ``ANSI`` to the 16-colour palette, ``Ascii`` drops
    colour but keeps attributes, and ``NoTTY`` drops all styling.
    """

    var value: UInt8

    def __eq__(self, other: ColorProfile) -> Bool:
        return self.value == other.value


comptime PROFILE_TRUE_COLOR = ColorProfile(0)
comptime PROFILE_ANSI_256 = ColorProfile(1)
comptime PROFILE_ANSI = ColorProfile(2)
comptime PROFILE_ASCII = ColorProfile(3)
comptime PROFILE_NO_TTY = ColorProfile(4)


# ---------------------------------------------------------------------------
# Colour kinds
# ---------------------------------------------------------------------------


struct NoColor(Copyable, Movable, ImplicitlyCopyable):
    """The absence of colour (lipgloss.NoColor)."""

    def __init__(out self):
        pass

    def __eq__(self, other: NoColor) -> Bool:
        return True


@fieldwise_init
struct BasicColor(Copyable, Movable, ImplicitlyCopyable):
    """ANSI 3/4-bit colour, 0..15 (ansi.BasicColor)."""

    var index: UInt8

    def __eq__(self, other: BasicColor) -> Bool:
        return self.index == other.index


@fieldwise_init
struct IndexedColor(Copyable, Movable, ImplicitlyCopyable):
    """ANSI 256 (8-bit) colour, 0..255 (ansi.IndexedColor)."""

    var index: UInt8

    def __eq__(self, other: IndexedColor) -> Bool:
        return self.index == other.index


@fieldwise_init
struct RGBColor(Copyable, Movable, ImplicitlyCopyable):
    """A 24-bit colour given directly as channels (lipgloss.RGBColor)."""

    var r: UInt8
    var g: UInt8
    var b: UInt8

    def __eq__(self, other: RGBColor) -> Bool:
        return self.r == other.r and self.g == other.g and self.b == other.b


@fieldwise_init
struct RGBAColor(Copyable, Movable, ImplicitlyCopyable):
    """image/color.RGBA analogue: channels plus an alpha byte."""

    var r: UInt8
    var g: UInt8
    var b: UInt8
    var a: UInt8

    def __eq__(self, other: RGBAColor) -> Bool:
        return (
            self.r == other.r
            and self.g == other.g
            and self.b == other.b
            and self.a == other.a
        )


comptime COLOR_KIND_NONE = UInt8(0)
comptime COLOR_KIND_BASIC = UInt8(1)
comptime COLOR_KIND_INDEXED = UInt8(2)
comptime COLOR_KIND_RGB = UInt8(3)
comptime COLOR_KIND_RGBA = UInt8(4)


@fieldwise_init
struct Color(Copyable, Movable, ImplicitlyCopyable, ColorLike):
    """A colour value usable anywhere the style/terminal layers take one.

    `Color(s)` parses like lipgloss.Color: `#RRGGBB`/`#RGB` hex, or a base-10
    number mapped to the basic (0-15), 256 (16-255) or 24-bit (>= 256)
    palettes; anything else is NoColor (STY-001..STY-006).
    """

    var kind: UInt8
    var index: UInt8
    var r: UInt8
    var g: UInt8
    var b: UInt8
    var a: UInt8

    def __init__(out self):
        self.kind = COLOR_KIND_NONE
        self.index = 0
        self.r = 0
        self.g = 0
        self.b = 0
        self.a = 0

    def __init__(out self, c: NoColor):
        self = Color()

    def __init__(out self, c: BasicColor):
        self = Color()
        self.kind = COLOR_KIND_BASIC
        self.index = c.index

    def __init__(out self, c: IndexedColor):
        self = Color()
        self.kind = COLOR_KIND_INDEXED
        self.index = c.index

    def __init__(out self, c: RGBColor):
        self = Color()
        self.kind = COLOR_KIND_RGB
        self.r = c.r
        self.g = c.g
        self.b = c.b
        self.a = 0xFF

    def __init__(out self, c: RGBAColor):
        self = Color()
        self.kind = COLOR_KIND_RGBA
        self.r = c.r
        self.g = c.g
        self.b = c.b
        self.a = c.a

    def __init__(out self, s: String):
        self = Color()
        self._init_from_string(s)

    def _init_from_string(mut self, s: String):
        if s.byte_length() > 0 and s[byte=0] == "#":
            var parsed = parse_hex(s)
            if parsed != None:
                var c = parsed.value()
                self.kind = COLOR_KIND_RGBA
                self.r = c.r
                self.g = c.g
                self.b = c.b
                self.a = c.a
            return
        var parsed_int = _go_atoi(s)
        if parsed_int != None:
            var i = parsed_int.value()
            if i < 0:
                i = -i
            if i < 16:
                self.kind = COLOR_KIND_BASIC
                self.index = UInt8(i)
            elif i < 256:
                self.kind = COLOR_KIND_INDEXED
                self.index = UInt8(i)
            else:
                self.kind = COLOR_KIND_RGBA
                self.r = UInt8((i >> 16) & 0xFF)
                self.g = UInt8((i >> 8) & 0xFF)
                self.b = UInt8(i & 0xFF)
                self.a = 0xFF

    def __eq__(self, other: Color) -> Bool:
        if self.kind != other.kind:
            return False
        if self.kind == COLOR_KIND_BASIC or self.kind == COLOR_KIND_INDEXED:
            return self.index == other.index
        if self.kind == COLOR_KIND_RGB:
            return self.r == other.r and self.g == other.g and self.b == other.b
        if self.kind == COLOR_KIND_RGBA:
            return (
                self.r == other.r
                and self.g == other.g
                and self.b == other.b
                and self.a == other.a
            )
        return True

    def to_color(self) -> Color:
        return self

    def kind_name(self) -> String:
        """Upstream Go type name of the active kind (golden fixtures use these)."""
        if self.kind == COLOR_KIND_NONE:
            return "NoColor"
        if self.kind == COLOR_KIND_BASIC:
            return "BasicColor"
        if self.kind == COLOR_KIND_INDEXED:
            return "IndexedColor"
        if self.kind == COLOR_KIND_RGB:
            return "RGBColor"
        return "RGBA"

    def is_no_color(self) -> Bool:
        return self.kind == COLOR_KIND_NONE

    def as_basic(self) -> Optional[BasicColor]:
        if self.kind == COLOR_KIND_BASIC:
            return Optional[BasicColor](BasicColor(self.index))
        return Optional[BasicColor](None)

    def as_indexed(self) -> Optional[IndexedColor]:
        if self.kind == COLOR_KIND_INDEXED:
            return Optional[IndexedColor](IndexedColor(self.index))
        return Optional[IndexedColor](None)

    def as_rgb(self) -> Optional[RGBColor]:
        if self.kind == COLOR_KIND_RGB:
            return Optional[RGBColor](RGBColor(self.r, self.g, self.b))
        return Optional[RGBColor](None)

    def as_rgba(self) -> Optional[RGBAColor]:
        if self.kind == COLOR_KIND_RGBA:
            return Optional[RGBAColor](RGBAColor(self.r, self.g, self.b, self.a))
        return Optional[RGBAColor](None)

    def rgba16(self) -> Tuple[UInt32, UInt32, UInt32, UInt32]:
        """Go `color.Color.RGBA()` semantics (16-bit channels, alpha last)."""
        if self.kind == COLOR_KIND_NONE:
            return (0, 0, 0, 0xFFFF)
        if self.kind == COLOR_KIND_BASIC:
            if Int(self.index) > 15:
                return (0, 0, 0, 0xFFFF)
            return _palette_rgba16(Int(self.index))
        if self.kind == COLOR_KIND_INDEXED:
            return _palette_rgba16(Int(self.index))
        if self.kind == COLOR_KIND_RGB:
            return (
                UInt32(self.r) * 0x101,
                UInt32(self.g) * 0x101,
                UInt32(self.b) * 0x101,
                0xFFFF,
            )
        return (
            UInt32(self.r) * 0x101,
            UInt32(self.g) * 0x101,
            UInt32(self.b) * 0x101,
            UInt32(self.a) * 0x101,
        )

    def hex(self) -> String:
        """`#rrggbb` of the RGB value (lowercase, Go `%02x`)."""
        var rgba = self.rgba16()
        return _hex_str(
            UInt8(rgba[0] >> 8), UInt8(rgba[1] >> 8), UInt8(rgba[2] >> 8)
        )


def _hex_digit_char(v: Int) -> String:
    if v < 10:
        return String(Codepoint(unsafe_unchecked_codepoint=UInt32(48 + v)))
    return String(Codepoint(unsafe_unchecked_codepoint=UInt32(87 + v)))


def _hex_str(r: UInt8, g: UInt8, b: UInt8) -> String:
    var out = String("#")
    var channels = List[UInt8](capacity=3)
    channels.append(r)
    channels.append(g)
    channels.append(b)
    for c in channels:
        out += _hex_digit_char(Int(c >> 4))
        out += _hex_digit_char(Int(c & 0xF))
    return out


def _palette_rgba16(index: Int) -> Tuple[UInt32, UInt32, UInt32, UInt32]:
    var table = palette256_rgb()
    var packed = table[index]
    var r = UInt8((packed >> 16) & 0xFF)
    var g = UInt8((packed >> 8) & 0xFF)
    var b = UInt8(packed & 0xFF)
    return (
        UInt32(r) * 0x101,
        UInt32(g) * 0x101,
        UInt32(b) * 0x101,
        0xFFFF,
    )


# ---------------------------------------------------------------------------
# Parsing (STY-001..STY-006)
# ---------------------------------------------------------------------------


def _hex_digit_value(b: UInt8) -> Int:
    if b >= UInt8(ord("0")) and b <= UInt8(ord("9")):
        return Int(b - UInt8(ord("0")))
    if b >= UInt8(ord("a")) and b <= UInt8(ord("f")):
        return Int(b - UInt8(ord("a")) + 10)
    if b >= UInt8(ord("A")) and b <= UInt8(ord("F")):
        return Int(b - UInt8(ord("A")) + 10)
    return -1


def parse_hex(s: String) -> Optional[RGBAColor]:
    """parseHex (STY-001/STY-002): `#RRGGBB` or `#RGB` (nibble *17); else None."""
    var n = s.byte_length()
    if n == 0 or not (s[byte=0] == "#"):
        return Optional[RGBAColor](None)
    var bytes_ = List[UInt8](capacity=n)
    for b in s.bytes():
        bytes_.append(b)
    if n == 7:
        var vals = List[Int](capacity=6)
        var i = 1
        while i < 7:
            var d = _hex_digit_value(bytes_[i])
            if d < 0:
                return Optional[RGBAColor](None)
            vals.append(d)
            i += 1
        return Optional[RGBAColor](
            RGBAColor(
                UInt8((vals[0] << 4) + vals[1]),
                UInt8((vals[2] << 4) + vals[3]),
                UInt8((vals[4] << 4) + vals[5]),
                0xFF,
            )
        )
    if n == 4:
        var vals = List[Int](capacity=3)
        var i = 1
        while i < 4:
            var d = _hex_digit_value(bytes_[i])
            if d < 0:
                return Optional[RGBAColor](None)
            vals.append(d)
            i += 1
        return Optional[RGBAColor](
            RGBAColor(
                UInt8(vals[0] * 17),
                UInt8(vals[1] * 17),
                UInt8(vals[2] * 17),
                0xFF,
            )
        )
    return Optional[RGBAColor](None)


def _go_atoi(s: String) -> Optional[Int]:
    """Go strconv.Atoi: optional +/-, decimal digits only, else None."""
    var n = s.byte_length()
    if n == 0:
        return Optional[Int](None)
    var bytes_ = List[UInt8](capacity=n)
    for b in s.bytes():
        bytes_.append(b)
    var i = 0
    var negative = False
    if bytes_[0] == UInt8(ord("-")):
        negative = True
        i = 1
    elif bytes_[0] == UInt8(ord("+")):
        i = 1
    if i >= n:
        return Optional[Int](None)
    var value = 0
    while i < n:
        var b = bytes_[i]
        if b < UInt8(ord("0")) or b > UInt8(ord("9")):
            return Optional[Int](None)
        value = value * 10 + Int(b - UInt8(ord("0")))
        i += 1
    if negative:
        value = -value
    return Optional[Int](value)


# Basic colour constants (STY-009).
def black() -> Color:
    return Color(BasicColor(0))


def red() -> Color:
    return Color(BasicColor(1))


def green() -> Color:
    return Color(BasicColor(2))


def yellow() -> Color:
    return Color(BasicColor(3))


def blue() -> Color:
    return Color(BasicColor(4))


def magenta() -> Color:
    return Color(BasicColor(5))


def cyan() -> Color:
    return Color(BasicColor(6))


def white() -> Color:
    return Color(BasicColor(7))


def bright_black() -> Color:
    return Color(BasicColor(8))


def bright_red() -> Color:
    return Color(BasicColor(9))


def bright_green() -> Color:
    return Color(BasicColor(10))


def bright_yellow() -> Color:
    return Color(BasicColor(11))


def bright_blue() -> Color:
    return Color(BasicColor(12))


def bright_magenta() -> Color:
    return Color(BasicColor(13))


def bright_cyan() -> Color:
    return Color(BasicColor(14))


def bright_white() -> Color:
    return Color(BasicColor(15))


# ---------------------------------------------------------------------------
# Colourful math (go-colorful @ 315b482 port; internal)
# ---------------------------------------------------------------------------


def _abs(v: Float64) -> Float64:
    if v < 0.0:
        return -v
    return v


def _fmod(a: Float64, b: Float64) -> Float64:
    var q = a / b
    if q >= 0.0:
        return a - _floor(q) * b
    return a + _floor(-q) * b


def _floor(v: Float64) -> Float64:
    # floor for the finite ranges used here.
    var i = Int(v)
    if Float64(i) > v:
        i -= 1
    return Float64(i)


def _clamp01(v: Float64) -> Float64:
    if v < 0.0:
        return 0.0
    if v > 1.0:
        return 1.0
    return v


comptime _D65_X = 0.95047
comptime _D65_Y = 1.00000
comptime _D65_Z = 1.08883
comptime _HSLUV_D65_X = 0.95045592705167
comptime _HSLUV_D65_Y = 1.0
comptime _HSLUV_D65_Z = 1.089057750759878


def _linearize(v: Float64) -> Float64:
    if v <= 0.04045:
        return v / 12.92
    return _pow((v + 0.055) / 1.055, 2.4)


def _delinearize(v: Float64) -> Float64:
    if v <= 0.0031308:
        return 12.92 * v
    return 1.055 * _pow(v, 1.0 / 2.4) - 0.055


def _linear_rgb_to_xyz(
    r: Float64, g: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    return (
        0.41239079926595948 * r + 0.35758433938387796 * g + 0.18048078840183429 * b,
        0.21263900587151036 * r + 0.71516867876775593 * g + 0.072192315360733715 * b,
        0.019330818715591851 * r + 0.11919477979462599 * g + 0.95053215224966058 * b,
    )


def _xyz_to_linear_rgb(
    x: Float64, y: Float64, z: Float64
) -> Tuple[Float64, Float64, Float64]:
    return (
        3.2409699419045214 * x - 1.5373831775700935 * y - 0.49861076029300328 * z,
        -0.96924363628087983 * x + 1.8759675015077207 * y + 0.041555057407175613 * z,
        0.055630079696993609 * x - 0.20397695888897657 * y + 1.0569715142428786 * z,
    )


def _lab_f(t: Float64) -> Float64:
    if t > 6.0 / 29.0 * 6.0 / 29.0 * 6.0 / 29.0:
        return _cbrt(t)
    return t / 3.0 * 29.0 / 6.0 * 29.0 / 6.0 + 4.0 / 29.0


def _lab_finv(t: Float64) -> Float64:
    if t > 6.0 / 29.0:
        return t * t * t
    return 3.0 * 6.0 / 29.0 * 6.0 / 29.0 * (t - 4.0 / 29.0)


def _xyz_to_lab(
    x: Float64, y: Float64, z: Float64
) -> Tuple[Float64, Float64, Float64]:
    var fy = _lab_f(y / _D65_Y)
    return (
        1.16 * fy - 0.16,
        5.0 * (_lab_f(x / _D65_X) - fy),
        2.0 * (fy - _lab_f(z / _D65_Z)),
    )


def _lab_to_xyz(
    l: Float64, a: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    var l2 = (l + 0.16) / 1.16
    return (
        _D65_X * _lab_finv(l2 + a / 5.0),
        _D65_Y * _lab_finv(l2),
        _D65_Z * _lab_finv(l2 - b / 2.0),
    )


def _hsv_of(
    r: Float64, g: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    var mn = r
    if g < mn:
        mn = g
    if b < mn:
        mn = b
    var v = r
    if g > v:
        v = g
    if b > v:
        v = b
    var c = v - mn
    var s = 0.0
    if v != 0.0:
        s = c / v
    var h = 0.0
    if mn != v:
        if v == r:
            h = _fmod((g - b) / c, 6.0)
        if v == g:
            h = (b - r) / c + 2.0
        if v == b:
            h = (r - g) / c + 4.0
        h *= 60.0
        if h < 0.0:
            h += 360.0
    return (h, s, v)


def _hsv_color(h: Float64, s: Float64, v: Float64) -> Tuple[Float64, Float64, Float64]:
    var hp = h / 60.0
    var c = v * s
    var x = c * (1.0 - _abs(_fmod(hp, 2.0) - 1.0))
    var m = v - c
    var r = 0.0
    var g = 0.0
    var b = 0.0
    if hp >= 0.0 and hp < 1.0:
        r = c
        g = x
    elif hp >= 1.0 and hp < 2.0:
        r = x
        g = c
    elif hp >= 2.0 and hp < 3.0:
        g = c
        b = x
    elif hp >= 3.0 and hp < 4.0:
        g = x
        b = c
    elif hp >= 4.0 and hp < 5.0:
        r = x
        b = c
    else:
        r = c
        b = x
    return (m + r, m + g, m + b)


def _clamped(
    r: Float64, g: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    return (_clamp01(r), _clamp01(g), _clamp01(b))


def _make_color_floats(c: Color) -> Optional[Tuple[Float64, Float64, Float64]]:
    """colorful.MakeColor: un-premultiply RGBA(); alpha 0 fails (None)."""
    var rgba = c.rgba16()
    var a = rgba[3]
    if a == 0:
        return Optional[Tuple[Float64, Float64, Float64]](None)
    var r = Float64((rgba[0] * 0xFFFF) // a) / 65535.0
    var g = Float64((rgba[1] * 0xFFFF) // a) / 65535.0
    var b = Float64((rgba[2] * 0xFFFF) // a) / 65535.0
    return Optional[Tuple[Float64, Float64, Float64]]((r, g, b))


# ---------------------------------------------------------------------------
# Utilities (STY-015..STY-021)
# ---------------------------------------------------------------------------


struct LightDark(Copyable, Movable, ImplicitlyCopyable):
    """lipgloss.LightDark(isDark): a chooser that yields dark or light."""

    var is_dark: Bool

    def __init__(out self, is_dark: Bool):
        self.is_dark = is_dark

    def choose(self, light: Color, dark: Color) -> Color:
        """STY-015: dark when isDark, else light."""
        if self.is_dark:
            return dark
        return light


struct CompleteFor(Copyable, Movable, ImplicitlyCopyable):
    """lipgloss.Complete(profile): choose per the colour profile."""

    var profile: ColorProfile

    def __init__(out self, profile: ColorProfile):
        self.profile = profile

    def choose(self, ansi: Color, ansi256: Color, truecolor: Color) -> Color:
        """STY-016: ANSI/ANSI256/TrueColor pick their argument; else NoColor."""
        if self.profile == PROFILE_ANSI:
            return ansi
        if self.profile == PROFILE_ANSI_256:
            return ansi256
        if self.profile == PROFILE_TRUE_COLOR:
            return truecolor
        return Color()


def light_dark(is_dark: Bool) -> LightDark:
    return LightDark(is_dark)


def complete(profile: ColorProfile) -> CompleteFor:
    return CompleteFor(profile)


def is_dark_color(c: Color) raises -> Bool:
    """STY-017: true iff CIELAB L < 0.5; conversion failure -> true."""
    var floats = _make_color_floats(c)
    if floats == None:
        return True
    var f = floats.value()
    var lin = _linear_rgb_to_xyz(
        _linearize(f[0]), _linearize(f[1]), _linearize(f[2])
    )
    var lab = _xyz_to_lab(lin[0], lin[1], lin[2])
    return lab[0] < 0.5


def ensure_not_transparent(c: Color) raises -> Color:
    var rgba = c.rgba16()
    if rgba[3] == 0:
        var fixed = alpha(Optional[Color](c), 1.0)
        return fixed.value()
    return c


def alpha(c: Optional[Color], a: Float64) raises -> Optional[Color]:
    """STY-018: keep RGB (16-bit >> 8), set A = uint8(clamp(a)*255)."""
    if c == None:
        return Optional[Color](None)
    var col = c.value()
    var rgba = col.rgba16()
    var clamped = a
    if clamped < 0.0:
        clamped = 0.0
    if clamped > 1.0:
        clamped = 1.0
    return Optional[Color](
        Color(
            RGBAColor(
                UInt8(rgba[0] >> 8),
                UInt8(rgba[1] >> 8),
                UInt8(rgba[2] >> 8),
                UInt8(clamped * 255.0),
            )
        )
    )


def complementary(c: Optional[Color]) raises -> Optional[Color]:
    """STY-019: HSV hue +180 (wrapped), keep S and V, clamp."""
    if c == None:
        return Optional[Color](None)
    var col = ensure_not_transparent(c.value())
    var floats = _make_color_floats(col)
    if floats == None:
        return Optional[Color](None)
    var f = floats.value()
    var hsv = _hsv_of(f[0], f[1], f[2])
    var h = hsv[0] + 180.0
    if h >= 360.0:
        h -= 360.0
    elif h < 0.0:
        h += 360.0
    var rgb = _hsv_color(h, hsv[1], hsv[2])
    var clamped = _clamped(rgb[0], rgb[1], rgb[2])
    return Optional[Color](
        Color(
            RGBAColor(
                UInt8(clamped[0] * 255.0 + 0.5),
                UInt8(clamped[1] * 255.0 + 0.5),
                UInt8(clamped[2] * 255.0 + 0.5),
                0xFF,
            )
        )
    )


def darken(c: Optional[Color], percent: Float64) raises -> Optional[Color]:
    """STY-020: multiply channels by 1-clamp(p) (truncating); alpha kept."""
    if c == None:
        return Optional[Color](None)
    var rgba = c.value().rgba16()
    var p = percent
    if p < 0.0:
        p = 0.0
    if p > 1.0:
        p = 1.0
    var mult = 1.0 - p
    return Optional[Color](
        Color(
            RGBAColor(
                UInt8(Float64(rgba[0] >> 8) * mult),
                UInt8(Float64(rgba[1] >> 8) * mult),
                UInt8(Float64(rgba[2] >> 8) * mult),
                UInt8(_min_f(255.0, Float64(rgba[3] >> 8))),
            )
        )
    )


def lighten(c: Optional[Color], percent: Float64) raises -> Optional[Color]:
    """STY-021: add 255*clamp(p) to each channel (min 255, truncating)."""
    if c == None:
        return Optional[Color](None)
    var rgba = c.value().rgba16()
    var p = percent
    if p < 0.0:
        p = 0.0
    if p > 1.0:
        p = 1.0
    var add = 255.0 * p
    return Optional[Color](
        Color(
            RGBAColor(
                UInt8(_min_f(255.0, Float64(rgba[0] >> 8) + add)),
                UInt8(_min_f(255.0, Float64(rgba[1] >> 8) + add)),
                UInt8(_min_f(255.0, Float64(rgba[2] >> 8) + add)),
                UInt8(_min_f(255.0, Float64(rgba[3] >> 8))),
            )
        )
    )


def _min_f(a: Float64, b: Float64) -> Float64:
    if a < b:
        return a
    return b


# ---------------------------------------------------------------------------
# Downsampling (x/ansi Convert256/Convert16; used by TERM-112)
# ---------------------------------------------------------------------------


def _to6_cube(v: Float64) -> Int:
    if v < 48:
        return 0
    if v < 115:
        return 1
    return Int((v - 35.0) / 40.0)


def _distance_hsluv(
    r1: Float64, g1: Float64, b1: Float64, r2: Float64, g2: Float64, b2: Float64
) -> Float64:
    """colorful.DistanceHSLuv between two sRGB float triples."""
    var c1 = _hsluv_of(r1, g1, b1)
    var c2 = _hsluv_of(r2, g2, b2)
    var dh = (c1[0] - c2[0]) / 100.0
    var ds = c1[1] - c2[1]
    var dl = c1[2] - c2[2]
    return _sqrt(dh * dh + ds * ds + dl * dl)


def _hsluv_of(
    r: Float64, g: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    # sRGB -> Linear RGB -> CIEXYZ -> CIELUV -> LuvLCh -> HSLuv
    var lin = _linear_rgb_to_xyz(_linearize(r), _linearize(g), _linearize(b))
    var luv = _xyz_to_luv_whiteref(lin[0], lin[1], lin[2])
    var lch = _luv_to_luvlch(luv[0], luv[1], luv[2])
    return _luvlch_to_hsluv(lch[0], lch[1], lch[2])


def _xyz_to_uv(x: Float64, y: Float64, z: Float64) -> Tuple[Float64, Float64]:
    var denom = x + 15.0 * y + 3.0 * z
    if denom == 0.0:
        return (0.0, 0.0)
    return (4.0 * x / denom, 9.0 * y / denom)


def _xyz_to_luv_whiteref(
    x: Float64, y: Float64, z: Float64
) -> Tuple[Float64, Float64, Float64]:
    var un = _xyz_to_uv(_HSLUV_D65_X, _HSLUV_D65_Y, _HSLUV_D65_Z)
    var uv = _xyz_to_uv(x, y, z)
    var yr = y / _HSLUV_D65_Y
    if yr <= 6.0 / 29.0 * 6.0 / 29.0 * 6.0 / 29.0:
        var l = yr * (29.0 / 3.0 * 29.0 / 3.0 * 29.0 / 3.0) / 100.0
        return (l, 13.0 * l * (uv[0] - un[0]), 13.0 * l * (uv[1] - un[1]))
    var l = 1.16 * _cbrt(yr) - 0.16
    return (l, 13.0 * l * (uv[0] - un[0]), 13.0 * l * (uv[1] - un[1]))


def _luv_to_luvlch(
    l: Float64, u: Float64, v: Float64
) -> Tuple[Float64, Float64, Float64]:
    var h = 0.0
    if _abs(v - u) > 1e-4 and _abs(u) > 1e-4:
        h = _fmod(57.29577951308232087721 * _atan2(v, u) + 360.0, 360.0)
    return (l, _sqrt(u * u + v * v), h)


comptime _KAPPA = 903.2962962962963
comptime _EPSILON = 0.0088564516790356308


def _bounds_row(
    mi0: Float64,
    mi1: Float64,
    mi2: Float64,
    k: Int,
    sub2: Float64,
    l: Float64,
) -> Tuple[Float64, Float64]:
    var top1 = (284517.0 * mi0 - 94839.0 * mi2) * sub2
    var top2 = (
        (838422.0 * mi2 + 769860.0 * mi1 + 731718.0 * mi0) * l * sub2
        - 769860.0 * Float64(k) * l
    )
    var bottom = (632260.0 * mi2 - 126452.0 * mi1) * sub2 + 126452.0 * Float64(k)
    return (top1 / bottom, top2 / bottom)


def _get_bounds(l: Float64) -> List[Tuple[Float64, Float64]]:
    """HSLuv getBounds(l): the six sRGB-gamut boundary lines."""
    var sub1 = _pow(l + 16.0, 3.0) / 1560896.0
    var sub2 = sub1
    if sub1 <= _EPSILON:
        sub2 = l / _KAPPA
    var rows = List[Tuple[Float64, Float64]](capacity=6)
    comptime m0 = (
        3.2409699419045214, -1.5373831775700935, -0.49861076029300328
    )
    comptime m1 = (
        -0.96924363628087983, 1.8759675015077207, 0.041555057407175613
    )
    comptime m2 = (
        0.055630079696993609, -0.20397695888897657, 1.0569715142428786
    )
    rows.append(_bounds_row(m0[0], m0[1], m0[2], 0, sub2, l))
    rows.append(_bounds_row(m0[0], m0[1], m0[2], 1, sub2, l))
    rows.append(_bounds_row(m1[0], m1[1], m1[2], 0, sub2, l))
    rows.append(_bounds_row(m1[0], m1[1], m1[2], 1, sub2, l))
    rows.append(_bounds_row(m2[0], m2[1], m2[2], 0, sub2, l))
    rows.append(_bounds_row(m2[0], m2[1], m2[2], 1, sub2, l))
    return rows^


def _max_chroma_for_lh(l: Float64, h: Float64) -> Float64:
    comptime PI = 3.141592653589793
    var h_rad = h / 360.0 * PI * 2.0
    var min_length = 1e308
    var bounds = _get_bounds(l)
    var i = 0
    while i < len(bounds):
        var line = bounds[i]
        var length = line[1] / (_sin(h_rad) - line[0] * _cos(h_rad))
        if length > 0.0 and length < min_length:
            min_length = length
        i += 1
    return min_length


def _luvlch_to_hsluv(
    l: Float64, c: Float64, h: Float64
) -> Tuple[Float64, Float64, Float64]:
    var c100 = c * 100.0
    var l100 = l * 100.0
    var s = 0.0
    if not (l100 > 99.9999999 or l100 < 0.00000001):
        var mx = _max_chroma_for_lh(l100, h)
        s = c100 / mx * 100.0
    return (h, _clamp01(s / 100.0), _clamp01(l100 / 100.0))


def convert_256(c: Color) raises -> IndexedColor:
    """x/ansi Convert256: map a colour to the xterm 256 palette."""
    var as_indexed = c.as_indexed()
    if as_indexed != None:
        return as_indexed.value()
    var floats = _make_color_floats(c)
    if floats == None:
        return IndexedColor(0)
    var f = floats.value()
    var r = f[0] * 255.0
    var g = f[1] * 255.0
    var b = f[2] * 255.0
    var q2c = List[Int](capacity=6)
    q2c.append(0x00)
    q2c.append(0x5F)
    q2c.append(0x87)
    q2c.append(0xAF)
    q2c.append(0xD7)
    q2c.append(0xFF)
    var qr = _to6_cube(r)
    var qg = _to6_cube(g)
    var qb = _to6_cube(b)
    var cr = q2c[qr]
    var cg = q2c[qg]
    var cb = q2c[qb]
    var ci = 36 * qr + 6 * qg + qb
    if cr == Int(r) and cg == Int(g) and cb == Int(b):
        return IndexedColor(UInt8(16 + ci))
    var grey_avg = Int(r + g + b) / 3
    var grey_idx = 0
    if grey_avg > 238:
        grey_idx = 23
    else:
        grey_idx = (grey_avg - 3) / 10
    var grey = 8 + 10 * grey_idx
    var color_dist = _distance_hsluv(
        f[0], f[1], f[2], Float64(cr) / 255.0, Float64(cg) / 255.0, Float64(cb) / 255.0
    )
    var gray_dist = _distance_hsluv(
        f[0], f[1], f[2], Float64(grey) / 255.0, Float64(grey) / 255.0, Float64(grey) / 255.0
    )
    if color_dist <= gray_dist:
        return IndexedColor(UInt8(16 + ci))
    return IndexedColor(UInt8(232 + grey_idx))


def convert_16(c: Color) raises -> BasicColor:
    """x/ansi Convert16: map a colour to the 16-colour ANSI palette."""
    var as_basic = c.as_basic()
    if as_basic != None:
        return as_basic.value()
    var as_indexed = c.as_indexed()
    var table = ansi256_to_16()
    if as_indexed != None:
        return BasicColor(table[Int(as_indexed.value().index)])
    var c256 = convert_256(c)
    return BasicColor(table[Int(c256.index)]^)


# ---------------------------------------------------------------------------
# ColorLike: anything convertible to Color (tone keys, TONE-050/TONE-053)
# ---------------------------------------------------------------------------


trait ColorLike:
    """Types that plug into the style layer's colour slots (07 §3, Q2)."""

    def to_color(self) -> Color:
        return Color()
