"""tui.term.cellcolor: terminal colours, profiles and downsampling (task W1.8).

Port of the colour model the W1.8 cell/buffer work needs from
charmbracelet/x/ansi v0.11.9 (`color.go`: BasicColor, IndexedColor, RGBColor,
`Convert256`/`Convert16` with the go-colorful v1.4.1 HSLuv distance) and
charmbracelet/colorprofile v0.4.3 (`Profile.Convert`). Upstream is read for
behaviour only.

Colour kinds mirror the Go types the pinned goldens encode (`go_type` in
tests/goldens/ultraviolet): `ansi.BasicColor` (0-15), `ansi.IndexedColor`
(0-255), `ansi.RGBColor` and generic premultiplied `color.RGBA` (what SGR
parsing produces for the exotic forms and what the generator used for
translucent samples). Equality is by RGBA value, not kind (TERM-108: "same
colour, different types" is equal).
"""

from std.math import sqrt, pow, cbrt, atan2, sin, cos, pi
from std.collections import List


# Colour kinds. NONE is Go's nil color.Color.
comptime COLOR_NONE = 0
comptime COLOR_BASIC = 1
comptime COLOR_INDEXED = 2
comptime COLOR_RGB = 3
comptime COLOR_RGBA = 4  # premultiplied 8-bit RGBA (Go color.RGBA)
comptime COLOR_TRANSPARENT = 5  # Go color.Transparent

# Colour profiles (colorprofile v0.4.3 ordering; comparisons are ordered).
comptime PROFILE_UNKNOWN = 0
comptime PROFILE_NO_TTY = 1
comptime PROFILE_ASCII = 2
comptime PROFILE_ANSI = 3
comptime PROFILE_ANSI256 = 4
comptime PROFILE_TRUE_COLOR = 5


struct Color(Copyable, ImplicitlyCopyable, Movable):
    """One terminal colour.

    Fields hold 8-bit components; meaning depends on `kind`:
    BASIC/INDEXED store the palette index in `a`; RGB stores R,G,B in a,b,c;
    RGBA stores premultiplied R,G,B,A; TRANSPARENT/NONE carry zeros.
    """

    var kind: Int
    var a: Int
    var b: Int
    var c: Int
    var d: Int

    def __init__(out self, kind: Int, a: Int = 0, b: Int = 0, c: Int = 0, d: Int = 0):
        self.kind = kind
        self.a = a
        self.b = b
        self.c = c
        self.d = d

    def is_none(self) -> Bool:
        return self.kind == COLOR_NONE

    def rgba16(self) -> Tuple[Int, Int, Int, Int]:
        """16-bit (scaled by 257) RGBA, exactly what Go's RGBA() returns."""
        if self.kind == COLOR_NONE:
            return (0, 0, 0, 0)
        if self.kind == COLOR_BASIC:
            if self.a > 15:
                return (0, 0, 0, 0xFFFF)
            var rgb8 = _ansi_rgb8(self.a)
            return (rgb8[0] * 257, rgb8[1] * 257, rgb8[2] * 257, 0xFFFF)
        if self.kind == COLOR_INDEXED:
            var rgb8 = _ansi_rgb8(self.a & 0xFF)
            return (rgb8[0] * 257, rgb8[1] * 257, rgb8[2] * 257, 0xFFFF)
        if self.kind == COLOR_RGB:
            return (self.a * 257, self.b * 257, self.c * 257, 0xFFFF)
        if self.kind == COLOR_RGBA:
            # Go color.RGBA stores *premultiplied* fields; RGBA() only scales
            # each 8-bit channel by 257 (the premultiplication happened when
            # the value was stored, unlike NRGBA).
            return (self.a * 257, self.b * 257, self.c * 257, self.d * 257)
        # COLOR_TRANSPARENT
        return (0, 0, 0, 0)


def color_equal(a: Color, b: Color) -> Bool:
    """Colour equality by RGBA value (nil == nil, nil != value)."""
    if a.kind == COLOR_NONE and b.kind == COLOR_NONE:
        return True
    if a.kind == COLOR_NONE or b.kind == COLOR_NONE:
        return False
    var ar = a.rgba16()
    var br = b.rgba16()
    return ar[0] == br[0] and ar[1] == br[1] and ar[2] == br[2] and ar[3] == br[3]


