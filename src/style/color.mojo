"""tui.style.color — colour values, parsing, utilities and blending.

Mojo port of the colour half of `charm.land/lipgloss/v2` `color.go` and
`blending.go` (task W2.2, tui-landscape spec 01 §4.1-§4.3). Upstream is read
for behaviour only (README rule): the numeric pipelines below (CIELAB
blending, HSV complementary, xterm palette, go-colorful constants) are
reimplemented from scratch and pinned byte for byte by the goldens in
`tests/goldens/lipgloss/` (generated from the pinned upstream commits; see
`tests/goldens/README.md` and `tools/color/gen_goldens.py`).

Design notes (spec 01 §2, §3.1):
- `Color` is a closed value type (no `color.Color` interface): none / basic
  0-15 / indexed 0-255 / straight (non-premultiplied) RGB with alpha.
- `rgba16()` reproduces the Go `color.Color RGBA()` observation channel the
  goldens record: `c * 0x101` per 8-bit field, alpha included (straight).
- The utility functions take `Optional[Color]`; `None` is Go's nil colour and
  maps to `None` out. `Color.none()` is Go's `NoColor{}` (opaque black).
- Dialect notes: `alias` is gone (comptime), `fn` is gone (def), and there is
  no `@enum`, so `Profile` is a trivially copyable UInt8 struct with comptime
  constants (spec sketch `struct Profile(UInt8)`).
- W2.10 (spec 07 §4): `tui.tone.Key` plugs into every colour position of
  this layer without call-site conversion, via `to_color` and the `Key`
  overloads of the blend functions and utilities below. Spec 07 Q2
  recommended a `ColorLike` trait defined here and implemented by tone, but
  cross-module trait dispatch through a generic function crashes at
  runtime in Mojo 1.2 (W0.2 spike finding, src/tea/program.mojo), so the
  wiring is concrete overloads with a style -> tone.key import instead;
  tone.key stays std-only, so there is no dependency cycle (Q2's actual
  constraint). See docs/decisions/w2-10-tone-style.md.
"""

from std.collections import List
from std.math import cbrt, cos, floor, pi, pow, sin, sqrt

from tui.tone.key import Key

# ---------------------------------------------------------------------------
# Kinds

comptime NONE_KIND: UInt8 = 0
comptime BASIC_KIND: UInt8 = 1
comptime INDEXED_KIND: UInt8 = 2
comptime RGB_KIND: UInt8 = 3


# ---------------------------------------------------------------------------
# Colour values (STY-001 .. STY-010)


@fieldwise_init
struct RGBColor(Copyable, ImplicitlyCopyable, Movable):
    """Straight (non-premultiplied) 8-bit RGBA; `a` defaults to 255."""

    var r: UInt8
    var g: UInt8
    var b: UInt8
    var a: UInt8

    def __eq__(self, other: Self) -> Bool:
        return (
            self.r == other.r
            and self.g == other.g
            and self.b == other.b
            and self.a == other.a
        )


