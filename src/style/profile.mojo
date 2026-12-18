"""tui.style.profile — colour profiles, downsampling and the profile writer.

Mojo port of `charmbracelet/colorprofile` v0.4.3 (`profile.go`, `writer.go`,
`env.go`) plus the `charmbracelet/x/ansi` v0.11.9 pieces it delegates to
(`Convert256`, the `Convert16` table, the `ansi.Style` SGR re-serialization,
`ansi.ReadStyleColor`, `ansi.XParseColor`), for tui task W2.3 (spec 01
§4.5, STY-048..STY-051). Upstream is read for behaviour only (README
rule); the numbers below are reimplemented from scratch and pinned byte
for byte by `tests/goldens/lipgloss/profile/` (generated from the pinned
upstream commits, decision D16; see `tools/profile/gen_goldens.py`).

Design notes:

- `Profile` is the W2.2 value type (`tui.style.color`); its ordering
  (NoTTY 0 < Ascii 1 < ANSI 2 < ANSI256 3 < TrueColor 4) is exactly
  colorprofile's `<=`/`<` lattice (upstream's `Unknown` never reaches the
  writer).
- Convert's per-profile conversion cache is a pure optimisation upstream;
  this port recomputes (behaviourally identical) because Mojo has no
  module-level mutable globals.
- The writer re-serialises every SGR sequence (SGR 0 becomes the empty
  parameter, `4:3` becomes `4;3`, colours re-emit through the converter);
  non-SGR sequences pass through byte for byte, and TrueColor passes the
  whole stream through unchanged. NoTTY and below strip all escape
  sequences (`tui.term.seq.strip`). This is the STY-050 golden behaviour
  (see docs/spec-corrections.md).
- `Print`/`Println`/`Fprint*`/`Sprint*` detect per call instead of through
  lipgloss's package-global `Writer` (spec 01 §3.2: no implicit init in
  Mojo). Format-string variants (`Printf` & co.) need a formatting layer
  and are deferred with the Style API (W2.4+).
- Detection (STY-051) honors `NO_COLOR`, `CLICOLOR`, `CLICOLOR_FORCE`,
  `COLORTERM`, `TERM`, `TTY_FORCE` and tty-ness, like upstream `env.go`
  (ParseBool semantics included). The terminfo-database and `tmux info`
  max-steps of upstream `Detect` are not ported (see
  docs/decisions/w2-3-profile.md): they only ever upgrade a profile on a
  TTY and are unreachable in tests/CI.
- ReadStyleColor's CMY/CMYK branches produce `image/color`-style CMYK
  colours upstream; this port converts them to straight RGBA with
  `r = (1-c)(1-k)` at read time (a dead edge no golden exercises).
"""

from std.collections import List
from std.ffi import external_call
from std.math import atan2, cbrt, cos, floor, pi, pow, sin, sqrt

from tui.style.color import (
    BASIC_KIND,
    INDEXED_KIND,
    Color,
    Profile,
    PROFILE_ANSI,
    PROFILE_ANSI256,
    PROFILE_ASCII,
    PROFILE_NOTTY,
    PROFILE_TRUECOLOR,
)
from tui.term.seq import SeqParser, STATE_NORMAL, decode_sequence, strip
from tui.term.tty import is_terminal, write_fd

comptime U8 = Scalar[DType.uint8]
comptime CharPtr = Pointer[mut=True, U8, MutUntrackedOrigin]


def _bytes_of(s: String) -> List[UInt8]:
    var out = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        out.append(b)
    return out^


def _string_of(bs: List[UInt8]) -> String:
    return String(unsafe_from_utf8=Span[UInt8](bs))


def _append_bytes(mut dst: List[UInt8], s: String):
    for b in s.bytes():
        dst.append(b)


# ---------------------------------------------------------------------------
# Profile plumbing


def profile_string(p: Profile) -> String:
    """`colorprofile.Profile.String`."""
    if p.value == PROFILE_TRUECOLOR.value:
        return "TrueColor"
    if p.value == PROFILE_ANSI256.value:
        return "ANSI256"
    if p.value == PROFILE_ANSI.value:
        return "ANSI"
    if p.value == PROFILE_ASCII.value:
        return "Ascii"
    if p.value == PROFILE_NOTTY.value:
        return "NoTTY"
    return "Unknown"


# ---------------------------------------------------------------------------
# HSLuv (go-colorful v1.4.1 hsluv.go, read for behaviour only)

# HSLuv's rounded D65 white reference (components 0..2).
comptime HSLUV_D65_X = 0.95045592705167
comptime HSLUV_D65_Y = 1.0
comptime HSLUV_D65_Z = 1.089057750759878

comptime HSLUV_KAPPA = 903.2962962962963
comptime HSLUV_EPSILON = 0.0088564516790356308


def _hsluv_m(row: Int, col: Int) -> Float64:
    """The HSLuv inverse (XYZ->RGB) matrix `m[row][col]`."""
    if row == 0:
        if col == 0:
            return 3.2409699419045214
        if col == 1:
            return -1.5373831775700935
        return -0.49861076029300328
    if row == 1:
        if col == 0:
            return -0.96924363628087983
        if col == 1:
            return 1.8759675015077207
        return 0.041555057407175613
    if col == 0:
        return 0.055630079696993609
    if col == 1:
        return -0.20397695888897657
    return 1.0569715142428786


