"""GENERATED FILE — do not edit by hand.

Goldens for the W1.8 tests (task W1.8, 00 §4.11-§4.13), converted from the
ultraviolet golden JSON checked in under tests/goldens/ultraviolet/ (cell/,
buffer/, styled/, width/; see tests/goldens/README.md for provenance).
Regenerate with `python3 tools/goldens/gen_w18_data.py`.

Colour kinds mirror tui.term.cellcolor: -1 none, 0 basic, 1 indexed, 2 rgb,
3 rgba (premultiplied). The `sgr` fields are the byte-exact expected SGR
strings from the goldens.
"""


from std.collections import List


struct W18Color(Copyable, ImplicitlyCopyable, Movable):
    var kind: Int
    var a: Int
    var b: Int
    var c: Int
    var d: Int

    def __init__(
        out self, kind: Int = -1, a: Int = 0, b: Int = 0, c: Int = 0, d: Int = 0
    ):
        self.kind = kind
        self.a = a
        self.b = b
        self.c = c
        self.d = d


struct W18Style(Copyable, ImplicitlyCopyable, Movable):
    var is_zero: Bool
    var attrs: Int
    var underline: Int
    var fg: W18Color
    var bg: W18Color
    var ul: W18Color
    var sgr: String

    def __init__(
        out self,
        is_zero: Bool,
        attrs: Int,
        underline: Int,
        fg: W18Color,
        bg: W18Color,
        ul: W18Color,
        sgr: String,
    ):
        self.is_zero = is_zero
        self.attrs = attrs
        self.underline = underline
        self.fg = fg
        self.bg = bg
        self.ul = ul
        self.sgr = sgr


struct W18Cell(Copyable, ImplicitlyCopyable, Movable):
    var content: String
    var width: Int
    var style: W18Style
    var link_url: String
    var link_params: String

    def __init__(
        out self,
        content: String,
        width: Int,
        var style: W18Style,
        link_url: String,
        link_params: String,
    ):
        self.content = content
        self.width = width
        self.style = style^
        self.link_url = link_url
        self.link_params = link_params


struct W18StyleCase(Copyable, ImplicitlyCopyable, Movable):
    var name: String
    var style: W18Style
    var string: String
    var styled: String

    def __init__(
        out self, name: String, var style: W18Style, string: String, styled: String
    ):
        self.name = name
        self.style = style^
        self.string = string
        self.styled = styled


struct W18DiffRow(Copyable, Movable):
    var from_name: String
    var diffs: List[String]

    def __init__(out self, from_name: String, var diffs: List[String]):
        self.from_name = from_name
        self.diffs = diffs^


struct W18DiffSpecial(Copyable, ImplicitlyCopyable, Movable):
    var label: String
    var diff: String

    def __init__(out self, label: String, diff: String):
        self.label = label
        self.diff = diff


struct W18ConvertCase(Copyable, ImplicitlyCopyable, Movable):
    var name: String
    var tc_zero: Bool
    var tc_sgr: String
    var a256_zero: Bool
    var a256_sgr: String
    var a16_zero: Bool
    var a16_sgr: String
    var ascii_zero: Bool
    var ascii_sgr: String
    var notty_zero: Bool
    var notty_sgr: String

    def __init__(
        out self,
        name: String,
        tc_zero: Bool,
        tc_sgr: String,
        a256_zero: Bool,
        a256_sgr: String,
        a16_zero: Bool,
        a16_sgr: String,
        ascii_zero: Bool,
        ascii_sgr: String,
        notty_zero: Bool,
        notty_sgr: String,
    ):
        self.name = name
        self.tc_zero = tc_zero
        self.tc_sgr = tc_sgr
        self.a256_zero = a256_zero
        self.a256_sgr = a256_sgr
        self.a16_zero = a16_zero
        self.a16_sgr = a16_sgr
        self.ascii_zero = ascii_zero
        self.ascii_sgr = ascii_sgr
        self.notty_zero = notty_zero
        self.notty_sgr = notty_sgr


struct W18LinkRow(Copyable, ImplicitlyCopyable, Movable):
    var profile: String
    var url: String
    var params: String

    def __init__(out self, profile: String, url: String, params: String):
        self.profile = profile
        self.url = url
        self.params = params


struct W18NewCellCase(Copyable, ImplicitlyCopyable, Movable):
    var input: String
    var wc_content: String
    var wc_width: Int
    var wc_is_zero: Bool
    var wc_string_width: Int
    var gr_content: String
    var gr_width: Int
    var gr_is_zero: Bool
    var gr_string_width: Int

    def __init__(
        out self,
        input: String,
        wc_content: String,
        wc_width: Int,
        wc_is_zero: Bool,
        wc_string_width: Int,
        gr_content: String,
        gr_width: Int,
        gr_is_zero: Bool,
        gr_string_width: Int,
    ):
        self.input = input
        self.wc_content = wc_content
        self.wc_width = wc_width
        self.wc_is_zero = wc_is_zero
        self.wc_string_width = wc_string_width
        self.gr_content = gr_content
        self.gr_width = gr_width
        self.gr_is_zero = gr_is_zero
        self.gr_string_width = gr_string_width


struct W18EqualityCase(Copyable, ImplicitlyCopyable, Movable):
    var name: String
    var a: W18Cell
    var b: W18Cell
    var equal: Bool
    var a_is_zero: Bool
    var b_is_zero: Bool

    def __init__(
        out self,
        name: String,
        var a: W18Cell,
        var b: W18Cell,
        equal: Bool,
        a_is_zero: Bool,
        b_is_zero: Bool,
    ):
        self.name = name
        self.a = a^
        self.b = b^
        self.equal = equal
        self.a_is_zero = a_is_zero
        self.b_is_zero = b_is_zero


struct W18WidthCase(Copyable, ImplicitlyCopyable, Movable):
    var input: String
    var wcwidth: Int
    var grapheme: Int
    var styled_wcwidth: Int
    var styled_unicode_width: Int

    def __init__(
        out self,
        input: String,
        wcwidth: Int,
        grapheme: Int,
        styled_wcwidth: Int,
        styled_unicode_width: Int,
    ):
        self.input = input
        self.wcwidth = wcwidth
        self.grapheme = grapheme
        self.styled_wcwidth = styled_wcwidth
        self.styled_unicode_width = styled_unicode_width


struct W18OpsCase(Copyable, Movable):
    var name: String
    var width: Int
    var height: Int
    var lines: List[String]
    var renders: List[String]
    var rows: List[List[W18Cell]]

    def __init__(
        out self,
        name: String,
        width: Int,
        height: Int,
        var lines: List[String],
        var renders: List[String],
        var rows: List[List[W18Cell]],
    ):
        self.name = name
        self.width = width
        self.height = height
        self.lines = lines^
        self.renders = renders^
        self.rows = rows^


struct W18TouchedStep(Copyable, Movable):
    var step: String
    var touched_lines: Int
    var entries: List[Tuple[Bool, Int, Int]]

    def __init__(
        out self,
        step: String,
        touched_lines: Int,
        var entries: List[Tuple[Bool, Int, Int]],
    ):
        self.step = step
        self.touched_lines = touched_lines
        self.entries = entries^


struct W18WindowStep(Copyable, ImplicitlyCopyable, Movable):
    var step: String
    var has_view_bounds: Bool
    var vx: Int
    var vy: Int
    var vw: Int
    var vh: Int
    var has_window_bounds: Bool
    var wx: Int
    var wy: Int
    var ww: Int
    var wh: Int
    var has_view_parent: Bool
    var view_has_parent: Bool

    def __init__(
        out self,
        step: String,
        has_view_bounds: Bool,
        vx: Int,
        vy: Int,
        vw: Int,
        vh: Int,
        has_window_bounds: Bool,
        wx: Int,
        wy: Int,
        ww: Int,
        wh: Int,
        has_view_parent: Bool,
        view_has_parent: Bool,
    ):
        self.step = step
        self.has_view_bounds = has_view_bounds
        self.vx = vx
        self.vy = vy
        self.vw = vw
        self.vh = vh
        self.has_window_bounds = has_window_bounds
        self.wx = wx
        self.wy = wy
        self.ww = ww
        self.wh = wh
        self.has_view_parent = has_view_parent
        self.view_has_parent = view_has_parent


struct W18TrimCase(Copyable, ImplicitlyCopyable, Movable):
    var input: String
    var output: String

    def __init__(out self, input: String, output: String):
        self.input = input
        self.output = output


struct W18DrawCase(Copyable, Movable):
    var name: String
    var method: Int
    var input: String
    var hex: List[UInt8]
    var width: Int
    var height: Int
    var wrap: Bool
    var rows: List[List[W18Cell]]
    var renders: List[String]
    var styled_height: Int
    var bounds_w: Int
    var bounds_h: Int

    def __init__(
        out self,
        name: String,
        method: Int,
        input: String,
        var hex: List[UInt8],
        width: Int,
        height: Int,
        wrap: Bool,
        var rows: List[List[W18Cell]],
        var renders: List[String],
        styled_height: Int,
        bounds_w: Int,
        bounds_h: Int,
    ):
        self.name = name
        self.method = method
        self.input = input
        self.hex = hex^
        self.width = width
        self.height = height
        self.wrap = wrap
        self.rows = rows^
        self.renders = renders^
        self.styled_height = styled_height
        self.bounds_w = bounds_w
        self.bounds_h = bounds_h


