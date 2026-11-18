"""GENERATED FILE — do not edit by hand.

Test data for tests/test_w22_color.mojo (task W2.2, spec 01
§4.1-§4.3). Source of truth: tests/goldens/lipgloss/color/*.json and
blend/*.json, transcribed verbatim (values only). Regenerate with
`python3 tools/color/gen_goldens.py && pixi run format`.
"""

from std.collections import List

# ColorInput tags: 0 = Go nil colour, 1 = parse this string with
# tui.style.color.color(), 2 = straight Color.rgba(r,g,b,a) fields,
# 3 = Color.none() (Go NoColor{}).
comptime IN_NIL = 0
comptime IN_STR = 1
comptime IN_RGBA = 2
comptime IN_NONE = 3


struct ColorInput(Copyable, ImplicitlyCopyable, Movable):
    var tag: Int
    var text: String
    var r: Int
    var g: Int
    var b: Int
    var a: Int

    def __init__(out self, tag: Int, text: String, r: Int, g: Int, b: Int, a: Int):
        self.tag = tag
        self.text = text
        self.r = r
        self.g = g
        self.b = b
        self.a = a


# ColorExpect: the observable shape of one colour. `is_nil` is Go's nil
# colour (Optional None); otherwise kind 0 none / 1 basic / 2 indexed /
# 3 rgb, `index`, straight rgb fields, and the golden rgba16 quad.
struct ColorExpect(Copyable, ImplicitlyCopyable, Movable):
    var is_nil: Bool
    var kind: Int
    var index: Int
    var r: Int
    var g: Int
    var b: Int
    var a: Int
    var r16: Int
    var g16: Int
    var b16: Int
    var a16: Int

    def __init__(
        out self,
        is_nil: Bool,
        kind: Int,
        index: Int,
        r: Int,
        g: Int,
        b: Int,
        a: Int,
        r16: Int,
        g16: Int,
        b16: Int,
        a16: Int,
    ):
        self.is_nil = is_nil
        self.kind = kind
        self.index = index
        self.r = r
        self.g = g
        self.b = b
        self.a = a
        self.r16 = r16
        self.g16 = g16
        self.b16 = b16
        self.a16 = a16


struct ParseCase(Copyable, ImplicitlyCopyable, Movable):
    var text: String
    var expect: ColorExpect

    def __init__(out self, text: String, expect: ColorExpect):
        self.text = text
        self.expect = expect


struct NamedCase(Copyable, ImplicitlyCopyable, Movable):
    var name: String
    var expect: ColorExpect

    def __init__(out self, name: String, expect: ColorExpect):
        self.name = name
        self.expect = expect


struct PaletteCase(Copyable, ImplicitlyCopyable, Movable):
    var index: Int
    var expect: ColorExpect

    def __init__(out self, index: Int, expect: ColorExpect):
        self.index = index
        self.expect = expect


struct RgbColorCase(Copyable, ImplicitlyCopyable, Movable):
    var r: Int
    var g: Int
    var b: Int
    var expect: ColorExpect

    def __init__(out self, r: Int, g: Int, b: Int, expect: ColorExpect):
        self.r = r
        self.g = g
        self.b = b
        self.expect = expect


struct UtilCase(Copyable, ImplicitlyCopyable, Movable):
    var input: ColorInput
    var param: Float64
    var expect: ColorExpect

    def __init__(out self, input: ColorInput, param: Float64, expect: ColorExpect):
        self.input = input
        self.param = param
        self.expect = expect


struct IsDarkCase(Copyable, ImplicitlyCopyable, Movable):
    var text: String
    var dark: Bool

    def __init__(out self, text: String, dark: Bool):
        self.text = text
        self.dark = dark


struct LightDarkCase(Copyable, ImplicitlyCopyable, Movable):
    var is_dark: Bool
    var expect: ColorExpect

    def __init__(out self, is_dark: Bool, expect: ColorExpect):
        self.is_dark = is_dark
        self.expect = expect


struct CompleteCase(Copyable, ImplicitlyCopyable, Movable):
    var profile: Int
    var expect: ColorExpect

    def __init__(out self, profile: Int, expect: ColorExpect):
        self.profile = profile
        self.expect = expect


struct BlendStop(Copyable, ImplicitlyCopyable, Movable):
    var tag: Int
    var text: String
    var r: Int
    var g: Int
    var b: Int
    var a: Int

    def __init__(out self, tag: Int, text: String, r: Int, g: Int, b: Int, a: Int):
        self.tag = tag
        self.text = text
        self.r = r
        self.g = g
        self.b = b
        self.a = a


struct BlendCell(Copyable, ImplicitlyCopyable, Movable):
    var is_nil: Bool
    var r: Int
    var g: Int
    var b: Int

    def __init__(out self, is_nil: Bool, r: Int, g: Int, b: Int):
        self.is_nil = is_nil
        self.r = r
        self.g = g
        self.b = b


struct Blend1Case:
    var steps: Int
    var stops: List[BlendStop]
    var expect_nil: Bool
    var expect: List[BlendCell]

    def __init__(
        out self,
        steps: Int,
        var stops: List[BlendStop],
        expect_nil: Bool,
        var expect: List[BlendCell],
    ):
        self.steps = steps
        self.stops = stops^
        self.expect_nil = expect_nil
        self.expect = expect^


struct Blend2Case:
    var width: Int
    var height: Int
    var angle: Float64
    var stops: List[BlendStop]
    var expect_nil: Bool
    var expect: List[BlendCell]

    def __init__(
        out self,
        width: Int,
        height: Int,
        angle: Float64,
        var stops: List[BlendStop],
        expect_nil: Bool,
        var expect: List[BlendCell],
    ):
        self.width = width
        self.height = height
        self.angle = angle
        self.stops = stops^
        self.expect_nil = expect_nil
        self.expect = expect^