def _hsluv_bounds(l: Float64) -> List[Tuple[Float64, Float64]]:
    """`getBounds(l)`: the six sRGB-gamut boundary lines at lightness l
    (0..100 scale)."""
    var ret = List[Tuple[Float64, Float64]](capacity=6)
    var sub1 = pow(l + 16.0, 3.0) / 1560896.0
    var sub2 = sub1
    if sub1 <= HSLUV_EPSILON:
        sub2 = l / HSLUV_KAPPA
    for i in range(3):
        for k in range(2):
            var m0 = _hsluv_m(i, 0)
            var m1 = _hsluv_m(i, 1)
            var m2 = _hsluv_m(i, 2)
            var top1 = (284517.0 * m0 - 94839.0 * m2) * sub2
            var top2 = (
                838422.0 * m2 + 769860.0 * m1 + 731718.0 * m0
            ) * l * sub2 - 769860.0 * Float64(k) * l
            var bottom = (632260.0 * m2 - 126452.0 * m1) * sub2 + 126452.0 * Float64(k)
            ret.append((top1 / bottom, top2 / bottom))
    return ret^


def _max_chroma_for_lh(l: Float64, h: Float64) -> Float64:
    """`maxChromaForLH(l, h)` (0..100 lightness, degrees)."""
    var h_rad = h / 360.0 * pi * 2.0
    var min_length = 1.7976931348623157e308
    var lines = _hsluv_bounds(l)
    for i in range(len(lines)):
        var x = lines[i][0]
        var y = lines[i][1]
        var length = y / (sin(h_rad) - x * cos(h_rad))
        if length > 0.0 and length < min_length:
            min_length = length
    return min_length


def _clamp01(v: Float64) -> Float64:
    if v < 0.0:
        return 0.0
    if v > 1.0:
        return 1.0
    return v


def _linearize(v: Float64) -> Float64:
    if v <= 0.04045:
        return v / 12.92
    return pow((v + 0.055) / 1.055, 2.4)


def _xyz_to_uv(x: Float64, y: Float64, z: Float64) -> Tuple[Float64, Float64]:
    var denom = x + 15.0 * y + 3.0 * z
    if denom == 0.0:
        return (0.0, 0.0)
    return (4.0 * x / denom, 9.0 * y / denom)


def _hsluv_of(r: Float64, g: Float64, b: Float64) -> Tuple[Float64, Float64, Float64]:
    """`colorful.Color.HSLuv()` for an sRGB colour (channels 0..1):
    sRGB -> linear RGB -> XYZ -> Luv -> LuvLCh -> HSLuv.

    h in [0,360), s and l in [0,1] (go-colorful's rescaled variant).
    """
    var lr = _linearize(r)
    var lg = _linearize(g)
    var lb = _linearize(b)
    var x = (
        0.41239079926595948 * lr + 0.35758433938387796 * lg + 0.18048078840183429 * lb
    )
    var y = (
        0.21263900587151036 * lr + 0.71516867876775593 * lg + 0.072192315360733715 * lb
    )
    var z = (
        0.019330818715591851 * lr + 0.11919477979462599 * lg + 0.95053215224966058 * lb
    )

    # XyzToLuvWhiteRef(x, y, z, hSLuvD65)
    var l: Float64
    if y / HSLUV_D65_Y <= 6.0 / 29.0 * 6.0 / 29.0 * 6.0 / 29.0:
        l = y / HSLUV_D65_Y * (29.0 / 3.0 * 29.0 / 3.0 * 29.0 / 3.0) / 100.0
    else:
        l = 1.16 * cbrt(y / HSLUV_D65_Y) - 0.16

    var uv = _xyz_to_uv(x, y, z)
    var unv = _xyz_to_uv(HSLUV_D65_X, HSLUV_D65_Y, HSLUV_D65_Z)
    var u = 13.0 * l * (uv[0] - unv[0])
    var v = 13.0 * l * (uv[1] - unv[1])

    # LuvToLuvLCh
    var hdeg: Float64
    if abs(v - u) > 1e-4 and abs(u) > 1e-4:
        var deg = 57.29577951308232087721 * atan2(v, u) + 360.0
        hdeg = deg - floor(deg / 360.0) * 360.0
    else:
        hdeg = 0.0
    var c = sqrt(u * u + v * v)

    # LuvLChToHSLuv (l, c on 0..1 -> 0..100 scale inside)
    var c100 = c * 100.0
    var l100 = l * 100.0
    var s: Float64
    if l100 > 99.9999999 or l100 < 0.00000001:
        s = 0.0
    else:
        var mx = _max_chroma_for_lh(l100, hdeg)
        s = c100 / mx * 100.0
    return (hdeg, _clamp01(s / 100.0), _clamp01(l100 / 100.0))


def _distance_hsluv(
    r1: Float64, g1: Float64, b1: Float64, r2: Float64, g2: Float64, b2: Float64
) -> Float64:
    """`colorful.DistanceHSLuv`: Euclidean distance with hue / 100."""
    var a = _hsluv_of(r1, g1, b1)
    var b = _hsluv_of(r2, g2, b2)
    var dh = (a[0] - b[0]) / 100.0
    var ds = a[1] - b[1]
    var dl = a[2] - b[2]
    return sqrt(dh * dh + ds * ds + dl * dl)


# ---------------------------------------------------------------------------
# Convert256 / Convert16 / Profile.Convert (STY-050)


def _ansi256_to16_at(i: Int) -> UInt8:
    """`ansi256To16[i]`: the nearest basic colour for palette entry i
    (upstream color.go table, transcribed; decimal-string encoding per the
    D5 table convention, parsed once per call)."""
    comptime TABLE = (
        "0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 0 4 4 4 12 12 2 6 4 4 12 12 2 2 6 4 12"
        " 12 2 2 2 6 12 12 10 10 10 10 14 12 10 10 10 10 10 14 1 5 4 4 12 12 3 8 4 4 12"
        " 12 2 2 6 4 12 12 2 2 2 6 12 12 10 10 10 10 14 12 10 10 10 10 10 14 1 1 5 4 12"
        " 12 1 1 5 4 12 12 3 3 8 4 12 12 2 2 2 6 12 12 10 10 10 10 14 12 10 10 10 10 10"
        " 14 1 1 1 5 12 12 1 1 1 5 12 12 1 1 1 5 12 12 3 3 3 7 12 12 10 10 10 10 14 12"
        " 10 10 10 10 10 14 9 9 9 9 13 12 9 9 9 9 13 12 9 9 9 9 13 12 9 9 9 9 13 12 11"
        " 11 11 11 7 12 10 10 10 10 10 14 9 9 9 9 9 13 9 9 9 9 9 13 9 9 9 9 9 13 9 9 9"
        " 9 9 13 9 9 9 9 9 13 11 11 11 11 11 15 0 0 0 0 0 0 8 8 8 8 8 8 7 7 7 7 7 7 15"
        " 15 15 15 15 15"
    )
    var text = String(TABLE)
    var cur = 0
    var seen = False
    var idx = 0
    for b in text.bytes():
        if b == 0x20:  # ' '
            if seen:
                if idx == i:
                    return UInt8(cur)
                idx += 1
                cur = 0
                seen = False
        else:
            cur = cur * 10 + (Int(b) - 0x30)
            seen = True
    if seen and idx == i:
        return UInt8(cur)
    return UInt8(0)