def w18_style_cases() raises -> List[W18StyleCase]:
    var cases = List[W18StyleCase]()
    cases.append(
        W18StyleCase(
            "zero",
            W18Style(
                True,
                0,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[m",
            ),
            "\x1b[m",
            "x",
        )
    )
    cases.append(
        W18StyleCase(
            "bold",
            W18Style(
                False,
                1,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[1m",
            ),
            "\x1b[1m",
            "\x1b[1mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "faint",
            W18Style(
                False,
                2,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[2m",
            ),
            "\x1b[2m",
            "\x1b[2mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "bold+faint",
            W18Style(
                False,
                3,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[1;2m",
            ),
            "\x1b[1;2m",
            "\x1b[1;2mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "italic",
            W18Style(
                False,
                4,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[3m",
            ),
            "\x1b[3m",
            "\x1b[3mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "blink",
            W18Style(
                False,
                8,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[5m",
            ),
            "\x1b[5m",
            "\x1b[5mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "rapid blink",
            W18Style(
                False,
                16,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[6m",
            ),
            "\x1b[6m",
            "\x1b[6mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "blink+rapid",
            W18Style(
                False,
                24,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[5;6m",
            ),
            "\x1b[5;6m",
            "\x1b[5;6mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "reverse",
            W18Style(
                False,
                32,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[7m",
            ),
            "\x1b[7m",
            "\x1b[7mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "conceal",
            W18Style(
                False,
                64,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[8m",
            ),
            "\x1b[8m",
            "\x1b[8mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "strike",
            W18Style(
                False,
                128,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[9m",
            ),
            "\x1b[9m",
            "\x1b[9mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "all attrs",
            W18Style(
                False,
                255,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[1;2;3;5;6;7;8;9m",
            ),
            "\x1b[1;2;3;5;6;7;8;9m",
            "\x1b[1;2;3;5;6;7;8;9mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "underline single",
            W18Style(
                False,
                0,
                1,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[4m",
            ),
            "\x1b[4m",
            "\x1b[4mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "underline double",
            W18Style(
                False,
                0,
                2,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[4:2m",
            ),
            "\x1b[4:2m",
            "\x1b[4:2mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "underline curly",
            W18Style(
                False,
                0,
                3,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[4:3m",
            ),
            "\x1b[4:3m",
            "\x1b[4:3mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "underline dotted",
            W18Style(
                False,
                0,
                4,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[4:4m",
            ),
            "\x1b[4:4m",
            "\x1b[4:4mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "underline dashed",
            W18Style(
                False,
                0,
                5,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[4:5m",
            ),
            "\x1b[4:5m",
            "\x1b[4:5mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "fg ansi red",
            W18Style(
                False,
                0,
                0,
                W18Color(0, 1, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[31m",
            ),
            "\x1b[31m",
            "\x1b[31mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "fg ansi bright red",
            W18Style(
                False,
                0,
                0,
                W18Color(0, 9, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[91m",
            ),
            "\x1b[91m",
            "\x1b[91mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "bg ansi blue",
            W18Style(
                False,
                0,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(0, 4, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[44m",
            ),
            "\x1b[44m",
            "\x1b[44mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "bg ansi bright white",
            W18Style(
                False,
                0,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(0, 15, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[107m",
            ),
            "\x1b[107m",
            "\x1b[107mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "fg indexed 208",
            W18Style(
                False,
                0,
                0,
                W18Color(1, 208, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[38;5;208m",
            ),
            "\x1b[38;5;208m",
            "\x1b[38;5;208mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "bg indexed 17",
            W18Style(
                False,
                0,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(1, 17, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[48;5;17m",
            ),
            "\x1b[48;5;17m",
            "\x1b[48;5;17mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "fg rgb monokai purple",
            W18Style(
                False,
                0,
                0,
                W18Color(2, 148, 138, 227, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[38;2;148;138;227m",
            ),
            "\x1b[38;2;148;138;227m",
            "\x1b[38;2;148;138;227mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "bg rgb monokai bg",
            W18Style(
                False,
                0,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(2, 34, 34, 34, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[48;2;34;34;34m",
            ),
            "\x1b[48;2;34;34;34m",
            "\x1b[48;2;34;34;34mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "fg rgb exact ansi",
            W18Style(
                False,
                0,
                0,
                W18Color(2, 128, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[38;2;128;0;0m",
            ),
            "\x1b[38;2;128;0;0m",
            "\x1b[38;2;128;0;0mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "ul color rgb",
            W18Style(
                False,
                0,
                3,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(2, 252, 97, 141, 0),
                "\x1b[4:3;58;2;252;97;141m",
            ),
            "\x1b[4:3;58;2;252;97;141m",
            "\x1b[4:3;58;2;252;97;141mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "ul color indexed",
            W18Style(
                False,
                0,
                1,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(1, 9, 0, 0, 0),
                "\x1b[4;58;5;9m",
            ),
            "\x1b[4;58;5;9m",
            "\x1b[4;58;5;9mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "ul color without underline",
            W18Style(
                False,
                0,
                0,
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(2, 1, 2, 3, 0),
                "\x1b[58;2;1;2;3m",
            ),
            "\x1b[58;2;1;2;3m",
            "\x1b[58;2;1;2;3mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "fg+bg+bold",
            W18Style(
                False,
                1,
                0,
                W18Color(2, 247, 241, 255, 0),
                W18Color(2, 34, 34, 34, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[1;38;2;247;241;255;48;2;34;34;34m",
            ),
            "\x1b[1;38;2;247;241;255;48;2;34;34;34m",
            "\x1b[1;38;2;247;241;255;48;2;34;34;34mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "everything",
            W18Style(
                False,
                36,
                2,
                W18Color(2, 1, 2, 3, 0),
                W18Color(1, 100, 0, 0, 0),
                W18Color(0, 2, 0, 0, 0),
                "\x1b[3;7;4:2;38;2;1;2;3;48;5;100;58;5;2m",
            ),
            "\x1b[3;7;4:2;38;2;1;2;3;48;5;100;58;5;2m",
            "\x1b[3;7;4:2;38;2;1;2;3;48;5;100;58;5;2mx\x1b[m",
        )
    )
    cases.append(
        W18StyleCase(
            "fg rgba translucent",
            W18Style(
                False,
                0,
                0,
                W18Color(3, 64, 64, 64, 128),
                W18Color(-1, 0, 0, 0, 0),
                W18Color(-1, 0, 0, 0, 0),
                "\x1b[38;2;64;64;64m",
            ),
            "\x1b[38;2;64;64;64m",
            "\x1b[38;2;64;64;64mx\x1b[m",
        )
    )
    return cases^


def w18_diff_data() raises -> Tuple[List[W18DiffRow], List[W18DiffSpecial]]:
    var rows = List[W18DiffRow]()
    var specials = List[W18DiffSpecial]()
    rows.append(
        W18DiffRow(
            "zero",
            List[String](
                [
                    "",
                    "\x1b[1m",
                    "\x1b[2m",
                    "\x1b[1;2m",
                    "\x1b[3m",
                    "\x1b[5m",
                    "\x1b[6m",
                    "\x1b[5;6m",
                    "\x1b[7m",
                    "\x1b[8m",
                    "\x1b[9m",
                    "\x1b[1;2;3;5;6;7;8;9m",
                    "\x1b[4m",
                    "\x1b[4:2m",
                    "\x1b[4:3m",
                    "\x1b[4:4m",
                    "\x1b[4:5m",
                    "\x1b[31m",
                    "\x1b[91m",
                    "\x1b[44m",
                    "\x1b[107m",
                    "\x1b[38;5;208m",
                    "\x1b[48;5;17m",
                    "\x1b[38;2;148;138;227m",
                    "\x1b[48;2;34;34;34m",
                    "\x1b[38;2;128;0;0m",
                    "\x1b[58;2;252;97;141;4:3m",
                    "\x1b[58;5;9;4m",
                    "\x1b[58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "bold",
            List[String](
                [
                    "\x1b[m",
                    "",
                    "\x1b[22;2m",
                    "\x1b[2m",
                    "\x1b[22;3m",
                    "\x1b[22;5m",
                    "\x1b[22;6m",
                    "\x1b[22;5;6m",
                    "\x1b[22;7m",
                    "\x1b[22;8m",
                    "\x1b[22;9m",
                    "\x1b[2;3;5;6;7;8;9m",
                    "\x1b[22;4m",
                    "\x1b[22;4:2m",
                    "\x1b[22;4:3m",
                    "\x1b[22;4:4m",
                    "\x1b[22;4:5m",
                    "\x1b[31;22m",
                    "\x1b[91;22m",
                    "\x1b[44;22m",
                    "\x1b[107;22m",
                    "\x1b[38;5;208;22m",
                    "\x1b[48;5;17;22m",
                    "\x1b[38;2;148;138;227;22m",
                    "\x1b[48;2;34;34;34;22m",
                    "\x1b[38;2;128;0;0;22m",
                    "\x1b[58;2;252;97;141;22;4:3m",
                    "\x1b[58;5;9;22;4m",
                    "\x1b[58;2;1;2;3;22m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;22;3;7;4:2m",
                    "\x1b[38;2;64;64;64;22m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "faint",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[22;1m",
                    "",
                    "\x1b[1m",
                    "\x1b[22;3m",
                    "\x1b[22;5m",
                    "\x1b[22;6m",
                    "\x1b[22;5;6m",
                    "\x1b[22;7m",
                    "\x1b[22;8m",
                    "\x1b[22;9m",
                    "\x1b[1;3;5;6;7;8;9m",
                    "\x1b[22;4m",
                    "\x1b[22;4:2m",
                    "\x1b[22;4:3m",
                    "\x1b[22;4:4m",
                    "\x1b[22;4:5m",
                    "\x1b[31;22m",
                    "\x1b[91;22m",
                    "\x1b[44;22m",
                    "\x1b[107;22m",
                    "\x1b[38;5;208;22m",
                    "\x1b[48;5;17;22m",
                    "\x1b[38;2;148;138;227;22m",
                    "\x1b[48;2;34;34;34;22m",
                    "\x1b[38;2;128;0;0;22m",
                    "\x1b[58;2;252;97;141;22;4:3m",
                    "\x1b[58;5;9;22;4m",
                    "\x1b[58;2;1;2;3;22m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;22;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;22;3;7;4:2m",
                    "\x1b[38;2;64;64;64;22m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "bold+faint",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[22;1m",
                    "\x1b[22;2m",
                    "",
                    "\x1b[22;3m",
                    "\x1b[22;5m",
                    "\x1b[22;6m",
                    "\x1b[22;5;6m",
                    "\x1b[22;7m",
                    "\x1b[22;8m",
                    "\x1b[22;9m",
                    "\x1b[3;5;6;7;8;9m",
                    "\x1b[22;4m",
                    "\x1b[22;4:2m",
                    "\x1b[22;4:3m",
                    "\x1b[22;4:4m",
                    "\x1b[22;4:5m",
                    "\x1b[31;22m",
                    "\x1b[91;22m",
                    "\x1b[44;22m",
                    "\x1b[107;22m",
                    "\x1b[38;5;208;22m",
                    "\x1b[48;5;17;22m",
                    "\x1b[38;2;148;138;227;22m",
                    "\x1b[48;2;34;34;34;22m",
                    "\x1b[38;2;128;0;0;22m",
                    "\x1b[58;2;252;97;141;22;4:3m",
                    "\x1b[58;5;9;22;4m",
                    "\x1b[58;2;1;2;3;22m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;22;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;22;3;7;4:2m",
                    "\x1b[38;2;64;64;64;22m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "italic",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[23;1m",
                    "\x1b[23;2m",
                    "\x1b[23;1;2m",
                    "",
                    "\x1b[23;5m",
                    "\x1b[23;6m",
                    "\x1b[23;5;6m",
                    "\x1b[23;7m",
                    "\x1b[23;8m",
                    "\x1b[23;9m",
                    "\x1b[1;2;5;6;7;8;9m",
                    "\x1b[23;4m",
                    "\x1b[23;4:2m",
                    "\x1b[23;4:3m",
                    "\x1b[23;4:4m",
                    "\x1b[23;4:5m",
                    "\x1b[31;23m",
                    "\x1b[91;23m",
                    "\x1b[44;23m",
                    "\x1b[107;23m",
                    "\x1b[38;5;208;23m",
                    "\x1b[48;5;17;23m",
                    "\x1b[38;2;148;138;227;23m",
                    "\x1b[48;2;34;34;34;23m",
                    "\x1b[38;2;128;0;0;23m",
                    "\x1b[58;2;252;97;141;23;4:3m",
                    "\x1b[58;5;9;23;4m",
                    "\x1b[58;2;1;2;3;23m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;23;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;7;4:2m",
                    "\x1b[38;2;64;64;64;23m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "blink",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[25;1m",
                    "\x1b[25;2m",
                    "\x1b[25;1;2m",
                    "\x1b[25;3m",
                    "",
                    "\x1b[25;6m",
                    "\x1b[6m",
                    "\x1b[25;7m",
                    "\x1b[25;8m",
                    "\x1b[25;9m",
                    "\x1b[1;2;3;6;7;8;9m",
                    "\x1b[25;4m",
                    "\x1b[25;4:2m",
                    "\x1b[25;4:3m",
                    "\x1b[25;4:4m",
                    "\x1b[25;4:5m",
                    "\x1b[31;25m",
                    "\x1b[91;25m",
                    "\x1b[44;25m",
                    "\x1b[107;25m",
                    "\x1b[38;5;208;25m",
                    "\x1b[48;5;17;25m",
                    "\x1b[38;2;148;138;227;25m",
                    "\x1b[48;2;34;34;34;25m",
                    "\x1b[38;2;128;0;0;25m",
                    "\x1b[58;2;252;97;141;25;4:3m",
                    "\x1b[58;5;9;25;4m",
                    "\x1b[58;2;1;2;3;25m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;25;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;25;3;7;4:2m",
                    "\x1b[38;2;64;64;64;25m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "rapid blink",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[25;1m",
                    "\x1b[25;2m",
                    "\x1b[25;1;2m",
                    "\x1b[25;3m",
                    "\x1b[25;5m",
                    "",
                    "\x1b[5m",
                    "\x1b[25;7m",
                    "\x1b[25;8m",
                    "\x1b[25;9m",
                    "\x1b[1;2;3;5;7;8;9m",
                    "\x1b[25;4m",
                    "\x1b[25;4:2m",
                    "\x1b[25;4:3m",
                    "\x1b[25;4:4m",
                    "\x1b[25;4:5m",
                    "\x1b[31;25m",
                    "\x1b[91;25m",
                    "\x1b[44;25m",
                    "\x1b[107;25m",
                    "\x1b[38;5;208;25m",
                    "\x1b[48;5;17;25m",
                    "\x1b[38;2;148;138;227;25m",
                    "\x1b[48;2;34;34;34;25m",
                    "\x1b[38;2;128;0;0;25m",
                    "\x1b[58;2;252;97;141;25;4:3m",
                    "\x1b[58;5;9;25;4m",
                    "\x1b[58;2;1;2;3;25m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;25;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;25;3;7;4:2m",
                    "\x1b[38;2;64;64;64;25m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "blink+rapid",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[25;1m",
                    "\x1b[25;2m",
                    "\x1b[25;1;2m",
                    "\x1b[25;3m",
                    "\x1b[25;5m",
                    "\x1b[25;6m",
                    "",
                    "\x1b[25;7m",
                    "\x1b[25;8m",
                    "\x1b[25;9m",
                    "\x1b[1;2;3;7;8;9m",
                    "\x1b[25;4m",
                    "\x1b[25;4:2m",
                    "\x1b[25;4:3m",
                    "\x1b[25;4:4m",
                    "\x1b[25;4:5m",
                    "\x1b[31;25m",
                    "\x1b[91;25m",
                    "\x1b[44;25m",
                    "\x1b[107;25m",
                    "\x1b[38;5;208;25m",
                    "\x1b[48;5;17;25m",
                    "\x1b[38;2;148;138;227;25m",
                    "\x1b[48;2;34;34;34;25m",
                    "\x1b[38;2;128;0;0;25m",
                    "\x1b[58;2;252;97;141;25;4:3m",
                    "\x1b[58;5;9;25;4m",
                    "\x1b[58;2;1;2;3;25m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;25;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;25;3;7;4:2m",
                    "\x1b[38;2;64;64;64;25m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "reverse",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[27;1m",
                    "\x1b[27;2m",
                    "\x1b[27;1;2m",
                    "\x1b[27;3m",
                    "\x1b[27;5m",
                    "\x1b[27;6m",
                    "\x1b[27;5;6m",
                    "",
                    "\x1b[27;8m",
                    "\x1b[27;9m",
                    "\x1b[1;2;3;5;6;8;9m",
                    "\x1b[27;4m",
                    "\x1b[27;4:2m",
                    "\x1b[27;4:3m",
                    "\x1b[27;4:4m",
                    "\x1b[27;4:5m",
                    "\x1b[31;27m",
                    "\x1b[91;27m",
                    "\x1b[44;27m",
                    "\x1b[107;27m",
                    "\x1b[38;5;208;27m",
                    "\x1b[48;5;17;27m",
                    "\x1b[38;2;148;138;227;27m",
                    "\x1b[48;2;34;34;34;27m",
                    "\x1b[38;2;128;0;0;27m",
                    "\x1b[58;2;252;97;141;27;4:3m",
                    "\x1b[58;5;9;27;4m",
                    "\x1b[58;2;1;2;3;27m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;27;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;4:2m",
                    "\x1b[38;2;64;64;64;27m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "conceal",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[28;1m",
                    "\x1b[28;2m",
                    "\x1b[28;1;2m",
                    "\x1b[28;3m",
                    "\x1b[28;5m",
                    "\x1b[28;6m",
                    "\x1b[28;5;6m",
                    "\x1b[28;7m",
                    "",
                    "\x1b[28;9m",
                    "\x1b[1;2;3;5;6;7;9m",
                    "\x1b[28;4m",
                    "\x1b[28;4:2m",
                    "\x1b[28;4:3m",
                    "\x1b[28;4:4m",
                    "\x1b[28;4:5m",
                    "\x1b[31;28m",
                    "\x1b[91;28m",
                    "\x1b[44;28m",
                    "\x1b[107;28m",
                    "\x1b[38;5;208;28m",
                    "\x1b[48;5;17;28m",
                    "\x1b[38;2;148;138;227;28m",
                    "\x1b[48;2;34;34;34;28m",
                    "\x1b[38;2;128;0;0;28m",
                    "\x1b[58;2;252;97;141;28;4:3m",
                    "\x1b[58;5;9;28;4m",
                    "\x1b[58;2;1;2;3;28m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;28;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;28;3;7;4:2m",
                    "\x1b[38;2;64;64;64;28m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "strike",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[29;1m",
                    "\x1b[29;2m",
                    "\x1b[29;1;2m",
                    "\x1b[29;3m",
                    "\x1b[29;5m",
                    "\x1b[29;6m",
                    "\x1b[29;5;6m",
                    "\x1b[29;7m",
                    "\x1b[29;8m",
                    "",
                    "\x1b[1;2;3;5;6;7;8m",
                    "\x1b[29;4m",
                    "\x1b[29;4:2m",
                    "\x1b[29;4:3m",
                    "\x1b[29;4:4m",
                    "\x1b[29;4:5m",
                    "\x1b[31;29m",
                    "\x1b[91;29m",
                    "\x1b[44;29m",
                    "\x1b[107;29m",
                    "\x1b[38;5;208;29m",
                    "\x1b[48;5;17;29m",
                    "\x1b[38;2;148;138;227;29m",
                    "\x1b[48;2;34;34;34;29m",
                    "\x1b[38;2;128;0;0;29m",
                    "\x1b[58;2;252;97;141;29;4:3m",
                    "\x1b[58;5;9;29;4m",
                    "\x1b[58;2;1;2;3;29m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;29;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;29;3;7;4:2m",
                    "\x1b[38;2;64;64;64;29m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "all attrs",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[22;23;25;27;28;29;1m",
                    "\x1b[22;23;25;27;28;29;2m",
                    "\x1b[23;25;27;28;29m",
                    "\x1b[22;25;27;28;29m",
                    "\x1b[22;23;25;27;28;29;5m",
                    "\x1b[22;23;25;27;28;29;6m",
                    "\x1b[22;23;27;28;29m",
                    "\x1b[22;23;25;28;29m",
                    "\x1b[22;23;25;27;29m",
                    "\x1b[22;23;25;27;28m",
                    "",
                    "\x1b[22;23;25;27;28;29;4m",
                    "\x1b[22;23;25;27;28;29;4:2m",
                    "\x1b[22;23;25;27;28;29;4:3m",
                    "\x1b[22;23;25;27;28;29;4:4m",
                    "\x1b[22;23;25;27;28;29;4:5m",
                    "\x1b[31;22;23;25;27;28;29m",
                    "\x1b[91;22;23;25;27;28;29m",
                    "\x1b[44;22;23;25;27;28;29m",
                    "\x1b[107;22;23;25;27;28;29m",
                    "\x1b[38;5;208;22;23;25;27;28;29m",
                    "\x1b[48;5;17;22;23;25;27;28;29m",
                    "\x1b[38;2;148;138;227;22;23;25;27;28;29m",
                    "\x1b[48;2;34;34;34;22;23;25;27;28;29m",
                    "\x1b[38;2;128;0;0;22;23;25;27;28;29m",
                    "\x1b[58;2;252;97;141;22;23;25;27;28;29;4:3m",
                    "\x1b[58;5;9;22;23;25;27;28;29;4m",
                    "\x1b[58;2;1;2;3;22;23;25;27;28;29m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;22;23;25;27;28;29;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;22;25;28;29;4:2m",
                    "\x1b[38;2;64;64;64;22;23;25;27;28;29m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "underline single",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[24;1m",
                    "\x1b[24;2m",
                    "\x1b[24;1;2m",
                    "\x1b[24;3m",
                    "\x1b[24;5m",
                    "\x1b[24;6m",
                    "\x1b[24;5;6m",
                    "\x1b[24;7m",
                    "\x1b[24;8m",
                    "\x1b[24;9m",
                    "\x1b[24;1;2;3;5;6;7;8;9m",
                    "",
                    "\x1b[4:2m",
                    "\x1b[4:3m",
                    "\x1b[4:4m",
                    "\x1b[4:5m",
                    "\x1b[31;24m",
                    "\x1b[91;24m",
                    "\x1b[44;24m",
                    "\x1b[107;24m",
                    "\x1b[38;5;208;24m",
                    "\x1b[48;5;17;24m",
                    "\x1b[38;2;148;138;227;24m",
                    "\x1b[48;2;34;34;34;24m",
                    "\x1b[38;2;128;0;0;24m",
                    "\x1b[58;2;252;97;141;4:3m",
                    "\x1b[58;5;9m",
                    "\x1b[58;2;1;2;3;24m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;24;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;24m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "underline double",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[24;1m",
                    "\x1b[24;2m",
                    "\x1b[24;1;2m",
                    "\x1b[24;3m",
                    "\x1b[24;5m",
                    "\x1b[24;6m",
                    "\x1b[24;5;6m",
                    "\x1b[24;7m",
                    "\x1b[24;8m",
                    "\x1b[24;9m",
                    "\x1b[24;1;2;3;5;6;7;8;9m",
                    "\x1b[4m",
                    "",
                    "\x1b[4:3m",
                    "\x1b[4:4m",
                    "\x1b[4:5m",
                    "\x1b[31;24m",
                    "\x1b[91;24m",
                    "\x1b[44;24m",
                    "\x1b[107;24m",
                    "\x1b[38;5;208;24m",
                    "\x1b[48;5;17;24m",
                    "\x1b[38;2;148;138;227;24m",
                    "\x1b[48;2;34;34;34;24m",
                    "\x1b[38;2;128;0;0;24m",
                    "\x1b[58;2;252;97;141;4:3m",
                    "\x1b[58;5;9;4m",
                    "\x1b[58;2;1;2;3;24m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;24;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7m",
                    "\x1b[38;2;64;64;64;24m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "underline curly",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[24;1m",
                    "\x1b[24;2m",
                    "\x1b[24;1;2m",
                    "\x1b[24;3m",
                    "\x1b[24;5m",
                    "\x1b[24;6m",
                    "\x1b[24;5;6m",
                    "\x1b[24;7m",
                    "\x1b[24;8m",
                    "\x1b[24;9m",
                    "\x1b[24;1;2;3;5;6;7;8;9m",
                    "\x1b[4m",
                    "\x1b[4:2m",
                    "",
                    "\x1b[4:4m",
                    "\x1b[4:5m",
                    "\x1b[31;24m",
                    "\x1b[91;24m",
                    "\x1b[44;24m",
                    "\x1b[107;24m",
                    "\x1b[38;5;208;24m",
                    "\x1b[48;5;17;24m",
                    "\x1b[38;2;148;138;227;24m",
                    "\x1b[48;2;34;34;34;24m",
                    "\x1b[38;2;128;0;0;24m",
                    "\x1b[58;2;252;97;141m",
                    "\x1b[58;5;9;4m",
                    "\x1b[58;2;1;2;3;24m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;24;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;24m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "underline dotted",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[24;1m",
                    "\x1b[24;2m",
                    "\x1b[24;1;2m",
                    "\x1b[24;3m",
                    "\x1b[24;5m",
                    "\x1b[24;6m",
                    "\x1b[24;5;6m",
                    "\x1b[24;7m",
                    "\x1b[24;8m",
                    "\x1b[24;9m",
                    "\x1b[24;1;2;3;5;6;7;8;9m",
                    "\x1b[4m",
                    "\x1b[4:2m",
                    "\x1b[4:3m",
                    "",
                    "\x1b[4:5m",
                    "\x1b[31;24m",
                    "\x1b[91;24m",
                    "\x1b[44;24m",
                    "\x1b[107;24m",
                    "\x1b[38;5;208;24m",
                    "\x1b[48;5;17;24m",
                    "\x1b[38;2;148;138;227;24m",
                    "\x1b[48;2;34;34;34;24m",
                    "\x1b[38;2;128;0;0;24m",
                    "\x1b[58;2;252;97;141;4:3m",
                    "\x1b[58;5;9;4m",
                    "\x1b[58;2;1;2;3;24m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;24;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;24m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "underline dashed",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[24;1m",
                    "\x1b[24;2m",
                    "\x1b[24;1;2m",
                    "\x1b[24;3m",
                    "\x1b[24;5m",
                    "\x1b[24;6m",
                    "\x1b[24;5;6m",
                    "\x1b[24;7m",
                    "\x1b[24;8m",
                    "\x1b[24;9m",
                    "\x1b[24;1;2;3;5;6;7;8;9m",
                    "\x1b[4m",
                    "\x1b[4:2m",
                    "\x1b[4:3m",
                    "\x1b[4:4m",
                    "",
                    "\x1b[31;24m",
                    "\x1b[91;24m",
                    "\x1b[44;24m",
                    "\x1b[107;24m",
                    "\x1b[38;5;208;24m",
                    "\x1b[48;5;17;24m",
                    "\x1b[38;2;148;138;227;24m",
                    "\x1b[48;2;34;34;34;24m",
                    "\x1b[38;2;128;0;0;24m",
                    "\x1b[58;2;252;97;141;4:3m",
                    "\x1b[58;5;9;4m",
                    "\x1b[58;2;1;2;3;24m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;24;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;24m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "fg ansi red",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;1m",
                    "\x1b[39;2m",
                    "\x1b[39;1;2m",
                    "\x1b[39;3m",
                    "\x1b[39;5m",
                    "\x1b[39;6m",
                    "\x1b[39;5;6m",
                    "\x1b[39;7m",
                    "\x1b[39;8m",
                    "\x1b[39;9m",
                    "\x1b[39;1;2;3;5;6;7;8;9m",
                    "\x1b[39;4m",
                    "\x1b[39;4:2m",
                    "\x1b[39;4:3m",
                    "\x1b[39;4:4m",
                    "\x1b[39;4:5m",
                    "",
                    "\x1b[91m",
                    "\x1b[39;44m",
                    "\x1b[39;107m",
                    "\x1b[38;5;208m",
                    "\x1b[39;48;5;17m",
                    "\x1b[38;2;148;138;227m",
                    "\x1b[39;48;2;34;34;34m",
                    "",
                    "\x1b[39;58;2;252;97;141;4:3m",
                    "\x1b[39;58;5;9;4m",
                    "\x1b[39;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "fg ansi bright red",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;1m",
                    "\x1b[39;2m",
                    "\x1b[39;1;2m",
                    "\x1b[39;3m",
                    "\x1b[39;5m",
                    "\x1b[39;6m",
                    "\x1b[39;5;6m",
                    "\x1b[39;7m",
                    "\x1b[39;8m",
                    "\x1b[39;9m",
                    "\x1b[39;1;2;3;5;6;7;8;9m",
                    "\x1b[39;4m",
                    "\x1b[39;4:2m",
                    "\x1b[39;4:3m",
                    "\x1b[39;4:4m",
                    "\x1b[39;4:5m",
                    "\x1b[31m",
                    "",
                    "\x1b[39;44m",
                    "\x1b[39;107m",
                    "\x1b[38;5;208m",
                    "\x1b[39;48;5;17m",
                    "\x1b[38;2;148;138;227m",
                    "\x1b[39;48;2;34;34;34m",
                    "\x1b[38;2;128;0;0m",
                    "\x1b[39;58;2;252;97;141;4:3m",
                    "\x1b[39;58;5;9;4m",
                    "\x1b[39;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "bg ansi blue",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[49;1m",
                    "\x1b[49;2m",
                    "\x1b[49;1;2m",
                    "\x1b[49;3m",
                    "\x1b[49;5m",
                    "\x1b[49;6m",
                    "\x1b[49;5;6m",
                    "\x1b[49;7m",
                    "\x1b[49;8m",
                    "\x1b[49;9m",
                    "\x1b[49;1;2;3;5;6;7;8;9m",
                    "\x1b[49;4m",
                    "\x1b[49;4:2m",
                    "\x1b[49;4:3m",
                    "\x1b[49;4:4m",
                    "\x1b[49;4:5m",
                    "\x1b[31;49m",
                    "\x1b[91;49m",
                    "",
                    "\x1b[107m",
                    "\x1b[38;5;208;49m",
                    "\x1b[48;5;17m",
                    "\x1b[38;2;148;138;227;49m",
                    "\x1b[48;2;34;34;34m",
                    "\x1b[38;2;128;0;0;49m",
                    "\x1b[49;58;2;252;97;141;4:3m",
                    "\x1b[49;58;5;9;4m",
                    "\x1b[49;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;49m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "bg ansi bright white",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[49;1m",
                    "\x1b[49;2m",
                    "\x1b[49;1;2m",
                    "\x1b[49;3m",
                    "\x1b[49;5m",
                    "\x1b[49;6m",
                    "\x1b[49;5;6m",
                    "\x1b[49;7m",
                    "\x1b[49;8m",
                    "\x1b[49;9m",
                    "\x1b[49;1;2;3;5;6;7;8;9m",
                    "\x1b[49;4m",
                    "\x1b[49;4:2m",
                    "\x1b[49;4:3m",
                    "\x1b[49;4:4m",
                    "\x1b[49;4:5m",
                    "\x1b[31;49m",
                    "\x1b[91;49m",
                    "\x1b[44m",
                    "",
                    "\x1b[38;5;208;49m",
                    "\x1b[48;5;17m",
                    "\x1b[38;2;148;138;227;49m",
                    "\x1b[48;2;34;34;34m",
                    "\x1b[38;2;128;0;0;49m",
                    "\x1b[49;58;2;252;97;141;4:3m",
                    "\x1b[49;58;5;9;4m",
                    "\x1b[49;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;49m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "fg indexed 208",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;1m",
                    "\x1b[39;2m",
                    "\x1b[39;1;2m",
                    "\x1b[39;3m",
                    "\x1b[39;5m",
                    "\x1b[39;6m",
                    "\x1b[39;5;6m",
                    "\x1b[39;7m",
                    "\x1b[39;8m",
                    "\x1b[39;9m",
                    "\x1b[39;1;2;3;5;6;7;8;9m",
                    "\x1b[39;4m",
                    "\x1b[39;4:2m",
                    "\x1b[39;4:3m",
                    "\x1b[39;4:4m",
                    "\x1b[39;4:5m",
                    "\x1b[31m",
                    "\x1b[91m",
                    "\x1b[39;44m",
                    "\x1b[39;107m",
                    "",
                    "\x1b[39;48;5;17m",
                    "\x1b[38;2;148;138;227m",
                    "\x1b[39;48;2;34;34;34m",
                    "\x1b[38;2;128;0;0m",
                    "\x1b[39;58;2;252;97;141;4:3m",
                    "\x1b[39;58;5;9;4m",
                    "\x1b[39;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "bg indexed 17",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[49;1m",
                    "\x1b[49;2m",
                    "\x1b[49;1;2m",
                    "\x1b[49;3m",
                    "\x1b[49;5m",
                    "\x1b[49;6m",
                    "\x1b[49;5;6m",
                    "\x1b[49;7m",
                    "\x1b[49;8m",
                    "\x1b[49;9m",
                    "\x1b[49;1;2;3;5;6;7;8;9m",
                    "\x1b[49;4m",
                    "\x1b[49;4:2m",
                    "\x1b[49;4:3m",
                    "\x1b[49;4:4m",
                    "\x1b[49;4:5m",
                    "\x1b[31;49m",
                    "\x1b[91;49m",
                    "\x1b[44m",
                    "\x1b[107m",
                    "\x1b[38;5;208;49m",
                    "",
                    "\x1b[38;2;148;138;227;49m",
                    "\x1b[48;2;34;34;34m",
                    "\x1b[38;2;128;0;0;49m",
                    "\x1b[49;58;2;252;97;141;4:3m",
                    "\x1b[49;58;5;9;4m",
                    "\x1b[49;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;49m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "fg rgb monokai purple",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;1m",
                    "\x1b[39;2m",
                    "\x1b[39;1;2m",
                    "\x1b[39;3m",
                    "\x1b[39;5m",
                    "\x1b[39;6m",
                    "\x1b[39;5;6m",
                    "\x1b[39;7m",
                    "\x1b[39;8m",
                    "\x1b[39;9m",
                    "\x1b[39;1;2;3;5;6;7;8;9m",
                    "\x1b[39;4m",
                    "\x1b[39;4:2m",
                    "\x1b[39;4:3m",
                    "\x1b[39;4:4m",
                    "\x1b[39;4:5m",
                    "\x1b[31m",
                    "\x1b[91m",
                    "\x1b[39;44m",
                    "\x1b[39;107m",
                    "\x1b[38;5;208m",
                    "\x1b[39;48;5;17m",
                    "",
                    "\x1b[39;48;2;34;34;34m",
                    "\x1b[38;2;128;0;0m",
                    "\x1b[39;58;2;252;97;141;4:3m",
                    "\x1b[39;58;5;9;4m",
                    "\x1b[39;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "bg rgb monokai bg",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[49;1m",
                    "\x1b[49;2m",
                    "\x1b[49;1;2m",
                    "\x1b[49;3m",
                    "\x1b[49;5m",
                    "\x1b[49;6m",
                    "\x1b[49;5;6m",
                    "\x1b[49;7m",
                    "\x1b[49;8m",
                    "\x1b[49;9m",
                    "\x1b[49;1;2;3;5;6;7;8;9m",
                    "\x1b[49;4m",
                    "\x1b[49;4:2m",
                    "\x1b[49;4:3m",
                    "\x1b[49;4:4m",
                    "\x1b[49;4:5m",
                    "\x1b[31;49m",
                    "\x1b[91;49m",
                    "\x1b[44m",
                    "\x1b[107m",
                    "\x1b[38;5;208;49m",
                    "\x1b[48;5;17m",
                    "\x1b[38;2;148;138;227;49m",
                    "",
                    "\x1b[38;2;128;0;0;49m",
                    "\x1b[49;58;2;252;97;141;4:3m",
                    "\x1b[49;58;5;9;4m",
                    "\x1b[49;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;49m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "fg rgb exact ansi",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;1m",
                    "\x1b[39;2m",
                    "\x1b[39;1;2m",
                    "\x1b[39;3m",
                    "\x1b[39;5m",
                    "\x1b[39;6m",
                    "\x1b[39;5;6m",
                    "\x1b[39;7m",
                    "\x1b[39;8m",
                    "\x1b[39;9m",
                    "\x1b[39;1;2;3;5;6;7;8;9m",
                    "\x1b[39;4m",
                    "\x1b[39;4:2m",
                    "\x1b[39;4:3m",
                    "\x1b[39;4:4m",
                    "\x1b[39;4:5m",
                    "",
                    "\x1b[91m",
                    "\x1b[39;44m",
                    "\x1b[39;107m",
                    "\x1b[38;5;208m",
                    "\x1b[39;48;5;17m",
                    "\x1b[38;2;148;138;227m",
                    "\x1b[39;48;2;34;34;34m",
                    "",
                    "\x1b[39;58;2;252;97;141;4:3m",
                    "\x1b[39;58;5;9;4m",
                    "\x1b[39;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "ul color rgb",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[59;24;1m",
                    "\x1b[59;24;2m",
                    "\x1b[59;24;1;2m",
                    "\x1b[59;24;3m",
                    "\x1b[59;24;5m",
                    "\x1b[59;24;6m",
                    "\x1b[59;24;5;6m",
                    "\x1b[59;24;7m",
                    "\x1b[59;24;8m",
                    "\x1b[59;24;9m",
                    "\x1b[59;24;1;2;3;5;6;7;8;9m",
                    "\x1b[59;4m",
                    "\x1b[59;4:2m",
                    "\x1b[59m",
                    "\x1b[59;4:4m",
                    "\x1b[59;4:5m",
                    "\x1b[31;59;24m",
                    "\x1b[91;59;24m",
                    "\x1b[44;59;24m",
                    "\x1b[107;59;24m",
                    "\x1b[38;5;208;59;24m",
                    "\x1b[48;5;17;59;24m",
                    "\x1b[38;2;148;138;227;59;24m",
                    "\x1b[48;2;34;34;34;59;24m",
                    "\x1b[38;2;128;0;0;59;24m",
                    "",
                    "\x1b[58;5;9;4m",
                    "\x1b[58;2;1;2;3;24m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;59;24;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;59;24m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "ul color indexed",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[59;24;1m",
                    "\x1b[59;24;2m",
                    "\x1b[59;24;1;2m",
                    "\x1b[59;24;3m",
                    "\x1b[59;24;5m",
                    "\x1b[59;24;6m",
                    "\x1b[59;24;5;6m",
                    "\x1b[59;24;7m",
                    "\x1b[59;24;8m",
                    "\x1b[59;24;9m",
                    "\x1b[59;24;1;2;3;5;6;7;8;9m",
                    "\x1b[59m",
                    "\x1b[59;4:2m",
                    "\x1b[59;4:3m",
                    "\x1b[59;4:4m",
                    "\x1b[59;4:5m",
                    "\x1b[31;59;24m",
                    "\x1b[91;59;24m",
                    "\x1b[44;59;24m",
                    "\x1b[107;59;24m",
                    "\x1b[38;5;208;59;24m",
                    "\x1b[48;5;17;59;24m",
                    "\x1b[38;2;148;138;227;59;24m",
                    "\x1b[48;2;34;34;34;59;24m",
                    "\x1b[38;2;128;0;0;59;24m",
                    "\x1b[58;2;252;97;141;4:3m",
                    "",
                    "\x1b[58;2;1;2;3;24m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;59;24;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;59;24m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "ul color without underline",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[59;1m",
                    "\x1b[59;2m",
                    "\x1b[59;1;2m",
                    "\x1b[59;3m",
                    "\x1b[59;5m",
                    "\x1b[59;6m",
                    "\x1b[59;5;6m",
                    "\x1b[59;7m",
                    "\x1b[59;8m",
                    "\x1b[59;9m",
                    "\x1b[59;1;2;3;5;6;7;8;9m",
                    "\x1b[59;4m",
                    "\x1b[59;4:2m",
                    "\x1b[59;4:3m",
                    "\x1b[59;4:4m",
                    "\x1b[59;4:5m",
                    "\x1b[31;59m",
                    "\x1b[91;59m",
                    "\x1b[44;59m",
                    "\x1b[107;59m",
                    "\x1b[38;5;208;59m",
                    "\x1b[48;5;17;59m",
                    "\x1b[38;2;148;138;227;59m",
                    "\x1b[48;2;34;34;34;59m",
                    "\x1b[38;2;128;0;0;59m",
                    "\x1b[58;2;252;97;141;4:3m",
                    "\x1b[58;5;9;4m",
                    "",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;59;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "\x1b[38;2;64;64;64;59m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "fg+bg+bold",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;49m",
                    "\x1b[39;49;22;2m",
                    "\x1b[39;49;2m",
                    "\x1b[39;49;22;3m",
                    "\x1b[39;49;22;5m",
                    "\x1b[39;49;22;6m",
                    "\x1b[39;49;22;5;6m",
                    "\x1b[39;49;22;7m",
                    "\x1b[39;49;22;8m",
                    "\x1b[39;49;22;9m",
                    "\x1b[39;49;2;3;5;6;7;8;9m",
                    "\x1b[39;49;22;4m",
                    "\x1b[39;49;22;4:2m",
                    "\x1b[39;49;22;4:3m",
                    "\x1b[39;49;22;4:4m",
                    "\x1b[39;49;22;4:5m",
                    "\x1b[31;49;22m",
                    "\x1b[91;49;22m",
                    "\x1b[39;44;22m",
                    "\x1b[39;107;22m",
                    "\x1b[38;5;208;49;22m",
                    "\x1b[39;48;5;17;22m",
                    "\x1b[38;2;148;138;227;49;22m",
                    "\x1b[39;22m",
                    "\x1b[38;2;128;0;0;49;22m",
                    "\x1b[39;49;58;2;252;97;141;22;4:3m",
                    "\x1b[39;49;58;5;9;22;4m",
                    "\x1b[39;49;58;2;1;2;3;22m",
                    "",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;22;3;7;4:2m",
                    "\x1b[38;2;64;64;64;49;22m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "everything",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;49;59;23;24;27;1m",
                    "\x1b[39;49;59;23;24;27;2m",
                    "\x1b[39;49;59;23;24;27;1;2m",
                    "\x1b[39;49;59;24;27m",
                    "\x1b[39;49;59;23;24;27;5m",
                    "\x1b[39;49;59;23;24;27;6m",
                    "\x1b[39;49;59;23;24;27;5;6m",
                    "\x1b[39;49;59;23;24m",
                    "\x1b[39;49;59;23;24;27;8m",
                    "\x1b[39;49;59;23;24;27;9m",
                    "\x1b[39;49;59;24;1;2;5;6;8;9m",
                    "\x1b[39;49;59;23;27;4m",
                    "\x1b[39;49;59;23;27m",
                    "\x1b[39;49;59;23;27;4:3m",
                    "\x1b[39;49;59;23;27;4:4m",
                    "\x1b[39;49;59;23;27;4:5m",
                    "\x1b[31;49;59;23;24;27m",
                    "\x1b[91;49;59;23;24;27m",
                    "\x1b[39;44;59;23;24;27m",
                    "\x1b[39;107;59;23;24;27m",
                    "\x1b[38;5;208;49;59;23;24;27m",
                    "\x1b[39;48;5;17;59;23;24;27m",
                    "\x1b[38;2;148;138;227;49;59;23;24;27m",
                    "\x1b[39;48;2;34;34;34;59;23;24;27m",
                    "\x1b[38;2;128;0;0;49;59;23;24;27m",
                    "\x1b[39;49;58;2;252;97;141;23;27;4:3m",
                    "\x1b[39;49;58;5;9;23;27;4m",
                    "\x1b[39;49;58;2;1;2;3;23;24;27m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;59;23;24;27;1m",
                    "",
                    "\x1b[38;2;64;64;64;49;59;23;24;27m",
                ]
            ),
        )
    )
    rows.append(
        W18DiffRow(
            "fg rgba translucent",
            List[String](
                [
                    "\x1b[m",
                    "\x1b[39;1m",
                    "\x1b[39;2m",
                    "\x1b[39;1;2m",
                    "\x1b[39;3m",
                    "\x1b[39;5m",
                    "\x1b[39;6m",
                    "\x1b[39;5;6m",
                    "\x1b[39;7m",
                    "\x1b[39;8m",
                    "\x1b[39;9m",
                    "\x1b[39;1;2;3;5;6;7;8;9m",
                    "\x1b[39;4m",
                    "\x1b[39;4:2m",
                    "\x1b[39;4:3m",
                    "\x1b[39;4:4m",
                    "\x1b[39;4:5m",
                    "\x1b[31m",
                    "\x1b[91m",
                    "\x1b[39;44m",
                    "\x1b[39;107m",
                    "\x1b[38;5;208m",
                    "\x1b[39;48;5;17m",
                    "\x1b[38;2;148;138;227m",
                    "\x1b[39;48;2;34;34;34m",
                    "\x1b[38;2;128;0;0m",
                    "\x1b[39;58;2;252;97;141;4:3m",
                    "\x1b[39;58;5;9;4m",
                    "\x1b[39;58;2;1;2;3m",
                    "\x1b[38;2;247;241;255;48;2;34;34;34;1m",
                    "\x1b[38;2;1;2;3;48;5;100;58;5;2;3;7;4:2m",
                    "",
                ]
            ),
        )
    )
    specials.append(W18DiffSpecial("nil->nil", ""))
    specials.append(W18DiffSpecial("nil->bold", "\x1b[1m"))
    specials.append(W18DiffSpecial("bold->nil", "\x1b[m"))
    return Tuple[List[W18DiffRow], List[W18DiffSpecial]](rows^, specials^)


def w18_convert_data() raises -> Tuple[List[W18ConvertCase], List[W18LinkRow]]:
    var cases = List[W18ConvertCase]()
    var links = List[W18LinkRow]()
    cases.append(
        W18ConvertCase(
            "zero",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "bold",
            False,
            "\x1b[1m",
            False,
            "\x1b[1m",
            False,
            "\x1b[1m",
            False,
            "\x1b[1m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "faint",
            False,
            "\x1b[2m",
            False,
            "\x1b[2m",
            False,
            "\x1b[2m",
            False,
            "\x1b[2m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "bold+faint",
            False,
            "\x1b[1;2m",
            False,
            "\x1b[1;2m",
            False,
            "\x1b[1;2m",
            False,
            "\x1b[1;2m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "italic",
            False,
            "\x1b[3m",
            False,
            "\x1b[3m",
            False,
            "\x1b[3m",
            False,
            "\x1b[3m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "blink",
            False,
            "\x1b[5m",
            False,
            "\x1b[5m",
            False,
            "\x1b[5m",
            False,
            "\x1b[5m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "rapid blink",
            False,
            "\x1b[6m",
            False,
            "\x1b[6m",
            False,
            "\x1b[6m",
            False,
            "\x1b[6m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "blink+rapid",
            False,
            "\x1b[5;6m",
            False,
            "\x1b[5;6m",
            False,
            "\x1b[5;6m",
            False,
            "\x1b[5;6m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "reverse",
            False,
            "\x1b[7m",
            False,
            "\x1b[7m",
            False,
            "\x1b[7m",
            False,
            "\x1b[7m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "conceal",
            False,
            "\x1b[8m",
            False,
            "\x1b[8m",
            False,
            "\x1b[8m",
            False,
            "\x1b[8m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "strike",
            False,
            "\x1b[9m",
            False,
            "\x1b[9m",
            False,
            "\x1b[9m",
            False,
            "\x1b[9m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "all attrs",
            False,
            "\x1b[1;2;3;5;6;7;8;9m",
            False,
            "\x1b[1;2;3;5;6;7;8;9m",
            False,
            "\x1b[1;2;3;5;6;7;8;9m",
            False,
            "\x1b[1;2;3;5;6;7;8;9m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "underline single",
            False,
            "\x1b[4m",
            False,
            "\x1b[4m",
            False,
            "\x1b[4m",
            False,
            "\x1b[4m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "underline double",
            False,
            "\x1b[4:2m",
            False,
            "\x1b[4:2m",
            False,
            "\x1b[4:2m",
            False,
            "\x1b[4:2m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "underline curly",
            False,
            "\x1b[4:3m",
            False,
            "\x1b[4:3m",
            False,
            "\x1b[4:3m",
            False,
            "\x1b[4:3m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "underline dotted",
            False,
            "\x1b[4:4m",
            False,
            "\x1b[4:4m",
            False,
            "\x1b[4:4m",
            False,
            "\x1b[4:4m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "underline dashed",
            False,
            "\x1b[4:5m",
            False,
            "\x1b[4:5m",
            False,
            "\x1b[4:5m",
            False,
            "\x1b[4:5m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "fg ansi red",
            False,
            "\x1b[31m",
            False,
            "\x1b[31m",
            False,
            "\x1b[31m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "fg ansi bright red",
            False,
            "\x1b[91m",
            False,
            "\x1b[91m",
            False,
            "\x1b[91m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "bg ansi blue",
            False,
            "\x1b[44m",
            False,
            "\x1b[44m",
            False,
            "\x1b[44m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "bg ansi bright white",
            False,
            "\x1b[107m",
            False,
            "\x1b[107m",
            False,
            "\x1b[107m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "fg indexed 208",
            False,
            "\x1b[38;5;208m",
            False,
            "\x1b[38;5;208m",
            False,
            "\x1b[91m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "bg indexed 17",
            False,
            "\x1b[48;5;17m",
            False,
            "\x1b[48;5;17m",
            False,
            "\x1b[44m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "fg rgb monokai purple",
            False,
            "\x1b[38;2;148;138;227m",
            False,
            "\x1b[38;5;104m",
            False,
            "\x1b[94m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "bg rgb monokai bg",
            False,
            "\x1b[48;2;34;34;34m",
            False,
            "\x1b[48;5;235m",
            False,
            "\x1b[40m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "fg rgb exact ansi",
            False,
            "\x1b[38;2;128;0;0m",
            False,
            "\x1b[38;5;88m",
            False,
            "\x1b[31m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "ul color rgb",
            False,
            "\x1b[4:3;58;2;252;97;141m",
            False,
            "\x1b[4:3;58;5;204m",
            False,
            "\x1b[4:3;58;5;9m",
            False,
            "\x1b[4:3m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "ul color indexed",
            False,
            "\x1b[4;58;5;9m",
            False,
            "\x1b[4;58;5;9m",
            False,
            "\x1b[4;58;5;9m",
            False,
            "\x1b[4m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "ul color without underline",
            False,
            "\x1b[58;2;1;2;3m",
            False,
            "\x1b[58;5;16m",
            False,
            "\x1b[58;5;0m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "fg+bg+bold",
            False,
            "\x1b[1;38;2;247;241;255;48;2;34;34;34m",
            False,
            "\x1b[1;38;5;255;48;5;235m",
            False,
            "\x1b[1;97;40m",
            False,
            "\x1b[1m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "everything",
            False,
            "\x1b[3;7;4:2;38;2;1;2;3;48;5;100;58;5;2m",
            False,
            "\x1b[3;7;4:2;38;5;16;48;5;100;58;5;2m",
            False,
            "\x1b[3;7;4:2;30;43;58;5;2m",
            False,
            "\x1b[3;7;4:2m",
            True,
            "\x1b[m",
        )
    )
    cases.append(
        W18ConvertCase(
            "fg rgba translucent",
            False,
            "\x1b[38;2;64;64;64m",
            False,
            "\x1b[38;5;244m",
            False,
            "\x1b[37m",
            True,
            "\x1b[m",
            True,
            "\x1b[m",
        )
    )
    links.append(W18LinkRow("TrueColor", "https://example.com", "id=1"))
    links.append(W18LinkRow("ANSI256", "https://example.com", "id=1"))
    links.append(W18LinkRow("ANSI", "https://example.com", "id=1"))
    links.append(W18LinkRow("Ascii", "https://example.com", "id=1"))
    links.append(W18LinkRow("NoTTY", "", ""))
    return Tuple[List[W18ConvertCase], List[W18LinkRow]](cases^, links^)


def w18_new_cell_data() raises -> Tuple[List[W18NewCellCase], W18Cell]:
    var cases = List[W18NewCellCase]()
    var empty = W18Cell(
        " ",
        1,
        W18Style(
            True,
            0,
            0,
            W18Color(-1, 0, 0, 0, 0),
            W18Color(-1, 0, 0, 0, 0),
            W18Color(-1, 0, 0, 0, 0),
            "\x1b[m",
        ),
        "",
        "",
    )
    cases.append(W18NewCellCase("", "", 0, True, 0, "", 0, True, 0))
    cases.append(W18NewCellCase(" ", " ", 1, False, 1, " ", 1, False, 1))
    cases.append(W18NewCellCase("a", "a", 1, False, 1, "a", 1, False, 1))
    cases.append(W18NewCellCase("ab", "ab", 2, False, 2, "ab", 2, False, 2))
    cases.append(W18NewCellCase("é", "é", 1, False, 1, "é", 1, False, 1))
    cases.append(W18NewCellCase("é", "é", 1, False, 1, "é", 1, False, 1))
    cases.append(W18NewCellCase("日", "日", 2, False, 2, "日", 2, False, 2))
    cases.append(W18NewCellCase("日本", "日本", 4, False, 4, "日本", 4, False, 4))
    cases.append(W18NewCellCase("😀", "😀", 2, False, 2, "😀", 2, False, 2))
    cases.append(W18NewCellCase("👍🏽", "👍🏽", 4, False, 4, "👍🏽", 2, False, 2))
    cases.append(W18NewCellCase("👨‍👩‍👧", "👨‍👩‍👧", 6, False, 6, "👨‍👩‍👧", 2, False, 2))
    cases.append(W18NewCellCase("🇯🇵", "🇯🇵", 2, False, 2, "🇯🇵", 2, False, 2))
    cases.append(W18NewCellCase("❤", "❤", 1, False, 1, "❤", 1, False, 1))
    cases.append(W18NewCellCase("❤️", "❤️", 1, False, 1, "❤️", 2, False, 2))
    cases.append(W18NewCellCase("​", "​", 0, False, 0, "​", 0, False, 0))
    cases.append(W18NewCellCase("\t", "\t", 0, False, 0, "\t", 0, False, 0))
    cases.append(W18NewCellCase("\x1b", "\x1b", 0, False, 0, "\x1b", 0, False, 0))
    cases.append(W18NewCellCase("กั", "กั", 1, False, 1, "กั", 1, False, 1))
    cases.append(W18NewCellCase("́", "́", 0, False, 0, "́", 0, False, 0))
    cases.append(W18NewCellCase("Ａ", "Ａ", 2, False, 2, "Ａ", 2, False, 2))
    cases.append(W18NewCellCase("ｱ", "ｱ", 1, False, 1, "ｱ", 1, False, 1))
    cases.append(W18NewCellCase("⌚", "⌚", 2, False, 2, "⌚", 2, False, 2))
    cases.append(W18NewCellCase("☃", "☃", 1, False, 1, "☃", 1, False, 1))
    return Tuple[List[W18NewCellCase], W18Cell](cases^, empty^)


def w18_equality_cases() raises -> List[W18EqualityCase]:
    var cases = List[W18EqualityCase]()
    cases.append(
        W18EqualityCase(
            "equal plain",
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            True,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "different content",
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            False,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "different width",
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            False,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "same color different types",
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 128, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;128;0;0m",
                ),
                "",
                "",
            ),
            True,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "rgb vs rgba same value",
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 1, 2, 3, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;1;2;3m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 1, 2, 3, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;1;2;3m",
                ),
                "",
                "",
            ),
            True,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "nil vs black",
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;0;0;0m",
                ),
                "",
                "",
            ),
            False,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "different link",
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "a",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "b",
                "",
            ),
            False,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "link params",
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "a",
                "id=1",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "a",
                "",
            ),
            False,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "zero vs empty",
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            False,
            True,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "zero vs zero",
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            True,
            True,
            True,
        )
    )
    cases.append(
        W18EqualityCase(
            "attrs differ",
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            False,
            False,
            False,
        )
    )
    cases.append(
        W18EqualityCase(
            "underline differs",
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    3,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:3m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    1,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4m",
                ),
                "",
                "",
            ),
            False,
            False,
            False,
        )
    )
    return cases^


def w18_width_cases() raises -> List[W18WidthCase]:
    var cases = List[W18WidthCase]()
    cases.append(W18WidthCase("abc", 3, 3, 3, 3))
    cases.append(W18WidthCase("日本語", 6, 6, 6, 6))
    cases.append(W18WidthCase("😀", 2, 2, 2, 2))
    cases.append(W18WidthCase("👍🏽", 4, 2, 4, 2))
    cases.append(W18WidthCase("👨‍👩‍👧‍👦", 8, 2, 8, 2))
    cases.append(W18WidthCase("🇯🇵🇺🇸", 4, 4, 4, 4))
    cases.append(W18WidthCase("❤️", 1, 2, 1, 2))
    cases.append(W18WidthCase("❤", 1, 1, 1, 1))
    cases.append(W18WidthCase("☃️", 1, 2, 1, 2))
    cases.append(W18WidthCase("é", 1, 1, 1, 1))
    cases.append(W18WidthCase("กั", 1, 1, 1, 1))
    cases.append(W18WidthCase("​", 0, 0, 0, 0))
    cases.append(W18WidthCase("a‍b", 2, 2, 2, 2))
    cases.append(W18WidthCase("Ａｂｃ", 6, 6, 6, 6))
    cases.append(W18WidthCase("ｱｲｳ", 3, 3, 3, 3))
    cases.append(W18WidthCase("⌚", 2, 2, 2, 2))
    cases.append(W18WidthCase("1️⃣", 1, 2, 1, 2))
    cases.append(W18WidthCase("🏳️‍🌈", 3, 2, 3, 2))
    cases.append(W18WidthCase("­", 0, 0, 0, 0))
    cases.append(W18WidthCase("한국어", 6, 6, 6, 6))
    cases.append(W18WidthCase("각", 4, 2, 4, 2))
    cases.append(W18WidthCase("Ω≈ç√", 4, 4, 4, 4))
    cases.append(W18WidthCase("\x1b[31mred\x1b[m", 3, 3, 3, 3))
    cases.append(W18WidthCase("tab\there", 7, 7, 7, 7))
    cases.append(W18WidthCase("😶‍🌫️", 3, 2, 3, 2))
    cases.append(W18WidthCase("🧑🏻‍💻", 6, 2, 6, 2))
    return cases^


def w18_ops_cases() raises -> List[W18OpsCase]:
    var cases = List[W18OpsCase]()
    var lines_0 = List[String]([" 日"])
    var renders_0 = List[String]([" 日   "])
    var rows_0 = List[List[W18Cell]]()
    var rows_0_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_0.append(rows_0_r0^)
    cases.append(
        W18OpsCase(
            "wide cell writes zero placeholder", 6, 1, lines_0^, renders_0^, rows_0^
        )
    )
    var lines_1 = List[String](["  x"])
    var renders_1 = List[String]([" \x1b[31m \x1b[mx   "])
    var rows_1 = List[List[W18Cell]]()
    var rows_1_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
            W18Cell(
                "x",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_1.append(rows_1_r0^)
    cases.append(
        W18OpsCase(
            "overwrite wide cell tail blanks the whole wide cell keeping style",
            6,
            1,
            lines_1^,
            renders_1^,
            rows_1^,
        )
    )
    var lines_2 = List[String]([" y "])
    var renders_2 = List[String]([" y\x1b[31m \x1b[m   "])
    var rows_2 = List[List[W18Cell]]()
    var rows_2_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "y",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_2.append(rows_2_r0^)
    cases.append(
        W18OpsCase("overwrite wide cell head", 6, 1, lines_2^, renders_2^, rows_2^)
    )
    var lines_3 = List[String](["    "])
    var renders_3 = List[String](["   \x1b[31m \x1b[m"])
    var rows_3 = List[List[W18Cell]]()
    var rows_3_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_3.append(rows_3_r0^)
    cases.append(
        W18OpsCase(
            "wide cell at right edge does not fit", 4, 1, lines_3^, renders_3^, rows_3^
        )
    )
    var lines_4 = List[String](["a cd"])
    var renders_4 = List[String](["a cd"])
    var rows_4 = List[List[W18Cell]]()
    var rows_4_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_4.append(rows_4_r0^)
    cases.append(
        W18OpsCase(
            "set nil writes EmptyCell; out of range is a no-op",
            4,
            1,
            lines_4^,
            renders_4^,
            rows_4^,
        )
    )
    var lines_5 = List[String](["ab    "])
    var renders_5 = List[String](["ab   \x1b[44m \x1b[m  "])
    var rows_5 = List[List[W18Cell]]()
    var rows_5_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(0, 4, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[44m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_5.append(rows_5_r0^)
    cases.append(
        W18OpsCase(
            "trailing spaces trimmed by String but styled spaces rendered",
            8,
            1,
            lines_5^,
            renders_5^,
            rows_5^,
        )
    )
    var lines_6 = List[String](["llin日"])
    var renders_6 = List[String](
        ["\x1b]8;id=1;https://a.example\x07ll\x1b[3mi\x1b[m\x1b]8;;\x07n日"]
    )
    var rows_6 = List[List[W18Cell]]()
    var rows_6_r0 = List[W18Cell](
        [
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://a.example",
                "id=1",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://a.example",
                "id=1",
            ),
            W18Cell(
                "i",
                1,
                W18Style(
                    False,
                    4,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[3m",
                ),
                "https://a.example",
                "id=1",
            ),
            W18Cell(
                "n",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_6.append(rows_6_r0^)
    cases.append(
        W18OpsCase(
            "line render with link, style and wide tail",
            6,
            1,
            lines_6^,
            renders_6^,
            rows_6^,
        )
    )
    var lines_7 = List[String](["abcd", "efgh"])
    var renders_7 = List[String](["abcd  ", "efgh  "])
    var rows_7 = List[List[W18Cell]]()
    var rows_7_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_7.append(rows_7_r0^)
    var rows_7_r1 = List[W18Cell](
        [
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "g",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "h",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_7.append(rows_7_r1^)
    cases.append(
        W18OpsCase(
            "resize grow width, shrink height", 6, 2, lines_7^, renders_7^, rows_7^
        )
    )
    var lines_8 = List[String](["ab", "ef", "", ""])
    var renders_8 = List[String](["ab", "ef", "  ", "  "])
    var rows_8 = List[List[W18Cell]]()
    var rows_8_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_8.append(rows_8_r0^)
    var rows_8_r1 = List[W18Cell](
        [
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_8.append(rows_8_r1^)
    var rows_8_r2 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_8.append(rows_8_r2^)
    var rows_8_r3 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_8.append(rows_8_r3^)
    cases.append(
        W18OpsCase(
            "resize shrink width, grow height", 2, 4, lines_8^, renders_8^, rows_8^
        )
    )
    var lines_9 = List[String](["00000", "", "", "11111", "22222"])
    var renders_9 = List[String](["00000", "     ", "     ", "11111", "22222"])
    var rows_9 = List[List[W18Cell]]()
    var rows_9_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_9.append(rows_9_r0^)
    var rows_9_r1 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_9.append(rows_9_r1^)
    var rows_9_r2 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_9.append(rows_9_r2^)
    var rows_9_r3 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_9.append(rows_9_r3^)
    var rows_9_r4 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_9.append(rows_9_r4^)
    cases.append(W18OpsCase("InsertLine(1,2,nil)", 5, 5, lines_9^, renders_9^, rows_9^))
    var lines_10 = List[String](["00000", "11111", "22222", ".....", "....."])
    var renders_10 = List[String](["00000", "11111", "22222", ".....", "....."])
    var rows_10 = List[List[W18Cell]]()
    var rows_10_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r0^)
    var rows_10_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r1^)
    var rows_10_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r2^)
    var rows_10_r3 = List[W18Cell](
        [
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r3^)
    var rows_10_r4 = List[W18Cell](
        [
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r4^)
    cases.append(
        W18OpsCase(
            "InsertLine(3,10,'.') clamps n", 5, 5, lines_10^, renders_10^, rows_10^
        )
    )
    var lines_11 = List[String](["00000", "33333", "44444", ".....", "....."])
    var renders_11 = List[String](["00000", "33333", "44444", ".....", "....."])
    var rows_11 = List[List[W18Cell]]()
    var rows_11_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r0^)
    var rows_11_r1 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r1^)
    var rows_11_r2 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r2^)
    var rows_11_r3 = List[W18Cell](
        [
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r3^)
    var rows_11_r4 = List[W18Cell](
        [
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r4^)
    cases.append(
        W18OpsCase("DeleteLine(1,2,'.')", 5, 5, lines_11^, renders_11^, rows_11^)
    )
    var lines_12 = List[String](["00000", "1...1", "21112", "32223", "44444"])
    var renders_12 = List[String](["00000", "1...1", "21112", "32223", "44444"])
    var rows_12 = List[List[W18Cell]]()
    var rows_12_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_12.append(rows_12_r0^)
    var rows_12_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_12.append(rows_12_r1^)
    var rows_12_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_12.append(rows_12_r2^)
    var rows_12_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_12.append(rows_12_r3^)
    var rows_12_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_12.append(rows_12_r4^)
    cases.append(
        W18OpsCase(
            "InsertLineArea(1,1,'.',Rect(1,1,3,3))",
            5,
            5,
            lines_12^,
            renders_12^,
            rows_12^,
        )
    )
    var lines_13 = List[String](["00000", "12221", "23332", "3...3", "44444"])
    var renders_13 = List[String](["00000", "12221", "23332", "3...3", "44444"])
    var rows_13 = List[List[W18Cell]]()
    var rows_13_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_13.append(rows_13_r0^)
    var rows_13_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_13.append(rows_13_r1^)
    var rows_13_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_13.append(rows_13_r2^)
    var rows_13_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_13.append(rows_13_r3^)
    var rows_13_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_13.append(rows_13_r4^)
    cases.append(
        W18OpsCase(
            "DeleteLineArea(1,1,'.',Rect(1,1,3,3))",
            5,
            5,
            lines_13^,
            renders_13^,
            rows_13^,
        )
    )
    var lines_14 = List[String](["00000", "11111", "2  22", "33333", "44444"])
    var renders_14 = List[String](["00000", "11111", "2  22", "33333", "44444"])
    var rows_14 = List[List[W18Cell]]()
    var rows_14_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_14.append(rows_14_r0^)
    var rows_14_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_14.append(rows_14_r1^)
    var rows_14_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_14.append(rows_14_r2^)
    var rows_14_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_14.append(rows_14_r3^)
    var rows_14_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_14.append(rows_14_r4^)
    cases.append(
        W18OpsCase("InsertCell(1,2,2,nil)", 5, 5, lines_14^, renders_14^, rows_14^)
    )
    var lines_15 = List[String](["00000", "11111", "222..", "33333", "44444"])
    var renders_15 = List[String](["00000", "11111", "222..", "33333", "44444"])
    var rows_15 = List[List[W18Cell]]()
    var rows_15_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_15.append(rows_15_r0^)
    var rows_15_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_15.append(rows_15_r1^)
    var rows_15_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_15.append(rows_15_r2^)
    var rows_15_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_15.append(rows_15_r3^)
    var rows_15_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_15.append(rows_15_r4^)
    cases.append(
        W18OpsCase("DeleteCell(1,2,2,'.')", 5, 5, lines_15^, renders_15^, rows_15^)
    )
    var lines_16 = List[String](["00000", "11111", "2.222", "33333", "44444"])
    var renders_16 = List[String](["00000", "11111", "2.222", "33333", "44444"])
    var rows_16 = List[List[W18Cell]]()
    var rows_16_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_16.append(rows_16_r0^)
    var rows_16_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_16.append(rows_16_r1^)
    var rows_16_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_16.append(rows_16_r2^)
    var rows_16_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_16.append(rows_16_r3^)
    var rows_16_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_16.append(rows_16_r4^)
    cases.append(
        W18OpsCase(
            "InsertCellArea(1,2,1,'.',Rect(0,0,3,5))",
            5,
            5,
            lines_16^,
            renders_16^,
            rows_16^,
        )
    )
    var lines_17 = List[String](["00000", "11111", "...22", "33333", "44444"])
    var renders_17 = List[String](["00000", "11111", "...22", "33333", "44444"])
    var rows_17 = List[List[W18Cell]]()
    var rows_17_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_17.append(rows_17_r0^)
    var rows_17_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_17.append(rows_17_r1^)
    var rows_17_r2 = List[W18Cell](
        [
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_17.append(rows_17_r2^)
    var rows_17_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_17.append(rows_17_r3^)
    var rows_17_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_17.append(rows_17_r4^)
    cases.append(
        W18OpsCase(
            "DeleteCellArea(0,2,9,'.',Rect(0,0,3,5)) clamps n",
            5,
            5,
            lines_17^,
            renders_17^,
            rows_17^,
        )
    )
    var lines_18 = List[String](["00000", "11111", "22222", "333##", "444##"])
    var renders_18 = List[String](["00000", "11111", "22222", "333##", "444##"])
    var rows_18 = List[List[W18Cell]]()
    var rows_18_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_18.append(rows_18_r0^)
    var rows_18_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_18.append(rows_18_r1^)
    var rows_18_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_18.append(rows_18_r2^)
    var rows_18_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "#",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "#",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_18.append(rows_18_r3^)
    var rows_18_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "#",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "#",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_18.append(rows_18_r4^)
    cases.append(
        W18OpsCase("FillArea clipped to bounds", 5, 5, lines_18^, renders_18^, rows_18^)
    )
    var lines_19 = List[String](["00000", "11111", "22222", "33333", "44444"])
    var renders_19 = List[String](["00000", "11111", "22222", "33333", "44444"])
    var rows_19 = List[List[W18Cell]]()
    var rows_19_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_19.append(rows_19_r0^)
    var rows_19_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_19.append(rows_19_r1^)
    var rows_19_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_19.append(rows_19_r2^)
    var rows_19_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_19.append(rows_19_r3^)
    var rows_19_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_19.append(rows_19_r4^)
    cases.append(
        W18OpsCase(
            "FillArea zero-size area is a no-op", 5, 5, lines_19^, renders_19^, rows_19^
        )
    )
    var lines_20 = List[String](["00000", "1  11", "2  22", "33333", "44444"])
    var renders_20 = List[String](["00000", "1  11", "2  22", "33333", "44444"])
    var rows_20 = List[List[W18Cell]]()
    var rows_20_r0 = List[W18Cell](
        [
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "0",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_20.append(rows_20_r0^)
    var rows_20_r1 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_20.append(rows_20_r1^)
    var rows_20_r2 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_20.append(rows_20_r2^)
    var rows_20_r3 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_20.append(rows_20_r3^)
    var rows_20_r4 = List[W18Cell](
        [
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "4",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_20.append(rows_20_r4^)
    cases.append(W18OpsCase("ClearArea", 5, 5, lines_20^, renders_20^, rows_20^))
    var lines_21 = List[String](["日日", "日日", "日日", "日日", "日日"])
    var renders_21 = List[String](["日日 ", "日日 ", "日日 ", "日日 ", "日日 "])
    var rows_21 = List[List[W18Cell]]()
    var rows_21_r0 = List[W18Cell](
        [
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_21.append(rows_21_r0^)
    var rows_21_r1 = List[W18Cell](
        [
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_21.append(rows_21_r1^)
    var rows_21_r2 = List[W18Cell](
        [
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_21.append(rows_21_r2^)
    var rows_21_r3 = List[W18Cell](
        [
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_21.append(rows_21_r3^)
    var rows_21_r4 = List[W18Cell](
        [
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_21.append(rows_21_r4^)
    cases.append(
        W18OpsCase("Fill with a wide cell", 5, 5, lines_21^, renders_21^, rows_21^)
    )
    var lines_22 = List[String](["11", "22", "33"])
    var renders_22 = List[String](["11", "22", "33"])
    var rows_22 = List[List[W18Cell]]()
    var rows_22_r0 = List[W18Cell](
        [
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "1",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_22.append(rows_22_r0^)
    var rows_22_r1 = List[W18Cell](
        [
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "2",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_22.append(rows_22_r1^)
    var rows_22_r2 = List[W18Cell](
        [
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "3",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_22.append(rows_22_r2^)
    cases.append(
        W18OpsCase("CloneArea(Rect(1,1,2,3))", 2, 3, lines_22^, renders_22^, rows_22^)
    )
    var lines_23 = List[String](["", "", "", "", ""])
    var renders_23 = List[String](["     ", "     ", "     ", "     ", "     "])
    var rows_23 = List[List[W18Cell]]()
    var rows_23_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_23.append(rows_23_r0^)
    var rows_23_r1 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_23.append(rows_23_r1^)
    var rows_23_r2 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_23.append(rows_23_r2^)
    var rows_23_r3 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_23.append(rows_23_r3^)
    var rows_23_r4 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_23.append(rows_23_r4^)
    cases.append(W18OpsCase("Clear", 5, 5, lines_23^, renders_23^, rows_23^))
    return cases^


def w18_touched_steps() raises -> List[W18TouchedStep]:
    var steps = List[W18TouchedStep]()
    steps.append(
        W18TouchedStep(
            "new 6x4",
            0,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](False, 0, 0),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "SetCell(2,1) SetCell(4,1)",
            1,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](True, 2, 5),
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](False, 0, 0),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "SetCell(0,3,wide)",
            2,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](True, 2, 5),
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](True, 0, 2),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "TouchLine(1,2,3)",
            3,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](True, 2, 5),
                    Tuple[Bool, Int, Int](True, 1, 4),
                    Tuple[Bool, Int, Int](True, 0, 2),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "reset; InsertLine(1,1)",
            4,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](True, 0, 6),
                    Tuple[Bool, Int, Int](True, 0, 6),
                    Tuple[Bool, Int, Int](True, 0, 6),
                    Tuple[Bool, Int, Int](True, 0, 6),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "reset; DeleteCell(1,0,2)",
            1,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](True, 1, 3),
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](False, 0, 0),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "reset; FillArea(Rect(2,2,2,2))",
            2,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](False, 0, 0),
                    Tuple[Bool, Int, Int](True, 2, 4),
                    Tuple[Bool, Int, Int](True, 2, 4),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "reset; Resize(8,6)",
            6,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](True, 6, 8),
                    Tuple[Bool, Int, Int](True, 6, 8),
                    Tuple[Bool, Int, Int](True, 6, 8),
                    Tuple[Bool, Int, Int](True, 6, 8),
                    Tuple[Bool, Int, Int](True, 0, 8),
                    Tuple[Bool, Int, Int](True, 0, 8),
                ]
            ),
        )
    )
    steps.append(
        W18TouchedStep(
            "reset; Clear",
            6,
            List[Tuple[Bool, Int, Int]](
                [
                    Tuple[Bool, Int, Int](True, 0, 8),
                    Tuple[Bool, Int, Int](True, 0, 8),
                    Tuple[Bool, Int, Int](True, 0, 8),
                    Tuple[Bool, Int, Int](True, 0, 8),
                    Tuple[Bool, Int, Int](True, 0, 8),
                    Tuple[Bool, Int, Int](True, 0, 8),
                ]
            ),
        )
    )
    return steps^


def w18_windows_data() raises -> (
    Tuple[List[W18WindowStep], List[List[W18Cell]], List[List[W18Cell]]]
):
    var steps = List[W18WindowStep]()
    steps.append(
        W18WindowStep(
            "root 8x4 + view(2,1,4,2) drawn V + window(1,2,3,2) drawn W",
            True,
            2,
            1,
            4,
            2,
            True,
            1,
            2,
            3,
            2,
            True,
            True,
        )
    )
    steps.append(
        W18WindowStep(
            "view.MoveTo(0,0)", True, 0, 0, 4, 2, False, 0, 0, 0, 0, False, False
        )
    )
    steps.append(
        W18WindowStep(
            "view.MoveBy(1,1)", True, 1, 1, 4, 2, False, 0, 0, 0, 0, False, False
        )
    )
    steps.append(
        W18WindowStep(
            "view.Resize(2,2)", True, 1, 1, 2, 2, False, 0, 0, 0, 0, False, False
        )
    )
    # root grid after the initial draws
    var root_grid = List[List[W18Cell]]()
    var root_grid_r0 = List[W18Cell](
        [
            W18Cell(
                "r",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "t",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    root_grid.append(root_grid_r0^)
    var root_grid_r1 = List[W18Cell](
        [
            W18Cell(
                "r",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    root_grid.append(root_grid_r1^)
    var root_grid_r2 = List[W18Cell](
        [
            W18Cell(
                "r",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "V",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    root_grid.append(root_grid_r2^)
    var root_grid_r3 = List[W18Cell](
        [
            W18Cell(
                "r",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "t",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                ".",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    root_grid.append(root_grid_r3^)
    var window_grid = List[List[W18Cell]]()
    var window_grid_r0 = List[W18Cell](
        [
            W18Cell(
                "",
                -1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                -1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                -1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    window_grid.append(window_grid_r0^)
    var window_grid_r1 = List[W18Cell](
        [
            W18Cell(
                "",
                -1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                -1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                -1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    window_grid.append(window_grid_r1^)
    return Tuple[List[W18WindowStep], List[List[W18Cell]], List[List[W18Cell]]](
        steps^, root_grid^, window_grid^
    )


def w18_trim_cases() raises -> List[W18TrimCase]:
    var cases = List[W18TrimCase]()
    cases.append(W18TrimCase("a  \nb \n  c  ", "a\nb\n  c"))
    cases.append(W18TrimCase("  \n", "\n"))
    cases.append(W18TrimCase("x", "x"))
    cases.append(W18TrimCase("a\t \n", "a\t\n"))
    cases.append(W18TrimCase("", ""))
    return cases^


def w18_draw_cases() raises -> List[W18DrawCase]:
    var cases = List[W18DrawCase]()
    var renders_0 = List[String](["hello     "])
    var rows_0 = List[List[W18Cell]]()
    var rows_0_r0 = List[W18Cell](
        [
            W18Cell(
                "h",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_0.append(rows_0_r0^)
    cases.append(
        W18DrawCase(
            "plain",
            0,
            "hello",
            List[UInt8](),
            10,
            1,
            False,
            rows_0^,
            renders_0^,
            1,
            5,
            1,
        )
    )
    var renders_1 = List[String](["hello     "])
    var rows_1 = List[List[W18Cell]]()
    var rows_1_r0 = List[W18Cell](
        [
            W18Cell(
                "h",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_1.append(rows_1_r0^)
    cases.append(
        W18DrawCase(
            "plain",
            1,
            "hello",
            List[UInt8](),
            10,
            1,
            False,
            rows_1^,
            renders_1^,
            1,
            5,
            1,
        )
    )
    var renders_2 = List[String](["ab    ", "cd    ", "      ", "ef    ", "      "])
    var rows_2 = List[List[W18Cell]]()
    var rows_2_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_2.append(rows_2_r0^)
    var rows_2_r1 = List[W18Cell](
        [
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_2.append(rows_2_r1^)
    var rows_2_r2 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_2.append(rows_2_r2^)
    var rows_2_r3 = List[W18Cell](
        [
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_2.append(rows_2_r3^)
    var rows_2_r4 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_2.append(rows_2_r4^)
    cases.append(
        W18DrawCase(
            "multi line",
            0,
            "ab\ncd\n\nef",
            List[UInt8](),
            6,
            5,
            False,
            rows_2^,
            renders_2^,
            4,
            2,
            4,
        )
    )
    var renders_3 = List[String](["ab    ", "cd    ", "      ", "ef    ", "      "])
    var rows_3 = List[List[W18Cell]]()
    var rows_3_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_3.append(rows_3_r0^)
    var rows_3_r1 = List[W18Cell](
        [
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_3.append(rows_3_r1^)
    var rows_3_r2 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_3.append(rows_3_r2^)
    var rows_3_r3 = List[W18Cell](
        [
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_3.append(rows_3_r3^)
    var rows_3_r4 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_3.append(rows_3_r4^)
    cases.append(
        W18DrawCase(
            "multi line",
            1,
            "ab\ncd\n\nef",
            List[UInt8](),
            6,
            5,
            False,
            rows_3^,
            renders_3^,
            4,
            2,
            4,
        )
    )
    var renders_4 = List[String](["ab    ", "cd    "])
    var rows_4 = List[List[W18Cell]]()
    var rows_4_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_4.append(rows_4_r0^)
    var rows_4_r1 = List[W18Cell](
        [
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_4.append(rows_4_r1^)
    cases.append(
        W18DrawCase(
            "crlf",
            0,
            "ab\r\ncd",
            List[UInt8](),
            6,
            2,
            False,
            rows_4^,
            renders_4^,
            2,
            2,
            2,
        )
    )
    var renders_5 = List[String](["ab    ", "cd    "])
    var rows_5 = List[List[W18Cell]]()
    var rows_5_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_5.append(rows_5_r0^)
    var rows_5_r1 = List[W18Cell](
        [
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_5.append(rows_5_r1^)
    cases.append(
        W18DrawCase(
            "crlf",
            1,
            "ab\r\ncd",
            List[UInt8](),
            6,
            2,
            False,
            rows_5^,
            renders_5^,
            2,
            2,
            2,
        )
    )
    var renders_6 = List[String](["XYcd  "])
    var rows_6 = List[List[W18Cell]]()
    var rows_6_r0 = List[W18Cell](
        [
            W18Cell(
                "X",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "Y",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_6.append(rows_6_r0^)
    cases.append(
        W18DrawCase(
            "cr resets column",
            0,
            "abcd\rXY",
            List[UInt8](),
            6,
            1,
            False,
            rows_6^,
            renders_6^,
            1,
            6,
            1,
        )
    )
    var renders_7 = List[String](["XYcd  "])
    var rows_7 = List[List[W18Cell]]()
    var rows_7_r0 = List[W18Cell](
        [
            W18Cell(
                "X",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "Y",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_7.append(rows_7_r0^)
    cases.append(
        W18DrawCase(
            "cr resets column",
            1,
            "abcd\rXY",
            List[UInt8](),
            6,
            1,
            False,
            rows_7^,
            renders_7^,
            1,
            6,
            1,
        )
    )
    var renders_8 = List[String](["abcde"])
    var rows_8 = List[List[W18Cell]]()
    var rows_8_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_8.append(rows_8_r0^)
    cases.append(
        W18DrawCase(
            "clip beyond area",
            0,
            "abcdefghij\n12345678901234",
            List[UInt8](),
            5,
            1,
            False,
            rows_8^,
            renders_8^,
            2,
            14,
            2,
        )
    )
    var renders_9 = List[String](["abcde"])
    var rows_9 = List[List[W18Cell]]()
    var rows_9_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_9.append(rows_9_r0^)
    cases.append(
        W18DrawCase(
            "clip beyond area",
            1,
            "abcdefghij\n12345678901234",
            List[UInt8](),
            5,
            1,
            False,
            rows_9^,
            renders_9^,
            2,
            14,
            2,
        )
    )
    var renders_10 = List[String](["abcd", "efgh", "ij  "])
    var rows_10 = List[List[W18Cell]]()
    var rows_10_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r0^)
    var rows_10_r1 = List[W18Cell](
        [
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "g",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "h",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r1^)
    var rows_10_r2 = List[W18Cell](
        [
            W18Cell(
                "i",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "j",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_10.append(rows_10_r2^)
    cases.append(
        W18DrawCase(
            "wrap",
            0,
            "abcdefghij",
            List[UInt8](),
            4,
            3,
            True,
            rows_10^,
            renders_10^,
            1,
            10,
            1,
        )
    )
    var renders_11 = List[String](["abcd", "efgh", "ij  "])
    var rows_11 = List[List[W18Cell]]()
    var rows_11_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r0^)
    var rows_11_r1 = List[W18Cell](
        [
            W18Cell(
                "e",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "g",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "h",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r1^)
    var rows_11_r2 = List[W18Cell](
        [
            W18Cell(
                "i",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "j",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_11.append(rows_11_r2^)
    cases.append(
        W18DrawCase(
            "wrap",
            1,
            "abcdefghij",
            List[UInt8](),
            4,
            3,
            True,
            rows_11^,
            renders_11^,
            1,
            10,
            1,
        )
    )
    var renders_12 = List[String](["\x1b[1mbold\x1b[m plain  "])
    var rows_12 = List[List[W18Cell]]()
    var rows_12_r0 = List[W18Cell](
        [
            W18Cell(
                "b",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "p",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "i",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "n",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_12.append(rows_12_r0^)
    cases.append(
        W18DrawCase(
            "bold and reset",
            0,
            "\x1b[1mbold\x1b[0m plain",
            List[UInt8](),
            12,
            1,
            False,
            rows_12^,
            renders_12^,
            1,
            10,
            1,
        )
    )
    var renders_13 = List[String](["\x1b[1mbold\x1b[m plain  "])
    var rows_13 = List[List[W18Cell]]()
    var rows_13_r0 = List[W18Cell](
        [
            W18Cell(
                "b",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    False,
                    1,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "p",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "i",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "n",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_13.append(rows_13_r0^)
    cases.append(
        W18DrawCase(
            "bold and reset",
            1,
            "\x1b[1mbold\x1b[0m plain",
            List[UInt8](),
            12,
            1,
            False,
            rows_13^,
            renders_13^,
            1,
            10,
            1,
        )
    )
    var renders_14 = List[String](
        ["\x1b[31mr\x1b[42mg\x1b[39mx\x1b[my\x1b[91mR\x1b[104mB\x1b[m  "]
    )
    var rows_14 = List[List[W18Cell]]()
    var rows_14_r0 = List[W18Cell](
        [
            W18Cell(
                "r",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
            W18Cell(
                "g",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(0, 2, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31;42m",
                ),
                "",
                "",
            ),
            W18Cell(
                "x",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(0, 2, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[42m",
                ),
                "",
                "",
            ),
            W18Cell(
                "y",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "R",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 9, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[91m",
                ),
                "",
                "",
            ),
            W18Cell(
                "B",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 9, 0, 0, 0),
                    W18Color(0, 12, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[91;104m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_14.append(rows_14_r0^)
    cases.append(
        W18DrawCase(
            "basic colors",
            0,
            "\x1b[31mr\x1b[42mg\x1b[39mx\x1b[49my\x1b[91mR\x1b[104mB",
            List[UInt8](),
            8,
            1,
            False,
            rows_14^,
            renders_14^,
            1,
            6,
            1,
        )
    )
    var renders_15 = List[String](
        ["\x1b[31mr\x1b[42mg\x1b[39mx\x1b[my\x1b[91mR\x1b[104mB\x1b[m  "]
    )
    var rows_15 = List[List[W18Cell]]()
    var rows_15_r0 = List[W18Cell](
        [
            W18Cell(
                "r",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
            W18Cell(
                "g",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(0, 2, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31;42m",
                ),
                "",
                "",
            ),
            W18Cell(
                "x",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(0, 2, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[42m",
                ),
                "",
                "",
            ),
            W18Cell(
                "y",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "R",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 9, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[91m",
                ),
                "",
                "",
            ),
            W18Cell(
                "B",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 9, 0, 0, 0),
                    W18Color(0, 12, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[91;104m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_15.append(rows_15_r0^)
    cases.append(
        W18DrawCase(
            "basic colors",
            1,
            "\x1b[31mr\x1b[42mg\x1b[39mx\x1b[49my\x1b[91mR\x1b[104mB",
            List[UInt8](),
            8,
            1,
            False,
            rows_15^,
            renders_15^,
            1,
            6,
            1,
        )
    )
    var renders_16 = List[String](
        ["\x1b[38;5;208mo\x1b[48;2;34;34;34mb\x1b[58;2;1;2;3;4:3mu\x1b[m   "]
    )
    var rows_16 = List[List[W18Cell]]()
    var rows_16_r0 = List[W18Cell](
        [
            W18Cell(
                "o",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(1, 208, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;5;208m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(1, 208, 0, 0, 0),
                    W18Color(2, 34, 34, 34, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;5;208;48;2;34;34;34m",
                ),
                "",
                "",
            ),
            W18Cell(
                "u",
                1,
                W18Style(
                    False,
                    0,
                    3,
                    W18Color(1, 208, 0, 0, 0),
                    W18Color(2, 34, 34, 34, 0),
                    W18Color(2, 1, 2, 3, 0),
                    "\x1b[4:3;38;5;208;48;2;34;34;34;58;2;1;2;3m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_16.append(rows_16_r0^)
    cases.append(
        W18DrawCase(
            "256 and truecolor ; form",
            0,
            "\x1b[38;5;208mo\x1b[48;2;34;34;34mb\x1b[58;2;1;2;3;4:3mu",
            List[UInt8](),
            6,
            1,
            False,
            rows_16^,
            renders_16^,
            1,
            3,
            1,
        )
    )
    var renders_17 = List[String](
        ["\x1b[38;5;208mo\x1b[48;2;34;34;34mb\x1b[58;2;1;2;3;4:3mu\x1b[m   "]
    )
    var rows_17 = List[List[W18Cell]]()
    var rows_17_r0 = List[W18Cell](
        [
            W18Cell(
                "o",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(1, 208, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;5;208m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(1, 208, 0, 0, 0),
                    W18Color(2, 34, 34, 34, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;5;208;48;2;34;34;34m",
                ),
                "",
                "",
            ),
            W18Cell(
                "u",
                1,
                W18Style(
                    False,
                    0,
                    3,
                    W18Color(1, 208, 0, 0, 0),
                    W18Color(2, 34, 34, 34, 0),
                    W18Color(2, 1, 2, 3, 0),
                    "\x1b[4:3;38;5;208;48;2;34;34;34;58;2;1;2;3m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_17.append(rows_17_r0^)
    cases.append(
        W18DrawCase(
            "256 and truecolor ; form",
            1,
            "\x1b[38;5;208mo\x1b[48;2;34;34;34mb\x1b[58;2;1;2;3;4:3mu",
            List[UInt8](),
            6,
            1,
            False,
            rows_17^,
            renders_17^,
            1,
            3,
            1,
        )
    )
    var renders_18 = List[String](
        ["\x1b[38;2;252;97;141mx\x1b[48;5;17my\x1b[58;5;9;4mz\x1b[m   "]
    )
    var rows_18 = List[List[W18Cell]]()
    var rows_18_r0 = List[W18Cell](
        [
            W18Cell(
                "x",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 252, 97, 141, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;252;97;141m",
                ),
                "",
                "",
            ),
            W18Cell(
                "y",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 252, 97, 141, 0),
                    W18Color(1, 17, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;252;97;141;48;5;17m",
                ),
                "",
                "",
            ),
            W18Cell(
                "z",
                1,
                W18Style(
                    False,
                    0,
                    1,
                    W18Color(2, 252, 97, 141, 0),
                    W18Color(1, 17, 0, 0, 0),
                    W18Color(1, 9, 0, 0, 0),
                    "\x1b[4;38;2;252;97;141;48;5;17;58;5;9m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_18.append(rows_18_r0^)
    cases.append(
        W18DrawCase(
            "truecolor : form",
            0,
            "\x1b[38:2::252:97:141mx\x1b[48:5:17my\x1b[58:5:9;4:1mz",
            List[UInt8](),
            6,
            1,
            False,
            rows_18^,
            renders_18^,
            1,
            3,
            1,
        )
    )
    var renders_19 = List[String](
        ["\x1b[38;2;252;97;141mx\x1b[48;5;17my\x1b[58;5;9;4mz\x1b[m   "]
    )
    var rows_19 = List[List[W18Cell]]()
    var rows_19_r0 = List[W18Cell](
        [
            W18Cell(
                "x",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 252, 97, 141, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;252;97;141m",
                ),
                "",
                "",
            ),
            W18Cell(
                "y",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(2, 252, 97, 141, 0),
                    W18Color(1, 17, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[38;2;252;97;141;48;5;17m",
                ),
                "",
                "",
            ),
            W18Cell(
                "z",
                1,
                W18Style(
                    False,
                    0,
                    1,
                    W18Color(2, 252, 97, 141, 0),
                    W18Color(1, 17, 0, 0, 0),
                    W18Color(1, 9, 0, 0, 0),
                    "\x1b[4;38;2;252;97;141;48;5;17;58;5;9m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_19.append(rows_19_r0^)
    cases.append(
        W18DrawCase(
            "truecolor : form",
            1,
            "\x1b[38:2::252:97:141mx\x1b[48:5:17my\x1b[58:5:9;4:1mz",
            List[UInt8](),
            6,
            1,
            False,
            rows_19^,
            renders_19^,
            1,
            3,
            1,
        )
    )
    var renders_20 = List[String](["\x1b[1;2;3;4;5;6;7;8;9ma\x1b[mb  "])
    var rows_20 = List[List[W18Cell]]()
    var rows_20_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    255,
                    1,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1;2;3;5;6;7;8;9;4m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_20.append(rows_20_r0^)
    cases.append(
        W18DrawCase(
            "all attributes on and off",
            0,
            "\x1b[1;2;3;4;5;6;7;8;9ma\x1b[22;23;24;25;27;28;29mb",
            List[UInt8](),
            4,
            1,
            False,
            rows_20^,
            renders_20^,
            1,
            2,
            1,
        )
    )
    var renders_21 = List[String](["\x1b[1;2;3;4;5;6;7;8;9ma\x1b[mb  "])
    var rows_21 = List[List[W18Cell]]()
    var rows_21_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    255,
                    1,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[1;2;3;5;6;7;8;9;4m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_21.append(rows_21_r0^)
    cases.append(
        W18DrawCase(
            "all attributes on and off",
            1,
            "\x1b[1;2;3;4;5;6;7;8;9ma\x1b[22;23;24;25;27;28;29mb",
            List[UInt8](),
            4,
            1,
            False,
            rows_21^,
            renders_21^,
            1,
            2,
            1,
        )
    )
    var renders_22 = List[String](
        ["a\x1b[4mb\x1b[4:2mc\x1b[4:3md\x1b[4:4me\x1b[4:5mfg\x1b[m "]
    )
    var rows_22 = List[List[W18Cell]]()
    var rows_22_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    False,
                    0,
                    1,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    False,
                    0,
                    2,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:2m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    False,
                    0,
                    3,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:3m",
                ),
                "",
                "",
            ),
            W18Cell(
                "e",
                1,
                W18Style(
                    False,
                    0,
                    4,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:4m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    False,
                    0,
                    5,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:5m",
                ),
                "",
                "",
            ),
            W18Cell(
                "g",
                1,
                W18Style(
                    False,
                    0,
                    5,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:5m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_22.append(rows_22_r0^)
    cases.append(
        W18DrawCase(
            "underline styles",
            0,
            "\x1b[4:0ma\x1b[4:1mb\x1b[4:2mc\x1b[4:3md\x1b[4:4me\x1b[4:5mf\x1b[21mg",
            List[UInt8](),
            8,
            1,
            False,
            rows_22^,
            renders_22^,
            1,
            7,
            1,
        )
    )
    var renders_23 = List[String](
        ["a\x1b[4mb\x1b[4:2mc\x1b[4:3md\x1b[4:4me\x1b[4:5mfg\x1b[m "]
    )
    var rows_23 = List[List[W18Cell]]()
    var rows_23_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    False,
                    0,
                    1,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    False,
                    0,
                    2,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:2m",
                ),
                "",
                "",
            ),
            W18Cell(
                "d",
                1,
                W18Style(
                    False,
                    0,
                    3,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:3m",
                ),
                "",
                "",
            ),
            W18Cell(
                "e",
                1,
                W18Style(
                    False,
                    0,
                    4,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:4m",
                ),
                "",
                "",
            ),
            W18Cell(
                "f",
                1,
                W18Style(
                    False,
                    0,
                    5,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:5m",
                ),
                "",
                "",
            ),
            W18Cell(
                "g",
                1,
                W18Style(
                    False,
                    0,
                    5,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[4:5m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_23.append(rows_23_r0^)
    cases.append(
        W18DrawCase(
            "underline styles",
            1,
            "\x1b[4:0ma\x1b[4:1mb\x1b[4:2mc\x1b[4:3md\x1b[4:4me\x1b[4:5mf\x1b[21mg",
            List[UInt8](),
            8,
            1,
            False,
            rows_23^,
            renders_23^,
            1,
            7,
            1,
        )
    )
    var renders_24 = List[String](
        ["\x1b]8;id=1;https://example.com\x07link\x1b]8;;\x07 no   "]
    )
    var rows_24 = List[List[W18Cell]]()
    var rows_24_r0 = List[W18Cell](
        [
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                "i",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                "n",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                "k",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "n",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_24.append(rows_24_r0^)
    cases.append(
        W18DrawCase(
            "hyperlink",
            0,
            "\x1b]8;id=1;https://example.com\x1b\\link\x1b]8;;\x1b\\ no",
            List[UInt8](),
            10,
            1,
            False,
            rows_24^,
            renders_24^,
            1,
            7,
            1,
        )
    )
    var renders_25 = List[String](
        ["\x1b]8;id=1;https://example.com\x07link\x1b]8;;\x07 no   "]
    )
    var rows_25 = List[List[W18Cell]]()
    var rows_25_r0 = List[W18Cell](
        [
            W18Cell(
                "l",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                "i",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                "n",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                "k",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://example.com",
                "id=1",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "n",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "o",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_25.append(rows_25_r0^)
    cases.append(
        W18DrawCase(
            "hyperlink",
            1,
            "\x1b]8;id=1;https://example.com\x1b\\link\x1b]8;;\x1b\\ no",
            List[UInt8](),
            10,
            1,
            False,
            rows_25^,
            renders_25^,
            1,
            7,
            1,
        )
    )
    var renders_26 = List[String](["\x1b]8;;https://e.com/a;b;c\x07L\x1b]8;;\x07   "])
    var rows_26 = List[List[W18Cell]]()
    var rows_26_r0 = List[W18Cell](
        [
            W18Cell(
                "L",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://e.com/a;b;c",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_26.append(rows_26_r0^)
    cases.append(
        W18DrawCase(
            "hyperlink url with semicolons",
            0,
            "\x1b]8;;https://e.com/a;b;c\x07L\x1b]8;;\x07",
            List[UInt8](),
            4,
            1,
            False,
            rows_26^,
            renders_26^,
            1,
            1,
            1,
        )
    )
    var renders_27 = List[String](["\x1b]8;;https://e.com/a;b;c\x07L\x1b]8;;\x07   "])
    var rows_27 = List[List[W18Cell]]()
    var rows_27_r0 = List[W18Cell](
        [
            W18Cell(
                "L",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "https://e.com/a;b;c",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_27.append(rows_27_r0^)
    cases.append(
        W18DrawCase(
            "hyperlink url with semicolons",
            1,
            "\x1b]8;;https://e.com/a;b;c\x07L\x1b]8;;\x07",
            List[UInt8](),
            4,
            1,
            False,
            rows_27^,
            renders_27^,
            1,
            1,
            1,
        )
    )
    var renders_28 = List[String](["\x1b]8;;http://x\x07ab\x1b]8;;\x07c "])
    var rows_28 = List[List[W18Cell]]()
    var rows_28_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "http://x",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "http://x",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_28.append(rows_28_r0^)
    cases.append(
        W18DrawCase(
            "hyperlink BEL",
            0,
            "\x1b]8;;http://x\x07ab\x1b]8;;\x07c",
            List[UInt8](),
            4,
            1,
            False,
            rows_28^,
            renders_28^,
            1,
            3,
            1,
        )
    )
    var renders_29 = List[String](["\x1b]8;;http://x\x07ab\x1b]8;;\x07c "])
    var rows_29 = List[List[W18Cell]]()
    var rows_29_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "http://x",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "http://x",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_29.append(rows_29_r0^)
    cases.append(
        W18DrawCase(
            "hyperlink BEL",
            1,
            "\x1b]8;;http://x\x07ab\x1b]8;;\x07c",
            List[UInt8](),
            4,
            1,
            False,
            rows_29^,
            renders_29^,
            1,
            3,
            1,
        )
    )
    var renders_30 = List[String](["日本😀a "])
    var rows_30 = List[List[W18Cell]]()
    var rows_30_r0 = List[W18Cell](
        [
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "本",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "😀",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_30.append(rows_30_r0^)
    cases.append(
        W18DrawCase(
            "wide and emoji",
            0,
            "日本😀a",
            List[UInt8](),
            8,
            1,
            False,
            rows_30^,
            renders_30^,
            1,
            7,
            1,
        )
    )
    var renders_31 = List[String](["日本😀a "])
    var rows_31 = List[List[W18Cell]]()
    var rows_31_r0 = List[W18Cell](
        [
            W18Cell(
                "日",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "本",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "😀",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_31.append(rows_31_r0^)
    cases.append(
        W18DrawCase(
            "wide and emoji",
            1,
            "日本😀a",
            List[UInt8](),
            8,
            1,
            False,
            rows_31^,
            renders_31^,
            1,
            7,
            1,
        )
    )
    var renders_32 = List[String](["ab "])
    var rows_32 = List[List[W18Cell]]()
    var rows_32_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_32.append(rows_32_r0^)
    cases.append(
        W18DrawCase(
            "wide clipped at edge",
            0,
            "ab日",
            List[UInt8](),
            3,
            1,
            False,
            rows_32^,
            renders_32^,
            1,
            4,
            1,
        )
    )
    var renders_33 = List[String](["ab "])
    var rows_33 = List[List[W18Cell]]()
    var rows_33_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_33.append(rows_33_r0^)
    cases.append(
        W18DrawCase(
            "wide clipped at edge",
            1,
            "ab日",
            List[UInt8](),
            3,
            1,
            False,
            rows_33^,
            renders_33^,
            1,
            4,
            1,
        )
    )
    var renders_34 = List[String](["éạ̈  "])
    var rows_34 = List[List[W18Cell]]()
    var rows_34_r0 = List[W18Cell](
        [
            W18Cell(
                "é",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "ạ̈",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_34.append(rows_34_r0^)
    cases.append(
        W18DrawCase(
            "combining marks",
            0,
            "éạ̈",
            List[UInt8](),
            4,
            1,
            False,
            rows_34^,
            renders_34^,
            1,
            2,
            1,
        )
    )
    var renders_35 = List[String](["éạ̈  "])
    var rows_35 = List[List[W18Cell]]()
    var rows_35_r0 = List[W18Cell](
        [
            W18Cell(
                "é",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "ạ̈",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_35.append(rows_35_r0^)
    cases.append(
        W18DrawCase(
            "combining marks",
            1,
            "éạ̈",
            List[UInt8](),
            4,
            1,
            False,
            rows_35^,
            renders_35^,
            1,
            2,
            1,
        )
    )
    var renders_36 = List[String](["    "])
    var rows_36 = List[List[W18Cell]]()
    var rows_36_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_36.append(rows_36_r0^)
    cases.append(
        W18DrawCase(
            "zwj family",
            0,
            "👨‍👩‍👧x",
            List[UInt8](),
            4,
            1,
            False,
            rows_36^,
            renders_36^,
            1,
            3,
            1,
        )
    )
    var renders_37 = List[String](["👨‍👩‍👧x "])
    var rows_37 = List[List[W18Cell]]()
    var rows_37_r0 = List[W18Cell](
        [
            W18Cell(
                "👨‍👩‍👧",
                2,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "",
                0,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "x",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_37.append(rows_37_r0^)
    cases.append(
        W18DrawCase(
            "zwj family",
            1,
            "👨‍👩‍👧x",
            List[UInt8](),
            4,
            1,
            False,
            rows_37^,
            renders_37^,
            1,
            3,
            1,
        )
    )
    var renders_38 = List[String](["ab        "])
    var rows_38 = List[List[W18Cell]]()
    var rows_38_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_38.append(rows_38_r0^)
    cases.append(
        W18DrawCase(
            "tab",
            0,
            "a\tb",
            List[UInt8](),
            10,
            1,
            False,
            rows_38^,
            renders_38^,
            1,
            2,
            1,
        )
    )
    var renders_39 = List[String](["ab        "])
    var rows_39 = List[List[W18Cell]]()
    var rows_39_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_39.append(rows_39_r0^)
    cases.append(
        W18DrawCase(
            "tab",
            1,
            "a\tb",
            List[UInt8](),
            10,
            1,
            False,
            rows_39^,
            renders_39^,
            1,
            2,
            1,
        )
    )
    var renders_40 = List[String](["a\x1b_Gx\x1b\\b  "])
    var rows_40 = List[List[W18Cell]]()
    var rows_40_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "\x1b_Gx\x1b\\b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_40.append(rows_40_r0^)
    cases.append(
        W18DrawCase(
            "apc passthrough terminated",
            0,
            "a\x1b_Gx\x1b\\b",
            List[UInt8](),
            4,
            1,
            False,
            rows_40^,
            renders_40^,
            1,
            2,
            1,
        )
    )
    var renders_41 = List[String](["a\x1b_Gx\x1b\\b  "])
    var rows_41 = List[List[W18Cell]]()
    var rows_41_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "\x1b_Gx\x1b\\b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_41.append(rows_41_r0^)
    cases.append(
        W18DrawCase(
            "apc passthrough terminated",
            1,
            "a\x1b_Gx\x1b\\b",
            List[UInt8](),
            4,
            1,
            False,
            rows_41^,
            renders_41^,
            1,
            2,
            1,
        )
    )
    var renders_42 = List[String](["a\x1bPqdata\x1b\\b  "])
    var rows_42 = List[List[W18Cell]]()
    var rows_42_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "\x1bPqdata\x1b\\b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_42.append(rows_42_r0^)
    cases.append(
        W18DrawCase(
            "dcs passthrough terminated",
            0,
            "a\x1bPqdata\x1b\\b",
            List[UInt8](),
            4,
            1,
            False,
            rows_42^,
            renders_42^,
            1,
            2,
            1,
        )
    )
    var renders_43 = List[String](["a\x1bPqdata\x1b\\b  "])
    var rows_43 = List[List[W18Cell]]()
    var rows_43_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "\x1bPqdata\x1b\\b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_43.append(rows_43_r0^)
    cases.append(
        W18DrawCase(
            "dcs passthrough terminated",
            1,
            "a\x1bPqdata\x1b\\b",
            List[UInt8](),
            4,
            1,
            False,
            rows_43^,
            renders_43^,
            1,
            2,
            1,
        )
    )
    var renders_44 = List[String](["a   "])
    var rows_44 = List[List[W18Cell]]()
    var rows_44_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_44.append(rows_44_r0^)
    cases.append(
        W18DrawCase(
            "apc unterminated dropped",
            0,
            "a\x1b_Gxb",
            List[UInt8](),
            4,
            1,
            False,
            rows_44^,
            renders_44^,
            1,
            1,
            1,
        )
    )
    var renders_45 = List[String](["a   "])
    var rows_45 = List[List[W18Cell]]()
    var rows_45_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_45.append(rows_45_r0^)
    cases.append(
        W18DrawCase(
            "apc unterminated dropped",
            1,
            "a\x1b_Gxb",
            List[UInt8](),
            4,
            1,
            False,
            rows_45^,
            renders_45^,
            1,
            1,
            1,
        )
    )
    var renders_46 = List[String](["abc "])
    var rows_46 = List[List[W18Cell]]()
    var rows_46_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_46.append(rows_46_r0^)
    cases.append(
        W18DrawCase(
            "0x9c is not ST",
            0,
            "",
            List[UInt8](
                [
                    UInt8(97),
                    UInt8(27),
                    UInt8(95),
                    UInt8(71),
                    UInt8(156),
                    UInt8(98),
                    UInt8(27),
                    UInt8(92),
                    UInt8(99),
                ]
            ),
            4,
            1,
            False,
            rows_46^,
            renders_46^,
            1,
            3,
            1,
        )
    )
    var renders_47 = List[String](["abc "])
    var rows_47 = List[List[W18Cell]]()
    var rows_47_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                "c",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_47.append(rows_47_r0^)
    cases.append(
        W18DrawCase(
            "0x9c is not ST",
            1,
            "",
            List[UInt8](
                [
                    UInt8(97),
                    UInt8(27),
                    UInt8(95),
                    UInt8(71),
                    UInt8(156),
                    UInt8(98),
                    UInt8(27),
                    UInt8(92),
                    UInt8(99),
                ]
            ),
            4,
            1,
            False,
            rows_47^,
            renders_47^,
            1,
            3,
            1,
        )
    )
    var renders_48 = List[String](["\x1b[31ma\x1b[mb  "])
    var rows_48 = List[List[W18Cell]]()
    var rows_48_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_48.append(rows_48_r0^)
    cases.append(
        W18DrawCase(
            "sgr reset empty",
            0,
            "\x1b[31ma\x1b[mb",
            List[UInt8](),
            4,
            1,
            False,
            rows_48^,
            renders_48^,
            1,
            2,
            1,
        )
    )
    var renders_49 = List[String](["\x1b[31ma\x1b[mb  "])
    var rows_49 = List[List[W18Cell]]()
    var rows_49_r0 = List[W18Cell](
        [
            W18Cell(
                "a",
                1,
                W18Style(
                    False,
                    0,
                    0,
                    W18Color(0, 1, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[31m",
                ),
                "",
                "",
            ),
            W18Cell(
                "b",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_49.append(rows_49_r0^)
    cases.append(
        W18DrawCase(
            "sgr reset empty",
            1,
            "\x1b[31ma\x1b[mb",
            List[UInt8](),
            4,
            1,
            False,
            rows_49^,
            renders_49^,
            1,
            2,
            1,
        )
    )
    var renders_50 = List[String](["   ", "   ", "x  ", "   "])
    var rows_50 = List[List[W18Cell]]()
    var rows_50_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_50.append(rows_50_r0^)
    var rows_50_r1 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_50.append(rows_50_r1^)
    var rows_50_r2 = List[W18Cell](
        [
            W18Cell(
                "x",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_50.append(rows_50_r2^)
    var rows_50_r3 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_50.append(rows_50_r3^)
    cases.append(
        W18DrawCase(
            "empty lines preserved",
            0,
            "\n\nx\n",
            List[UInt8](),
            3,
            4,
            False,
            rows_50^,
            renders_50^,
            4,
            1,
            4,
        )
    )
    var renders_51 = List[String](["   ", "   ", "x  ", "   "])
    var rows_51 = List[List[W18Cell]]()
    var rows_51_r0 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_51.append(rows_51_r0^)
    var rows_51_r1 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_51.append(rows_51_r1^)
    var rows_51_r2 = List[W18Cell](
        [
            W18Cell(
                "x",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_51.append(rows_51_r2^)
    var rows_51_r3 = List[W18Cell](
        [
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
            W18Cell(
                " ",
                1,
                W18Style(
                    True,
                    0,
                    0,
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    W18Color(-1, 0, 0, 0, 0),
                    "\x1b[m",
                ),
                "",
                "",
            ),
        ]
    )
    rows_51.append(rows_51_r3^)
    cases.append(
        W18DrawCase(
            "empty lines preserved",
            1,
            "\n\nx\n",
            List[UInt8](),
            3,
            4,
            False,
            rows_51^,
            renders_51^,
            4,
            1,
            4,
        )
    )
    return cases^