# --- the xterm 256-colour palette (x/ansi ansiHex)


def _cube_level(i: Int) -> Int:
    """The six xterm cube channel levels (0x00, 0x5f, 0x87, 0xaf, 0xd7, 0xff)."""
    var levels = [0x00, 0x5F, 0x87, 0xAF, 0xD7, 0xFF]
    return levels[i]


def _ansi_rgb8(idx: Int) -> Tuple[Int, Int, Int]:
    """RGB of xterm palette index 0-255 (x/ansi ansiHex)."""
    var i = idx & 0xFF
    if i < 16:
        var table = List[Tuple[Int, Int, Int]](capacity=16)
        table.append((0x00, 0x00, 0x00))
        table.append((0x80, 0x00, 0x00))
        table.append((0x00, 0x80, 0x00))
        table.append((0x80, 0x80, 0x00))
        table.append((0x00, 0x00, 0x80))
        table.append((0x80, 0x00, 0x80))
        table.append((0x00, 0x80, 0x80))
        table.append((0xC0, 0xC0, 0xC0))
        table.append((0x80, 0x80, 0x80))
        table.append((0xFF, 0x00, 0x00))
        table.append((0x00, 0xFF, 0x00))
        table.append((0xFF, 0xFF, 0x00))
        table.append((0x00, 0x00, 0xFF))
        table.append((0xFF, 0x00, 0xFF))
        table.append((0x00, 0xFF, 0xFF))
        table.append((0xFF, 0xFF, 0xFF))
        return table[i]
    if i < 232:
        var k = i - 16
        var r = k // 36
        var g = (k % 36) // 6
        var b = k % 6
        return (_cube_level(r), _cube_level(g), _cube_level(b))
    var grey = 8 + 10 * (i - 232)
    return (grey, grey, grey)


def _ansi256_to16_table() -> List[Int]:
    """x/ansi ansi256To16: palette index -> 16-colour index."""
    var vals = List[Int](capacity=256)
    var raw = [
        0,
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        11,
        12,
        13,
        14,
        15,
        0,
        4,
        4,
        4,
        12,
        12,
        2,
        6,
        4,
        4,
        12,
        12,
        2,
        2,
        6,
        4,
        12,
        12,
        2,
        2,
        2,
        6,
        12,
        12,
        10,
        10,
        10,
        10,
        14,
        12,
        10,
        10,
        10,
        10,
        10,
        14,
        1,
        5,
        4,
        4,
        12,
        12,
        3,
        8,
        4,
        4,
        12,
        12,
        2,
        2,
        6,
        4,
        12,
        12,
        2,
        2,
        2,
        6,
        12,
        12,
        10,
        10,
        10,
        10,
        14,
        12,
        10,
        10,
        10,
        10,
        10,
        14,
        1,
        1,
        5,
        4,
        12,
        12,
        1,
        1,
        5,
        4,
        12,
        12,
        3,
        3,
        8,
        4,
        12,
        12,
        2,
        2,
        2,
        6,
        12,
        12,
        10,
        10,
        10,
        10,
        14,
        12,
        10,
        10,
        10,
        10,
        10,
        14,
        1,
        1,
        1,
        5,
        12,
        12,
        1,
        1,
        1,
        5,
        12,
        12,
        1,
        1,
        1,
        5,
        12,
        12,
        3,
        3,
        3,
        7,
        12,
        12,
        10,
        10,
        10,
        10,
        14,
        12,
        10,
        10,
        10,
        10,
        10,
        14,
        9,
        9,
        9,
        9,
        13,
        12,
        9,
        9,
        9,
        9,
        13,
        12,
        9,
        9,
        9,
        9,
        13,
        12,
        9,
        9,
        9,
        9,
        13,
        12,
        11,
        11,
        11,
        11,
        7,
        12,
        10,
        10,
        10,
        10,
        10,
        14,
        9,
        9,
        9,
        9,
        9,
        13,
        9,
        9,
        9,
        9,
        9,
        13,
        9,
        9,
        9,
        9,
        9,
        13,
        9,
        9,
        9,
        9,
        9,
        13,
        9,
        9,
        9,
        9,
        9,
        13,
        11,
        11,
        11,
        11,
        11,
        15,
        0,
        0,
        0,
        0,
        0,
        0,
        8,
        8,
        8,
        8,
        8,
        8,
        7,
        7,
        7,
        7,
        7,
        7,
        15,
        15,
        15,
        15,
        15,
        15,
    ]
    for v in raw:
        vals.append(v)
    return vals^