def _q2c(i: Int) -> Int:
    """The xterm 6-cube channel levels `q2c`."""
    if i == 0:
        return 0x00
    if i == 1:
        return 0x5F
    if i == 2:
        return 0x87
    if i == 3:
        return 0xAF
    if i == 4:
        return 0xD7
    return 0xFF


def _to6_cube(v: Float64) -> Int:
    """`to6Cube`: the 6-level cube index for an 8-bit channel value."""
    if v < 48.0:
        return 0
    if v < 115.0:
        return 1
    return Int((v - 35.0) / 40.0)


def _make_colorful(c: Color) -> Optional[Tuple[Float64, Float64, Float64]]:
    """`colorful.MakeColor` from the Go `color.Color RGBA()` channel:
    opaque colours pass through, zero alpha is invalid, anything else is
    un-premultiplied by the 16-bit alpha."""
    var t = c.rgba16()
    var a16 = Float64(t[3])
    if a16 == 65535.0:
        return Optional[Tuple[Float64, Float64, Float64]](
            (
                Float64(t[0]) / 65535.0,
                Float64(t[1]) / 65535.0,
                Float64(t[2]) / 65535.0,
            )
        )
    if a16 == 0.0:
        return Optional[Tuple[Float64, Float64, Float64]](None)
    return Optional[Tuple[Float64, Float64, Float64]](
        (Float64(t[0]) / a16, Float64(t[1]) / a16, Float64(t[2]) / a16)
    )


def convert256(c: Color) raises -> Color:
    """`ansi.Convert256`: nearest xterm-256 colour (tmux algorithm; cube vs
    grey decided by HSLuv distance)."""
    if c.kind == INDEXED_KIND:
        return Color.indexed(c.index)
    var col = _make_colorful(c)
    if col is None:
        return Color.indexed(0)
    var r = col[][0] * 255.0
    var g = col[][1] * 255.0
    var b = col[][2] * 255.0

    var qr = _to6_cube(r)
    var cr = _q2c(qr)
    var qg = _to6_cube(g)
    var cg = _q2c(qg)
    var qb = _to6_cube(b)
    var cb = _q2c(qb)

    var ci = 36 * qr + 6 * qg + qb
    if cr == Int(r) and cg == Int(g) and cb == Int(b):
        return Color.indexed(UInt8(16 + ci))

    var grey_avg = Int(r + g + b) // 3
    var grey_idx: Int
    if grey_avg > 238:
        grey_idx = 23
    else:
        grey_idx = Int(Float64(grey_avg - 3) / 10.0)
    var grey = 8 + 10 * grey_idx

    var color_dist = _distance_hsluv(
        col[][0],
        col[][1],
        col[][2],
        Float64(cr) / 255.0,
        Float64(cg) / 255.0,
        Float64(cb) / 255.0,
    )
    var gray_dist = _distance_hsluv(
        col[][0],
        col[][1],
        col[][2],
        Float64(grey) / 255.0,
        Float64(grey) / 255.0,
        Float64(grey) / 255.0,
    )
    if color_dist <= gray_dist:
        return Color.indexed(UInt8(16 + ci))
    return Color.indexed(UInt8(232 + grey_idx))


def convert16(c: Color) raises -> Color:
    """`ansi.Convert16`: nearest basic colour (via the 256 palette table)."""
    if c.kind == BASIC_KIND:
        return Color.basic(c.index)
    if c.kind == INDEXED_KIND:
        return Color.basic(_ansi256_to16_at(Int(c.index)))
    var c256 = convert256(c)
    return Color.basic(_ansi256_to16_at(Int(c256.index)))


def convert(profile: Profile, c: Optional[Color]) raises -> Optional[Color]:
    """`colorprofile.Profile.Convert` (STY-050).

    Ascii/NoTTY -> none; TrueColor passthrough; basic colours passthrough;
    indexed colours passthrough except ANSI (nearest 16); other colours to
    the nearest 256 (ANSI256) or nearest 16 (ANSI). Upstream's per-profile
    cache is a pure optimisation and is not replicated. A `None` colour
    converts to `None` (upstream's `Convert(nil)` falls into the
    `Convert256(nil)` path, whose `MakeColor(nil)` would panic; no golden
    reaches it).
    """
    if profile.value <= PROFILE_ASCII.value:
        return Optional[Color](None)
    if c is None:
        return Optional[Color](None)
    var col = c[]
    if profile.value == PROFILE_TRUECOLOR.value:
        return Optional[Color](col)
    if col.kind == BASIC_KIND:
        return Optional[Color](col)
    if col.kind == INDEXED_KIND:
        if profile.value == PROFILE_ANSI.value:
            return Optional[Color](convert16(col))
        return Optional[Color](col)
    if profile.value == PROFILE_ANSI256.value:
        return Optional[Color](convert256(col))
    if profile.value == PROFILE_ANSI.value:
        return Optional[Color](convert16(col))
    return Optional[Color](col)


