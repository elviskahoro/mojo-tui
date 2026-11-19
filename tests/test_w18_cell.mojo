"""W1.8 cell tests, part 1 (00 §4.11; TERM-106..TERM-112).

Golden sources (byte exact, D16):
- tests/goldens/ultraviolet/cell/style_string.json (TERM-110, TERM-111)
- tests/goldens/ultraviolet/cell/style_diff.json (TERM-111)
- tests/goldens/ultraviolet/cell/equality.json (TERM-106, TERM-108, TERM-109)
- tests/goldens/ultraviolet/cell/new_cell.json (TERM-106, TERM-107,
  TERM-114, TERM-115)
- tests/goldens/ultraviolet/cell/convert_style.json (TERM-112)

The sample styles mirror the golden generator (gen/cmd/ultraviolet/cells.go)
so every attribute, underline style and colour kind is covered.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List, Optional

from tests.goldens import Json, parse_json_file

from tui.style.color import (
    BasicColor,
    Color,
    IndexedColor,
    RGBAColor,
    RGBColor,
)
from tui.term.cell import (
    ATTR_BLINK,
    ATTR_BOLD,
    ATTR_CONCEAL,
    ATTR_FAINT,
    ATTR_ITALIC,
    ATTR_RAPID_BLINK,
    ATTR_REVERSE,
    ATTR_STRIKETHROUGH,
    Cell,
    Link,
    Style,
    UNDERLINE_CURLY,
    UNDERLINE_DASHED,
    UNDERLINE_DOUBLE,
    UNDERLINE_DOTTED,
    UNDERLINE_SINGLE,
    WIDTH_GRAPHEME,
    WIDTH_WCWIDTH,
    WidthMethod,
    convert_link,
    convert_style,
    empty_cell,
    new_cell,
    style_diff,
)
from tui.term.width import WidthTables, string_width, string_width_wc
from tui.style.color import (
    PROFILE_ANSI,
    PROFILE_ANSI_256,
    PROFILE_ASCII,
    PROFILE_NO_TTY,
    PROFILE_TRUE_COLOR,
    ColorProfile as ColorProfileKind,
)


def _rgb(r: Int, g: Int, b: Int) -> Color:
    return Color(RGBColor(UInt8(r), UInt8(g), UInt8(b)))


def _rgba(r: Int, g: Int, b: Int, a: Int) -> Color:
    return Color(RGBAColor(UInt8(r), UInt8(g), UInt8(b), UInt8(a)))


def _style_by_name(name: String) raises -> Style:
    # Mirrors sampleStyles() in the golden generator.
    var s = Style()
    if name == "zero":
        return s
    if name == "bold":
        s.attrs = ATTR_BOLD
    elif name == "faint":
        s.attrs = ATTR_FAINT
    elif name == "bold+faint":
        s.attrs = ATTR_BOLD | ATTR_FAINT
    elif name == "italic":
        s.attrs = ATTR_ITALIC
    elif name == "blink":
        s.attrs = ATTR_BLINK
    elif name == "rapid blink":
        s.attrs = ATTR_RAPID_BLINK
    elif name == "blink+rapid":
        s.attrs = ATTR_BLINK | ATTR_RAPID_BLINK
    elif name == "reverse":
        s.attrs = ATTR_REVERSE
    elif name == "conceal":
        s.attrs = ATTR_CONCEAL
    elif name == "strike":
        s.attrs = ATTR_STRIKETHROUGH
    elif name == "all attrs":
        s.attrs = 0xFF
    elif name == "underline single":
        s.underline = UNDERLINE_SINGLE
    elif name == "underline double":
        s.underline = UNDERLINE_DOUBLE
    elif name == "underline curly":
        s.underline = UNDERLINE_CURLY
    elif name == "underline dotted":
        s.underline = UNDERLINE_DOTTED
    elif name == "underline dashed":
        s.underline = UNDERLINE_DASHED
    elif name == "fg ansi red":
        s.fg = Optional[Color](Color(BasicColor(1)))
    elif name == "fg ansi bright red":
        s.fg = Optional[Color](Color(BasicColor(9)))
    elif name == "bg ansi blue":
        s.bg = Optional[Color](Color(BasicColor(4)))
    elif name == "bg ansi bright white":
        s.bg = Optional[Color](Color(BasicColor(15)))
    elif name == "fg indexed 208":
        s.fg = Optional[Color](Color(IndexedColor(208)))
    elif name == "bg indexed 17":
        s.bg = Optional[Color](Color(IndexedColor(17)))
    elif name == "fg rgb monokai purple":
        s.fg = Optional[Color](_rgb(0x94, 0x8A, 0xE3))
    elif name == "bg rgb monokai bg":
        s.bg = Optional[Color](_rgb(0x22, 0x22, 0x22))
    elif name == "fg rgb exact ansi":
        s.fg = Optional[Color](_rgb(0x80, 0, 0))
    elif name == "ul color rgb":
        s.underline = UNDERLINE_CURLY
        s.ul_color = Optional[Color](_rgb(0xFC, 0x61, 0x8D))
    elif name == "ul color indexed":
        s.underline = UNDERLINE_SINGLE
        s.ul_color = Optional[Color](Color(IndexedColor(9)))
    elif name == "ul color without underline":
        s.ul_color = Optional[Color](_rgb(1, 2, 3))
    elif name == "fg+bg+bold":
        s.fg = Optional[Color](_rgb(0xF7, 0xF1, 0xFF))
        s.bg = Optional[Color](_rgb(0x22, 0x22, 0x22))
        s.attrs = ATTR_BOLD
    elif name == "everything":
        s.fg = Optional[Color](_rgb(1, 2, 3))
        s.bg = Optional[Color](Color(IndexedColor(100)))
        s.ul_color = Optional[Color](Color(BasicColor(2)))
        s.underline = UNDERLINE_DOUBLE
        s.attrs = ATTR_ITALIC | ATTR_REVERSE
    elif name == "fg rgba translucent":
        s.fg = Optional[Color](_rgba(0x40, 0x40, 0x40, 0x80))
    else:
        raise Error("unknown sample style: " + name)
    return s


def _style_names() -> List[String]:
    var names = List[String]()
    names.append("zero")
    names.append("bold")
    names.append("faint")
    names.append("bold+faint")
    names.append("italic")
    names.append("blink")
    names.append("rapid blink")
    names.append("blink+rapid")
    names.append("reverse")
    names.append("conceal")
    names.append("strike")
    names.append("all attrs")
    names.append("underline single")
    names.append("underline double")
    names.append("underline curly")
    names.append("underline dotted")
    names.append("underline dashed")
    names.append("fg ansi red")
    names.append("fg ansi bright red")
    names.append("bg ansi blue")
    names.append("bg ansi bright white")
    names.append("fg indexed 208")
    names.append("bg indexed 17")
    names.append("fg rgb monokai purple")
    names.append("bg rgb monokai bg")
    names.append("fg rgb exact ansi")
    names.append("ul color rgb")
    names.append("ul color indexed")
    names.append("ul color without underline")
    names.append("fg+bg+bold")
    names.append("everything")
    names.append("fg rgba translucent")
    return names^


def test_w18_term_110_111_style_string_golden() raises:
    # TERM-110/TERM-111: full SGR and Styled("x") for every sample style.
    var doc = parse_json_file("tests/goldens/ultraviolet/cell/style_string.json")
    for entry in doc["cases"].elements():
        var name = entry["name"].to_string()
        var s = _style_by_name(name)
        if entry["style"].is_null():
            assert_true(s.is_zero())
        assert_equal(s.string(), entry["string"].to_string())
        assert_equal(s.styled("x"), entry["styled"].to_string())


def test_w18_term_111_style_diff_golden() raises:
    # TERM-111: the full 32x32 diff matrix, byte exact.
    var doc = parse_json_file("tests/goldens/ultraviolet/cell/style_diff.json")
    var names = _style_names()
    var styles = List[Style]()
    for n in names:
        styles.append(_style_by_name(n))
    var rows = 0
    for entry in doc["cases"].elements():
        if entry.has("special"):
            # nil->nil, nil->bold, bold->nil
            var special = entry["special"].to_string()
            if special == "nil->nil":
                assert_equal(
                    style_diff(Optional[Style](None), Optional[Style](None)),
                    entry["diff"].to_string(),
                )
            elif special == "nil->bold":
                assert_equal(
                    style_diff(Optional[Style](None), Optional[Style](styles[1])),
                    entry["diff"].to_string(),
                )
            else:
                assert_equal(
                    style_diff(Optional[Style](styles[1]), Optional[Style](None)),
                    entry["diff"].to_string(),
                )
            continue
        var from_name = entry["from"].to_string()
        var i = 0
        while i < len(names):
            if names[i] == from_name:
                break
            i += 1
        var diffs = entry["to_diffs"]
        var j = 0
        while j < len(styles):
            var got = style_diff(
                Optional[Style](styles[i]), Optional[Style](styles[j])
            )
            if got != diffs[j].to_string():
                print(
                    "diff mismatch",
                    from_name,
                    "->",
                    names[j],
                    repr(got),
                    repr(diffs[j].to_string()),
                )
            assert_equal(got, diffs[j].to_string())
            j += 1
        rows += 1
    assert_equal(rows, 32)


def _cell_by_name(name: String) raises -> Cell:
    # The 12 equality cases mirror the golden generator.
    if name == "equal plain":
        return Cell("a", Style(), Link(), 1)
    if name == "different content":
        return Cell("a", Style(), Link(), 1)
    if name == "different width":
        return Cell("a", Style(), Link(), 1)
    if name == "same color different types":
        return Cell("a", Style(), Link(), 1)
    if name == "rgb vs rgba same value":
        return Cell("a", Style(), Link(), 1)
    if name == "nil vs black":
        return Cell("a", Style(), Link(), 1)
    if name == "different link":
        return Cell("a", Style(), Link(), 1)
    if name == "link params":
        return Cell("a", Style(), Link(), 1)
    if name == "zero vs empty":
        return Cell()
    if name == "zero vs zero":
        return Cell()
    if name == "attrs differ":
        return Cell("a", Style(), Link(), 1)
    if name == "underline differs":
        return Cell("a", Style(), Link(), 1)
    raise Error("unknown cell case " + name)


def _cell_a(name: String) raises -> Cell:
    if name == "different content":
        return Cell("a", Style(), Link(), 1)
    if name == "different width":
        return Cell("a", Style(), Link(), 1)
    if name == "same color different types":
        var s = Style()
        s.fg = Optional[Color](Color(BasicColor(1)))
        return Cell("a", s, Link(), 1)
    if name == "rgb vs rgba same value":
        var s = Style()
        s.fg = Optional[Color](_rgb(1, 2, 3))
        return Cell("a", s, Link(), 1)
    if name == "nil vs black":
        return Cell("a", Style(), Link(), 1)
    if name == "different link":
        return Cell("a", Style(), Link("a", ""), 1)
    if name == "link params":
        return Cell("a", Style(), Link("a", "id=1"), 1)
    if name == "zero vs empty" or name == "zero vs zero":
        return Cell()
    if name == "attrs differ":
        var s = Style()
        s.attrs = ATTR_BOLD
        return Cell("a", s, Link(), 1)
    if name == "underline differs":
        var s = Style()
        s.underline = UNDERLINE_CURLY
        return Cell("a", s, Link(), 1)
    return Cell("a", Style(), Link(), 1)


def _cell_b(name: String) raises -> Cell:
    if name == "different content":
        return Cell("b", Style(), Link(), 1)
    if name == "different width":
        return Cell("a", Style(), Link(), 2)
    if name == "same color different types":
        var s = Style()
        s.fg = Optional[Color](_rgba(0x80, 0, 0, 0xFF))
        return Cell("a", s, Link(), 1)
    if name == "rgb vs rgba same value":
        var s = Style()
        s.fg = Optional[Color](_rgba(1, 2, 3, 0xFF))
        return Cell("a", s, Link(), 1)
    if name == "nil vs black":
        var s = Style()
        s.fg = Optional[Color](_rgb(0, 0, 0))
        return Cell("a", s, Link(), 1)
    if name == "different link":
        return Cell("a", Style(), Link("b", ""), 1)
    if name == "link params":
        return Cell("a", Style(), Link("a", ""), 1)
    if name == "zero vs empty":
        return empty_cell()
    if name == "zero vs zero":
        return Cell()
    if name == "attrs differ":
        return Cell("a", Style(), Link(), 1)
    if name == "underline differs":
        var s = Style()
        s.underline = UNDERLINE_SINGLE
        return Cell("a", s, Link(), 1)
    return Cell("a", Style(), Link(), 1)


def test_w18_term_106_108_109_equality_golden() raises:
    # TERM-106/108/109: Equal (colours by RGBA) and IsZero terminate.
    var doc = parse_json_file("tests/goldens/ultraviolet/cell/equality.json")
    for entry in doc["cases"].elements():
        var name = entry["name"].to_string()
        var a = _cell_a(name)
        var b = _cell_b(name)
        assert_equal(a.equal(b), entry["equal"].to_bool())
        assert_equal(a.is_zero(), entry["a_is_zero"].to_bool())
        assert_equal(b.is_zero(), entry["b_is_zero"].to_bool())


def test_w18_term_106_107_new_cell_golden() raises:
    # TERM-106/107/114/115: NewCell keeps the first grapheme; width per
    # method; string_width is the method's width of the whole input.
    var tables = WidthTables()
    var doc = parse_json_file("tests/goldens/ultraviolet/cell/new_cell.json")
    var ec = doc["empty_cell"]
    assert_equal(empty_cell().content, ec[0].to_string())
    assert_equal(empty_cell().width, ec[1].to_int())
    for entry in doc["cases"].elements():
        var input = entry["input"].to_string()
        var wc = new_cell(WIDTH_WCWIDTH, tables, input)
        var wc_expected = entry["wcwidth"]
        assert_equal(wc.content, wc_expected["cell"][0].to_string())
        assert_equal(wc.width, wc_expected["cell"][1].to_int())
        assert_equal(wc.is_zero(), wc_expected["is_zero"].to_bool())
        assert_equal(
            string_width_wc(tables, input),
            wc_expected["string_width"].to_int(),
        )
        var gr = new_cell(WIDTH_GRAPHEME, tables, input)
        var gr_expected = entry["grapheme"]
        assert_equal(gr.content, gr_expected["cell"][0].to_string())
        assert_equal(gr.width, gr_expected["cell"][1].to_int())
        assert_equal(gr.is_zero(), gr_expected["is_zero"].to_bool())
        assert_equal(
            string_width(tables, input),
            gr_expected["string_width"].to_int(),
        )


def string_width_whole(
    tables: WidthTables, s: String, grapheme: Bool
) raises -> Int:
    if grapheme:
        return string_width(tables, s)
    return string_width_wc(tables, s)


def test_w18_term_112_convert_style_golden() raises:
    # TERM-112: profile conversion pinned per style and profile.
    var doc = parse_json_file(
        "tests/goldens/ultraviolet/cell/convert_style.json"
    )
    var profiles = List[Tuple[String, ColorProfileKind]]()
    profiles.append((String("TrueColor"), PROFILE_TRUE_COLOR))
    profiles.append((String("ANSI256"), PROFILE_ANSI_256))
    profiles.append((String("ANSI"), PROFILE_ANSI))
    profiles.append((String("Ascii"), PROFILE_ASCII))
    profiles.append((String("NoTTY"), PROFILE_NO_TTY))
    for entry in doc["cases"].elements():
        var name = entry["name"].to_string()
        var s = _style_by_name(name)
        for p in profiles:
            var converted = convert_style(s, p[1])
            if converted.string() != entry[p[0]]["string"].to_string():
                print("CONVERT MISMATCH", name, p[0], repr(converted.string()), repr(entry[p[0]]["string"].to_string()))
            assert_equal(
                converted.string(), entry[p[0]]["string"].to_string()
            )
    # ConvertLink: dropped under NoTTY only.
    var l = Link("https://example.com", "id=1")
    for link_entry in doc["links"].elements():
        var p = _profile_by_name(link_entry["profile"].to_string())
        var converted = convert_link(l, p)
        assert_equal(converted.url, link_entry["url"].to_string())
        assert_equal(converted.params, link_entry["params"].to_string())


def _profile_by_name(name: String) raises -> ColorProfileKind:
    if name == "TrueColor":
        return PROFILE_TRUE_COLOR
    if name == "ANSI256":
        return PROFILE_ANSI_256
    if name == "ANSI":
        return PROFILE_ANSI
    if name == "Ascii":
        return PROFILE_ASCII
    return PROFILE_NO_TTY


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
