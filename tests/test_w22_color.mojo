"""W2.2 colour tests (01 §4.1-§4.3; STY-001..STY-010, STY-015..STY-021,
STY-025..STY-030).

Golden sources (byte exact, D16):
- tests/goldens/lipgloss/color/parse.json, palette256.json, constants.json,
  rgbcolor.json, is_dark.json, light_dark.json, complete.json, alpha.json,
  complementary.json, darken.json, lighten.json
- tests/goldens/lipgloss/blend/blend1d.json, blend2d.json

STY-010 (nil/unset colour setters returning NoColor) is Style-layer work
(W2.4/W2.5); its goldens (style/color/fg_nil.golden etc.) are listed as
missing coverage in the task summary.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List, Optional

from tests.goldens import Json, parse_json_file

from tui.style.color import (
    PROFILE_ANSI,
    PROFILE_ANSI_256,
    PROFILE_ASCII,
    PROFILE_NO_TTY,
    PROFILE_TRUE_COLOR,
    BasicColor,
    Color,
    IndexedColor,
    NoColor,
    RGBAColor,
    RGBColor,
    alpha,
    black,
    blue,
    bright_black,
    bright_cyan,
    bright_green,
    bright_blue,
    bright_magenta,
    bright_red,
    bright_white,
    bright_yellow,
    complete,
    complementary,
    convert_16,
    convert_256,
    cyan,
    darken,
    green,
    is_dark_color,
    lighten,
    light_dark,
    magenta,
    parse_hex,
    red,
    white,
    yellow,
)
from tui.style.blending import blend_1d, blend_2d


def _upper_hex(c: Color) -> String:
    var rgba = c.rgba16()
    return (
        _hx(UInt8(rgba[0] >> 8)) + _hx(UInt8(rgba[1] >> 8)) + _hx(UInt8(rgba[2] >> 8))
    )


def _hx(v: UInt8) -> String:
    return _dig(Int(v >> 4)) + _dig(Int(v & 0xF))


def _dig(v: Int) -> String:
    if v < 10:
        return String(Codepoint(unsafe_unchecked_codepoint=UInt32(48 + v)))
    return String(Codepoint(unsafe_unchecked_codepoint=UInt32(55 + v)))


def test_w22_sty_001_006_parse_golden() raises:
    # STY-001..STY-006: Color(s) parsing pinned by the golden (kind, RGBA).
    var doc = parse_json_file("tests/goldens/lipgloss/color/parse.json")
    for entry in doc.elements():
        var c = Color(entry["input"].to_string())
        var expected = entry["color"]
        assert_equal(c.kind_name(), expected["type"].to_string())
        var rgba = c.rgba16()
        var want = expected["rgba16"]
        assert_equal(Int(rgba[0]), want[0].to_int())
        assert_equal(Int(rgba[1]), want[1].to_int())
        assert_equal(Int(rgba[2]), want[2].to_int())
        assert_equal(Int(rgba[3]), want[3].to_int())


def test_w22_sty_002_parse_hex_rejections() raises:
    # STY-002: parseHex rejects the exact upstream inputs.
    var rejected = List[String]()
    rejected.append("nohash")
    rejected.append("")
    rejected.append("#")
    rejected.append("#F0")
    rejected.append("#FF000")
    rejected.append("#FF00000")
    rejected.append("#FF000000")
    rejected.append("#FG0000")
    rejected.append("#fg0000")
    rejected.append("#FG0")
    for s in rejected:
        assert_true(parse_hex(s) == None, "must reject " + s)


def test_w22_sty_004_005_palette256_golden() raises:
    # STY-004/STY-005: numeric colours resolve through the xterm palette.
    var doc = parse_json_file("tests/goldens/lipgloss/color/palette256.json")
    for entry in doc.elements():
        var c = Color(entry["name"].to_string())
        var expected = entry["color"]
        assert_equal(c.kind_name(), expected["type"].to_string())
        var rgba = c.rgba16()
        var want = expected["rgba16"]
        assert_equal(Int(rgba[0]), want[0].to_int())
        assert_equal(Int(rgba[1]), want[1].to_int())
        assert_equal(Int(rgba[2]), want[2].to_int())
        assert_equal(Int(rgba[3]), want[3].to_int())


def test_w22_sty_007_009_constants() raises:
    # STY-007: NoColor is opaque black; STY-009: Black..BrightWhite = 0..15.
    var doc = parse_json_file("tests/goldens/lipgloss/color/constants.json")
    var names = List[String]()
    names.append("Black")
    names.append("Red")
    names.append("Green")
    names.append("Yellow")
    names.append("Blue")
    names.append("Magenta")
    names.append("Cyan")
    names.append("White")
    names.append("BrightBlack")
    names.append("BrightRed")
    names.append("BrightGreen")
    names.append("BrightYellow")
    names.append("BrightBlue")
    names.append("BrightMagenta")
    names.append("BrightCyan")
    names.append("BrightWhite")
    var i = 0
    while i < 16:
        var c = Color(BasicColor(UInt8(i)))
        var want = doc[i]
        assert_equal(want["name"].to_string(), names[i])
        var rgba = c.rgba16()
        var exp = want["color"]["rgba16"]
        assert_equal(Int(rgba[0]), exp[0].to_int())
        assert_equal(Int(rgba[1]), exp[1].to_int())
        assert_equal(Int(rgba[2]), exp[2].to_int())
        assert_equal(Int(rgba[3]), exp[3].to_int())
        i += 1
    var nc = Color(NoColor())
    assert_equal(Int(nc.rgba16()[0]), 0)
    assert_equal(Int(nc.rgba16()[1]), 0)
    assert_equal(Int(nc.rgba16()[2]), 0)
    assert_equal(Int(nc.rgba16()[3]), 0xFFFF)
    # constants resolve to the same values
    assert_true(black() == Color(BasicColor(0)))
    assert_true(red() == Color(BasicColor(1)))
    assert_true(green() == Color(BasicColor(2)))
    assert_true(yellow() == Color(BasicColor(3)))
    assert_true(blue() == Color(BasicColor(4)))
    assert_true(magenta() == Color(BasicColor(5)))
    assert_true(cyan() == Color(BasicColor(6)))
    assert_true(white() == Color(BasicColor(7)))
    assert_true(bright_black() == Color(BasicColor(8)))
    assert_true(bright_red() == Color(BasicColor(9)))
    assert_true(bright_green() == Color(BasicColor(10)))
    assert_true(bright_yellow() == Color(BasicColor(11)))
    assert_true(bright_blue() == Color(BasicColor(12)))
    assert_true(bright_magenta() == Color(BasicColor(13)))
    assert_true(bright_cyan() == Color(BasicColor(14)))
    assert_true(bright_white() == Color(BasicColor(15)))


def test_w22_sty_008_rgbcolor() raises:
    # STY-008: RGBColor{R,G,B}.RGBA() == Go color.RGBA{...}.RGBA().
    var doc = parse_json_file("tests/goldens/lipgloss/color/rgbcolor.json")
    for entry in doc.elements():
        var fields = entry["color"]["fields"]
        var c = Color(
            RGBColor(
                UInt8(fields[0].to_int()),
                UInt8(fields[1].to_int()),
                UInt8(fields[2].to_int()),
            )
        )
        assert_equal(c.kind_name(), "RGBColor")
        var rgba = c.rgba16()
        var want = entry["color"]["rgba16"]
        assert_equal(Int(rgba[0]), want[0].to_int())
        assert_equal(Int(rgba[1]), want[1].to_int())
        assert_equal(Int(rgba[2]), want[2].to_int())
        assert_equal(Int(rgba[3]), want[3].to_int())


def test_w22_sty_017_is_dark_golden() raises:
    # STY-017: CIELAB L < 0.5, pinned colours.
    var doc = parse_json_file("tests/goldens/lipgloss/color/is_dark.json")
    for entry in doc.elements():
        assert_equal(
            is_dark_color(Color(entry["input"].to_string())),
            entry["dark"].to_bool(),
        )


def test_w22_sty_015_light_dark() raises:
    # STY-015: the chooser yields dark when isDark, else light.
    var light = Color("#FFFFFF")
    var dark = Color("#000000")
    assert_true(light_dark(True).choose(light, dark) == dark)
    assert_true(light_dark(False).choose(light, dark) == light)


def test_w22_sty_016_complete() raises:
    # STY-016: per-profile choice; anything else is NoColor.
    var ansi = Color("1")
    var ansi256 = Color("124")
    var truecolor = Color("#FF0000")
    assert_true(
        complete(PROFILE_ANSI).choose(ansi, ansi256, truecolor) == ansi
    )
    assert_true(
        complete(PROFILE_ANSI_256).choose(ansi, ansi256, truecolor) == ansi256
    )
    assert_true(
        complete(PROFILE_TRUE_COLOR).choose(ansi, ansi256, truecolor)
        == truecolor
    )
    assert_true(
        complete(PROFILE_ASCII).choose(ansi, ansi256, truecolor).is_no_color()
    )
    assert_true(
        complete(PROFILE_NO_TTY).choose(ansi, ansi256, truecolor).is_no_color()
    )


def _color_of(entry: Json) raises -> Color:
    var kind = entry["type"].to_string()
    if kind == "BasicColor":
        return Color(BasicColor(UInt8(entry["index"].to_int())))
    if kind == "IndexedColor":
        return Color(IndexedColor(UInt8(entry["index"].to_int())))
    if kind == "NoColor":
        return Color(NoColor())
    if kind == "RGBColor":
        var fields = entry["fields"]
        return Color(
            RGBColor(
                UInt8(fields[0].to_int()),
                UInt8(fields[1].to_int()),
                UInt8(fields[2].to_int()),
            )
        )
    var fields = entry["fields"]
    return Color(
        RGBAColor(
            UInt8(fields[0].to_int()),
            UInt8(fields[1].to_int()),
            UInt8(fields[2].to_int()),
            UInt8(fields[3].to_int()),
        )
    )


def test_w22_sty_018_alpha_golden() raises:
    # STY-018: Alpha keeps RGB and truncates the alpha byte.
    var doc = parse_json_file("tests/goldens/lipgloss/color/alpha.json")
    for entry in doc.elements():
        var input = entry["input"]
        var c: Optional[Color]
        if input.is_null():
            c = Optional[Color](None)
        else:
            c = Optional[Color](_color_of(input))
        var result = alpha(c, entry["param"].to_float())
        if entry["result"].is_null():
            assert_true(result == None)
        else:
            assert_true(result != None)
            var got = result.value()
            var want = entry["result"]
            assert_equal(got.kind_name(), want["type"].to_string())
            var f = want["fields"]
            assert_equal(Int(got.r), f[0].to_int())
            assert_equal(Int(got.g), f[1].to_int())
            assert_equal(Int(got.b), f[2].to_int())
            assert_equal(Int(got.a), f[3].to_int())


def test_w22_sty_019_complementary_golden() raises:
    # STY-019: HSV hue +180, S/V kept, clamped; pinned pairs.
    var doc = parse_json_file(
        "tests/goldens/lipgloss/color/complementary.json"
    )
    for entry in doc.elements():
        var input = entry["input"]
        var c: Optional[Color]
        if input.is_null():
            c = Optional[Color](None)
        else:
            c = Optional[Color](_color_of(input))
        var result = complementary(c)
        if entry["result"].is_null():
            assert_true(result == None)
            continue
        assert_true(result != None)
        assert_equal(result.value().hex(), entry["result"]["hex"].to_string())


def test_w22_sty_020_021_darken_lighten_golden() raises:
    # STY-020/STY-021: channel math with truncating uint8 conversion.
    var dd = parse_json_file("tests/goldens/lipgloss/color/darken.json")
    for entry in dd.elements():
        var input = entry["input"]
        var c: Optional[Color]
        if input.is_null():
            c = Optional[Color](None)
        else:
            c = Optional[Color](_color_of(input))
        var result = darken(c, entry["param"].to_float())
        if entry["result"].is_null():
            assert_true(result == None)
            continue
        var want = entry["result"]["fields"]
        assert_equal(Int(result.value().r), want[0].to_int())
        assert_equal(Int(result.value().g), want[1].to_int())
        assert_equal(Int(result.value().b), want[2].to_int())
        assert_equal(Int(result.value().a), want[3].to_int())
    var ld = parse_json_file("tests/goldens/lipgloss/color/lighten.json")
    for entry in ld.elements():
        var input = entry["input"]
        var c: Optional[Color]
        if input.is_null():
            c = Optional[Color](None)
        else:
            c = Optional[Color](_color_of(input))
        var result = lighten(c, entry["param"].to_float())
        if entry["result"].is_null():
            assert_true(result == None)
            continue
        var want = entry["result"]["fields"]
        assert_equal(Int(result.value().r), want[0].to_int())
        assert_equal(Int(result.value().g), want[1].to_int())
        assert_equal(Int(result.value().b), want[2].to_int())
        assert_equal(Int(result.value().a), want[3].to_int())


def test_w22_sty_025_028_blend1d_golden() raises:
    # STY-025..STY-028: Blend1D pinned byte for byte.
    var doc = parse_json_file("tests/goldens/lipgloss/blend/blend1d.json")
    for entry in doc.elements():
        var stops = List[Optional[Color]]()
        for s in entry["stops"].elements():
            var text = s.to_string()
            if text == "nil":
                stops.append(Optional[Color](None))
            elif text == "#FF000000":
                # The generator special-cases this as transparent red.
                stops.append(Optional[Color](Color(RGBAColor(255, 0, 0, 0))))
            else:
                stops.append(Optional[Color](Color(text)))
        var steps = entry["steps"].to_int()
        var result = blend_1d(steps, stops)
        var expected = entry["result"]
        assert_equal(len(result), expected.len())
        var i = 0
        while i < len(result):
            if result[i] != None:
                assert_equal(
                    "#" + _upper_hex(result[i].value()),
                    expected[i].to_string(),
                )
            else:
                assert_equal(expected[i].to_string(), "nil")
            i += 1


def test_w22_sty_029_030_blend2d_golden() raises:
    # STY-029/STY-030: Blend2D row-major, nil handling, angle wrap.
    var doc = parse_json_file("tests/goldens/lipgloss/blend/blend2d.json")
    for entry in doc.elements():
        var stops = List[Optional[Color]]()
        for s in entry["stops"].elements():
            var text = s.to_string()
            if text == "nil":
                stops.append(Optional[Color](None))
            elif text == "#FF000000":
                stops.append(Optional[Color](Color(RGBAColor(255, 0, 0, 0))))
            else:
                stops.append(Optional[Color](Color(text)))
        var width = entry["width"].to_int()
        var height = entry["height"].to_int()
        var angle = entry["angle"].to_float()
        var result = blend_2d(width, height, angle, stops)
        var expected = entry["result"]
        if expected.is_null():
            assert_equal(len(result), 0)
            continue
        assert_equal(len(result), expected.len())
        var i = 0
        while i < len(result):
            assert_equal(
                "#" + _upper_hex(result[i]), expected[i].to_string()
            )
            i += 1


def test_w22_term_112_convert_golden_smoke() raises:
    # TERM-112 (01-independent half): Convert256/Convert16 keep indexed and
    # basic colours identity and downsample RGB through HSLuv distance.
    assert_true(convert_256(Color(IndexedColor(208))) == IndexedColor(208))
    assert_true(convert_16(Color(BasicColor(9))) == BasicColor(9))
    assert_true(convert_16(Color(IndexedColor(208))) == BasicColor(9))
    assert_true(convert_256(Color("#FF0000")) == IndexedColor(196))
    assert_true(convert_256(Color("#000000")) == IndexedColor(16))
    assert_true(convert_16(Color("#FF0000")) == BasicColor(9))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