# ---------------------------------------------------------------------------
# SGR re-serialization (x/ansi style.go) and ReadStyleColor


def _fg_color_attr(c: Optional[Color]) raises -> String:
    """`ansi.foregroundColorString`: nil -> default, basic -> 30-37/90-97,
    indexed -> `38;5;n`, other -> `38;2;r;g;b` (16-bit channels >> 8)."""
    if c is None:
        return "39"
    var col = c[]
    if col.kind == BASIC_KIND:
        var i = Int(col.index)
        if i < 8:
            return String(30 + i)
        if i < 16:
            return String(90 + i - 8)
        return "39"  # upstream: no switch case matches
    if col.kind == INDEXED_KIND:
        return "38;5;" + String(Int(col.index))
    var t = col.rgba16()
    return (
        "38;2;"
        + String(Int(t[0]) >> 8)
        + ";"
        + String(Int(t[1]) >> 8)
        + ";"
        + String(Int(t[2]) >> 8)
    )


def _bg_color_attr(c: Optional[Color]) raises -> String:
    """`ansi.backgroundColorString` (40-47/100-107, `48;5;n`, `48;2;r;g;b`)."""
    if c is None:
        return "49"
    var col = c[]
    if col.kind == BASIC_KIND:
        var i = Int(col.index)
        if i < 8:
            return String(40 + i)
        if i < 16:
            return String(100 + i - 8)
        return "49"
    if col.kind == INDEXED_KIND:
        return "48;5;" + String(Int(col.index))
    var t = col.rgba16()
    return (
        "48;2;"
        + String(Int(t[0]) >> 8)
        + ";"
        + String(Int(t[1]) >> 8)
        + ";"
        + String(Int(t[2]) >> 8)
    )


def _ul_color_attr(c: Optional[Color]) raises -> String:
    """`ansi.underlineColorString`: basic colours cannot use 30-37-style
    codes here, so basic and indexed colours both emit `58;5;n`."""
    if c is None:
        return "59"
    var col = c[]
    if col.kind == BASIC_KIND or col.kind == INDEXED_KIND:
        return "58;5;" + String(Int(col.index))
    var t = col.rgba16()
    return (
        "58;2;"
        + String(Int(t[0]) >> 8)
        + ";"
        + String(Int(t[1]) >> 8)
        + ";"
        + String(Int(t[2]) >> 8)
    )


def _cmyk_chan(v8: Int, k8: Int) -> UInt8:
    """ITU T.416 CMY/CMYK -> 8-bit channel with `r = (1-c)(1-k)` (see module
    doc: dead edge, no golden)."""
    var w = 65535.0 - Float64(k8) * 257.0
    var r16 = (65535.0 - Float64(v8) * 257.0) * w / 65535.0
    var r8 = Int(r16) >> 8
    if r8 < 0:
        r8 = 0
    if r8 > 255:
        r8 = 255
    return UInt8(r8)


def _paramsfn(
    p: SeqParser, off: Int, total: Int, s_more: Bool, p_more: Bool, color_type: Int
) -> Optional[Tuple[Int, Int, Int, Int, Int]]:
    """The `paramsfn` closure of `ansi.ReadStyleColor`: where the colour
    values start, and how many extra parameters they span. Returns
    (p1, p2, p3, p4, extra_n) or None when the shape is ambiguous."""
    if (
        s_more
        and p_more
        and total > 8
        and p.param_more_at(off + 2)
        and p.param_more_at(off + 3)
        and p.param_more_at(off + 4)
        and p.param_more_at(off + 5)
        and p.param_more_at(off + 6)
        and p.param_more_at(off + 7)
    ):
        # colour space id, a 6th parameter, tolerance, tolerance space id
        return (
            p.param(off + 3, 0),
            p.param(off + 4, 0),
            p.param(off + 5, 0),
            p.param(off + 6, 0),
            7,
        )
    if (
        s_more
        and p_more
        and total > 7
        and p.param_more_at(off + 2)
        and p.param_more_at(off + 3)
        and p.param_more_at(off + 4)
        and p.param_more_at(off + 5)
        and p.param_more_at(off + 6)
    ):
        return (
            p.param(off + 3, 0),
            p.param(off + 4, 0),
            p.param(off + 5, 0),
            p.param(off + 6, 0),
            6,
        )
    if (
        s_more
        and p_more
        and total > 6
        and p.param_more_at(off + 2)
        and p.param_more_at(off + 3)
        and p.param_more_at(off + 4)
        and p.param_more_at(off + 5)
    ):
        return (
            p.param(off + 3, 0),
            p.param(off + 4, 0),
            p.param(off + 5, 0),
            p.param(off + 6, 0),
            5,
        )
    if (
        s_more
        and p_more
        and total > 5
        and p.param_more_at(off + 2)
        and p.param_more_at(off + 3)
        and p.param_more_at(off + 4)
        and not p.param_more_at(off + 5)
    ):
        return (p.param(off + 3, 0), p.param(off + 4, 0), p.param(off + 5, 0), -1, 4)
    if (
        s_more
        and p_more
        and color_type == 2
        and p.param_more_at(off + 2)
        and p.param_more_at(off + 3)
        and not p.param_more_at(off + 4)
    ):
        # `48:2:1:2:3` (colon-separated values) — same shape as legacy.
        return (p.param(off + 2, 0), p.param(off + 3, 0), p.param(off + 4, 0), -1, 3)
    if (
        not s_more
        and not p_more
        and color_type == 2
        and not p.param_more_at(off + 2)
        and not p.param_more_at(off + 3)
        and not p.param_more_at(off + 4)
    ):
        # `48;2;1;2;3` (legacy semicolon values)
        return (p.param(off + 2, 0), p.param(off + 3, 0), p.param(off + 4, 0), -1, 3)
    return Optional[Tuple[Int, Int, Int, Int, Int]](None)