# --- go-colorful v1.4.1 HSLuv machinery (used by Convert256)


def _linearize(v: Float64) -> Float64:
    if v <= 0.04045:
        return v / 12.92
    return pow((v + 0.055) / 1.055, 2.4)


def _lin_rgb_to_xyz(
    r: Float64, g: Float64, b: Float64
) -> Tuple[Float64, Float64, Float64]:
    return (
        0.41239079926595948 * r + 0.35758433938387796 * g + 0.18048078840183429 * b,
        0.21263900587151036 * r + 0.71516867876775593 * g + 0.072192315360733715 * b,
        0.019330818715591851 * r + 0.11919477979462599 * g + 0.95053215224966058 * b,
    )


def _xyz_to_uv(x: Float64, y: Float64, z: Float64) -> Tuple[Float64, Float64]:
    var denom = x + 15.0 * y + 3.0 * z
    if denom == 0.0:
        return (0.0, 0.0)
    return (4.0 * x / denom, 9.0 * y / denom)


# hSLuvD65 (hsluv reference white, see go-colorful hsluv.go)
comptime _HSLUV_D65 = Tuple[Float64, Float64, Float64](
    0.95045592705167, 1.0, 1.089057750759878
)


def _xyz_to_luv_white_ref(
    x: Float64, y: Float64, z: Float64, wref: Tuple[Float64, Float64, Float64]
) -> Tuple[Float64, Float64, Float64]:
    var l: Float64
    if y / wref[1] <= 6.0 / 29.0 * 6.0 / 29.0 * 6.0 / 29.0:
        l = y / wref[1] * (29.0 / 3.0) * (29.0 / 3.0) * (29.0 / 3.0) / 100.0
    else:
        l = 1.16 * cbrt(y / wref[1]) - 0.16
    var uv = _xyz_to_uv(x, y, z)
    var un = _xyz_to_uv(wref[0], wref[1], wref[2])
    var u = 13.0 * l * (uv[0] - un[0])
    var v = 13.0 * l * (uv[1] - un[1])
    return (l, u, v)