@fieldwise_init
struct Color(Copyable, ImplicitlyCopyable, Movable):
    """Closed colour value: none / basic 0-15 / indexed 0-255 / rgb."""

    var kind: UInt8
    var index: UInt8
    var rgb: RGBColor

    def __eq__(self, other: Self) -> Bool:
        return (
            self.kind == other.kind
            and self.index == other.index
            and self.rgb == other.rgb
        )

    @staticmethod
    def none() -> Color:
        """`lipgloss.NoColor{}`: absent, reports opaque black (STY-007)."""
        return Color(NONE_KIND, 0, RGBColor(0, 0, 0, 255))

    @staticmethod
    def basic(index: UInt8) -> Color:
        """`ansi.BasicColor`, 0-15 (STY-009)."""
        return Color(BASIC_KIND, index, RGBColor(0, 0, 0, 255))

    @staticmethod
    def indexed(index: UInt8) -> Color:
        """`ansi.IndexedColor`, 0-255 (STY-004)."""
        return Color(INDEXED_KIND, index, RGBColor(0, 0, 0, 255))

    @staticmethod
    def rgba(r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255) -> Color:
        """`color.RGBA` / `lipgloss.RGBColor`: straight RGBA, opaque default.

        (Named `rgba` because the struct already has an `rgb: RGBColor`
        field; the spec sketch's `Color.rgba(...)` constructor.)"""
        return Color(RGB_KIND, 0, RGBColor(r, g, b, a))

    def is_none(self) -> Bool:
        return self.kind == NONE_KIND

    def rgba16(self) -> Tuple[UInt32, UInt32, UInt32, UInt32]:
        """Go `color.Color RGBA()` semantics as pinned by the goldens.

        Every 8-bit field widens to `c * 0x101` (STY-008); alpha is carried
        straight (no premultiplication). Basic/indexed colours resolve
        through the xterm palette (STY-005).
        """
        if self.kind == RGB_KIND:
            return (
                UInt32(self.rgb.r) * 257,
                UInt32(self.rgb.g) * 257,
                UInt32(self.rgb.b) * 257,
                UInt32(self.rgb.a) * 257,
            )
        if self.kind == BASIC_KIND or self.kind == INDEXED_KIND:
            var p = palette_rgb8(self.index)
            return (
                UInt32(p[0]) * 257,
                UInt32(p[1]) * 257,
                UInt32(p[2]) * 257,
                UInt32(65535),
            )
        return (UInt32(0), UInt32(0), UInt32(0), UInt32(65535))


comptime Black = Color.basic(0)
comptime Red = Color.basic(1)
comptime Green = Color.basic(2)
comptime Yellow = Color.basic(3)
comptime Blue = Color.basic(4)
comptime Magenta = Color.basic(5)
comptime Cyan = Color.basic(6)
comptime White = Color.basic(7)
comptime BrightBlack = Color.basic(8)
comptime BrightRed = Color.basic(9)
comptime BrightGreen = Color.basic(10)
comptime BrightYellow = Color.basic(11)
comptime BrightBlue = Color.basic(12)
comptime BrightMagenta = Color.basic(13)
comptime BrightCyan = Color.basic(14)
comptime BrightWhite = Color.basic(15)
comptime NoColor = Color.none()


# ---------------------------------------------------------------------------
# xterm palette (STY-004, STY-005)
#
# 0-15: xterm basic 16, pinned by tests/goldens/lipgloss/color/constants.json.
# 16-231: 6x6x6 colour cube with levels 0,95,135,175,215,255.
# 232-255: 24-step grayscale ramp 8,18,...,238.


def _cube_level(j: Int) -> UInt8:
    if j == 0:
        return UInt8(0)
    if j == 1:
        return UInt8(95)
    if j == 2:
        return UInt8(135)
    if j == 3:
        return UInt8(175)
    if j == 4:
        return UInt8(215)
    return UInt8(255)


def palette_rgb8(index: UInt8) -> Tuple[UInt8, UInt8, UInt8]:
    """RGB triple for a palette index 0-255 (standard xterm 256)."""
    var i = Int(index)
    if i < 16:
        if i == 0:
            return (UInt8(0x00), UInt8(0x00), UInt8(0x00))
        if i == 1:
            return (UInt8(0x80), UInt8(0x00), UInt8(0x00))
        if i == 2:
            return (UInt8(0x00), UInt8(0x80), UInt8(0x00))
        if i == 3:
            return (UInt8(0x80), UInt8(0x80), UInt8(0x00))
        if i == 4:
            return (UInt8(0x00), UInt8(0x00), UInt8(0x80))
        if i == 5:
            return (UInt8(0x80), UInt8(0x00), UInt8(0x80))
        if i == 6:
            return (UInt8(0x00), UInt8(0x80), UInt8(0x80))
        if i == 7:
            return (UInt8(0xC0), UInt8(0xC0), UInt8(0xC0))
        if i == 8:
            return (UInt8(0x80), UInt8(0x80), UInt8(0x80))
        if i == 9:
            return (UInt8(0xFF), UInt8(0x00), UInt8(0x00))
        if i == 10:
            return (UInt8(0x00), UInt8(0xFF), UInt8(0x00))
        if i == 11:
            return (UInt8(0xFF), UInt8(0xFF), UInt8(0x00))
        if i == 12:
            return (UInt8(0x00), UInt8(0x00), UInt8(0xFF))
        if i == 13:
            return (UInt8(0xFF), UInt8(0x00), UInt8(0xFF))
        if i == 14:
            return (UInt8(0x00), UInt8(0xFF), UInt8(0xFF))
        return (UInt8(0xFF), UInt8(0xFF), UInt8(0xFF))
    if i < 232:
        var n = i - 16
        var ri = n // 36
        var gi = (n % 36) // 6
        var bi = n % 6
        return (_cube_level(ri), _cube_level(gi), _cube_level(bi))
    var gray = 8 + 10 * (i - 232)
    return (UInt8(gray), UInt8(gray), UInt8(gray))