def read_style_color(p: SeqParser, off: Int) raises -> Tuple[Optional[Color], Int]:
    """`ansi.ReadStyleColor(params, &co)` over `p`'s parameters from `off`.

    Returns the colour (None when untouched/invalid) and the number of
    parameters consumed (0 = nothing). Supports the ITU T.416 colour forms:
    `;2;r;g;b` and `:2:r:g:b` RGB, `;5;n` and `:5:n` indexed, RGBA (6),
    transparent (1), and the colour-space-id-prefixed variants.
    """
    var total = p.params_len - off
    if total < 2:
        return (Optional[Color](None), 0)
    var s_more = p.param_more_at(off)
    var p_more = p.param_more_at(off + 1)
    var color_type = p.param(off + 1, 0)
    var n = 2

    if color_type == 0:
        # Implementation defined: consume the type only.
        return (Optional[Color](None), 2)
    if color_type == 1:
        # Transparent: color.Transparent (zero alpha).
        return (Optional[Color](Color.rgba(0, 0, 0, 0)), 2)
    if color_type == 2:
        if total < 5:
            return (Optional[Color](None), 0)
        var got = _paramsfn(p, off, total, s_more, p_more, color_type)
        if got is None:
            return (Optional[Color](None), 0)
        var v = got[]
        if v[0] == -1 or v[1] == -1 or v[2] == -1:
            return (Optional[Color](None), 0)
        return (
            Optional[Color](
                Color.rgba(
                    UInt8(v[0] & 0xFF), UInt8(v[1] & 0xFF), UInt8(v[2] & 0xFF), 255
                )
            ),
            n + v[4],
        )
    if color_type == 3:
        # CMY direct colour (opaque, K = 0).
        if total < 5:
            return (Optional[Color](None), 0)
        var got = _paramsfn(p, off, total, s_more, p_more, color_type)
        if got is None:
            return (Optional[Color](None), 0)
        var v = got[]
        if v[0] == -1 or v[1] == -1 or v[2] == -1:
            return (Optional[Color](None), 0)
        return (
            Optional[Color](
                Color.rgba(
                    _cmyk_chan(v[0] & 0xFF, 0),
                    _cmyk_chan(v[1] & 0xFF, 0),
                    _cmyk_chan(v[2] & 0xFF, 0),
                    255,
                )
            ),
            n + v[4],
        )
    if color_type == 4:
        # CMYK direct colour.
        if total < 6:
            return (Optional[Color](None), 0)
        var got = _paramsfn(p, off, total, s_more, p_more, color_type)
        if got is None:
            return (Optional[Color](None), 0)
        var v = got[]
        if v[0] == -1 or v[1] == -1 or v[2] == -1 or v[3] == -1:
            return (Optional[Color](None), 0)
        return (
            Optional[Color](
                Color.rgba(
                    _cmyk_chan(v[0] & 0xFF, v[3] & 0xFF),
                    _cmyk_chan(v[1] & 0xFF, v[3] & 0xFF),
                    _cmyk_chan(v[2] & 0xFF, v[3] & 0xFF),
                    255,
                )
            ),
            n + v[4],
        )
    if color_type == 5:
        # Indexed colour.
        if total < 3:
            return (Optional[Color](None), 0)
        if (s_more and p_more and not p.param_more_at(off + 2)) or (
            not s_more and not p_more and not p.param_more_at(off + 2)
        ):
            return (Optional[Color](Color.indexed(UInt8(p.param(off + 2, 0)))), 3)
        return (Optional[Color](None), 0)
    if color_type == 6:
        # RGBA direct colour (WezTerm extension).
        if total < 6:
            return (Optional[Color](None), 0)
        var got = _paramsfn(p, off, total, s_more, p_more, color_type)
        if got is None:
            return (Optional[Color](None), 0)
        var v = got[]
        if v[0] == -1 or v[1] == -1 or v[2] == -1 or v[3] == -1:
            return (Optional[Color](None), 0)
        return (
            Optional[Color](
                Color.rgba(
                    UInt8(v[0] & 0xFF),
                    UInt8(v[1] & 0xFF),
                    UInt8(v[2] & 0xFF),
                    UInt8(v[3] & 0xFF),
                )
            ),
            n + v[4],
        )
    return (Optional[Color](None), 0)


def _handle_sgr(p: SeqParser, profile: Profile) raises -> String:
    """`colorprofile.handleSgr`: rebuild the SGR sequence for `profile`.

    Colour parameters are re-emitted through `Profile.Convert` (STY-050):
    below ANSI every colour parameter is dropped but the remaining
    parameters (and the sequence itself) survive, SGR 0 becomes the empty
    parameter, and colon sub-parameters flatten to semicolons.
    """
    var attrs = List[String]()
    var i = 0
    while i < p.params_len:
        var param = p.param(i, 0)
        if param == 0:
            attrs.append("")
        elif param >= 30 and param <= 37:
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(
                    _fg_color_attr(
                        convert(
                            profile, Optional[Color](Color.basic(UInt8(param - 30)))
                        )
                    )
                )
        elif param == 38:
            var res = read_style_color(p, i)
            if res[1] > 0:
                i += res[1] - 1
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(_fg_color_attr(convert(profile, res[0])))
        elif param == 39:
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(_fg_color_attr(Optional[Color](None)))
        elif param >= 40 and param <= 47:
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(
                    _bg_color_attr(
                        convert(
                            profile, Optional[Color](Color.basic(UInt8(param - 40)))
                        )
                    )
                )
        elif param == 48:
            var res = read_style_color(p, i)
            if res[1] > 0:
                i += res[1] - 1
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(_bg_color_attr(convert(profile, res[0])))
        elif param == 49:
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(_bg_color_attr(Optional[Color](None)))
        elif param == 58:
            var res = read_style_color(p, i)
            if res[1] > 0:
                i += res[1] - 1
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(_ul_color_attr(convert(profile, res[0])))
        elif param == 59:
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(_ul_color_attr(Optional[Color](None)))
        elif param >= 90 and param <= 97:
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(
                    _fg_color_attr(
                        convert(
                            profile, Optional[Color](Color.basic(UInt8(param - 90 + 8)))
                        )
                    )
                )
        elif param >= 100 and param <= 107:
            if profile.value >= PROFILE_ANSI.value:
                attrs.append(
                    _bg_color_attr(
                        convert(
                            profile,
                            Optional[Color](Color.basic(UInt8(param - 100 + 8))),
                        )
                    )
                )
        else:
            attrs.append(String(param))
        i += 1
    if len(attrs) == 0:
        return "\x1b[m"  # ansi.ResetStyle
    var out = String(capacity_bytes=16)
    out += "\x1b["
    for k in range(len(attrs)):
        if k > 0:
            out += ";"
        out += attrs[k]
    out += "m"
    return out^