def _luv_to_luv_lch(
    l: Float64, u: Float64, v: Float64
) -> Tuple[Float64, Float64, Float64]:
    var h: Float64
    if abs(v - u) > 1e-4 and abs(u) > 1e-4:
        var deg = 57.29577951308232087721 * atan2(v, u) + 360.0
        h = deg - (deg // 360.0) * 360.0
    else:
        h = 0.0
    var c = sqrt(u * u + v * v)
    return (l, c, h)


def _clamp01(v: Float64) -> Float64:
    return max(0.0, min(v, 1.0))


def _max_chroma_for_lh(l: Float64, h: Float64) -> Float64:
    var h_rad = h / 360.0 * pi * 2.0
    var min_length = 1.7976931348623157e308
    var bounds = _get_bounds(l)
    for line in bounds:
        var length = line[1] / (sin(h_rad) - line[0] * cos(h_rad))
        if length > 0.0 and length < min_length:
            min_length = length
    return min_length


def _get_bounds(l: Float64) -> List[Tuple[Float64, Float64]]:
    var sub2: Float64
    var sub1 = pow(l + 16.0, 3.0) / 1560896.0
    if sub1 > 0.0088564516790356308:
        sub2 = sub1
    else:
        sub2 = l / 903.2962962962963
    var m = [
        (3.2409699419045214, -1.5373831775700935, -0.49861076029300328),
        (-0.96924363628087983, 1.8759675015077207, 0.041555057407175613),
        (0.055630079696993609, -0.20397695888897657, 1.0569715142428786),
    ]
    var ret = List[Tuple[Float64, Float64]](capacity=6)
    for row in m:
        for k in range(2):
            var kf = Float64(k)
            var top1 = (284517.0 * row[0] - 94839.0 * row[2]) * sub2
            var top2 = (
                838422.0 * row[2] + 769860.0 * row[1] + 731718.0 * row[0]
            ) * l * sub2 - 769860.0 * kf * l
            var bottom = (632260.0 * row[2] - 126452.0 * row[1]) * sub2 + 126452.0 * kf
            ret.append((top1 / bottom, top2 / bottom))
    return ret^


def _luv_lch_to_hsluv(
    l: Float64, c: Float64, h: Float64
) -> Tuple[Float64, Float64, Float64]:
    var cc = c * 100.0
    var ll = l * 100.0
    var s: Float64
    if ll > 99.9999999 or ll < 0.00000001:
        s = 0.0
    else:
        var mx = _max_chroma_for_lh(ll, h)
        s = cc / mx * 100.0
    return (h, _clamp01(s / 100.0), _clamp01(ll / 100.0))


def _hsluv_of(r: Float64, g: Float64, b: Float64) -> Tuple[Float64, Float64, Float64]:
    """HSLuv of an sRGB colour in [0,1] (D65 hSLuv reference white)."""
    var lr = _linearize(r)
    var lg = _linearize(g)
    var lb = _linearize(b)
    var xyz = _lin_rgb_to_xyz(lr, lg, lb)
    var luv = _xyz_to_luv_white_ref(xyz[0], xyz[1], xyz[2], _HSLUV_D65)
    var lch = _luv_to_luv_lch(luv[0], luv[1], luv[2])
    return _luv_lch_to_hsluv(lch[0], lch[1], lch[2])


def _distance_hsluv(
    r1: Float64, g1: Float64, b1: Float64, r2: Float64, g2: Float64, b2: Float64
) -> Float64:
    var c1 = _hsluv_of(r1, g1, b1)
    var c2 = _hsluv_of(r2, g2, b2)
    var dh = (c1[0] - c2[0]) / 100.0
    var ds = c1[1] - c2[1]
    var dl = c1[2] - c2[2]
    return sqrt(dh * dh + ds * ds + dl * dl)


def _make_color_rgb01(c: Color) raises -> Tuple[Float64, Float64, Float64]:
    """go-colorful MakeColor: un-premultiply RGBA16 into [0,1] sRGB.

    Raises on alpha == 0 (MakeColor returns ok=false; Convert256 then falls
    back to palette index 0).
    """
    var rgba = c.rgba16()
    if rgba[3] == 0:
        raise Error("transparent colour has no RGB")
    var r = rgba[0] * 0xFFFF
    r //= rgba[3]
    var g = rgba[1] * 0xFFFF
    g //= rgba[3]
    var b = rgba[2] * 0xFFFF
    b //= rgba[3]
    return (
        Float64((r >> 8) & 0xFF) / 255.0,
        Float64((g >> 8) & 0xFF) / 255.0,
        Float64((b >> 8) & 0xFF) / 255.0,
    )


def _to6_cube(v: Float64) -> Int:
    if v < 48:
        return 0
    if v < 115:
        return 1
    return Int((v - 35.0) / 40.0)


# --- conversions (x/ansi Convert256 / Convert16, colorprofile Convert)


def convert_256(c: Color) raises -> Color:
    """Downsample to the xterm 256 palette (x/ansi Convert256)."""
    if c.kind == COLOR_INDEXED:
        return c.copy()
    var rgb: Tuple[Float64, Float64, Float64]
    try:
        rgb = _make_color_rgb01(c)
    except:
        return Color(COLOR_INDEXED, 0, 0, 0, 0)
    var r = rgb[0] * 255.0
    var g = rgb[1] * 255.0
    var b = rgb[2] * 255.0

    var qr = _to6_cube(r)
    var cr = _cube_level(qr)
    var qg = _to6_cube(g)
    var cg = _cube_level(qg)
    var qb = _to6_cube(b)
    var cb = _cube_level(qb)

    var ci = 36 * qr + 6 * qg + qb
    if Float64(cr) == r and Float64(cg) == g and Float64(cb) == b:
        return Color(COLOR_INDEXED, 16 + ci, 0, 0, 0)

    var grey_avg = Int(r + g + b) // 3
    var grey_idx: Int
    if grey_avg > 238:
        grey_idx = 23
    else:
        grey_idx = (grey_avg - 3) // 10
    var grey = 8 + 10 * grey_idx

    var color_dist = _distance_hsluv(
        rgb[0],
        rgb[1],
        rgb[2],
        Float64(cr) / 255.0,
        Float64(cg) / 255.0,
        Float64(cb) / 255.0,
    )
    var gray_dist = _distance_hsluv(
        rgb[0],
        rgb[1],
        rgb[2],
        Float64(grey) / 255.0,
        Float64(grey) / 255.0,
        Float64(grey) / 255.0,
    )
    if color_dist <= gray_dist:
        return Color(COLOR_INDEXED, 16 + ci, 0, 0, 0)
    return Color(COLOR_INDEXED, 232 + grey_idx, 0, 0, 0)


def convert_16(c: Color) raises -> Color:
    """Downsample to the 16-colour ANSI palette (x/ansi Convert16)."""
    var table = _ansi256_to16_table()
    if c.kind == COLOR_BASIC:
        return c.copy()
    if c.kind == COLOR_INDEXED:
        return Color(COLOR_BASIC, table[c.a & 0xFF], 0, 0, 0)
    var c256 = convert_256(c)
    return Color(COLOR_BASIC, table[c256.a & 0xFF], 0, 0, 0)


def convert_color(c: Color, profile: Int) raises -> Color:
    """colorprofile.Profile.Convert: downsample per profile; None <= ASCII."""
    if profile <= PROFILE_ASCII:
        return Color(COLOR_NONE, 0, 0, 0, 0)
    if profile == PROFILE_TRUE_COLOR:
        return c.copy()
    if c.kind == COLOR_BASIC:
        return c.copy()
    if c.kind == COLOR_INDEXED:
        if profile == PROFILE_ANSI:
            return convert_16(c)
        return c.copy()
    if profile == PROFILE_ANSI256:
        return convert_256(c)
    if profile == PROFILE_ANSI:
        return convert_16(c)
    return c.copy()


# --- SGR fragments (x/ansi foregroundColorString & friends)


def _shift16(v: Int) -> Int:
    """16-bit channel to 8-bit (x/ansi shift)."""
    return (v >> 8) & 0xFF


def _rgb_sgr(prefix: String, c: Color) -> String:
    var rgba = c.rgba16()
    return (
        prefix
        + ";"
        + String(_shift16(rgba[0]))
        + ";"
        + String(_shift16(rgba[1]))
        + ";"
        + String(_shift16(rgba[2]))
    )


def color_sgr(c: Color, layer: Int) -> String:
    """SGR parameter fragment for a colour on a layer (0 fg, 1 bg, 2 ul).

    Mirrors x/ansi foregroundColorString/backgroundColorString/underlineColorString:
    basic colours use 3n/9n (fg) and 4n/10n (bg) but 58;5;n for underline;
    indexed use 38;5;n / 48;5;n / 58;5;n; other colours 38;2;r;g;b etc.
    """
    if layer == 0:
        if c.kind == COLOR_NONE:
            return "39"
        if c.kind == COLOR_BASIC:
            var n = c.a
            if n < 8:
                return String(30 + n)
            return String(90 + n - 8)
        if c.kind == COLOR_INDEXED:
            return "38;5;" + String(c.a)
        return _rgb_sgr("38;2", c)
    if layer == 1:
        if c.kind == COLOR_NONE:
            return "49"
        if c.kind == COLOR_BASIC:
            var n = c.a
            if n < 8:
                return String(40 + n)
            return String(100 + n - 8)
        if c.kind == COLOR_INDEXED:
            return "48;5;" + String(c.a)
        return _rgb_sgr("48;2", c)
    # underline colour
    if c.kind == COLOR_NONE:
        return "59"
    if c.kind == COLOR_BASIC or c.kind == COLOR_INDEXED:
        return "58;5;" + String(c.a)
    return _rgb_sgr("58;2", c)