# ---------------------------------------------------------------------------
# Parsing (STY-001 .. STY-006)


def _hex_digit(byte: UInt8) -> Int:
    var b = Int(byte)
    if b >= 0x30 and b <= 0x39:
        return b - 0x30
    if b >= 0x61 and b <= 0x66:
        return b - 0x57
    if b >= 0x41 and b <= 0x46:
        return b - 0x37
    return -1


def color(s: String) raises -> Color:
    """`lipgloss.Color(s)` (STY-001 .. STY-006).

    `#RGB` (nibble * 17) and `#RRGGBB` parse to an opaque rgb colour,
    case-insensitively; any other `#...` is NoColor. Without `#`, a base-10
    integer (optional sign, Go `strconv.Atoi` rules) is classified: 0-15
    basic, 16-255 indexed, >= 256 taken as `0xRRGGBB`. Everything else is
    NoColor.
    """
    var n = s.byte_length()
    if n == 0:
        return Color.none()
    var bytes = List[UInt8](capacity=n)
    for b in s.bytes():
        bytes.append(b)

    if bytes[0] == 0x23:  # '#'
        var body = n - 1
        if body != 3 and body != 6:
            return Color.none()
        var digits = List[Int](capacity=body)
        for k in range(body):
            var d = _hex_digit(bytes[k + 1])
            if d < 0:
                return Color.none()
            digits.append(d)
        if body == 3:
            return Color.rgba(
                UInt8(digits[0] * 17),
                UInt8(digits[1] * 17),
                UInt8(digits[2] * 17),
            )
        return Color.rgba(
            UInt8(digits[0] * 16 + digits[1]),
            UInt8(digits[2] * 16 + digits[3]),
            UInt8(digits[4] * 16 + digits[5]),
        )

    # Numeric: optional sign, then digits only (no spaces, no 0x/1e3/1.5).
    var k = 0
    var negative = False
    if bytes[0] == 0x2B:  # '+'
        k = 1
    elif bytes[0] == 0x2D:  # '-'
        negative = True
        k = 1
    if k == n:
        return Color.none()
    var v: Int = 0
    comptime LIMIT = (9223372036854775807 - 9) // 10
    while k < n:
        var b = Int(bytes[k])
        if b < 0x30 or b > 0x39:
            return Color.none()
        var d = b - 0x30
        if v > LIMIT:
            return Color.none()  # Atoi range error -> NoColor
        v = v * 10 + d
        k += 1
    if negative:
        v = 0 - v
    if v < 0:
        v = 0 - v  # negatives are made positive (STY-003)
    if v <= 15:
        return Color.basic(UInt8(v))
    if v <= 255:
        return Color.indexed(UInt8(v))
    return Color.rgba(UInt8((v >> 16) & 0xFF), UInt8((v >> 8) & 0xFF), UInt8(v & 0xFF))


# ---------------------------------------------------------------------------
# Utilities (STY-015 .. STY-021)


@fieldwise_init
struct LightDark(Copyable, ImplicitlyCopyable, Movable):
    """`lipgloss.LightDark(isDark)` chooser (STY-015)."""

    var is_dark: Bool

    def __call__(self, light: Color, dark: Color) -> Color:
        if self.is_dark:
            return dark
        return light