def parse_cases() raises -> List[ParseCase]:
    var cases = List[ParseCase]()
    cases.append(
        ParseCase(
            "#FF0000", ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535)
        )
    )
    cases.append(
        ParseCase(
            "#ff0000", ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535)
        )
    )
    cases.append(
        ParseCase(
            "#00FF00", ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535)
        )
    )
    cases.append(
        ParseCase(
            "#0000ff", ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535)
        )
    )
    cases.append(
        ParseCase(
            "#123456",
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    cases.append(
        ParseCase(
            "#abcdef",
            ColorExpect(False, 3, 0, 171, 205, 239, 255, 43947, 52685, 61423, 65535),
        )
    )
    cases.append(
        ParseCase(
            "#ABCDEF",
            ColorExpect(False, 3, 0, 171, 205, 239, 255, 43947, 52685, 61423, 65535),
        )
    )
    cases.append(
        ParseCase("#F00", ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#f00", ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#0F0", ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535))
    )
    cases.append(
        ParseCase("#00f", ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535))
    )
    cases.append(
        ParseCase(
            "#fa0", ColorExpect(False, 3, 0, 255, 170, 0, 255, 65535, 43690, 0, 65535)
        )
    )
    cases.append(
        ParseCase(
            "#FFF",
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        ParseCase("#000", ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase(
            "#808080",
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(ParseCase("", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535)))
    cases.append(ParseCase("#", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535)))
    cases.append(
        ParseCase("#F0", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#FF000", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#FF00000", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#FF000000", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#FG0000", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#fg0000", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#FG0", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("#GGG", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("FF0000", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("red", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase(
            "invalid color", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535)
        )
    )
    cases.append(
        ParseCase(" 1", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("1 ", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("1.5", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("+5", ColorExpect(False, 1, 5, 0, 0, 0, 255, 32896, 0, 32896, 65535))
    )
    cases.append(
        ParseCase("0x10", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("1e3", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(ParseCase("0", ColorExpect(False, 1, 0, 0, 0, 0, 255, 0, 0, 0, 65535)))
    cases.append(
        ParseCase("1", ColorExpect(False, 1, 1, 0, 0, 0, 255, 32896, 0, 0, 65535))
    )
    cases.append(
        ParseCase(
            "7", ColorExpect(False, 1, 7, 0, 0, 0, 255, 49344, 49344, 49344, 65535)
        )
    )
    cases.append(
        ParseCase(
            "8", ColorExpect(False, 1, 8, 0, 0, 0, 255, 32896, 32896, 32896, 65535)
        )
    )
    cases.append(
        ParseCase("9", ColorExpect(False, 1, 9, 0, 0, 0, 255, 65535, 0, 0, 65535))
    )
    cases.append(
        ParseCase(
            "15", ColorExpect(False, 1, 15, 0, 0, 0, 255, 65535, 65535, 65535, 65535)
        )
    )
    cases.append(
        ParseCase("16", ColorExpect(False, 2, 16, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("21", ColorExpect(False, 2, 21, 0, 0, 0, 255, 0, 0, 65535, 65535))
    )
    cases.append(
        ParseCase(
            "100", ColorExpect(False, 2, 100, 0, 0, 0, 255, 34695, 34695, 0, 65535)
        )
    )
    cases.append(
        ParseCase(
            "231", ColorExpect(False, 2, 231, 0, 0, 0, 255, 65535, 65535, 65535, 65535)
        )
    )
    cases.append(
        ParseCase(
            "232", ColorExpect(False, 2, 232, 0, 0, 0, 255, 2056, 2056, 2056, 65535)
        )
    )
    cases.append(
        ParseCase(
            "234", ColorExpect(False, 2, 234, 0, 0, 0, 255, 7196, 7196, 7196, 65535)
        )
    )
    cases.append(
        ParseCase(
            "255", ColorExpect(False, 2, 255, 0, 0, 0, 255, 61166, 61166, 61166, 65535)
        )
    )
    cases.append(
        ParseCase("256", ColorExpect(False, 3, 0, 0, 1, 0, 255, 0, 257, 0, 65535))
    )
    cases.append(
        ParseCase("257", ColorExpect(False, 3, 0, 0, 1, 1, 255, 0, 257, 257, 65535))
    )
    cases.append(
        ParseCase(
            "65535", ColorExpect(False, 3, 0, 0, 255, 255, 255, 0, 65535, 65535, 65535)
        )
    )
    cases.append(
        ParseCase(
            "16711680", ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535)
        )
    )
    cases.append(
        ParseCase("65280", ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535))
    )
    cases.append(
        ParseCase(
            "255255", ColorExpect(False, 3, 0, 3, 229, 23, 255, 771, 58853, 5911, 65535)
        )
    )
    cases.append(
        ParseCase(
            "16777215",
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        ParseCase("16777216", ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase(
            "4294967295",
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        ParseCase("-1", ColorExpect(False, 1, 1, 0, 0, 0, 255, 32896, 0, 0, 65535))
    )
    cases.append(
        ParseCase("-9", ColorExpect(False, 1, 9, 0, 0, 0, 255, 65535, 0, 0, 65535))
    )
    cases.append(
        ParseCase(
            "-15", ColorExpect(False, 1, 15, 0, 0, 0, 255, 65535, 65535, 65535, 65535)
        )
    )
    cases.append(
        ParseCase("-16", ColorExpect(False, 2, 16, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        ParseCase("-21", ColorExpect(False, 2, 21, 0, 0, 0, 255, 0, 0, 65535, 65535))
    )
    cases.append(
        ParseCase(
            "-255", ColorExpect(False, 2, 255, 0, 0, 0, 255, 61166, 61166, 61166, 65535)
        )
    )
    cases.append(
        ParseCase("-256", ColorExpect(False, 3, 0, 0, 1, 0, 255, 0, 257, 0, 65535))
    )
    cases.append(
        ParseCase(
            "-16711680", ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535)
        )
    )
    return cases^


def constants_cases() raises -> List[NamedCase]:
    var cases = List[NamedCase]()
    cases.append(
        NamedCase("Black", ColorExpect(False, 1, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        NamedCase("Red", ColorExpect(False, 1, 1, 0, 0, 0, 255, 32896, 0, 0, 65535))
    )
    cases.append(
        NamedCase("Green", ColorExpect(False, 1, 2, 0, 0, 0, 255, 0, 32896, 0, 65535))
    )
    cases.append(
        NamedCase(
            "Yellow", ColorExpect(False, 1, 3, 0, 0, 0, 255, 32896, 32896, 0, 65535)
        )
    )
    cases.append(
        NamedCase("Blue", ColorExpect(False, 1, 4, 0, 0, 0, 255, 0, 0, 32896, 65535))
    )
    cases.append(
        NamedCase(
            "Magenta", ColorExpect(False, 1, 5, 0, 0, 0, 255, 32896, 0, 32896, 65535)
        )
    )
    cases.append(
        NamedCase(
            "Cyan", ColorExpect(False, 1, 6, 0, 0, 0, 255, 0, 32896, 32896, 65535)
        )
    )
    cases.append(
        NamedCase(
            "White", ColorExpect(False, 1, 7, 0, 0, 0, 255, 49344, 49344, 49344, 65535)
        )
    )
    cases.append(
        NamedCase(
            "BrightBlack",
            ColorExpect(False, 1, 8, 0, 0, 0, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        NamedCase(
            "BrightRed", ColorExpect(False, 1, 9, 0, 0, 0, 255, 65535, 0, 0, 65535)
        )
    )
    cases.append(
        NamedCase(
            "BrightGreen", ColorExpect(False, 1, 10, 0, 0, 0, 255, 0, 65535, 0, 65535)
        )
    )
    cases.append(
        NamedCase(
            "BrightYellow",
            ColorExpect(False, 1, 11, 0, 0, 0, 255, 65535, 65535, 0, 65535),
        )
    )
    cases.append(
        NamedCase(
            "BrightBlue", ColorExpect(False, 1, 12, 0, 0, 0, 255, 0, 0, 65535, 65535)
        )
    )
    cases.append(
        NamedCase(
            "BrightMagenta",
            ColorExpect(False, 1, 13, 0, 0, 0, 255, 65535, 0, 65535, 65535),
        )
    )
    cases.append(
        NamedCase(
            "BrightCyan",
            ColorExpect(False, 1, 14, 0, 0, 0, 255, 0, 65535, 65535, 65535),
        )
    )
    cases.append(
        NamedCase(
            "BrightWhite",
            ColorExpect(False, 1, 15, 0, 0, 0, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        NamedCase("NoColor", ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    return cases^


def palette_cases() raises -> List[PaletteCase]:
    var cases = List[PaletteCase]()
    cases.append(PaletteCase(0, ColorExpect(False, 1, 0, 0, 0, 0, 255, 0, 0, 0, 65535)))
    cases.append(
        PaletteCase(1, ColorExpect(False, 1, 1, 0, 0, 0, 255, 32896, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(2, ColorExpect(False, 1, 2, 0, 0, 0, 255, 0, 32896, 0, 65535))
    )
    cases.append(
        PaletteCase(3, ColorExpect(False, 1, 3, 0, 0, 0, 255, 32896, 32896, 0, 65535))
    )
    cases.append(
        PaletteCase(4, ColorExpect(False, 1, 4, 0, 0, 0, 255, 0, 0, 32896, 65535))
    )
    cases.append(
        PaletteCase(5, ColorExpect(False, 1, 5, 0, 0, 0, 255, 32896, 0, 32896, 65535))
    )
    cases.append(
        PaletteCase(6, ColorExpect(False, 1, 6, 0, 0, 0, 255, 0, 32896, 32896, 65535))
    )
    cases.append(
        PaletteCase(
            7, ColorExpect(False, 1, 7, 0, 0, 0, 255, 49344, 49344, 49344, 65535)
        )
    )
    cases.append(
        PaletteCase(
            8, ColorExpect(False, 1, 8, 0, 0, 0, 255, 32896, 32896, 32896, 65535)
        )
    )
    cases.append(
        PaletteCase(9, ColorExpect(False, 1, 9, 0, 0, 0, 255, 65535, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(10, ColorExpect(False, 1, 10, 0, 0, 0, 255, 0, 65535, 0, 65535))
    )
    cases.append(
        PaletteCase(11, ColorExpect(False, 1, 11, 0, 0, 0, 255, 65535, 65535, 0, 65535))
    )
    cases.append(
        PaletteCase(12, ColorExpect(False, 1, 12, 0, 0, 0, 255, 0, 0, 65535, 65535))
    )
    cases.append(
        PaletteCase(13, ColorExpect(False, 1, 13, 0, 0, 0, 255, 65535, 0, 65535, 65535))
    )
    cases.append(
        PaletteCase(14, ColorExpect(False, 1, 14, 0, 0, 0, 255, 0, 65535, 65535, 65535))
    )
    cases.append(
        PaletteCase(
            15, ColorExpect(False, 1, 15, 0, 0, 0, 255, 65535, 65535, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(16, ColorExpect(False, 2, 16, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(17, ColorExpect(False, 2, 17, 0, 0, 0, 255, 0, 0, 24415, 65535))
    )
    cases.append(
        PaletteCase(18, ColorExpect(False, 2, 18, 0, 0, 0, 255, 0, 0, 34695, 65535))
    )
    cases.append(
        PaletteCase(19, ColorExpect(False, 2, 19, 0, 0, 0, 255, 0, 0, 44975, 65535))
    )
    cases.append(
        PaletteCase(20, ColorExpect(False, 2, 20, 0, 0, 0, 255, 0, 0, 55255, 65535))
    )
    cases.append(
        PaletteCase(21, ColorExpect(False, 2, 21, 0, 0, 0, 255, 0, 0, 65535, 65535))
    )
    cases.append(
        PaletteCase(22, ColorExpect(False, 2, 22, 0, 0, 0, 255, 0, 24415, 0, 65535))
    )
    cases.append(
        PaletteCase(23, ColorExpect(False, 2, 23, 0, 0, 0, 255, 0, 24415, 24415, 65535))
    )
    cases.append(
        PaletteCase(24, ColorExpect(False, 2, 24, 0, 0, 0, 255, 0, 24415, 34695, 65535))
    )
    cases.append(
        PaletteCase(25, ColorExpect(False, 2, 25, 0, 0, 0, 255, 0, 24415, 44975, 65535))
    )
    cases.append(
        PaletteCase(26, ColorExpect(False, 2, 26, 0, 0, 0, 255, 0, 24415, 55255, 65535))
    )
    cases.append(
        PaletteCase(27, ColorExpect(False, 2, 27, 0, 0, 0, 255, 0, 24415, 65535, 65535))
    )
    cases.append(
        PaletteCase(28, ColorExpect(False, 2, 28, 0, 0, 0, 255, 0, 34695, 0, 65535))
    )
    cases.append(
        PaletteCase(29, ColorExpect(False, 2, 29, 0, 0, 0, 255, 0, 34695, 24415, 65535))
    )
    cases.append(
        PaletteCase(30, ColorExpect(False, 2, 30, 0, 0, 0, 255, 0, 34695, 34695, 65535))
    )
    cases.append(
        PaletteCase(31, ColorExpect(False, 2, 31, 0, 0, 0, 255, 0, 34695, 44975, 65535))
    )
    cases.append(
        PaletteCase(32, ColorExpect(False, 2, 32, 0, 0, 0, 255, 0, 34695, 55255, 65535))
    )
    cases.append(
        PaletteCase(33, ColorExpect(False, 2, 33, 0, 0, 0, 255, 0, 34695, 65535, 65535))
    )
    cases.append(
        PaletteCase(34, ColorExpect(False, 2, 34, 0, 0, 0, 255, 0, 44975, 0, 65535))
    )
    cases.append(
        PaletteCase(35, ColorExpect(False, 2, 35, 0, 0, 0, 255, 0, 44975, 24415, 65535))
    )
    cases.append(
        PaletteCase(36, ColorExpect(False, 2, 36, 0, 0, 0, 255, 0, 44975, 34695, 65535))
    )
    cases.append(
        PaletteCase(37, ColorExpect(False, 2, 37, 0, 0, 0, 255, 0, 44975, 44975, 65535))
    )
    cases.append(
        PaletteCase(38, ColorExpect(False, 2, 38, 0, 0, 0, 255, 0, 44975, 55255, 65535))
    )
    cases.append(
        PaletteCase(39, ColorExpect(False, 2, 39, 0, 0, 0, 255, 0, 44975, 65535, 65535))
    )
    cases.append(
        PaletteCase(40, ColorExpect(False, 2, 40, 0, 0, 0, 255, 0, 55255, 0, 65535))
    )
    cases.append(
        PaletteCase(41, ColorExpect(False, 2, 41, 0, 0, 0, 255, 0, 55255, 24415, 65535))
    )
    cases.append(
        PaletteCase(42, ColorExpect(False, 2, 42, 0, 0, 0, 255, 0, 55255, 34695, 65535))
    )
    cases.append(
        PaletteCase(43, ColorExpect(False, 2, 43, 0, 0, 0, 255, 0, 55255, 44975, 65535))
    )
    cases.append(
        PaletteCase(44, ColorExpect(False, 2, 44, 0, 0, 0, 255, 0, 55255, 55255, 65535))
    )
    cases.append(
        PaletteCase(45, ColorExpect(False, 2, 45, 0, 0, 0, 255, 0, 55255, 65535, 65535))
    )
    cases.append(
        PaletteCase(46, ColorExpect(False, 2, 46, 0, 0, 0, 255, 0, 65535, 0, 65535))
    )
    cases.append(
        PaletteCase(47, ColorExpect(False, 2, 47, 0, 0, 0, 255, 0, 65535, 24415, 65535))
    )
    cases.append(
        PaletteCase(48, ColorExpect(False, 2, 48, 0, 0, 0, 255, 0, 65535, 34695, 65535))
    )
    cases.append(
        PaletteCase(49, ColorExpect(False, 2, 49, 0, 0, 0, 255, 0, 65535, 44975, 65535))
    )
    cases.append(
        PaletteCase(50, ColorExpect(False, 2, 50, 0, 0, 0, 255, 0, 65535, 55255, 65535))
    )
    cases.append(
        PaletteCase(51, ColorExpect(False, 2, 51, 0, 0, 0, 255, 0, 65535, 65535, 65535))
    )
    cases.append(
        PaletteCase(52, ColorExpect(False, 2, 52, 0, 0, 0, 255, 24415, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(53, ColorExpect(False, 2, 53, 0, 0, 0, 255, 24415, 0, 24415, 65535))
    )
    cases.append(
        PaletteCase(54, ColorExpect(False, 2, 54, 0, 0, 0, 255, 24415, 0, 34695, 65535))
    )
    cases.append(
        PaletteCase(55, ColorExpect(False, 2, 55, 0, 0, 0, 255, 24415, 0, 44975, 65535))
    )
    cases.append(
        PaletteCase(56, ColorExpect(False, 2, 56, 0, 0, 0, 255, 24415, 0, 55255, 65535))
    )
    cases.append(
        PaletteCase(57, ColorExpect(False, 2, 57, 0, 0, 0, 255, 24415, 0, 65535, 65535))
    )
    cases.append(
        PaletteCase(58, ColorExpect(False, 2, 58, 0, 0, 0, 255, 24415, 24415, 0, 65535))
    )
    cases.append(
        PaletteCase(
            59, ColorExpect(False, 2, 59, 0, 0, 0, 255, 24415, 24415, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            60, ColorExpect(False, 2, 60, 0, 0, 0, 255, 24415, 24415, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            61, ColorExpect(False, 2, 61, 0, 0, 0, 255, 24415, 24415, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            62, ColorExpect(False, 2, 62, 0, 0, 0, 255, 24415, 24415, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            63, ColorExpect(False, 2, 63, 0, 0, 0, 255, 24415, 24415, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(64, ColorExpect(False, 2, 64, 0, 0, 0, 255, 24415, 34695, 0, 65535))
    )
    cases.append(
        PaletteCase(
            65, ColorExpect(False, 2, 65, 0, 0, 0, 255, 24415, 34695, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            66, ColorExpect(False, 2, 66, 0, 0, 0, 255, 24415, 34695, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            67, ColorExpect(False, 2, 67, 0, 0, 0, 255, 24415, 34695, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            68, ColorExpect(False, 2, 68, 0, 0, 0, 255, 24415, 34695, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            69, ColorExpect(False, 2, 69, 0, 0, 0, 255, 24415, 34695, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(70, ColorExpect(False, 2, 70, 0, 0, 0, 255, 24415, 44975, 0, 65535))
    )
    cases.append(
        PaletteCase(
            71, ColorExpect(False, 2, 71, 0, 0, 0, 255, 24415, 44975, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            72, ColorExpect(False, 2, 72, 0, 0, 0, 255, 24415, 44975, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            73, ColorExpect(False, 2, 73, 0, 0, 0, 255, 24415, 44975, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            74, ColorExpect(False, 2, 74, 0, 0, 0, 255, 24415, 44975, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            75, ColorExpect(False, 2, 75, 0, 0, 0, 255, 24415, 44975, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(76, ColorExpect(False, 2, 76, 0, 0, 0, 255, 24415, 55255, 0, 65535))
    )
    cases.append(
        PaletteCase(
            77, ColorExpect(False, 2, 77, 0, 0, 0, 255, 24415, 55255, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            78, ColorExpect(False, 2, 78, 0, 0, 0, 255, 24415, 55255, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            79, ColorExpect(False, 2, 79, 0, 0, 0, 255, 24415, 55255, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            80, ColorExpect(False, 2, 80, 0, 0, 0, 255, 24415, 55255, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            81, ColorExpect(False, 2, 81, 0, 0, 0, 255, 24415, 55255, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(82, ColorExpect(False, 2, 82, 0, 0, 0, 255, 24415, 65535, 0, 65535))
    )
    cases.append(
        PaletteCase(
            83, ColorExpect(False, 2, 83, 0, 0, 0, 255, 24415, 65535, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            84, ColorExpect(False, 2, 84, 0, 0, 0, 255, 24415, 65535, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            85, ColorExpect(False, 2, 85, 0, 0, 0, 255, 24415, 65535, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            86, ColorExpect(False, 2, 86, 0, 0, 0, 255, 24415, 65535, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            87, ColorExpect(False, 2, 87, 0, 0, 0, 255, 24415, 65535, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(88, ColorExpect(False, 2, 88, 0, 0, 0, 255, 34695, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(89, ColorExpect(False, 2, 89, 0, 0, 0, 255, 34695, 0, 24415, 65535))
    )
    cases.append(
        PaletteCase(90, ColorExpect(False, 2, 90, 0, 0, 0, 255, 34695, 0, 34695, 65535))
    )
    cases.append(
        PaletteCase(91, ColorExpect(False, 2, 91, 0, 0, 0, 255, 34695, 0, 44975, 65535))
    )
    cases.append(
        PaletteCase(92, ColorExpect(False, 2, 92, 0, 0, 0, 255, 34695, 0, 55255, 65535))
    )
    cases.append(
        PaletteCase(93, ColorExpect(False, 2, 93, 0, 0, 0, 255, 34695, 0, 65535, 65535))
    )
    cases.append(
        PaletteCase(94, ColorExpect(False, 2, 94, 0, 0, 0, 255, 34695, 24415, 0, 65535))
    )
    cases.append(
        PaletteCase(
            95, ColorExpect(False, 2, 95, 0, 0, 0, 255, 34695, 24415, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            96, ColorExpect(False, 2, 96, 0, 0, 0, 255, 34695, 24415, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            97, ColorExpect(False, 2, 97, 0, 0, 0, 255, 34695, 24415, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            98, ColorExpect(False, 2, 98, 0, 0, 0, 255, 34695, 24415, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            99, ColorExpect(False, 2, 99, 0, 0, 0, 255, 34695, 24415, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            100, ColorExpect(False, 2, 100, 0, 0, 0, 255, 34695, 34695, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            101, ColorExpect(False, 2, 101, 0, 0, 0, 255, 34695, 34695, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            102, ColorExpect(False, 2, 102, 0, 0, 0, 255, 34695, 34695, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            103, ColorExpect(False, 2, 103, 0, 0, 0, 255, 34695, 34695, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            104, ColorExpect(False, 2, 104, 0, 0, 0, 255, 34695, 34695, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            105, ColorExpect(False, 2, 105, 0, 0, 0, 255, 34695, 34695, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            106, ColorExpect(False, 2, 106, 0, 0, 0, 255, 34695, 44975, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            107, ColorExpect(False, 2, 107, 0, 0, 0, 255, 34695, 44975, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            108, ColorExpect(False, 2, 108, 0, 0, 0, 255, 34695, 44975, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            109, ColorExpect(False, 2, 109, 0, 0, 0, 255, 34695, 44975, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            110, ColorExpect(False, 2, 110, 0, 0, 0, 255, 34695, 44975, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            111, ColorExpect(False, 2, 111, 0, 0, 0, 255, 34695, 44975, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            112, ColorExpect(False, 2, 112, 0, 0, 0, 255, 34695, 55255, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            113, ColorExpect(False, 2, 113, 0, 0, 0, 255, 34695, 55255, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            114, ColorExpect(False, 2, 114, 0, 0, 0, 255, 34695, 55255, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            115, ColorExpect(False, 2, 115, 0, 0, 0, 255, 34695, 55255, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            116, ColorExpect(False, 2, 116, 0, 0, 0, 255, 34695, 55255, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            117, ColorExpect(False, 2, 117, 0, 0, 0, 255, 34695, 55255, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            118, ColorExpect(False, 2, 118, 0, 0, 0, 255, 34695, 65535, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            119, ColorExpect(False, 2, 119, 0, 0, 0, 255, 34695, 65535, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            120, ColorExpect(False, 2, 120, 0, 0, 0, 255, 34695, 65535, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            121, ColorExpect(False, 2, 121, 0, 0, 0, 255, 34695, 65535, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            122, ColorExpect(False, 2, 122, 0, 0, 0, 255, 34695, 65535, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            123, ColorExpect(False, 2, 123, 0, 0, 0, 255, 34695, 65535, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(124, ColorExpect(False, 2, 124, 0, 0, 0, 255, 44975, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(
            125, ColorExpect(False, 2, 125, 0, 0, 0, 255, 44975, 0, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            126, ColorExpect(False, 2, 126, 0, 0, 0, 255, 44975, 0, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            127, ColorExpect(False, 2, 127, 0, 0, 0, 255, 44975, 0, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            128, ColorExpect(False, 2, 128, 0, 0, 0, 255, 44975, 0, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            129, ColorExpect(False, 2, 129, 0, 0, 0, 255, 44975, 0, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            130, ColorExpect(False, 2, 130, 0, 0, 0, 255, 44975, 24415, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            131, ColorExpect(False, 2, 131, 0, 0, 0, 255, 44975, 24415, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            132, ColorExpect(False, 2, 132, 0, 0, 0, 255, 44975, 24415, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            133, ColorExpect(False, 2, 133, 0, 0, 0, 255, 44975, 24415, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            134, ColorExpect(False, 2, 134, 0, 0, 0, 255, 44975, 24415, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            135, ColorExpect(False, 2, 135, 0, 0, 0, 255, 44975, 24415, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            136, ColorExpect(False, 2, 136, 0, 0, 0, 255, 44975, 34695, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            137, ColorExpect(False, 2, 137, 0, 0, 0, 255, 44975, 34695, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            138, ColorExpect(False, 2, 138, 0, 0, 0, 255, 44975, 34695, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            139, ColorExpect(False, 2, 139, 0, 0, 0, 255, 44975, 34695, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            140, ColorExpect(False, 2, 140, 0, 0, 0, 255, 44975, 34695, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            141, ColorExpect(False, 2, 141, 0, 0, 0, 255, 44975, 34695, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            142, ColorExpect(False, 2, 142, 0, 0, 0, 255, 44975, 44975, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            143, ColorExpect(False, 2, 143, 0, 0, 0, 255, 44975, 44975, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            144, ColorExpect(False, 2, 144, 0, 0, 0, 255, 44975, 44975, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            145, ColorExpect(False, 2, 145, 0, 0, 0, 255, 44975, 44975, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            146, ColorExpect(False, 2, 146, 0, 0, 0, 255, 44975, 44975, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            147, ColorExpect(False, 2, 147, 0, 0, 0, 255, 44975, 44975, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            148, ColorExpect(False, 2, 148, 0, 0, 0, 255, 44975, 55255, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            149, ColorExpect(False, 2, 149, 0, 0, 0, 255, 44975, 55255, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            150, ColorExpect(False, 2, 150, 0, 0, 0, 255, 44975, 55255, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            151, ColorExpect(False, 2, 151, 0, 0, 0, 255, 44975, 55255, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            152, ColorExpect(False, 2, 152, 0, 0, 0, 255, 44975, 55255, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            153, ColorExpect(False, 2, 153, 0, 0, 0, 255, 44975, 55255, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            154, ColorExpect(False, 2, 154, 0, 0, 0, 255, 44975, 65535, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            155, ColorExpect(False, 2, 155, 0, 0, 0, 255, 44975, 65535, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            156, ColorExpect(False, 2, 156, 0, 0, 0, 255, 44975, 65535, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            157, ColorExpect(False, 2, 157, 0, 0, 0, 255, 44975, 65535, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            158, ColorExpect(False, 2, 158, 0, 0, 0, 255, 44975, 65535, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            159, ColorExpect(False, 2, 159, 0, 0, 0, 255, 44975, 65535, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(160, ColorExpect(False, 2, 160, 0, 0, 0, 255, 55255, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(
            161, ColorExpect(False, 2, 161, 0, 0, 0, 255, 55255, 0, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            162, ColorExpect(False, 2, 162, 0, 0, 0, 255, 55255, 0, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            163, ColorExpect(False, 2, 163, 0, 0, 0, 255, 55255, 0, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            164, ColorExpect(False, 2, 164, 0, 0, 0, 255, 55255, 0, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            165, ColorExpect(False, 2, 165, 0, 0, 0, 255, 55255, 0, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            166, ColorExpect(False, 2, 166, 0, 0, 0, 255, 55255, 24415, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            167, ColorExpect(False, 2, 167, 0, 0, 0, 255, 55255, 24415, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            168, ColorExpect(False, 2, 168, 0, 0, 0, 255, 55255, 24415, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            169, ColorExpect(False, 2, 169, 0, 0, 0, 255, 55255, 24415, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            170, ColorExpect(False, 2, 170, 0, 0, 0, 255, 55255, 24415, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            171, ColorExpect(False, 2, 171, 0, 0, 0, 255, 55255, 24415, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            172, ColorExpect(False, 2, 172, 0, 0, 0, 255, 55255, 34695, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            173, ColorExpect(False, 2, 173, 0, 0, 0, 255, 55255, 34695, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            174, ColorExpect(False, 2, 174, 0, 0, 0, 255, 55255, 34695, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            175, ColorExpect(False, 2, 175, 0, 0, 0, 255, 55255, 34695, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            176, ColorExpect(False, 2, 176, 0, 0, 0, 255, 55255, 34695, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            177, ColorExpect(False, 2, 177, 0, 0, 0, 255, 55255, 34695, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            178, ColorExpect(False, 2, 178, 0, 0, 0, 255, 55255, 44975, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            179, ColorExpect(False, 2, 179, 0, 0, 0, 255, 55255, 44975, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            180, ColorExpect(False, 2, 180, 0, 0, 0, 255, 55255, 44975, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            181, ColorExpect(False, 2, 181, 0, 0, 0, 255, 55255, 44975, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            182, ColorExpect(False, 2, 182, 0, 0, 0, 255, 55255, 44975, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            183, ColorExpect(False, 2, 183, 0, 0, 0, 255, 55255, 44975, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            184, ColorExpect(False, 2, 184, 0, 0, 0, 255, 55255, 55255, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            185, ColorExpect(False, 2, 185, 0, 0, 0, 255, 55255, 55255, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            186, ColorExpect(False, 2, 186, 0, 0, 0, 255, 55255, 55255, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            187, ColorExpect(False, 2, 187, 0, 0, 0, 255, 55255, 55255, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            188, ColorExpect(False, 2, 188, 0, 0, 0, 255, 55255, 55255, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            189, ColorExpect(False, 2, 189, 0, 0, 0, 255, 55255, 55255, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            190, ColorExpect(False, 2, 190, 0, 0, 0, 255, 55255, 65535, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            191, ColorExpect(False, 2, 191, 0, 0, 0, 255, 55255, 65535, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            192, ColorExpect(False, 2, 192, 0, 0, 0, 255, 55255, 65535, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            193, ColorExpect(False, 2, 193, 0, 0, 0, 255, 55255, 65535, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            194, ColorExpect(False, 2, 194, 0, 0, 0, 255, 55255, 65535, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            195, ColorExpect(False, 2, 195, 0, 0, 0, 255, 55255, 65535, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(196, ColorExpect(False, 2, 196, 0, 0, 0, 255, 65535, 0, 0, 65535))
    )
    cases.append(
        PaletteCase(
            197, ColorExpect(False, 2, 197, 0, 0, 0, 255, 65535, 0, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            198, ColorExpect(False, 2, 198, 0, 0, 0, 255, 65535, 0, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            199, ColorExpect(False, 2, 199, 0, 0, 0, 255, 65535, 0, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            200, ColorExpect(False, 2, 200, 0, 0, 0, 255, 65535, 0, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            201, ColorExpect(False, 2, 201, 0, 0, 0, 255, 65535, 0, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            202, ColorExpect(False, 2, 202, 0, 0, 0, 255, 65535, 24415, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            203, ColorExpect(False, 2, 203, 0, 0, 0, 255, 65535, 24415, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            204, ColorExpect(False, 2, 204, 0, 0, 0, 255, 65535, 24415, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            205, ColorExpect(False, 2, 205, 0, 0, 0, 255, 65535, 24415, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            206, ColorExpect(False, 2, 206, 0, 0, 0, 255, 65535, 24415, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            207, ColorExpect(False, 2, 207, 0, 0, 0, 255, 65535, 24415, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            208, ColorExpect(False, 2, 208, 0, 0, 0, 255, 65535, 34695, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            209, ColorExpect(False, 2, 209, 0, 0, 0, 255, 65535, 34695, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            210, ColorExpect(False, 2, 210, 0, 0, 0, 255, 65535, 34695, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            211, ColorExpect(False, 2, 211, 0, 0, 0, 255, 65535, 34695, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            212, ColorExpect(False, 2, 212, 0, 0, 0, 255, 65535, 34695, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            213, ColorExpect(False, 2, 213, 0, 0, 0, 255, 65535, 34695, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            214, ColorExpect(False, 2, 214, 0, 0, 0, 255, 65535, 44975, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            215, ColorExpect(False, 2, 215, 0, 0, 0, 255, 65535, 44975, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            216, ColorExpect(False, 2, 216, 0, 0, 0, 255, 65535, 44975, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            217, ColorExpect(False, 2, 217, 0, 0, 0, 255, 65535, 44975, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            218, ColorExpect(False, 2, 218, 0, 0, 0, 255, 65535, 44975, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            219, ColorExpect(False, 2, 219, 0, 0, 0, 255, 65535, 44975, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            220, ColorExpect(False, 2, 220, 0, 0, 0, 255, 65535, 55255, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            221, ColorExpect(False, 2, 221, 0, 0, 0, 255, 65535, 55255, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            222, ColorExpect(False, 2, 222, 0, 0, 0, 255, 65535, 55255, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            223, ColorExpect(False, 2, 223, 0, 0, 0, 255, 65535, 55255, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            224, ColorExpect(False, 2, 224, 0, 0, 0, 255, 65535, 55255, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            225, ColorExpect(False, 2, 225, 0, 0, 0, 255, 65535, 55255, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            226, ColorExpect(False, 2, 226, 0, 0, 0, 255, 65535, 65535, 0, 65535)
        )
    )
    cases.append(
        PaletteCase(
            227, ColorExpect(False, 2, 227, 0, 0, 0, 255, 65535, 65535, 24415, 65535)
        )
    )
    cases.append(
        PaletteCase(
            228, ColorExpect(False, 2, 228, 0, 0, 0, 255, 65535, 65535, 34695, 65535)
        )
    )
    cases.append(
        PaletteCase(
            229, ColorExpect(False, 2, 229, 0, 0, 0, 255, 65535, 65535, 44975, 65535)
        )
    )
    cases.append(
        PaletteCase(
            230, ColorExpect(False, 2, 230, 0, 0, 0, 255, 65535, 65535, 55255, 65535)
        )
    )
    cases.append(
        PaletteCase(
            231, ColorExpect(False, 2, 231, 0, 0, 0, 255, 65535, 65535, 65535, 65535)
        )
    )
    cases.append(
        PaletteCase(
            232, ColorExpect(False, 2, 232, 0, 0, 0, 255, 2056, 2056, 2056, 65535)
        )
    )
    cases.append(
        PaletteCase(
            233, ColorExpect(False, 2, 233, 0, 0, 0, 255, 4626, 4626, 4626, 65535)
        )
    )
    cases.append(
        PaletteCase(
            234, ColorExpect(False, 2, 234, 0, 0, 0, 255, 7196, 7196, 7196, 65535)
        )
    )
    cases.append(
        PaletteCase(
            235, ColorExpect(False, 2, 235, 0, 0, 0, 255, 9766, 9766, 9766, 65535)
        )
    )
    cases.append(
        PaletteCase(
            236, ColorExpect(False, 2, 236, 0, 0, 0, 255, 12336, 12336, 12336, 65535)
        )
    )
    cases.append(
        PaletteCase(
            237, ColorExpect(False, 2, 237, 0, 0, 0, 255, 14906, 14906, 14906, 65535)
        )
    )
    cases.append(
        PaletteCase(
            238, ColorExpect(False, 2, 238, 0, 0, 0, 255, 17476, 17476, 17476, 65535)
        )
    )
    cases.append(
        PaletteCase(
            239, ColorExpect(False, 2, 239, 0, 0, 0, 255, 20046, 20046, 20046, 65535)
        )
    )
    cases.append(
        PaletteCase(
            240, ColorExpect(False, 2, 240, 0, 0, 0, 255, 22616, 22616, 22616, 65535)
        )
    )
    cases.append(
        PaletteCase(
            241, ColorExpect(False, 2, 241, 0, 0, 0, 255, 25186, 25186, 25186, 65535)
        )
    )
    cases.append(
        PaletteCase(
            242, ColorExpect(False, 2, 242, 0, 0, 0, 255, 27756, 27756, 27756, 65535)
        )
    )
    cases.append(
        PaletteCase(
            243, ColorExpect(False, 2, 243, 0, 0, 0, 255, 30326, 30326, 30326, 65535)
        )
    )
    cases.append(
        PaletteCase(
            244, ColorExpect(False, 2, 244, 0, 0, 0, 255, 32896, 32896, 32896, 65535)
        )
    )
    cases.append(
        PaletteCase(
            245, ColorExpect(False, 2, 245, 0, 0, 0, 255, 35466, 35466, 35466, 65535)
        )
    )
    cases.append(
        PaletteCase(
            246, ColorExpect(False, 2, 246, 0, 0, 0, 255, 38036, 38036, 38036, 65535)
        )
    )
    cases.append(
        PaletteCase(
            247, ColorExpect(False, 2, 247, 0, 0, 0, 255, 40606, 40606, 40606, 65535)
        )
    )
    cases.append(
        PaletteCase(
            248, ColorExpect(False, 2, 248, 0, 0, 0, 255, 43176, 43176, 43176, 65535)
        )
    )
    cases.append(
        PaletteCase(
            249, ColorExpect(False, 2, 249, 0, 0, 0, 255, 45746, 45746, 45746, 65535)
        )
    )
    cases.append(
        PaletteCase(
            250, ColorExpect(False, 2, 250, 0, 0, 0, 255, 48316, 48316, 48316, 65535)
        )
    )
    cases.append(
        PaletteCase(
            251, ColorExpect(False, 2, 251, 0, 0, 0, 255, 50886, 50886, 50886, 65535)
        )
    )
    cases.append(
        PaletteCase(
            252, ColorExpect(False, 2, 252, 0, 0, 0, 255, 53456, 53456, 53456, 65535)
        )
    )
    cases.append(
        PaletteCase(
            253, ColorExpect(False, 2, 253, 0, 0, 0, 255, 56026, 56026, 56026, 65535)
        )
    )
    cases.append(
        PaletteCase(
            254, ColorExpect(False, 2, 254, 0, 0, 0, 255, 58596, 58596, 58596, 65535)
        )
    )
    cases.append(
        PaletteCase(
            255, ColorExpect(False, 2, 255, 0, 0, 0, 255, 61166, 61166, 61166, 65535)
        )
    )
    return cases^


def rgbcolor_cases() raises -> List[RgbColorCase]:
    var cases = List[RgbColorCase]()
    cases.append(
        RgbColorCase(0, 0, 0, ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        RgbColorCase(
            255,
            255,
            255,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        RgbColorCase(
            1, 2, 3, ColorExpect(False, 3, 0, 1, 2, 3, 255, 257, 514, 771, 65535)
        )
    )
    cases.append(
        RgbColorCase(
            128,
            64,
            32,
            ColorExpect(False, 3, 0, 128, 64, 32, 255, 32896, 16448, 8224, 65535),
        )
    )
    cases.append(
        RgbColorCase(
            255, 0, 0, ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535)
        )
    )
    cases.append(
        RgbColorCase(
            18,
            52,
            86,
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    return cases^


def alpha_cases() raises -> List[UtilCase]:
    var cases = List[UtilCase]()
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            -0.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.25,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.75,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            1.0,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            1.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 255, 0, 0, 63, 65535, 0, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 127, 65535, 0, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 0, 0, 191, 65535, 0, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 255, 0, 0, 0, 65535, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 255, 0, 0, 0, 65535, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 255, 0, 63, 0, 65535, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 255, 0, 127, 0, 65535, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 255, 0, 191, 0, 65535, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 0, 0, 0, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 0, 0, 0, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 255, 63, 0, 0, 65535, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 127, 0, 0, 65535, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 255, 191, 0, 0, 65535, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 0, 65535, 65535, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 0, 65535, 65535, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 255, 255, 255, 63, 65535, 65535, 65535, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 127, 65535, 65535, 65535, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 255, 255, 191, 65535, 65535, 65535, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 0, 63, 0, 0, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 127, 0, 0, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 0, 191, 0, 0, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 128, 128, 0, 32896, 32896, 32896, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 128, 128, 0, 32896, 32896, 32896, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.25,
            ColorExpect(False, 3, 0, 128, 128, 128, 63, 32896, 32896, 32896, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.5,
            ColorExpect(False, 3, 0, 128, 128, 128, 127, 32896, 32896, 32896, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.75,
            ColorExpect(False, 3, 0, 128, 128, 128, 191, 32896, 32896, 32896, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            1.0,
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            1.5,
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 0, 32896, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 0, 32896, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 128, 0, 0, 63, 32896, 0, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 127, 32896, 0, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 128, 0, 0, 191, 32896, 0, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 128, 0, 0, 0, 32896, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 128, 0, 0, 0, 32896, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 128, 63, 0, 0, 32896, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 128, 127, 0, 0, 32896, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 128, 191, 0, 0, 32896, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 128, 255, 0, 0, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 128, 255, 0, 0, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 128, 0, 0, 65535, 32896, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 128, 0, 0, 65535, 32896, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 255, 128, 0, 63, 65535, 32896, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 128, 0, 127, 65535, 32896, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 128, 0, 191, 65535, 32896, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 128, 0, 255, 65535, 32896, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 128, 0, 255, 65535, 32896, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 255, 0, 32896, 0, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 255, 0, 32896, 0, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 128, 0, 255, 63, 32896, 0, 65535, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 128, 0, 255, 127, 32896, 0, 65535, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 128, 0, 255, 191, 32896, 0, 65535, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 128, 0, 255, 255, 32896, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 128, 0, 255, 255, 32896, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            -0.5,
            ColorExpect(False, 3, 0, 18, 52, 86, 0, 4626, 13364, 22102, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.0,
            ColorExpect(False, 3, 0, 18, 52, 86, 0, 4626, 13364, 22102, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.25,
            ColorExpect(False, 3, 0, 18, 52, 86, 63, 4626, 13364, 22102, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.5,
            ColorExpect(False, 3, 0, 18, 52, 86, 127, 4626, 13364, 22102, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.75,
            ColorExpect(False, 3, 0, 18, 52, 86, 191, 4626, 13364, 22102, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            1.0,
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            1.5,
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 255, 0, 0, 63, 65535, 0, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 127, 65535, 0, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 255, 0, 0, 191, 65535, 0, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 0, 0, 0, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 0, 0, 0, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 255, 63, 0, 0, 65535, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 127, 0, 0, 65535, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 255, 191, 0, 0, 65535, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 0, 63, 0, 0, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 127, 0, 0, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 0, 191, 0, 0, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            -0.5,
            ColorExpect(False, 3, 0, 10, 200, 30, 0, 2570, 51400, 7710, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.0,
            ColorExpect(False, 3, 0, 10, 200, 30, 0, 2570, 51400, 7710, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.25,
            ColorExpect(False, 3, 0, 10, 200, 30, 63, 2570, 51400, 7710, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.5,
            ColorExpect(False, 3, 0, 10, 200, 30, 127, 2570, 51400, 7710, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.75,
            ColorExpect(False, 3, 0, 10, 200, 30, 191, 2570, 51400, 7710, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            1.0,
            ColorExpect(False, 3, 0, 10, 200, 30, 255, 2570, 51400, 7710, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            1.5,
            ColorExpect(False, 3, 0, 10, 200, 30, 255, 2570, 51400, 7710, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 255, 0, 0, 63, 65535, 0, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 127, 65535, 0, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 255, 0, 0, 191, 65535, 0, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 0, 32896, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 0, 32896, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.25,
            ColorExpect(False, 3, 0, 128, 0, 0, 63, 32896, 0, 0, 16191),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 127, 32896, 0, 0, 32639),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.75,
            ColorExpect(False, 3, 0, 128, 0, 0, 191, 32896, 0, 0, 49087),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            1.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            1.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    return cases^


def darken_cases() raises -> List[UtilCase]:
    var cases = List[UtilCase]()
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            -0.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.25,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.75,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            1.0,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            1.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 191, 0, 0, 255, 49087, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 127, 0, 0, 255, 32639, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 63, 0, 0, 255, 16191, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 191, 0, 255, 0, 49087, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 127, 0, 255, 0, 32639, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 63, 0, 255, 0, 16191, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 191, 255, 0, 0, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 127, 255, 0, 0, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 63, 255, 0, 0, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 191, 191, 191, 255, 49087, 49087, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 127, 127, 127, 255, 32639, 32639, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 63, 63, 63, 255, 16191, 16191, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.25,
            ColorExpect(False, 3, 0, 96, 96, 96, 255, 24672, 24672, 24672, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.5,
            ColorExpect(False, 3, 0, 64, 64, 64, 255, 16448, 16448, 16448, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.75,
            ColorExpect(False, 3, 0, 32, 32, 32, 255, 8224, 8224, 8224, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 96, 0, 0, 255, 24672, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 64, 0, 0, 255, 16448, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 32, 0, 0, 255, 8224, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 128, 255, 0, 0, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 128, 255, 0, 0, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 96, 255, 0, 0, 24672, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 64, 255, 0, 0, 16448, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 32, 255, 0, 0, 8224, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 128, 0, 255, 65535, 32896, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 128, 0, 255, 65535, 32896, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 191, 96, 0, 255, 49087, 24672, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 127, 64, 0, 255, 32639, 16448, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 63, 32, 0, 255, 16191, 8224, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 255, 255, 32896, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 255, 255, 32896, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 96, 0, 191, 255, 24672, 0, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 64, 0, 127, 255, 16448, 0, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 32, 0, 63, 255, 8224, 0, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            -0.5,
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.0,
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.25,
            ColorExpect(False, 3, 0, 13, 39, 64, 255, 3341, 10023, 16448, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.5,
            ColorExpect(False, 3, 0, 9, 26, 43, 255, 2313, 6682, 11051, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.75,
            ColorExpect(False, 3, 0, 4, 13, 21, 255, 1028, 3341, 5397, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 191, 0, 0, 255, 49087, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 127, 0, 0, 255, 32639, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 63, 0, 0, 255, 16191, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 191, 255, 0, 0, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 127, 255, 0, 0, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 63, 255, 0, 0, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            -0.5,
            ColorExpect(False, 3, 0, 10, 200, 30, 255, 2570, 51400, 7710, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.0,
            ColorExpect(False, 3, 0, 10, 200, 30, 255, 2570, 51400, 7710, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.25,
            ColorExpect(False, 3, 0, 7, 150, 22, 255, 1799, 38550, 5654, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.5,
            ColorExpect(False, 3, 0, 5, 100, 15, 255, 1285, 25700, 3855, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.75,
            ColorExpect(False, 3, 0, 2, 50, 7, 255, 514, 12850, 1799, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 191, 0, 0, 0, 49087, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 127, 0, 0, 0, 32639, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 63, 0, 0, 0, 16191, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 128, 32896, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 128, 32896, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.25,
            ColorExpect(False, 3, 0, 96, 0, 0, 128, 24672, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.5,
            ColorExpect(False, 3, 0, 64, 0, 0, 128, 16448, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.75,
            ColorExpect(False, 3, 0, 32, 0, 0, 128, 8224, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            1.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 128, 0, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            1.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 128, 0, 0, 0, 32896),
        )
    )
    return cases^


def lighten_cases() raises -> List[UtilCase]:
    var cases = List[UtilCase]()
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            -0.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.25,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.75,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            1.0,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            1.5,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 255, 63, 63, 255, 65535, 16191, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 127, 127, 255, 65535, 32639, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 191, 191, 255, 65535, 49087, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 255, 0, 255, 0, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 63, 255, 63, 255, 16191, 65535, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 127, 255, 127, 255, 32639, 65535, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 191, 255, 191, 255, 49087, 65535, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 63, 63, 255, 255, 16191, 16191, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 127, 127, 255, 255, 32639, 32639, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 191, 191, 255, 255, 49087, 49087, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 63, 63, 63, 255, 16191, 16191, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 127, 127, 127, 255, 32639, 32639, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 191, 191, 191, 255, 49087, 49087, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.25,
            ColorExpect(False, 3, 0, 191, 191, 191, 255, 49087, 49087, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 255, 32896, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 191, 63, 63, 255, 49087, 16191, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 127, 127, 255, 65535, 32639, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 191, 191, 255, 65535, 49087, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 128, 255, 0, 0, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 128, 255, 0, 0, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.25,
            ColorExpect(False, 3, 0, 63, 63, 191, 255, 16191, 16191, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.5,
            ColorExpect(False, 3, 0, 127, 127, 255, 255, 32639, 32639, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.75,
            ColorExpect(False, 3, 0, 191, 191, 255, 255, 49087, 49087, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            -0.5,
            ColorExpect(False, 3, 0, 255, 128, 0, 255, 65535, 32896, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 128, 0, 255, 65535, 32896, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.25,
            ColorExpect(False, 3, 0, 255, 191, 63, 255, 65535, 49087, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 255, 127, 255, 65535, 65535, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 255, 191, 255, 65535, 65535, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 255, 255, 32896, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 255, 255, 32896, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.25,
            ColorExpect(False, 3, 0, 191, 63, 255, 255, 49087, 16191, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.5,
            ColorExpect(False, 3, 0, 255, 127, 255, 255, 65535, 32639, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.75,
            ColorExpect(False, 3, 0, 255, 191, 255, 255, 65535, 49087, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            -0.5,
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.0,
            ColorExpect(False, 3, 0, 18, 52, 86, 255, 4626, 13364, 22102, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.25,
            ColorExpect(False, 3, 0, 81, 115, 149, 255, 20817, 29555, 38293, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.5,
            ColorExpect(False, 3, 0, 145, 179, 213, 255, 37265, 46003, 54741, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.75,
            ColorExpect(False, 3, 0, 209, 243, 255, 255, 53713, 62451, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 255, 63, 63, 255, 65535, 16191, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 255, 127, 127, 255, 65535, 32639, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 255, 191, 191, 255, 65535, 49087, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 255, 255, 0, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 63, 63, 255, 255, 16191, 16191, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 127, 127, 255, 255, 32639, 32639, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 191, 191, 255, 255, 49087, 49087, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 63, 63, 63, 255, 16191, 16191, 16191, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 127, 127, 127, 255, 32639, 32639, 32639, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 191, 191, 191, 255, 49087, 49087, 49087, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            -0.5,
            ColorExpect(False, 3, 0, 10, 200, 30, 255, 2570, 51400, 7710, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.0,
            ColorExpect(False, 3, 0, 10, 200, 30, 255, 2570, 51400, 7710, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.25,
            ColorExpect(False, 3, 0, 73, 255, 93, 255, 18761, 65535, 23901, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.5,
            ColorExpect(False, 3, 0, 137, 255, 157, 255, 35209, 65535, 40349, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.75,
            ColorExpect(False, 3, 0, 201, 255, 221, 255, 51657, 65535, 56797, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            -0.5,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 0, 0, 65535, 0, 0, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.25,
            ColorExpect(False, 3, 0, 255, 63, 63, 0, 65535, 16191, 16191, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.5,
            ColorExpect(False, 3, 0, 255, 127, 127, 0, 65535, 32639, 32639, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.75,
            ColorExpect(False, 3, 0, 255, 191, 191, 0, 65535, 49087, 49087, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 0, 65535, 65535, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 0, 65535, 65535, 65535, 0),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            -0.5,
            ColorExpect(False, 3, 0, 128, 0, 0, 128, 32896, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.0,
            ColorExpect(False, 3, 0, 128, 0, 0, 128, 32896, 0, 0, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.25,
            ColorExpect(False, 3, 0, 191, 63, 63, 128, 49087, 16191, 16191, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.5,
            ColorExpect(False, 3, 0, 255, 127, 127, 128, 65535, 32639, 32639, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.75,
            ColorExpect(False, 3, 0, 255, 191, 191, 128, 65535, 49087, 49087, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            1.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 128, 65535, 65535, 65535, 32896),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            1.5,
            ColorExpect(False, 3, 0, 255, 255, 255, 128, 65535, 65535, 65535, 32896),
        )
    )
    return cases^


def complementary_cases() raises -> List[UtilCase]:
    var cases = List[UtilCase]()
    cases.append(
        UtilCase(
            ColorInput(0, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(True, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 255, 255, 255, 0, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 255, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 0, 255, 255, 65535, 0, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 255, 0, 255, 65535, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 255, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 128, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 128, 128, 255, 32896, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 128, 128, 255, 0, 32896, 32896, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 0, 0, 128, 255),
            0.0,
            ColorExpect(False, 3, 0, 128, 128, 0, 255, 32896, 32896, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 128, 0, 255),
            0.0,
            ColorExpect(False, 3, 0, 0, 127, 255, 255, 0, 32639, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 255, 255),
            0.0,
            ColorExpect(False, 3, 0, 127, 255, 0, 255, 32639, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 18, 52, 86, 255),
            0.0,
            ColorExpect(False, 3, 0, 86, 52, 18, 255, 22102, 13364, 4626, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "9", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 255, 255, 255, 0, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(1, "21", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 255, 255, 0, 255, 65535, 65535, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(3, "", 0, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 10, 200, 30, 255),
            0.0,
            ColorExpect(False, 3, 0, 200, 10, 180, 255, 51400, 2570, 46260, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 255, 0, 0, 0),
            0.0,
            ColorExpect(False, 3, 0, 0, 255, 255, 255, 0, 65535, 65535, 65535),
        )
    )
    cases.append(
        UtilCase(
            ColorInput(2, "", 128, 0, 0, 128),
            0.0,
            ColorExpect(False, 3, 0, 0, 255, 255, 255, 0, 65535, 65535, 65535),
        )
    )
    return cases^


def is_dark_cases() raises -> List[IsDarkCase]:
    var cases = List[IsDarkCase]()
    cases.append(IsDarkCase("#000000", True))
    cases.append(IsDarkCase("#FFFFFF", False))
    cases.append(IsDarkCase("#0000FF", True))
    cases.append(IsDarkCase("#00FF00", False))
    cases.append(IsDarkCase("#FF0000", False))
    cases.append(IsDarkCase("#808080", False))
    cases.append(IsDarkCase("#767676", True))
    cases.append(IsDarkCase("#777777", False))
    cases.append(IsDarkCase("#002B36", True))
    cases.append(IsDarkCase("#FDF6E3", False))
    cases.append(IsDarkCase("#282A36", True))
    cases.append(IsDarkCase("#222222", True))
    cases.append(IsDarkCase("#f7f1ff", False))
    cases.append(IsDarkCase("0", True))
    cases.append(IsDarkCase("15", False))
    cases.append(IsDarkCase("21", True))
    cases.append(IsDarkCase("234", True))
    cases.append(IsDarkCase("255", False))
    return cases^


def light_dark_cases() raises -> List[LightDarkCase]:
    var cases = List[LightDarkCase]()
    cases.append(
        LightDarkCase(
            False,
            ColorExpect(False, 3, 0, 255, 255, 255, 255, 65535, 65535, 65535, 65535),
        )
    )
    cases.append(
        LightDarkCase(True, ColorExpect(False, 3, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    return cases^


def complete_cases() raises -> List[CompleteCase]:
    var cases = List[CompleteCase]()
    cases.append(
        CompleteCase(4, ColorExpect(False, 3, 0, 255, 0, 0, 255, 65535, 0, 0, 65535))
    )
    cases.append(
        CompleteCase(3, ColorExpect(False, 2, 124, 0, 0, 0, 255, 44975, 0, 0, 65535))
    )
    cases.append(
        CompleteCase(2, ColorExpect(False, 1, 1, 0, 0, 0, 255, 32896, 0, 0, 65535))
    )
    cases.append(
        CompleteCase(1, ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        CompleteCase(0, ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    cases.append(
        CompleteCase(5, ColorExpect(False, 0, 0, 0, 0, 0, 255, 0, 0, 0, 65535))
    )
    return cases^


def blend1d_cases() raises -> List[Blend1Case]:
    var cases = List[Blend1Case]()
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0), BlendCell(False, 0, 0, 255)]),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 241, 0, 59),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 130, 0, 215),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 246, 0, 45),
                    BlendCell(False, 235, 0, 73),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 210, 0, 124),
                    BlendCell(False, 193, 0, 149),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 147, 0, 201),
                    BlendCell(False, 109, 0, 228),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 250, 0, 32),
                    BlendCell(False, 244, 0, 51),
                    BlendCell(False, 237, 0, 68),
                    BlendCell(False, 231, 0, 83),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 215, 0, 114),
                    BlendCell(False, 207, 0, 129),
                    BlendCell(False, 197, 0, 144),
                    BlendCell(False, 186, 0, 160),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 159, 0, 191),
                    BlendCell(False, 141, 0, 207),
                    BlendCell(False, 118, 0, 223),
                    BlendCell(False, 86, 0, 239),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0), BlendCell(False, 0, 255, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 201, 171, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 138, 0),
                    BlendCell(False, 171, 201, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 125, 147, 166),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 233, 118, 0),
                    BlendCell(False, 201, 171, 0),
                    BlendCell(False, 152, 215, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 111, 202, 114),
                    BlendCell(False, 125, 147, 166),
                    BlendCell(False, 108, 91, 212),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 243, 89, 0),
                    BlendCell(False, 229, 127, 0),
                    BlendCell(False, 211, 157, 0),
                    BlendCell(False, 189, 184, 0),
                    BlendCell(False, 161, 209, 0),
                    BlendCell(False, 119, 233, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 91, 225, 85),
                    BlendCell(False, 115, 194, 122),
                    BlendCell(False, 125, 163, 152),
                    BlendCell(False, 124, 132, 180),
                    BlendCell(False, 113, 99, 205),
                    BlendCell(False, 88, 63, 231),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 0, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [BlendCell(False, 0, 0, 0), BlendCell(False, 255, 255, 255)]
            ),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 0, 0),
                    BlendCell(False, 119, 119, 119),
                    BlendCell(False, 255, 255, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 0, 0),
                    BlendCell(False, 78, 78, 78),
                    BlendCell(False, 162, 162, 162),
                    BlendCell(False, 255, 255, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 0, 0),
                    BlendCell(False, 59, 59, 59),
                    BlendCell(False, 119, 119, 119),
                    BlendCell(False, 185, 185, 185),
                    BlendCell(False, 255, 255, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 0, 0),
                    BlendCell(False, 41, 41, 41),
                    BlendCell(False, 78, 78, 78),
                    BlendCell(False, 119, 119, 119),
                    BlendCell(False, 162, 162, 162),
                    BlendCell(False, 208, 208, 208),
                    BlendCell(False, 255, 255, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 0, 0),
                    BlendCell(False, 29, 29, 29),
                    BlendCell(False, 53, 53, 53),
                    BlendCell(False, 78, 78, 78),
                    BlendCell(False, 105, 105, 105),
                    BlendCell(False, 133, 133, 133),
                    BlendCell(False, 162, 162, 162),
                    BlendCell(False, 192, 192, 192),
                    BlendCell(False, 224, 224, 224),
                    BlendCell(False, 255, 255, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [
                    BlendStop(1, "#000000", 0, 0, 0, 0),
                    BlendStop(1, "#FFFFFF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 0, 0),
                    BlendCell(False, 20, 20, 20),
                    BlendCell(False, 34, 34, 34),
                    BlendCell(False, 48, 48, 48),
                    BlendCell(False, 63, 63, 63),
                    BlendCell(False, 78, 78, 78),
                    BlendCell(False, 94, 94, 94),
                    BlendCell(False, 111, 111, 111),
                    BlendCell(False, 127, 127, 127),
                    BlendCell(False, 145, 145, 145),
                    BlendCell(False, 162, 162, 162),
                    BlendCell(False, 180, 180, 180),
                    BlendCell(False, 199, 199, 199),
                    BlendCell(False, 217, 217, 217),
                    BlendCell(False, 236, 236, 236),
                    BlendCell(False, 255, 255, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0), BlendCell(True, 0, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(True, 0, 0, 0),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 241, 0, 59),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 130, 0, 215),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 246, 0, 45),
                    BlendCell(False, 235, 0, 73),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 210, 0, 124),
                    BlendCell(False, 193, 0, 149),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 147, 0, 201),
                    BlendCell(False, 109, 0, 228),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 250, 0, 32),
                    BlendCell(False, 244, 0, 51),
                    BlendCell(False, 237, 0, 68),
                    BlendCell(False, 231, 0, 83),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 215, 0, 114),
                    BlendCell(False, 207, 0, 129),
                    BlendCell(False, 197, 0, 144),
                    BlendCell(False, 186, 0, 160),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 159, 0, 191),
                    BlendCell(False, 141, 0, 207),
                    BlendCell(False, 118, 0, 223),
                    BlendCell(False, 86, 0, 239),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(True, 0, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(True, 0, 0, 0), BlendCell(True, 0, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [BlendCell(False, 255, 170, 0), BlendCell(False, 255, 170, 0)]
            ),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(True, 0, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(True, 0, 0, 0), BlendCell(False, 0, 255, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(1, "#00FF00", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 252, 97, 141)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [BlendCell(False, 252, 97, 141), BlendCell(False, 253, 147, 83)]
            ),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 252, 97, 141),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 252, 229, 102),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 252, 97, 141),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 123, 216, 143),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 252, 97, 141),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 123, 216, 143),
                    BlendCell(False, 90, 212, 230),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 252, 97, 141),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 123, 216, 143),
                    BlendCell(False, 90, 212, 230),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 252, 97, 141),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 123, 216, 143),
                    BlendCell(False, 123, 216, 143),
                    BlendCell(False, 90, 212, 230),
                    BlendCell(False, 90, 212, 230),
                    BlendCell(False, 148, 138, 227),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [
                    BlendStop(1, "#fc618d", 0, 0, 0, 0),
                    BlendStop(1, "#fd9353", 0, 0, 0, 0),
                    BlendStop(1, "#fce566", 0, 0, 0, 0),
                    BlendStop(1, "#7bd88f", 0, 0, 0, 0),
                    BlendStop(1, "#5ad4e6", 0, 0, 0, 0),
                    BlendStop(1, "#948ae3", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 252, 97, 141),
                    BlendCell(False, 254, 115, 123),
                    BlendCell(False, 254, 132, 104),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 253, 147, 83),
                    BlendCell(False, 255, 189, 92),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 252, 229, 102),
                    BlendCell(False, 195, 224, 124),
                    BlendCell(False, 123, 216, 143),
                    BlendCell(False, 123, 216, 143),
                    BlendCell(False, 113, 214, 187),
                    BlendCell(False, 90, 212, 230),
                    BlendCell(False, 90, 212, 230),
                    BlendCell(False, 128, 176, 229),
                    BlendCell(False, 148, 138, 227),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0), BlendCell(False, 0, 0, 255)]),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 241, 0, 59),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 130, 0, 215),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 246, 0, 45),
                    BlendCell(False, 235, 0, 73),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 210, 0, 124),
                    BlendCell(False, 193, 0, 149),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 147, 0, 201),
                    BlendCell(False, 109, 0, 228),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [BlendStop(1, "9", 0, 0, 0, 0), BlendStop(1, "21", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 250, 0, 32),
                    BlendCell(False, 244, 0, 51),
                    BlendCell(False, 237, 0, 68),
                    BlendCell(False, 231, 0, 83),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 215, 0, 114),
                    BlendCell(False, 207, 0, 129),
                    BlendCell(False, 197, 0, 144),
                    BlendCell(False, 186, 0, 160),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 159, 0, 191),
                    BlendCell(False, 141, 0, 207),
                    BlendCell(False, 118, 0, 223),
                    BlendCell(False, 86, 0, 239),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            -1,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            0,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend1Case(
            1,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend1Case(
            2,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0), BlendCell(False, 0, 0, 255)]),
        )
    )
    cases.append(
        Blend1Case(
            3,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            4,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            5,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            7,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 241, 0, 59),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 130, 0, 215),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            10,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 246, 0, 45),
                    BlendCell(False, 235, 0, 73),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 210, 0, 124),
                    BlendCell(False, 193, 0, 149),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 147, 0, 201),
                    BlendCell(False, 109, 0, 228),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    cases.append(
        Blend1Case(
            16,
            List[BlendStop](
                [BlendStop(2, "", 255, 0, 0, 0), BlendStop(1, "#0000FF", 0, 0, 0, 0)]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 250, 0, 32),
                    BlendCell(False, 244, 0, 51),
                    BlendCell(False, 237, 0, 68),
                    BlendCell(False, 231, 0, 83),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 215, 0, 114),
                    BlendCell(False, 207, 0, 129),
                    BlendCell(False, 197, 0, 144),
                    BlendCell(False, 186, 0, 160),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 159, 0, 191),
                    BlendCell(False, 141, 0, 207),
                    BlendCell(False, 118, 0, 223),
                    BlendCell(False, 86, 0, 239),
                    BlendCell(False, 0, 0, 255),
                ]
            ),
        )
    )
    return cases^


def blend2d_cases() raises -> List[Blend2Case]:
    var cases = List[Blend2Case]()
    cases.append(
        Blend2Case(
            2,
            2,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 122, 0, 221),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 163, 0, 186),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 122, 0, 221),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 163, 0, 186),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 138, 0),
                    BlendCell(False, 171, 201, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 120, 184, 133),
                    BlendCell(False, 118, 110, 197),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 223, 138, 0),
                    BlendCell(False, 223, 138, 0),
                    BlendCell(False, 171, 201, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 120, 184, 133),
                    BlendCell(False, 120, 184, 133),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 118, 110, 197),
                    BlendCell(False, 120, 184, 133),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 171, 201, 0),
                    BlendCell(False, 223, 138, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 223, 138, 0),
                    BlendCell(False, 223, 138, 0),
                    BlendCell(False, 171, 201, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 120, 184, 133),
                    BlendCell(False, 120, 184, 133),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 201, 171, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 201, 171, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 201, 171, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 201, 171, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 201, 171, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 201, 171, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(1, "#00FF00", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 0, 255, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 173, 0, 175),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 223, 0, 99),
                    BlendCell(False, 223, 0, 99),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 122, 0, 221),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 163, 0, 186),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 122, 0, 221),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 243, 0, 53),
                    BlendCell(False, 229, 0, 88),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 212, 0, 120),
                    BlendCell(False, 191, 0, 153),
                    BlendCell(False, 163, 0, 186),
                    BlendCell(False, 163, 0, 186),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 154, 0, 195),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 154, 0, 195),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 232, 0, 79),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell]([BlendCell(False, 255, 0, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            0.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            45.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            180.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            270.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            -90.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 0, 0),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            405.0,
            List[BlendStop](
                [
                    BlendStop(1, "#FF0000", 0, 0, 0, 0),
                    BlendStop(0, "", 0, 0, 0, 0),
                    BlendStop(1, "#0000FF", 0, 0, 0, 0),
                ]
            ),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 202, 0, 137),
                    BlendCell(False, 255, 0, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            0.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            45.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            180.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            270.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            -90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            405.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            0.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            45.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            180.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            270.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            -90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            405.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            0.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            45.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            180.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            270.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            -90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            405.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            0.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            45.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            180.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            270.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            -90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            405.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            0.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            45.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            180.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            270.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            -90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            405.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            0.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            45.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            180.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            270.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            -90.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            405.0,
            List[BlendStop](
                [BlendStop(0, "", 0, 0, 0, 0), BlendStop(0, "", 0, 0, 0, 0)]
            ),
            True,
            List[BlendCell](),
        )
    )
    cases.append(Blend2Case(2, 2, 0.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(2, 2, 45.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(2, 2, 90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(2, 2, 180.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(2, 2, 270.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(2, 2, -90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(2, 2, 405.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(4, 3, 0.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(4, 3, 45.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(4, 3, 90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(4, 3, 180.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(4, 3, 270.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(4, 3, -90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(4, 3, 405.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(8, 1, 0.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(8, 1, 45.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(8, 1, 90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(8, 1, 180.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(8, 1, 270.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(8, 1, -90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(8, 1, 405.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(1, 5, 0.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(1, 5, 45.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(1, 5, 90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(1, 5, 180.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(1, 5, 270.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(1, 5, -90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(1, 5, 405.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(0, 0, 0.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(0, 0, 45.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(0, 0, 90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(0, 0, 180.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(0, 0, 270.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(0, 0, -90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(0, 0, 405.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(-1, 3, 0.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(-1, 3, 45.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(-1, 3, 90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(-1, 3, 180.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(-1, 3, 270.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(-1, 3, -90.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(Blend2Case(-1, 3, 405.0, List[BlendStop](), True, List[BlendCell]()))
    cases.append(
        Blend2Case(
            2,
            2,
            0.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            45.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            180.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            270.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            -90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            2,
            2,
            405.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            0.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            45.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            180.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            270.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            -90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            4,
            3,
            405.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            0.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            45.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            180.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            270.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            -90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            8,
            1,
            405.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            0.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            45.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            180.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            270.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            -90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            1,
            5,
            405.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            0.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            45.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            180.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            270.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            -90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            0,
            0,
            405.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell]([BlendCell(False, 255, 170, 0)]),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            0.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            45.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            180.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            270.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            -90.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    cases.append(
        Blend2Case(
            -1,
            3,
            405.0,
            List[BlendStop]([BlendStop(1, "#FFAA00", 0, 0, 0, 0)]),
            False,
            List[BlendCell](
                [
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                    BlendCell(False, 255, 170, 0),
                ]
            ),
        )
    )
    return cases^
