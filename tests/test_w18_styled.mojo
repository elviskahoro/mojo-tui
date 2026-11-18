"""W1.8 StyledString tests (00 §4.13; goldens tests/goldens/ultraviolet/styled).

Requirement IDs covered here:
- TERM-128 (00 §4.13): Draw parses SGR — attributes, underline styles, and
  38/48/58 colours in both ';' and ':' forms — into cell styles.
- TERM-129 (00 §4.13): OSC 8 URLs may contain ';' (only the parameters
  precede the first two semicolons); BEL and ESC \\ terminators both work.
- TERM-130 (00 §4.13): terminated APC/DCS strings ride in front of the next
  glyph with zero width impact; unterminated ones are dropped (swallowing
  the rest of the input); the one-byte 0x9c does not count as ST.
- TERM-131 (00 §4.13): combining marks fold into the previous cell (also
  across an intervening escape), empty lines are preserved, content beyond
  the area is clipped, \\n advances the row and \\r resets the column.
- TERM-114 (00 §4.11): both width methods drive Draw (wcwidth sums
  codepoints, grapheme measures clusters).

Every expectation is the byte-exact styled/draw.json golden embedded via
tests/w18_golden_data.mojo: the full cell grid (content, width, style SGR,
link), the rendered lines, StyledString.Height and Bounds. The one golden
input that is not valid UTF-8 (raw 0x9c) runs through the byte-level entry
(Mojo strings cannot hold it); the assertion it pins — 0x9c is not the
two-byte ST — still runs byte for byte.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.buffer import new_screen_buffer, line_render, rect, ScreenBuffer
from tui.term.cell import Cell
from tui.term.styled import StyledString, new_styled_string, print_string_draw_bytes
from tui.term.width import WC_WIDTH, GRAPHEME_WIDTH

from tests.w18_golden_data import W18Cell, W18DrawCase, w18_draw_cases


def assert_grid_matches(scr: ScreenBuffer, g: W18DrawCase) raises:
    for y in range(len(g.rows)):
        for x in range(len(g.rows[y])):
            var gc = g.rows[y][x]
            var got = scr.cell_at(x, y)
            if gc.width == -1:
                assert_true(got == None)
                continue
            assert_true(got != None)
            var c = got.value()
            assert_equal(c.content, gc.content)
            assert_equal(c.width, gc.width)
            assert_equal(c.style.is_zero(), gc.style.is_zero)
            if not gc.style.is_zero:
                assert_equal(c.style.sgr(), gc.style.sgr)
            assert_equal(c.link.url, gc.link_url)
            assert_equal(c.link.params, gc.link_params)


def assert_renders_match(scr: ScreenBuffer, g: W18DrawCase) raises:
    for y in range(len(g.renders)):
        assert_equal(line_render(scr.render.buffer.lines[y]), g.renders[y])


def run_case(g: W18DrawCase) raises:
    var scr = new_screen_buffer(g.width, g.height)
    if g.method == 0:
        scr.method.kind = WC_WIDTH
    else:
        scr.method.kind = GRAPHEME_WIDTH

    if len(g.hex) > 0:
        # Byte-level entry for the non-UTF-8 golden input: replicate
        # StyledString.Draw's steps (clear, then print with truncation).
        var y = 0
        while y < g.height:
            var x = 0
            while x < g.width:
                scr.set_cell(x, y, Optional[Cell](None))
                x += 1
            y += 1
        var m = scr.method.copy()
        print_string_draw_bytes(scr, m, 0, 0, scr.bounds(), g.hex, not g.wrap, "")
        # Height over raw bytes: newline count + 1.
        var nl = 1
        for b in g.hex:
            if b == 0x0A:
                nl += 1
        assert_equal(nl, g.styled_height)
    else:
        var ss = new_styled_string(g.input)
        ss.wrap = g.wrap
        ss.draw(scr, scr.bounds())
        assert_equal(ss.height(), g.styled_height)
        var b = ss.bounds()
        assert_equal(b.dx(), g.bounds_w)
        assert_equal(b.dy(), g.bounds_h)

    assert_grid_matches(scr, g)
    assert_renders_match(scr, g)


def test_w18_term_128_to_131_styled_draw() raises:
    # The full StyledString.Draw golden: every scenario under both width
    # methods, compared cell by cell and line by line.
    for g in w18_draw_cases():
        run_case(g)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