def light_dark(is_dark: Bool) -> LightDark:
    return LightDark(is_dark)


@fieldwise_init
struct Profile(Copyable, ImplicitlyCopyable, Movable):
    """Colour profile, from `colorprofile` (used by STY-016 here; the
    downsampling writer itself is 01 §4.5, task W2.3)."""

    var value: UInt8


comptime PROFILE_NOTTY = Profile(0)
comptime PROFILE_ASCII = Profile(1)
comptime PROFILE_ANSI = Profile(2)
comptime PROFILE_ANSI256 = Profile(3)
comptime PROFILE_TRUECOLOR = Profile(4)
comptime PROFILE_UNKNOWN = Profile(5)


@fieldwise_init
struct Complete(Copyable, ImplicitlyCopyable, Movable):
    """`lipgloss.Complete(profile)` chooser (STY-016)."""

    var profile: Profile

    def __call__(self, ansi: Color, ansi256: Color, truecolor: Color) -> Color:
        if self.profile.value == PROFILE_TRUECOLOR.value:
            return truecolor
        if self.profile.value == PROFILE_ANSI256.value:
            return ansi256
        if self.profile.value == PROFILE_ANSI.value:
            return ansi
        return Color.none()  # Ascii, NoTTY, Unknown


def complete(profile: Profile) -> Complete:
    return Complete(profile)


def _clamp01(x: Float64) -> Float64:
    if x < 0.0:
        return 0.0
    if x > 1.0:
        return 1.0
    return x


def _byte16(c: UInt32) -> UInt8:
    """High byte of a 16-bit component (`rgba16 >> 8`)."""
    return UInt8((Int(c) >> 8) & 0xFF)


def alpha(c: Optional[Color], a: Float64) raises -> Optional[Color]:
    """`lipgloss.Alpha(c, a)` (STY-018).

    Keeps the RGB channels (from 16-bit >> 8) and sets
    `A = uint8(clamp(a,0,1) * 255)` with truncation (0.5 -> 127).
    `None` in, `None` out.
    """
    if c is None:
        return Optional[Color](None)
    var t = c[].rgba16()
    var a8 = UInt8(Int(floor(_clamp01(a) * 255.0)) & 0xFF)
    return Optional[Color](Color.rgba(_byte16(t[0]), _byte16(t[1]), _byte16(t[2]), a8))


def _scale_channel(ch16: UInt32, f: Float64) -> UInt8:
    var v = floor(Float64(Int(ch16) >> 8) * f)
    if v < 0.0:
        v = 0.0
    if v > 255.0:
        v = 255.0
    return UInt8(Int(v) & 0xFF)


def _add_channel(ch16: UInt32, add: Float64) -> UInt8:
    var v = floor(Float64(Int(ch16) >> 8) + add)
    if v < 0.0:
        v = 0.0
    if v > 255.0:
        v = 255.0
    return UInt8(Int(v) & 0xFF)


def darken(c: Optional[Color], p: Float64) raises -> Optional[Color]:
    """`lipgloss.Darken(c, p)` (STY-020).

    Multiplies each 8-bit channel by `1 - clamp(p,0,1)` with truncation
    (`#FFFFFF`, 0.5 -> `#7F7F7F`); alpha is preserved. `None` in, `None` out.
    """
    if c is None:
        return Optional[Color](None)
    var t = c[].rgba16()
    var f = 1.0 - _clamp01(p)
    return Optional[Color](
        Color.rgba(
            _scale_channel(t[0], f),
            _scale_channel(t[1], f),
            _scale_channel(t[2], f),
            _byte16(t[3]),
        )
    )


def lighten(c: Optional[Color], p: Float64) raises -> Optional[Color]:
    """`lipgloss.Lighten(c, p)` (STY-021).

    Adds `255 * clamp(p,0,1)` to each 8-bit channel, min 255, truncating
    (`#800000`, 0.25 -> `#BF3F3F`); alpha is preserved. `None` in, `None` out.
    """
    if c is None:
        return Optional[Color](None)
    var t = c[].rgba16()
    var add = 255.0 * _clamp01(p)
    return Optional[Color](
        Color.rgba(
            _add_channel(t[0], add),
            _add_channel(t[1], add),
            _add_channel(t[2], add),
            _byte16(t[3]),
        )
    )


