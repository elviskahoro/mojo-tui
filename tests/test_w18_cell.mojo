"""W1.8 cell/style tests (00 §4.11; goldens tests/goldens/ultraviolet/cell).

Requirement IDs covered here:
- TERM-106 (00 §4.11): Cell model — zero cell vs EmptyCell, equality by
  width/content/style (colours by RGBA)/link, via cell/equality.json.
- TERM-107 (00 §4.11): NewCell semantics per the goldens (spec correction:
  upstream keeps the whole input string, not just the first grapheme; see
  docs/spec-corrections.md), via cell/new_cell.json.
- TERM-108 (00 §4.11): equality compares colours by RGBA across kinds
  ("same color different types", "rgb vs rgba same value", "nil vs black").
- TERM-109 (00 §4.11): IsZero terminates for any colour value — colours are
  plain values here, so the Go runtime.ifaceeq recursion hazard cannot arise;
  the zero/empty discrimination below exercises the same observable.
- TERM-110 (00 §4.11): the full attribute set and underline styles, via
  cell/style_string.json.
- TERM-111 (00 §4.11): Style.Diff emits the minimal SGR (a zero target emits
  CSI m), via cell/style_string.json + cell/style_diff.json (full matrix).
- TERM-112 (00 §4.11): ConvertStyle per colour profile (TrueColor unchanged,
  ANSI256/ANSI downsample, Ascii drops colours, NoTTY drops everything) and
  ConvertLink, via cell/convert_style.json.
- TERM-114/TERM-115 (00 §4.11): both width methods behind NewCell and
  Method.StringWidth, and StyledString.WcWidth/UnicodeWidth, via
  cell/new_cell.json + width/string_width.json.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.cell import (
    Cell,
    Style,
    Link,
    new_cell,
    new_link,
    empty_cell,
    style_diff,
    convert_style,
    convert_link,
    ATTR_BOLD,
)
from tui.term.cellcolor import (
    Color,
    COLOR_NONE,
    COLOR_BASIC,
    COLOR_INDEXED,
    COLOR_RGB,
    COLOR_RGBA,
    PROFILE_TRUE_COLOR,
    PROFILE_ANSI256,
    PROFILE_ANSI,
    PROFILE_ASCII,
    PROFILE_NO_TTY,
)
from tui.term.styled import StyledString
from tui.term.width import WidthMethod, WC_WIDTH, GRAPHEME_WIDTH

from tests.w18_golden_data import (
    W18Color,
    W18Style,
    W18Cell,
    w18_style_cases,
    w18_diff_data,
    w18_convert_data,
    w18_new_cell_data,
    w18_equality_cases,
    w18_width_cases,
)


def w18_color(c: W18Color) -> Color:
    if c.kind == -1:
        return Color(COLOR_NONE)
    if c.kind == 0:
        return Color(COLOR_BASIC, c.a)
    if c.kind == 1:
        return Color(COLOR_INDEXED, c.a)
    if c.kind == 2:
        return Color(COLOR_RGB, c.a, c.b, c.c)
    return Color(COLOR_RGBA, c.a, c.b, c.c, c.d)


def w18_style(s: W18Style) -> Style:
    return Style(
        w18_color(s.fg),
        w18_color(s.bg),
        w18_color(s.ul),
        s.underline,
        s.attrs,
    )


def w18_cell(c: W18Cell) -> Cell:
    return Cell(c.content, w18_style(c.style), Link(c.link_url, c.link_params), c.width)


def test_w18_term_110_111_style_string() raises:
    # TERM-110/TERM-111: Style.String() and Style.Styled() for the sample
    # styles covering every attribute, underline style and colour kind.
    for c in w18_style_cases():
        var s = w18_style(c.style)
        assert_equal(s.is_zero(), c.style.is_zero)
        assert_equal(s.sgr(), c.string)
        assert_equal(s.styled("x"), c.styled)


def test_w18_term_111_style_diff_matrix() raises:
    # TERM-111: the full StyleDiff matrix — diffs[i].diffs[j] is the SGR that
    # moves styles[i] to styles[j]; a zero target emits a bare CSI m.
    var styles = w18_style_cases()
    var data = w18_diff_data()
    assert_equal(len(data[0]), len(styles))
    for i in range(len(data[0])):
        var from_style = w18_style(styles[i].style)
        for j in range(len(styles)):
            var to_style = w18_style(styles[j].style)
            var got = style_diff(
                Optional[Style](from_style.copy()),
                Optional[Style](to_style.copy()),
            )
            assert_equal(got, data[0][i].diffs[j])
    # specials: nil handling
    var bold = w18_style(styles[1].style)
    for sp in data[1]:
        if sp.label == "nil->nil":
            assert_equal(
                style_diff(Optional[Style](None), Optional[Style](None)), sp.diff
            )
        elif sp.label == "nil->bold":
            assert_equal(
                style_diff(Optional[Style](None), Optional[Style](bold.copy())), sp.diff
            )
        elif sp.label == "bold->nil":
            assert_equal(
                style_diff(Optional[Style](bold.copy()), Optional[Style](None)), sp.diff
            )


def test_w18_term_112_convert_style() raises:
    # TERM-112: ConvertStyle under each colour profile and ConvertLink.
    var data = w18_convert_data()
    for c in data[0]:
        var s = w18_style(
            # reuse the same style spec table via style_cases by name
            _style_by_name(c.name)
        )
        var tc = convert_style(s, PROFILE_TRUE_COLOR)
        assert_equal(tc.is_zero(), c.tc_zero)
        assert_equal(tc.sgr(), c.tc_sgr)
        var a256 = convert_style(s, PROFILE_ANSI256)
        assert_equal(a256.is_zero(), c.a256_zero)
        assert_equal(a256.sgr(), c.a256_sgr)
        var a16 = convert_style(s, PROFILE_ANSI)
        assert_equal(a16.is_zero(), c.a16_zero)
        assert_equal(a16.sgr(), c.a16_sgr)
        var ascii = convert_style(s, PROFILE_ASCII)
        assert_equal(ascii.is_zero(), c.ascii_zero)
        assert_equal(ascii.sgr(), c.ascii_sgr)
        var notty = convert_style(s, PROFILE_NO_TTY)
        assert_equal(notty.is_zero(), c.notty_zero)
        assert_equal(notty.sgr(), c.notty_sgr)
    for l in data[1]:
        var link = new_link("https://example.com", "id=1")
        var profile = _profile_of(l.profile)
        var got = convert_link(link, profile)
        assert_equal(got.url, l.url)
        assert_equal(got.params, l.params)


def _style_by_name(name: String) raises -> W18Style:
    for c in w18_style_cases():
        if c.name == name:
            return c.style.copy()
    raise Error("unknown style name: " + name)


def _profile_of(name: String) -> Int:
    if name == "TrueColor":
        return PROFILE_TRUE_COLOR
    if name == "ANSI256":
        return PROFILE_ANSI256
    if name == "ANSI":
        return PROFILE_ANSI
    if name == "Ascii":
        return PROFILE_ASCII
    return PROFILE_NO_TTY


def test_w18_term_106_107_114_115_new_cell() raises:
    # TERM-106/TERM-107/TERM-114/TERM-115: NewCell under both width methods.
    # Spec correction (TERM-107): the goldens pin that the whole input string
    # is kept as content with the method's width of that whole string.
    var data = w18_new_cell_data()
    var empty = empty_cell()
    assert_equal(empty.content, data[1].content)
    assert_equal(empty.width, data[1].width)
    assert_equal(empty.is_zero(), False)

    var wc = WidthMethod(WC_WIDTH)
    var gr = WidthMethod(GRAPHEME_WIDTH)
    for c in data[0]:
        var cell_wc = new_cell(wc, c.input)
        assert_equal(cell_wc.content, c.wc_content)
        assert_equal(cell_wc.width, c.wc_width)
        assert_equal(cell_wc.is_zero(), c.wc_is_zero)
        assert_equal(wc.string_width(c.input), c.wc_string_width)
        var cell_gr = new_cell(gr, c.input)
        assert_equal(cell_gr.content, c.gr_content)
        assert_equal(cell_gr.width, c.gr_width)
        assert_equal(cell_gr.is_zero(), c.gr_is_zero)
        assert_equal(gr.string_width(c.input), c.gr_string_width)


def test_w18_term_106_108_109_cell_equality() raises:
    # TERM-106/TERM-108/TERM-109: Cell.Equal and Cell.IsZero, including
    # same-value different-kind colours and nil vs black.
    for c in w18_equality_cases():
        var a = w18_cell(c.a)
        var b = w18_cell(c.b)
        assert_equal(a.equal(b), c.equal)
        assert_equal(a.is_zero(), c.a_is_zero)
        assert_equal(b.is_zero(), c.b_is_zero)


def test_w18_term_114_115_string_width() raises:
    # TERM-114/TERM-115: both width methods and the StyledString
    # WcWidth/UnicodeWidth surface.
    var wc = WidthMethod(WC_WIDTH)
    var gr = WidthMethod(GRAPHEME_WIDTH)
    for c in w18_width_cases():
        assert_equal(wc.string_width(c.input), c.wcwidth)
        assert_equal(gr.string_width(c.input), c.grapheme)
        var ss = StyledString(c.input)
        assert_equal(ss.wc_width(), c.styled_wcwidth)
        assert_equal(ss.unicode_width(), c.styled_unicode_width)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