# ---------------------------------------------------------------------------
# The writer (STY-048, STY-050)


def downsample(s: String, profile: Profile) raises -> String:
    """`colorprofile.Writer.downsample`: rewrite every SGR colour parameter
    for `profile`; every other sequence passes through byte for byte."""
    var buf = _bytes_of(s)
    var out = List[UInt8](capacity=s.byte_length())
    var pos = 0
    var state = STATE_NORMAL
    while pos < len(buf):
        var p = SeqParser()
        var res = decode_sequence(buf, pos, state, p)
        var read = res[0]
        state = res[1]
        if (
            p.was_csi
            and p.prefix_b == 0
            and p.intermed_b == 0
            and p.final_b == ord("m")
        ):
            _append_bytes(out, _handle_sgr(p, profile))
        else:
            for k in range(read):
                out.append(buf[pos + k])
        pos += read
    return _string_of(out)


def profile_write(s: String, profile: Profile) raises -> String:
    """`colorprofile.Writer.Write` transformation for one string.

    TrueColor passes bytes through unchanged; NoTTY and below strip all
    escape sequences; Ascii/ANSI/ANSI256 downsample; anything else is an
    error like upstream.
    """
    if profile.value == PROFILE_TRUECOLOR.value:
        return s
    if profile.value <= PROFILE_NOTTY.value:
        return strip(s)
    if (
        profile.value == PROFILE_ASCII.value
        or profile.value == PROFILE_ANSI.value
        or profile.value == PROFILE_ANSI256.value
    ):
        return downsample(s, profile)
    raise Error("invalid profile: " + profile_string(profile))


@fieldwise_init
struct ProfileWriter(Copyable, Movable):
    """`colorprofile.Writer`: an output descriptor plus the profile to
    write at (detected once, like `colorprofile.NewWriter`)."""

    var fd: Int
    var profile: Profile

    def write_string(mut self, s: String) raises:
        _ = write_fd(self.fd, profile_write(s, self.profile))


def new_writer(
    fd: Int, env: Optional[List[String]] = Optional[List[String]](None)
) raises -> ProfileWriter:
    """`colorprofile.NewWriter(w, environ)`: detect from `fd` + env."""
    return ProfileWriter(fd, detect_profile(fd, env))


def stdout_writer(
    env: Optional[List[String]] = Optional[List[String]](None),
) raises -> ProfileWriter:
    """The lipgloss default `Writer` shape: stdout, detected per call (no
    package globals; see module doc)."""
    return new_writer(1, env)


# ---------------------------------------------------------------------------
# Print/Println/Fprint/Sprint (STY-049)


def fprint(fd: Int, env: Optional[List[String]], *args: String) raises:
    """`lipgloss.Fprint`: write to `fd` through a writer detected per call
    for that descriptor (STY-049). fmt.Fprint spacing for all-string
    operands: no separators."""
    var w = new_writer(fd, env)
    var text = String(capacity_bytes=16)
    for a in args:
        text += a
    w.write_string(text)


def fprintln(fd: Int, env: Optional[List[String]], *args: String) raises:
    """`lipgloss.Fprintln`: per-call detection, spaces, trailing newline
    (fmt.Fprintln spacing)."""
    var w = new_writer(fd, env)
    var text = String(capacity_bytes=16)
    var first = True
    for a in args:
        if not first:
            text += " "
        text += a
        first = False
    text += "\n"
    w.write_string(text)


def print(*args: String) raises:
    """`lipgloss.Print`: stdout through the profile-aware writer
    (detection per call; see module doc)."""
    var w = stdout_writer()
    var text = String(capacity_bytes=16)
    for a in args:
        text += a
    w.write_string(text)


def println(*args: String) raises:
    """`lipgloss.Println`: stdout, spaces, trailing newline."""
    var w = stdout_writer()
    var text = String(capacity_bytes=16)
    var first = True
    for a in args:
        if not first:
            text += " "
        text += a
        first = False
    text += "\n"
    w.write_string(text)


def sprint(env: Optional[List[String]], *args: String) raises -> String:
    """`lipgloss.Sprint`: convert using the *stdout* writer's profile
    (STY-049), detected per call instead of through the package global."""
    var text = String(capacity_bytes=16)
    for a in args:
        text += a
    return profile_write(text, detect_profile(1, env))


def sprintln(env: Optional[List[String]], *args: String) raises -> String:
    """`lipgloss.Sprintln`: like `sprint` with spaces and a newline."""
    var text = String(capacity_bytes=16)
    var first = True
    for a in args:
        if not first:
            text += " "
        text += a
        first = False
    text += "\n"
    return profile_write(text, detect_profile(1, env))


# ---------------------------------------------------------------------------
# XParseColor (x/ansi util.go; used by the OSC 11 reply, STY-038)


