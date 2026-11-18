"""W1.8 window tests (00 §4.12; TERM-126).

Golden source: tests/goldens/ultraviolet/buffer/windows.json (byte exact).
Mirrors the golden generator: a root window drawn with "root...." rows, a
view (shared buffer) drawn with V's, a sub-window (own buffer) drawn with
W's, then MoveTo/MoveBy/Resize bounds checks.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tests.goldens import Json, parse_json_file

from tui.term.buffer import Buffer, Rect, Window, rect
from tui.term.cell import WIDTH_WCWIDTH
from tui.term.styled import StyledString
from tui.term.width import WidthTables

from tests.test_w18_buffer import _check_cell, _fill_text


def test_w18_term_126_windows_golden() raises:
    var tables = WidthTables()
    var doc = parse_json_file(
        "tests/goldens/ultraviolet/buffer/windows.json"
    )
    var root = Window(8, 4, WIDTH_WCWIDTH)
    var ss = StyledString("root....\nroot....\nroot....\nroot....")
    ss.draw_into(root.buffer_ref(), root.bounds(), tables, WIDTH_WCWIDTH)

    var view = root.new_view(2, 1, 4, 2)
    var vs = StyledString("VVVV\nVVVV")
    vs.draw_into(view.buffer_ref(), view.bounds(), tables, WIDTH_WCWIDTH)

    var sub = root.new_window(1, 2, 3, 2)
    var ws = StyledString("WWW\nWWW")
    ws.draw_into(sub.buffer_ref(), sub.bounds(), tables, WIDTH_WCWIDTH)

    var first = doc["cases"][0]
    # The windows golden stores bare cell grids (arrays of rows).
    _check_grid(root.buffer(), first["root"])
    # Upstream's Window.CellAt is untranslated (the window's own bounds are
    # offset into the parent, its buffer is 0-based), so the golden's
    # "window" grid is all null; check the sub-window's own buffer content
    # directly instead.
    var window_grid = first["window"]
    var y = 0
    while y < window_grid.len():
        var x = 0
        while x < window_grid[y].len():
            assert_true(window_grid[y][x].is_null())
            x += 1
        y += 1
    # Faithful to upstream: a sub-window drawn at its own (offset) bounds
    # writes outside its own 0-based buffer, so the W's are dropped —
    # exactly what the golden's all-null "window" grid pins.
    var sub_buffer = sub.buffer()
    assert_equal(sub_buffer.lines[0].string(), "")
    assert_equal(sub_buffer.lines[1].string(), "")
    assert_true(view.has_parent())
    _check_rect(view.bounds(), first["view_bounds"])
    _check_rect(sub.bounds(), first["window_bounds"])

    # MoveTo(0,0)
    view.move_to(0, 0)
    _check_rect(view.bounds(), doc["cases"][1]["view_bounds"])
    # MoveBy(1,1)
    view.move_by(1, 1)
    _check_rect(view.bounds(), doc["cases"][2]["view_bounds"])
    # Resize(2,2) — a view does not resize the shared buffer.
    var shared_width = root.buffer_ref()[].width()
    var shared_height = root.buffer_ref()[].height()
    view.resize(2, 2)
    _check_rect(view.bounds(), doc["cases"][3]["view_bounds"])
    assert_equal(root.buffer_ref()[].width(), shared_width)
    assert_equal(root.buffer_ref()[].height(), shared_height)


def _check_grid(got: Buffer, rows: Json) raises:
    assert_equal(len(got.lines), rows.len())
    var y = 0
    while y < len(got.lines):
        var row = rows[y]
        assert_equal(len(got.lines[y].cells), row.len())
        var x = 0
        while x < len(got.lines[y].cells):
            _check_cell(got.lines[y].cells[x], row[x])
            x += 1
        y += 1


def _check_rect(got: Rect, expected: Json) raises:
    assert_equal(got.min_x, expected["x"].to_int())
    assert_equal(got.min_y, expected["y"].to_int())
    assert_equal(got.dx(), expected["w"].to_int())
    assert_equal(got.dy(), expected["h"].to_int())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