# ---------------------------------------------------------------------------
# Colour-space math (STY-017, STY-019, STY-027)
#
# Constants follow go-colorful: sRGB transfer functions, the sRGB<->XYZ
# matrices and the D65 reference white (0.95047, 1.00000, 1.08883); L is on
# the go-colorful 0..1 scale (1.16 * f(y) - 0.16).


def _srgb_to_linear(c: Float64) -> Float64:
    if c <= 0.04045:
        return c / 12.92
    return pow((c + 0.055) / 1.055, 2.4)


def _linear_to_srgb(c: Float64) -> Float64:
    var v = _clamp01(c)
    if v <= 0.0031308:
        return 12.92 * v
    return 1.055 * pow(v, 1.0 / 2.4) - 0.055


def _linear_rgb_to_xyz(
    r: Float64, g: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    # Exact go-colorful v1.2.0 LinearRgbToXyz coefficients (colors.go#L446);
    # the rounded 4-decimal form shifts some blends by one byte.
    return (
        0.41239079926595948 * r + 0.35758433938387796 * g + 0.18048078840183429 * b,
        0.21263900587151036 * r + 0.71516867876775593 * g + 0.072192315360733715 * b,
        0.019330818715591851 * r + 0.11919477979462599 * g + 0.95053215224966058 * b,
    )


def _xyz_to_linear_rgb(
    x: Float64, y: Float64, z: Float64
) -> Tuple[Float64, Float64, Float64]:
    # Exact go-colorful v1.2.0 XyzToLinearRgb coefficients (colors.go#L439).
    return (
        3.2409699419045214 * x - 1.5373831775700935 * y - 0.49861076029300328 * z,
        -0.96924363628087983 * x + 1.8759675015077207 * y + 0.041555057407175613 * z,
        0.055630079696993609 * x - 0.20397695888897657 * y + 1.0569715142428786 * z,
    )


def _lab_f(t: Float64) -> Float64:
    if t > (6.0 / 29.0) * (6.0 / 29.0) * (6.0 / 29.0):
        return cbrt(t)
    return t / 3.0 * (29.0 / 6.0) * (29.0 / 6.0) + 4.0 / 29.0


def _lab_finv(t: Float64) -> Float64:
    if t > 6.0 / 29.0:
        return t * t * t
    return 3.0 * (6.0 / 29.0) * (6.0 / 29.0) * (t - 4.0 / 29.0)


def _xyz_to_lab(x: Float64, y: Float64, z: Float64) -> Tuple[Float64, Float64, Float64]:
    var fx = _lab_f(x / 0.95047)
    var fy = _lab_f(y / 1.00000)
    var fz = _lab_f(z / 1.08883)
    return (1.16 * fy - 0.16, 5.0 * (fx - fy), 2.0 * (fy - fz))


def _lab_to_xyz(l: Float64, a: Float64, b: Float64) -> Tuple[Float64, Float64, Float64]:
    var fy = (l + 0.16) / 1.16
    var fx = fy + a / 5.0
    var fz = fy - b / 2.0
    return (
        _lab_finv(fx) * 0.95047,
        _lab_finv(fy) * 1.00000,
        _lab_finv(fz) * 1.08883,
    )


def _srgb_to_lab(
    r: Float64, g: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    var xyz = _linear_rgb_to_xyz(
        _srgb_to_linear(r), _srgb_to_linear(g), _srgb_to_linear(b)
    )
    return _xyz_to_lab(xyz[0], xyz[1], xyz[2])


def _straight_f64(c: Color) -> Tuple[Float64, Float64, Float64]:
    """Un-premultiplied straight RGB in 0..1 (the `toColorful` step).

    Zero-alpha colours are treated as opaque (STY-019, STY-027); otherwise
    the 16-bit components are un-premultiplied by the 16-bit alpha.
    """
    var t = c.rgba16()
    var r16 = Float64(t[0])
    var g16 = Float64(t[1])
    var b16 = Float64(t[2])
    var a16 = Float64(t[3])
    if a16 == 0.0:
        return (r16 / 65535.0, g16 / 65535.0, b16 / 65535.0)
    return (
        r16 * 65535.0 / a16 / 65535.0,
        g16 * 65535.0 / a16 / 65535.0,
        b16 * 65535.0 / a16 / 65535.0,
    )


def _f64_to_byte(v: Float64) -> UInt8:
    """go-colorful `Color.RGBA()` observed as `>> 8`: floor(v*65535+0.5)>>8."""
    var q = Int(floor(v * 65535.0 + 0.5))
    if q < 0:
        q = 0
    if q > 65535:
        q = 65535
    return UInt8((q >> 8) & 0xFF)


def is_dark_color(c: Color) -> Bool:
    """`lipgloss.isDarkColor` (STY-017): CIELAB L < 0.5 on the go-colorful
    0..1 scale, straight (un-premultiplied) RGB. Conversion failure returns
    dark; the closed `Color` type cannot fail, and NoColor (opaque black) is
    dark, matching the §4.4 fallback (STY-041)."""
    var rgb = _straight_f64(c)
    var lab = _srgb_to_lab(rgb[0], rgb[1], rgb[2])
    return lab[0] < 0.5


# HSV (STY-019: complementary rotates hue by 180 degrees).


def _wrap_pos(x: Float64, modulus: Float64) -> Float64:
    var t = x - floor(x / modulus) * modulus
    if t < 0.0:
        t += modulus
    return t


def _hsv_of(r: Float64, g: Float64, b: Float64) -> Tuple[Float64, Float64, Float64]:
    var mx = max(r, max(g, b))
    var mn = min(r, min(g, b))
    var d = mx - mn
    var h = 0.0
    if d != 0.0:
        if mx == r:
            h = 60.0 * _wrap_pos((g - b) / d, 6.0)
        elif mx == g:
            h = 60.0 * ((b - r) / d + 2.0)
        else:
            h = 60.0 * ((r - g) / d + 4.0)
    var s = 0.0
    if mx != 0.0:
        s = d / mx
    return (h, s, mx)


def _hsv_to(h: Float64, s: Float64, v: Float64) -> Tuple[Float64, Float64, Float64]:
    var hh = _wrap_pos(h, 360.0)
    var sector = Int(floor(hh / 60.0))
    if sector > 5:
        sector = 5
    var f = hh / 60.0 - floor(hh / 60.0)
    var p = v * (1.0 - s)
    var q = v * (1.0 - s * f)
    var t = v * (1.0 - s * (1.0 - f))
    if sector == 0:
        return (v, t, p)
    if sector == 1:
        return (q, v, p)
    if sector == 2:
        return (p, v, t)
    if sector == 3:
        return (p, q, v)
    if sector == 4:
        return (t, p, v)
    return (v, p, q)


def complementary(c: Optional[Color]) raises -> Optional[Color]:
    """`lipgloss.Complementary(c)` (STY-019).

    Rotates the HSV hue by 180 degrees (wrapping into [0,360)), keeps S and
    V, clamps to sRGB; zero-alpha input is treated as opaque; the result
    drops alpha. `None` in, `None` out.
    """
    if c is None:
        return Optional[Color](None)
    var rgb = _straight_f64(c[])
    var hsv = _hsv_of(rgb[0], rgb[1], rgb[2])
    var out = _hsv_to(hsv[0] + 180.0, hsv[1], hsv[2])
    return Optional[Color](
        Color.rgba(_f64_to_byte(out[0]), _f64_to_byte(out[1]), _f64_to_byte(out[2]))
    )


# ---------------------------------------------------------------------------
# Blending (STY-025 .. STY-030)


def _blend_lab(
    c1: Tuple[Float64, Float64, Float64],
    c2: Tuple[Float64, Float64, Float64],
    t: Float64,
) -> Tuple[Float64, Float64, Float64]:
    """go-colorful `BlendLab`: lerp in CIELAB, convert back, clamp to sRGB."""
    var lab1 = _srgb_to_lab(c1[0], c1[1], c1[2])
    var lab2 = _srgb_to_lab(c2[0], c2[1], c2[2])
    var l = lab1[0] + t * (lab2[0] - lab1[0])
    var a = lab1[1] + t * (lab2[1] - lab1[1])
    var b = lab1[2] + t * (lab2[2] - lab1[2])
    var xyz = _lab_to_xyz(l, a, b)
    var lin = _xyz_to_linear_rgb(xyz[0], xyz[1], xyz[2])
    return (
        _linear_to_srgb(lin[0]),
        _linear_to_srgb(lin[1]),
        _linear_to_srgb(lin[2]),
    )


def _blend_1d_on_colors(steps: Int, stops: List[Color]) -> Optional[List[Color]]:
    """Blend1D over non-nil stops with `steps > len(stops) >= 1`."""
    if len(stops) == 1:
        var repeated = List[Color]()
        for _ in range(steps):
            repeated.append(stops[0])
        return Optional[List[Color]](repeated^)
    var segs = len(stops) - 1
    var base = steps // segs
    var extra = steps % segs
    var out = List[Color]()
    for i in range(segs):
        var size = base
        if i < extra:
            size += 1
        var f1 = _straight_f64(stops[i])
        var f2 = _straight_f64(stops[i + 1])
        for j in range(size):
            var factor = 0.0
            if size > 1:
                factor = Float64(j) / Float64(size - 1)
            var blended = _blend_lab(f1, f2, factor)
            out.append(
                Color.rgba(
                    _f64_to_byte(blended[0]),
                    _f64_to_byte(blended[1]),
                    _f64_to_byte(blended[2]),
                )
            )
    return Optional[List[Color]](out^)


def blend_1d(
    steps: Int, stops: List[Optional[Color]]
) raises -> Optional[List[Optional[Color]]]:
    """`lipgloss.Blend1D(steps, stops...)` (STY-025 .. STY-028).

    Negative steps -> empty. If `steps <= len(stops)` (before nil filtering)
    the stops are returned unchanged, sliced to `steps` (nil entries kept).
    Otherwise nil stops are dropped: none left -> `None`; one left -> that
    colour repeated `steps` times; else the steps are split into
    `len(stops)-1` CIELAB-interpolated segments (the first `steps % segments`
    segments get one extra step), factors `j/(n-1)` within a segment
    (0 when `n == 1`), transparent stops treated as opaque.
    """
    var n = steps
    if n < 0:
        n = 0
    if n <= len(stops):
        var sliced = List[Optional[Color]]()
        for i in range(n):
            sliced.append(stops[i])
        return Optional[List[Optional[Color]]](sliced^)
    var kept = List[Color]()
    for s in stops:
        if s is not None:
            kept.append(s[])
    if len(kept) == 0:
        return Optional[List[Optional[Color]]](None)
    var blended_opt = _blend_1d_on_colors(n, kept)
    var blended = blended_opt.take()
    var out = List[Optional[Color]]()
    for c in blended:
        out.append(Optional[Color](c))
    return Optional[List[Optional[Color]]](out^)


def blend_2d(
    width: Int, height: Int, angle: Float64, stops: List[Optional[Color]]
) raises -> Optional[List[Color]]:
    """`lipgloss.Blend2D(w, h, angle, stops...)` (STY-029, STY-030).

    Clamps w,h to >= 1, normalizes the angle to [0,360), drops nil stops
    (none left -> `None`; one -> repeated `w*h`), builds a `Blend1D` of
    `max(w,h)` steps and, for each cell, projects `(x,y)` from the centre
    onto the rotated axis: `rotX = dx*cos - dy*sin`,
    `pos = clamp((rotX + diag/2)/diag, 0, 1)`, index `int(pos*(len-1))`.
    Output is row-major.
    """
    var w = width
    var h = height
    if w < 1:
        w = 1
    if h < 1:
        h = 1
    var kept = List[Color]()
    for s in stops:
        if s is not None:
            kept.append(s[])
    if len(kept) == 0:
        return Optional[List[Color]](None)
    if len(kept) == 1:
        var repeated = List[Color]()
        for _ in range(w * h):
            repeated.append(kept[0])
        return Optional[List[Color]](repeated^)
    var gradient_opt = _blend_1d_on_colors(max(w, h), kept)
    var gradient = gradient_opt.take()
    var diag = sqrt(Float64(w) * Float64(w) + Float64(h) * Float64(h))
    var radians = _wrap_pos(angle, 360.0) * (pi / 180.0)
    var c = cos(radians)
    var s = sin(radians)
    var last = len(gradient) - 1
    var out = List[Color]()
    for y in range(h):
        for x in range(w):
            var dx = Float64(x) - (Float64(w) - 1.0) / 2.0
            var dy = Float64(y) - (Float64(h) - 1.0) / 2.0
            var rotx = dx * c - dy * s
            var pos = _clamp01((rotx + diag / 2.0) / diag)
            var idx = Int(floor(pos * Float64(last)))
            if idx < 0:
                idx = 0
            if idx > last:
                idx = last
            out.append(gradient[idx])
    return Optional[List[Color]](out^)


# ---------------------------------------------------------------------------
# Tone wiring (task W2.10, spec 07-tone.md §4: TONE-050 .. TONE-053)
#
# tui.tone.Key plugs into every colour position of this layer without
# call-site conversion. The Style setter slots named by TONE-050
# (foreground, background, underline colour, border colours, margin
# background) get the same overload pattern when they land (W2.4/W2.6);
# the LightDark/Complete choosers are wired with them.


def to_color(key: Key) raises -> Color:
    """`Key` -> `Color` (TONE-051): exactly `color(key.hex())` — the same
    straight opaque RGB value parsing the key's `#RRGGBB` produces, so SGR
    rendering (W2.5) and profile downsampling (W2.3) treat it identically
    to the hex-parsed colour (TONE-052: tone carries no per-profile
    fallbacks). Invalid keys raise "invalid color key N" (spec 07 Q1)."""
    var c = key.rgb()
    return Color.rgba(c[0], c[1], c[2])


def _optional_key_to_color(c: Optional[Key]) raises -> Optional[Color]:
    if c is None:
        return Optional[Color](None)
    return Optional[Color](to_color(c[]))


def _key_stops(stops: List[Optional[Key]]) raises -> List[Optional[Color]]:
    var out = List[Optional[Color]]()
    for s in stops:
        if s is None:
            out.append(Optional[Color](None))
        else:
            out.append(Optional[Color](to_color(s[])))
    return out^


def blend_1d(
    steps: Int, stops: List[Optional[Key]]
) raises -> Optional[List[Optional[Color]]]:
    """`Blend1D(steps, keys...)` (TONE-050, TONE-053): tone keys are
    accepted as blend stops without conversion; identical to blending
    `to_color` of each stop (nil entries and slice semantics unchanged)."""
    return blend_1d(steps, _key_stops(stops))


def blend_2d(
    width: Int, height: Int, angle: Float64, stops: List[Optional[Key]]
) raises -> Optional[List[Color]]:
    """`Blend2D(w, h, angle, keys...)` (TONE-050, TONE-053)."""
    return blend_2d(width, height, angle, _key_stops(stops))


def alpha(c: Optional[Key], a: Float64) raises -> Optional[Color]:
    """`Alpha(key, a)` (TONE-050): keys accepted like any colour."""
    return alpha(_optional_key_to_color(c), a)


def darken(c: Optional[Key], p: Float64) raises -> Optional[Color]:
    """`Darken(key, p)` (TONE-050)."""
    return darken(_optional_key_to_color(c), p)


def lighten(c: Optional[Key], p: Float64) raises -> Optional[Color]:
    """`Lighten(key, p)` (TONE-050)."""
    return lighten(_optional_key_to_color(c), p)


def complementary(c: Optional[Key]) raises -> Optional[Color]:
    """`Complementary(key)` (TONE-050)."""
    return complementary(_optional_key_to_color(c))


def is_dark_color(k: Key) raises -> Bool:
    """`IsDarkColor(key)` (TONE-050)."""
    return is_dark_color(to_color(k))