def _parse_hex_u32(bs: List[UInt8], start: Int, end: Int) -> Int:
    """strconv.ParseUint(s, 16, 32): value, or -1 on any error (the caller
    then treats it as 0, like upstream's ignored error)."""
    var n = end - start
    if n == 0 or n > 8:
        return -1
    var v = 0
    for k in range(n):
        var c = Int(bs[start + k])
        var d: Int
        if c >= 0x30 and c <= 0x39:
            d = c - 0x30
        elif c >= 0x61 and c <= 0x66:
            d = c - 0x61 + 10
        elif c >= 0x41 and c <= 0x46:
            d = c - 0x41 + 10
        else:
            return -1
        v = v * 16 + d
    return v


def _shift_component(v: Int) -> Int:
    """`ansi.shift`: 16-bit component to 8-bit (> 0xff -> >> 8)."""
    if v > 0xFF:
        return v >> 8
    return v


def _split_bytes(bs: List[UInt8], start: Int, sep: UInt8) -> List[List[UInt8]]:
    var parts = List[List[UInt8]]()
    var cur = List[UInt8]()
    for k in range(start, len(bs)):
        if bs[k] == sep:
            parts.append(cur^)
            cur = List[UInt8]()
        else:
            cur.append(bs[k])
    parts.append(cur^)
    return parts^


def x_parse_color(s: String) -> Optional[Color]:
    """`ansi.XParseColor`: `#RGB`/`#RRGGBB`, `rgb:RRRR/GGGG/BBBB`,
    `rgba:RRRR/GGGG/BBBB/AAAA`; None when invalid (STY-038)."""
    var bs = _bytes_of(s)
    var n = len(bs)
    if n == 0:
        return Optional[Color](None)
    if bs[0] == 0x23:  # '#'
        # colorful.Hex: 3 or 6 hex digits after '#'.
        var body = n - 1
        if body != 3 and body != 6:
            return Optional[Color](None)
        var digits = List[Int](capacity=body)
        for k in range(body):
            var d = _parse_hex_u32(bs, 1 + k, 2 + k)
            if d < 0:
                return Optional[Color](None)
            digits.append(d)
        if body == 3:
            return Optional[Color](
                Color.rgba(
                    UInt8(digits[0] * 17),
                    UInt8(digits[1] * 17),
                    UInt8(digits[2] * 17),
                )
            )
        return Optional[Color](
            Color.rgba(
                UInt8(digits[0] * 16 + digits[1]),
                UInt8(digits[2] * 16 + digits[3]),
                UInt8(digits[4] * 16 + digits[5]),
            )
        )
    if s.startswith("rgb:") and n >= 4:
        var parts = _split_bytes(bs, 4, 0x2F)  # '/'
        if len(parts) != 3:
            return Optional[Color](None)
        var r = _parse_hex_u32(parts[0], 0, len(parts[0]))
        var g = _parse_hex_u32(parts[1], 0, len(parts[1]))
        var bl = _parse_hex_u32(parts[2], 0, len(parts[2]))
        if r < 0:
            r = 0
        if g < 0:
            g = 0
        if bl < 0:
            bl = 0
        return Optional[Color](
            Color.rgba(
                UInt8(_shift_component(r)),
                UInt8(_shift_component(g)),
                UInt8(_shift_component(bl)),
            )
        )
    if s.startswith("rgba:") and n >= 5:
        var parts = _split_bytes(bs, 5, 0x2F)  # '/'
        if len(parts) != 4:
            return Optional[Color](None)
        var r = _parse_hex_u32(parts[0], 0, len(parts[0]))
        var g = _parse_hex_u32(parts[1], 0, len(parts[1]))
        var bl = _parse_hex_u32(parts[2], 0, len(parts[2]))
        var a = _parse_hex_u32(parts[3], 0, len(parts[3]))
        if r < 0:
            r = 0
        if g < 0:
            g = 0
        if bl < 0:
            bl = 0
        if a < 0:
            a = 0
        return Optional[Color](
            Color.rgba(
                UInt8(_shift_component(r)),
                UInt8(_shift_component(g)),
                UInt8(_shift_component(bl)),
                UInt8(_shift_component(a)),
            )
        )
    return Optional[Color](None)


# ---------------------------------------------------------------------------
# Detection (STY-051, colorprofile env.go)


def _env_lookup(env: List[String], key: String) -> Optional[String]:
    """Last 'K=V' entry wins (upstream builds a map). Byte-wise so values
    with non-ASCII bytes survive."""
    var key_bs = _bytes_of(key)
    var found: Optional[String] = Optional[String](None)
    for e in env:
        var e_bs = _bytes_of(e)
        var matched = True
        if len(e_bs) < len(key_bs):
            continue
        for k in range(len(key_bs)):
            if e_bs[k] != key_bs[k]:
                matched = False
                break
        if not matched:
            continue
        if len(e_bs) == len(key_bs):
            found = Optional[String]("")
            continue
        if e_bs[len(key_bs)] != 0x3D:  # '='
            continue
        var v = List[UInt8](capacity=len(e_bs) - len(key_bs) - 1)
        for k in range(len(key_bs) + 1, len(e_bs)):
            v.append(e_bs[k])
        found = Optional[String](_string_of(v))
    return found


def _env_get(env: List[String], key: String) raises -> String:
    var v = _env_lookup(env, key)
    if v is None:
        return ""
    return v[]


def _parse_bool(s: String) -> Bool:
    """strconv.ParseBool: 1/t/T/true/TRUE/True are true (and the false
    spellings false); anything else is an error -> false."""
    if s == "1" or s == "t" or s == "T":
        return True
    if s == "true" or s == "TRUE" or s == "True":
        return True
    return False


