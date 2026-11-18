"""W1.8 line/buffer tests (00 §4.12; goldens tests/goldens/ultraviolet/buffer).

Requirement IDs covered here:
- TERM-116 (00 §4.12): Line.Set out of range is a no-op.
- TERM-117 (00 §4.12): overwriting any column of a wide cell blanks all of
  that wide cell's columns, keeping its style.
- TERM-118 (00 §4.12): setting nil writes EmptyCell.
- TERM-119 (00 §4.12): a wide cell that does not fit before the right edge
  becomes styled blanks up to the edge.
- TERM-120 (00 §4.12): a wide cell writes w-1 zero placeholders after it.
- TERM-113 (00 §4.11): hyperlinks are OSC 8 `ESC ] 8 ; params ; url ST`
  (BEL here) and close with an empty URL; exercised by the link render
  golden.
- TERM-121 (00 §4.12): Line.String skips placeholders and trims trailing
  spaces; Line.Render emits SGR/OSC 8 with resets and preserves trailing
  (including styled) spaces.
- TERM-122 (00 §4.12): Resize preserves overlapping content; new cells are
  EmptyCell.
- TERM-123 (00 §4.12): Insert/Delete Line[Area] and Cell[Area] shift within
  the area, fill with the given cell (nil = EmptyCell) and clamp n.
- TERM-124 (00 §4.12): Fill/FillArea/Clear/ClearArea/Clone/CloneArea behave
  on the intersection with bounds; zero-size areas are no-ops.
- TERM-125 (00 §4.12): RenderBuffer records per-line touched
  [FirstCell, LastCell] ranges on every mutation; TouchedLines counts
  touched lines; the touch list grows to cover every row.
- TERM-126 (00 §4.12): Window views share the parent buffer, windows own
  one; MoveTo/MoveBy/Resize move the bounds (views do not resize the shared
  buffer). Writes go through at parent coordinates, exactly as upstream.
- TERM-127 (00 §4.12): TrimSpace trims trailing spaces per rendered line.

All expectations are the byte-exact goldens embedded via
tests/w18_golden_data.mojo (buffer/operations.json,
buffer/render_buffer_touched.json, buffer/windows.json,
buffer/trim_space.json); the operation sequences mirror the upstream
generator (tests/goldens/gen/cmd/ultraviolet/cells.go).
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.buffer import (
    Buffer,
    RenderBuffer,
    new_buffer,
    new_render_buffer,
    line_string,
    line_render,
    trim_space,
    rect,
)
from tui.term.cell import Cell, Style, Link, new_link
from tui.term.cellcolor import Color, COLOR_BASIC
from tui.term.styled import new_styled_string
from tui.term.window import new_window, Window

from tests.w18_golden_data import (
    W18Cell,
    W18OpsCase,
    W18TouchedStep,
    w18_ops_cases,
    w18_touched_steps,
    w18_windows_data,
    w18_trim_cases,
)


def wide() -> Cell:
    return Cell("日", Style(), Link(), 2)


def red_wide() -> Cell:
    var s = Style()
    s.fg = Color(COLOR_BASIC, 1)
    return Cell("日", s, Link(), 2)


def fill_text(var b: Buffer, y: Int, s: String) raises -> Buffer:
    # the golden generator writes one cell per rune, width 1
    var x = 0
    for ch in s.codepoints():
        b.set_cell(x, y, Optional[Cell](Cell(String(chr(Int(ch))), Style(), Link(), 1)))
        x += 1
    return b^


def mk() raises -> Buffer:
    var b = new_buffer(5, 5)
    b = fill_text(b^, 0, "00000")
    b = fill_text(b^, 1, "11111")
    b = fill_text(b^, 2, "22222")
    b = fill_text(b^, 3, "33333")
    b = fill_text(b^, 4, "44444")
    return b^


def fill_cell() -> Cell:
    return Cell(".", Style(), Link(), 1)


def hash_cell() -> Cell:
    return Cell("#", Style(), Link(), 1)


def assert_cell_matches(got: Optional[Cell], gc: W18Cell) raises:
    if gc.width == -1:
        # golden null: CellAt out of bounds
        assert_true(got == None)
        return
    assert_true(got != None)
    var c = got.value()
    assert_equal(c.content, gc.content)
    assert_equal(c.width, gc.width)
    assert_equal(c.style.is_zero(), gc.style.is_zero)
    if not gc.style.is_zero:
        assert_equal(c.style.sgr(), gc.style.sgr)
    assert_equal(c.link.url, gc.link_url)
    assert_equal(c.link.params, gc.link_params)


def assert_buffer_matches(b: Buffer, g: W18OpsCase) raises:
    assert_equal(b.width(), g.width)
    assert_equal(b.height(), g.height)
    for y in range(g.height):
        assert_equal(line_string(b.lines[y]), g.lines[y])
        assert_equal(line_render(b.lines[y]), g.renders[y])
    for y in range(len(g.rows)):
        for x in range(len(g.rows[y])):
            assert_cell_matches(b.cell_at(x, y), g.rows[y][x])


def check(rb: RenderBuffer, step: W18TouchedStep) raises:
    assert_equal(rb.touched_lines(), step.touched_lines)
    assert_equal(len(rb.touched), len(step.entries))
    for k in range(len(step.entries)):
        var e = step.entries[k]
        if not e[0]:
            assert_true(rb.touched[k] == None)
        else:
            assert_true(rb.touched[k] != None)
            assert_equal(rb.touched[k].value().first_cell, e[1])
            assert_equal(rb.touched[k].value().last_cell, e[2])


def test_w18_term_116_to_124_buffer_operations() raises:
    # The full buffer-operations golden sequence. Cases are checked in the
    # generator's order; each mutation snapshot must match byte for byte.
    for g in w18_ops_cases():
        var name = g.name

        if name == "wide cell writes zero placeholder":
            var b = new_buffer(6, 1)
            b.set_cell(1, 0, Optional[Cell](wide()))
            assert_buffer_matches(b, g)

        elif (
            name == "overwrite wide cell tail blanks the whole wide cell keeping style"
        ):
            var b = new_buffer(6, 1)
            b.set_cell(1, 0, Optional[Cell](red_wide()))
            b.set_cell(2, 0, Optional[Cell](Cell("x", Style(), Link(), 1)))
            assert_buffer_matches(b, g)

        elif name == "overwrite wide cell head":
            var b = new_buffer(6, 1)
            b.set_cell(1, 0, Optional[Cell](red_wide()))
            b.set_cell(1, 0, Optional[Cell](Cell("y", Style(), Link(), 1)))
            assert_buffer_matches(b, g)

        elif name == "wide cell at right edge does not fit":
            var b = new_buffer(4, 1)
            var s = Style()
            s.fg = Color(COLOR_BASIC, 1)
            b.set_cell(3, 0, Optional[Cell](Cell("😀", s, Link(), 2)))
            assert_buffer_matches(b, g)

        elif name == "set nil writes EmptyCell; out of range is a no-op":
            var b = new_buffer(4, 1)
            b = fill_text(b^, 0, "abcd")
            b.set_cell(1, 0, Optional[Cell](None))
            b.set_cell(10, 0, Optional[Cell](Cell("z", Style(), Link(), 1)))
            b.set_cell(-1, 0, Optional[Cell](Cell("z", Style(), Link(), 1)))
            assert_buffer_matches(b, g)

        elif name == "trailing spaces trimmed by String but styled spaces rendered":
            var b = new_buffer(8, 1)
            b = fill_text(b^, 0, "ab  ")
            var s = Style()
            s.bg = Color(COLOR_BASIC, 4)
            b.set_cell(5, 0, Optional[Cell](Cell(" ", s, Link(), 1)))
            assert_buffer_matches(b, g)

        elif name == "line render with link, style and wide tail":
            var b = new_buffer(6, 1)
            var l1 = Cell("l", Style(), new_link("https://a.example", "id=1"), 1)
            b.set_cell(0, 0, Optional[Cell](l1.copy()))
            b.set_cell(1, 0, Optional[Cell](l1.copy()))
            var it = Cell("i", Style(), new_link("https://a.example", "id=1"), 1)
            it.style.attrs = 4  # italic
            b.set_cell(2, 0, Optional[Cell](it))
            b.set_cell(3, 0, Optional[Cell](Cell("n", Style(), Link(), 1)))
            b.set_cell(4, 0, Optional[Cell](wide()))
            assert_buffer_matches(b, g)

        elif name == "resize grow width, shrink height":
            var b = new_buffer(4, 3)
            b = fill_text(b^, 0, "abcd")
            b = fill_text(b^, 1, "efgh")
            b = fill_text(b^, 2, "ijkl")
            b.resize(6, 2)
            assert_buffer_matches(b, g)

        elif name == "resize shrink width, grow height":
            var b = new_buffer(6, 2)
            b = fill_text(b^, 0, "abcd")
            b = fill_text(b^, 1, "efgh")
            b.resize(2, 4)
            assert_buffer_matches(b, g)

        elif name == "InsertLine(1,2,nil)":
            var b = mk()
            b.insert_line(1, 2, Optional[Cell](None))
            assert_buffer_matches(b, g)

        elif name == "InsertLine(3,10,'.') clamps n":
            var b = mk()
            b.insert_line(3, 10, Optional[Cell](fill_cell()))
            assert_buffer_matches(b, g)

        elif name == "DeleteLine(1,2,'.')":
            var b = mk()
            b.delete_line(1, 2, Optional[Cell](fill_cell()))
            assert_buffer_matches(b, g)

        elif name == "InsertLineArea(1,1,'.',Rect(1,1,3,3))":
            var b = mk()
            b.insert_line_area(1, 1, Optional[Cell](fill_cell()), rect(1, 1, 3, 3))
            assert_buffer_matches(b, g)

        elif name == "DeleteLineArea(1,1,'.',Rect(1,1,3,3))":
            var b = mk()
            b.delete_line_area(1, 1, Optional[Cell](fill_cell()), rect(1, 1, 3, 3))
            assert_buffer_matches(b, g)

        elif name == "InsertCell(1,2,2,nil)":
            var b = mk()
            b.insert_cell(1, 2, 2, Optional[Cell](None))
            assert_buffer_matches(b, g)

        elif name == "DeleteCell(1,2,2,'.')":
            var b = mk()
            b.delete_cell(1, 2, 2, Optional[Cell](fill_cell()))
            assert_buffer_matches(b, g)

        elif name == "InsertCellArea(1,2,1,'.',Rect(0,0,3,5))":
            var b = mk()
            b.insert_cell_area(1, 2, 1, Optional[Cell](fill_cell()), rect(0, 0, 3, 5))
            assert_buffer_matches(b, g)

        elif name == "DeleteCellArea(0,2,9,'.',Rect(0,0,3,5)) clamps n":
            var b = mk()
            b.delete_cell_area(0, 2, 9, Optional[Cell](fill_cell()), rect(0, 0, 3, 5))
            assert_buffer_matches(b, g)

        elif name == "FillArea clipped to bounds":
            var b = mk()
            b.fill_area(Optional[Cell](hash_cell()), rect(3, 3, 10, 10))
            assert_buffer_matches(b, g)

        elif name == "FillArea zero-size area is a no-op":
            var b = mk()
            b.fill_area(Optional[Cell](hash_cell()), rect(1, 1, 0, 0))
            assert_buffer_matches(b, g)

        elif name == "ClearArea":
            var b = mk()
            b.clear_area(rect(1, 1, 2, 2))
            assert_buffer_matches(b, g)

        elif name == "Fill with a wide cell":
            var b = mk()
            b.fill(Optional[Cell](wide()))
            assert_buffer_matches(b, g)

        elif name == "CloneArea(Rect(1,1,2,3))":
            var b = mk()
            var cloned = b.clone_area(rect(1, 1, 2, 3))
            assert_true(cloned != None)
            assert_buffer_matches(cloned.value(), g)

        elif name == "Clear":
            var b = mk()
            b.clear()
            assert_buffer_matches(b, g)

        else:
            raise Error("unhandled ops case: " + name)


def test_w18_term_125_render_buffer_touched() raises:
    # RenderBuffer touch tracking, step by step against the golden.
    var steps = w18_touched_steps()
    var rb = new_render_buffer(6, 4)
    var i = 0

    check(rb, steps[i])
    i += 1
    rb.set_cell(2, 1, Optional[Cell](Cell("a", Style(), Link(), 1)))
    rb.set_cell(4, 1, Optional[Cell](Cell("b", Style(), Link(), 1)))
    check(rb, steps[i])
    i += 1
    rb.set_cell(0, 3, Optional[Cell](wide()))
    check(rb, steps[i])
    i += 1
    rb.touch_line(1, 2, 3)
    check(rb, steps[i])
    i += 1
    rb.clear_touched()
    rb.insert_line(1, 1, Optional[Cell](None))
    check(rb, steps[i])
    i += 1
    rb.clear_touched()
    rb.delete_cell(1, 0, 2, Optional[Cell](None))
    check(rb, steps[i])
    i += 1
    rb.clear_touched()
    rb.fill_area(Optional[Cell](fill_cell()), rect(2, 2, 2, 2))
    check(rb, steps[i])
    i += 1
    rb.clear_touched()
    rb.resize(8, 6)
    check(rb, steps[i])
    i += 1
    rb.clear_touched()
    rb.clear()
    check(rb, steps[i])


def test_w18_term_126_windows_and_views() raises:
    # Windows and views: shared buffers, bounds moves, ownership.
    var data = w18_windows_data()

    var root = new_window(8, 4, None)
    var ss = new_styled_string("root....\nroot....\nroot....\nroot....")
    ss.draw(root, root.bounds())
    var view = root.new_view(2, 1, 4, 2)
    new_styled_string("VVVV\nVVVV").draw(view, view.bounds())
    var sub = root.new_window(1, 2, 3, 2)
    new_styled_string("WWW\nWWW").draw(sub, sub.bounds())

    # Step 0: grids and bounds after the initial draws.
    var s0 = data[0][0]
    assert_true(s0.has_view_bounds)
    assert_equal(view.bounds().min.x, s0.vx)
    assert_equal(view.bounds().min.y, s0.vy)
    assert_equal(view.bounds().dx(), s0.vw)
    assert_equal(view.bounds().dy(), s0.vh)
    assert_true(s0.has_window_bounds)
    assert_equal(sub.bounds().min.x, s0.wx)
    assert_equal(sub.bounds().min.y, s0.wy)
    assert_equal(sub.bounds().dx(), s0.ww)
    assert_equal(sub.bounds().dy(), s0.wh)
    assert_true(s0.has_view_parent)
    assert_equal(view.has_parent(), s0.view_has_parent)

    for y in range(len(data[1])):
        for x in range(len(data[1][y])):
            assert_cell_matches(root.cell_at(x, y), data[1][y][x])
    # The window grid is laid out over the window's bounds (origin (1,2)):
    # every CellAt there is out of its own 3x2 buffer's range, hence null.
    for y in range(len(data[2])):
        for x in range(len(data[2][y])):
            assert_cell_matches(
                sub.cell_at(x + sub.bounds().min.x, y + sub.bounds().min.y),
                data[2][y][x],
            )

    # Bounds transitions.
    view.move_to(0, 0)
    var s1 = data[0][1]
    assert_equal(view.bounds().min.x, s1.vx)
    assert_equal(view.bounds().min.y, s1.vy)
    assert_equal(view.bounds().dx(), s1.vw)
    assert_equal(view.bounds().dy(), s1.vh)

    view.move_by(1, 1)
    var s2 = data[0][2]
    assert_equal(view.bounds().min.x, s2.vx)
    assert_equal(view.bounds().min.y, s2.vy)

    view.resize(2, 2)
    var s3 = data[0][3]
    assert_equal(view.bounds().dx(), s3.vw)
    assert_equal(view.bounds().dy(), s3.vh)
    # A view resize must not resize the shared root buffer.
    assert_equal(root.width(), 8)
    assert_equal(root.height(), 4)


def test_w18_term_127_trim_space() raises:
    # TrimSpace: trailing spaces per line, carriage returns preserved.
    for c in w18_trim_cases():
        assert_equal(trim_space(c.input), c.output)


def test_w18_term_113_hyperlink_osc8() raises:
    # TERM-113: links render as OSC 8 with params and URL (BEL form here) and
    # close with an empty URL; byte-exact per the "line render with link,
    # style and wide tail" golden row (buffer/operations.json).
    var want = "\x1b]8;id=1;https://a.example\x07ll\x1b[3mi\x1b[m\x1b]8;;\x07n日"
    var b = new_buffer(6, 1)
    var l1 = Cell("l", Style(), new_link("https://a.example", "id=1"), 1)
    b.set_cell(0, 0, Optional[Cell](l1.copy()))
    b.set_cell(1, 0, Optional[Cell](l1.copy()))
    var it = Cell("i", Style(), new_link("https://a.example", "id=1"), 1)
    it.style.attrs = 4  # italic
    b.set_cell(2, 0, Optional[Cell](it))
    b.set_cell(3, 0, Optional[Cell](Cell("n", Style(), Link(), 1)))
    b.set_cell(4, 0, Optional[Cell](wide()))
    assert_equal(line_render(b.lines[0]), want)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