def _process_env() raises -> List[String]:
    """The detection-relevant variables of the process environment
    (getenv(3); unset variables are omitted)."""
    var keys = List[String](capacity=9)
    keys.append("NO_COLOR")
    keys.append("CLICOLOR")
    keys.append("CLICOLOR_FORCE")
    keys.append("TTY_FORCE")
    keys.append("COLORTERM")
    keys.append("TERM")
    keys.append("WT_SESSION")
    keys.append("GOOGLE_CLOUD_SHELL")
    keys.append("TMUX")
    var out = List[String](capacity=9)
    for key in keys:
        var key_copy = String(key)
        var p: Optional[CharPtr] = external_call["getenv", Optional[CharPtr]](
            key_copy.as_c_string_span()
        )
        if p is None:
            continue
        var q = p[]
        var n = 0
        while q[unsafe_offset=n] != 0:
            n += 1
        var v = List[UInt8](capacity=n)
        for k in range(n):
            v.append(q[unsafe_offset=k])
        out.append(key + "=" + _string_of(v))
    return out^


def _env_no_color(env: List[String]) raises -> Bool:
    return _parse_bool(_env_get(env, "NO_COLOR"))


def _cli_color(env: List[String]) raises -> Bool:
    return _parse_bool(_env_get(env, "CLICOLOR"))


def _cli_color_forced(env: List[String]) raises -> Bool:
    return _parse_bool(_env_get(env, "CLICOLOR_FORCE"))


def _tty_forced(env: List[String]) raises -> Bool:
    return _parse_bool(_env_get(env, "TTY_FORCE"))


def _color_term(env: List[String]) raises -> Bool:
    var ct = _env_get(env, "COLORTERM").lower()
    return ct == "truecolor" or ct == "24bit" or ct == "yes" or ct == "true"


def _contains(hay: String, needle: String) -> Bool:
    return hay.find(needle).or_else(-1) >= 0


def _has_prefix(s: String, prefix: String) -> Bool:
    return s.find(prefix).or_else(-1) == 0


def _has_suffix(s: String, suffix: String) -> Bool:
    var n = s.byte_length()
    var m = suffix.byte_length()
    if m == 0:
        return True
    if n < m:
        return False
    return s[byte = n - m : n] == suffix


def _truecolor_name(i: Int) -> String:
    """The terminal-name substrings that mean TrueColor (env.go)."""
    if i == 0:
        return "alacritty"
    if i == 1:
        return "contour"
    if i == 2:
        return "foot"
    if i == 3:
        return "ghostty"
    if i == 4:
        return "kitty"
    if i == 5:
        return "rio"
    if i == 6:
        return "st"
    return "wezterm"


def env_color_profile(env: List[String]) raises -> Profile:
    """`colorprofile.envColorProfile`: the profile implied by the
    environment alone (assumes a TTY; see `env_profile`)."""
    var term = _env_get(env, "TERM")
    var p = PROFILE_NOTTY
    if term.byte_length() > 0 and term != "dumb":
        p = PROFILE_ANSI

    # Known true-colour terminal names win outright.
    for k in range(8):
        if _contains(term, _truecolor_name(k)):
            return PROFILE_TRUECOLOR
    if _has_prefix(term, "tmux") or _has_prefix(term, "screen"):
        if p.value < PROFILE_ANSI256.value:
            p = PROFILE_ANSI256
    elif _has_prefix(term, "xterm"):
        if p.value < PROFILE_ANSI.value:
            p = PROFILE_ANSI

    if _env_get(env, "WT_SESSION").byte_length() > 0:
        return PROFILE_TRUECOLOR
    if _parse_bool(_env_get(env, "GOOGLE_CLOUD_SHELL")):
        return PROFILE_TRUECOLOR

    # GNU Screen doesn't support true color; tmux doesn't support COLORTERM.
    if (
        _color_term(env)
        and not _has_prefix(term, "screen")
        and not _has_prefix(term, "tmux")
    ):
        return PROFILE_TRUECOLOR
    if _has_suffix(term, "256color") and p.value < PROFILE_ANSI256.value:
        p = PROFILE_ANSI256
    if _has_suffix(term, "direct"):
        return PROFILE_TRUECOLOR
    return p


def color_profile(isatty: Bool, env: List[String]) raises -> Profile:
    """`colorprofile.colorProfile`: the environment profile gated by
    tty-ness, then NO_COLOR/CLICOLOR_FORCE/CLICOLOR adjustments."""
    var term_res = _env_lookup(env, "TERM")
    var is_dumb = (term_res is None) or (term_res[] == "dumb")
    var envp = env_color_profile(env)
    var p = envp
    if not isatty or is_dumb:
        p = PROFILE_NOTTY

    if _env_no_color(env) and isatty:
        if p.value > PROFILE_ASCII.value:
            p = PROFILE_ASCII
        return p

    if _cli_color_forced(env):
        if p.value < PROFILE_ANSI.value:
            p = PROFILE_ANSI
        if envp.value > p.value:
            p = envp
        return p

    if _cli_color(env):
        if isatty and not is_dumb and p.value < PROFILE_ANSI.value:
            p = PROFILE_ANSI
    return p


def env_profile(env: List[String]) raises -> Profile:
    """`colorprofile.Env`: the environment profile assuming a TTY."""
    return color_profile(True, env)


def detect_profile(
    fd: Int, env: Optional[List[String]] = Optional[List[String]](None)
) raises -> Profile:
    """`colorprofile.Detect`: profile for an output descriptor + env
    (STY-051). Honors TTY_FORCE, tty-ness, NO_COLOR (precedence over
    CLICOLOR/CLICOLOR_FORCE), CLICOLOR_FORCE, CLICOLOR, COLORTERM and TERM.

    Upstream additionally takes the max with the terminfo (Tc/RGB) and
    `tmux info` profiles on a TTY; those steps are deferred (see
    docs/decisions/w2-3-profile.md) and can only ever upgrade a profile.
    """
    var environ = _process_env()
    if env is not None:
        environ = env[].copy()
    var isatty = _tty_forced(environ) or is_terminal(fd)
    var envp = color_profile(isatty, environ)
    if envp.value == PROFILE_TRUECOLOR.value or _env_no_color(environ):
        # TrueColor is already the top, or NO_COLOR caps at ASCII.
        return envp
    # On a TTY upstream takes max(envp, terminfo, tmux) here (deferred).
    return envp
