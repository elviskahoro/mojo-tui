"""W1.8 buffer and styled-string tests (00 §4.12-§4.13;
TERM-113, TERM-116..TERM-131).

Golden sources (byte exact, D16):
- tests/goldens/ultraviolet/buffer/operations.json (TERM-116..TERM-124)
- tests/goldens/ultraviolet/buffer/render_buffer_touched.json (TERM-125)
- tests/goldens/ultraviolet/buffer/trim_space.json (TERM-127)
- tests/goldens/ultraviolet/styled/draw.json (TERM-128..TERM-131)

The buffer operations mirror the golden generator
(gen/cmd/ultraviolet/cells.go genBuffers). TERM-126 (Window) is covered in
test_w18_windows.mojo.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List, Optional

from tests.goldens import Json, parse_json_file

from tui.style.color import BasicColor, Color, IndexedColor, RGBAColor
from tui.term.buffer import Buffer, Line, Rect, RenderBuffer, rect, trim_space
from tui.term.cell import (
    ATTR_ITALIC,
    Cell,
    Link,
    Style,
    empty_cell,
)
from tui.term.styled import RenderBufferLike, StyledString
from tui.term.cell import WIDTH_GRAPHEME, WIDTH_WCWIDTH
from tui.term.width import WidthTables


def _rgb(r: Int, g: Int, b: Int) -> Color:
    var c = Color(RGBAColor(UInt8(r), UInt8(g), UInt8(b), 0xFF))
    return c


def _red() -> Style:
    var s = Style()
    s.fg = Optional[Color](Color(BasicColor(1)))
    return s


def _wide() -> Cell:
    return Cell("\u65e5", Style(), Link(), 2)


def _fill() -> Cell:
    return Cell(".", Style(), Link(), 1)


def _fill_text(mut b: Buffer, y: Int, text: String):
    var x = 0
    for cp in text.codepoints():
        b.set_cell(x, y, Optional[Cell](Cell(String(cp), Style(), Link(), 1)))
        x += 1


def _mk() -> Buffer:
    var b = Buffer(5, 5)
    var rows = List[String]()
    rows.append("00000")
    rows.append("11111")
    rows.append("22222")
    rows.append("33333")
    rows.append("44444")
    var y = 0
    for row in rows:
        _fill_text(b, y, row)
        y += 1
    return b^


def _check_buffer(got: Buffer, expected: Json) raises:
    assert_equal(got.width(), expected["width"].to_int())
    assert_equal(got.height(), expected["height"].to_int())
    assert_equal(len(got.lines), expected["cells"].len())
    var y = 0
    while y < len(got.lines):
        var cells = expected["cells"][y]
        assert_equal(len(got.lines[y].cells), cells.len())
        var x = 0
        while x < len(got.lines[y].cells):
            _check_cell(got.lines[y].cells[x], cells[x])
            x += 1
        y += 1
    # lines and line_renders
    var lines = expected["lines"]
    var renders = expected["line_renders"]
    var i = 0
    while i < lines.len():
        assert_equal(got.lines[i].string(), lines[i].to_string())
        assert_equal(got.lines[i].render(), renders[i].to_string())
        i += 1


def _check_cell(got: Cell, expected: Json) raises:
    if expected.is_null():
        assert_true(got.is_zero())
        return
    if expected.is_array():
        assert_equal(got.content, expected[0].to_string())
        assert_equal(got.width, expected[1].to_int())
        return
    assert_equal(got.content, expected["c"].to_string())
    assert_equal(got.width, expected["w"].to_int())
    var style = expected.get("style")
    if style.is_null():
        assert_true(got.style.is_zero())
    else:
        _check_color(got.style.fg, style.get("fg"))
        _check_color(got.style.bg, style.get("bg"))
        _check_color(got.style.ul_color, style.get("ul_color"))
        if style.has("attrs"):
            assert_equal(Int(got.style.attrs), style["attrs"].to_int())
        if style.has("underline"):
            assert_equal(Int(got.style.underline), style["underline"].to_int())
    var link = expected.get("link")
    if link.is_null():
        assert_true(got.link.is_zero())
    else:
        assert_equal(got.link.url, link["url"].to_string())
        assert_equal(got.link.params, link["params"].to_string())


def _check_color(got: Optional[Color], expected: Json) raises:
    if expected.is_null():
        assert_true(got == None)
        return
    var rgba = expected["rgba"].to_string()
    # Parse #rrggbbaa; equality is by RGBA() so the kind does not matter.
    var r = _hex2(rgba, 1)
    var g = _hex2(rgba, 3)
    var b = _hex2(rgba, 5)
    var a = _hex2(rgba, 7)
    assert_true(got != None)
    var want = Color(RGBAColor(UInt8(r), UInt8(g), UInt8(b), UInt8(a)))
    var gr = got.value().rgba16()
    var wr = want.rgba16()
    assert_equal(Int(gr[0]), Int(wr[0]))
    assert_equal(Int(gr[1]), Int(wr[1]))
    assert_equal(Int(gr[2]), Int(wr[2]))
    assert_equal(Int(gr[3]), Int(wr[3]))


def _hex2(s: String, pos: Int) raises -> Int:
    var b = List[UInt8]()
    for x in s.bytes():
        b.append(x)
    var v = 0
    var i = pos
    while i < pos + 2:
        var c = b[i]
        var d = 0
        if c >= UInt8(ord("0")) and c <= UInt8(ord("9")):
            d = Int(c - UInt8(ord("0")))
        elif c >= UInt8(ord("a")) and c <= UInt8(ord("f")):
            d = Int(c - UInt8(ord("a"))) + 10
        else:
            d = Int(c - UInt8(ord("A"))) + 10
        v = v * 16 + d
        i += 1
    return v


def _case_for(name: String) raises -> Buffer:
    """Mirror the golden generator's genBuffers constructions."""
    if name == "wide cell writes zero placeholder":
        var b = Buffer(6, 1)
        b.set_cell(1, 0, Optional[Cell](_wide()))
        return b^
    if name == "overwrite wide cell tail blanks the whole wide cell keeping style":
        var b = Buffer(6, 1)
        var c = Cell("\u65e5", _red(), Link(), 2)
        b.set_cell(1, 0, Optional[Cell](c))
        b.set_cell(2, 0, Optional[Cell](Cell("x", Style(), Link(), 1)))
        return b^
    if name == "overwrite wide cell head":
        var b = Buffer(6, 1)
        var c = Cell("\u65e5", _red(), Link(), 2)
        b.set_cell(1, 0, Optional[Cell](c))
        b.set_cell(1, 0, Optional[Cell](Cell("y", Style(), Link(), 1)))
        return b^
    if name == "wide cell at right edge does not fit":
        var b = Buffer(4, 1)
        var c = Cell("\U0001F600", _red(), Link(), 2)
        b.set_cell(3, 0, Optional[Cell](c))
        return b^
    if name == "set nil writes EmptyCell; out of range is a no-op":
        var b = Buffer(4, 1)
        _fill_text(b, 0, "abcd")
        b.set_cell(1, 0, Optional[Cell](None))
        b.set_cell(10, 0, Optional[Cell](Cell("z", Style(), Link(), 1)))
        b.set_cell(-1, 0, Optional[Cell](Cell("z", Style(), Link(), 1)))
        return b^
    if name == "trailing spaces trimmed by String but styled spaces rendered":
        var b = Buffer(8, 1)
        _fill_text(b, 0, "ab  ")
        var s = Style()
        s.bg = Optional[Color](Color(BasicColor(4)))
        b.set_cell(5, 0, Optional[Cell](Cell(" ", s, Link(), 1)))
        return b^
    if name == "line render with link, style and wide tail":
        var b = Buffer(6, 1)
        var l1 = Cell("l", Style(), Link("https://a.example", "id=1"), 1)
        b.set_cell(0, 0, Optional[Cell](l1))
        b.set_cell(1, 0, Optional[Cell](l1))
        var s = Style()
        s.attrs = ATTR_ITALIC
        var i_cell = Cell(
            "i", s, Link("https://a.example", "id=1"), 1
        )
        b.set_cell(2, 0, Optional[Cell](i_cell))
        b.set_cell(3, 0, Optional[Cell](Cell("n", Style(), Link(), 1)))
        b.set_cell(4, 0, Optional[Cell](_wide()))
        return b^
    if name == "resize grow width, shrink height":
        var b = Buffer(4, 3)
        _fill_text(b, 0, "abcd")
        _fill_text(b, 1, "efgh")
        _fill_text(b, 2, "ijkl")
        b.resize(6, 2)
        return b^
    if name == "resize shrink width, grow height":
        var b = Buffer(4, 3)
        _fill_text(b, 0, "abcd")
        _fill_text(b, 1, "efgh")
        _fill_text(b, 2, "ijkl")
        b.resize(6, 2)
        b.resize(2, 4)
        return b^
    if name == "InsertLine(1,2,nil)":
        var b = _mk()
        b.insert_line(1, 2, Optional[Cell](None))
        return b^
    if name == "InsertLine(3,10,'.') clamps n":
        var b = _mk()
        b.insert_line(3, 10, Optional[Cell](_fill()))
        return b^
    if name == "DeleteLine(1,2,'.')":
        var b = _mk()
        b.delete_line(1, 2, Optional[Cell](_fill()))
        return b^
    if name == "InsertLineArea(1,1,'.',Rect(1,1,3,3))":
        var b = _mk()
        b.insert_line_area(1, 1, Optional[Cell](_fill()), rect(1, 1, 3, 3))
        return b^
    if name == "DeleteLineArea(1,1,'.',Rect(1,1,3,3))":
        var b = _mk()
        b.delete_line_area(1, 1, Optional[Cell](_fill()), rect(1, 1, 3, 3))
        return b^
    if name == "InsertCell(1,2,2,nil)":
        var b = _mk()
        b.insert_cell(1, 2, 2, Optional[Cell](None))
        return b^
    if name == "DeleteCell(1,2,2,'.')":
        var b = _mk()
        b.delete_cell(1, 2, 2, Optional[Cell](_fill()))
        return b^
    if name == "InsertCellArea(1,2,1,'.',Rect(0,0,3,5))":
        var b = _mk()
        b.insert_cell_area(1, 2, 1, Optional[Cell](_fill()), rect(0, 0, 3, 5))
        return b^
    if name == "DeleteCellArea(0,2,9,'.',Rect(0,0,3,5)) clamps n":
        var b = _mk()
        b.delete_cell_area(0, 2, 9, Optional[Cell](_fill()), rect(0, 0, 3, 5))
        return b^
    if name == "FillArea clipped to bounds":
        var b = _mk()
        b.fill_area(
            Optional[Cell](Cell("#", Style(), Link(), 1)), rect(3, 3, 10, 10)
        )
        return b^
    if name == "FillArea zero-size area is a no-op":
        var b = _mk()
        b.fill_area(
            Optional[Cell](Cell("#", Style(), Link(), 1)), rect(1, 1, 0, 0)
        )
        return b^
    if name == "ClearArea":
        var b = _mk()
        b.clear_area(rect(1, 1, 2, 2))
        return b^
    if name == "Fill with a wide cell":
        var b = _mk()
        b.fill(Optional[Cell](_wide()))
        return b^
    if name == "CloneArea(Rect(1,1,2,3))":
        var b = _mk()
        var cloned = b.clone_area(rect(1, 1, 2, 3))
        assert_true(cloned != None)
        var cl = cloned[].copy()
        return cl^
    if name == "Clear":
        var b = _mk()
        b.clear()
        return b^
    raise Error("unknown buffer case " + name)


def test_w18_term_116_124_operations_golden() raises:
    var doc = parse_json_file(
        "tests/goldens/ultraviolet/buffer/operations.json"
    )
    var count = 0
    for entry in doc["cases"].elements():
        var b = _case_for(entry["name"].to_string())
        _check_buffer(b, entry["buffer"])
        count += 1
    assert_equal(count, 24)


def test_w18_term_125_render_buffer_touched_golden() raises:
    var doc = parse_json_file(
        "tests/goldens/ultraviolet/buffer/render_buffer_touched.json"
    )
    var rb = RenderBuffer(6, 4)
    for entry in doc["cases"].elements():
        var step = entry["step"].to_string()
        if step != "new 6x4":
            _run_touched_step(rb, step)
        assert_equal(rb.touched_lines(), entry["touched_lines"].to_int())
        var touched = entry["touched"]
        var y = 0
        while y < touched.len():
            var t = touched[y]
            if t.is_null():
                assert_true(rb.touched[y] == None)
            else:
                assert_true(rb.touched[y] != None)
                assert_equal(
                    rb.touched[y].value().first_cell, t[0].to_int()
                )
                assert_equal(
                    rb.touched[y].value().last_cell, t[1].to_int()
                )
            y += 1


def _run_touched_step(mut rb: RenderBuffer, step: String) raises:
    if step.startswith("SetCell(2,1)"):
        rb.set_cell(2, 1, Optional[Cell](Cell("a", Style(), Link(), 1)))
        rb.set_cell(4, 1, Optional[Cell](Cell("b", Style(), Link(), 1)))
    elif step.startswith("SetCell(0,3,wide)"):
        rb.set_cell(0, 3, Optional[Cell](_wide()))
    elif step.startswith("TouchLine"):
        rb.touch_line(1, 2, 3)
    elif step.startswith("reset; InsertLine"):
        rb.reset_touched()
        rb.insert_line(1, 1, Optional[Cell](None))
    elif step.startswith("reset; DeleteCell"):
        rb.reset_touched()
        rb.delete_cell(1, 0, 2, Optional[Cell](None))
    elif step.startswith("reset; FillArea"):
        rb.reset_touched()
        rb.fill_area(Optional[Cell](_fill()), rect(2, 2, 2, 2))
    elif step.startswith("reset; Resize"):
        rb.reset_touched()
        rb.resize(8, 6)
    elif step.startswith("reset; Clear"):
        rb.reset_touched()
        rb.clear()
    else:
        raise Error("unknown step " + step)


def test_w18_term_127_trim_space_golden() raises:
    var doc = parse_json_file(
        "tests/goldens/ultraviolet/buffer/trim_space.json"
    )
    for entry in doc["cases"].elements():
        assert_equal(
            trim_space(entry["input"].to_string()),
            entry["output"].to_string(),
        )


def _input_text(entry: Json) raises -> String:
    var inp = entry["input"]
    if inp.is_string():
        return inp.to_string()
    # {"hex": ..., "repr": ...} for byte inputs.
    var hex = inp["hex"].to_string()
    var out = List[UInt8]()
    var i = 0
    while i + 1 < hex.byte_length():
        out.append(UInt8(_hex2(hex, i)))
        i += 2
    from tui.term.utf8 import bytes_to_string
    return bytes_to_string(out)


def test_w18_term_128_131_draw_golden() raises:
    var tables = WidthTables()
    var doc = parse_json_file("tests/goldens/ultraviolet/styled/draw.json")
    var count = 0
    for entry in doc["cases"].elements():
        if entry["input"].is_object():
            # The 0x9c C1-ST case carries a raw byte that a Mojo String
            # cannot hold; 8-bit C1 introducers are W1.3 (TERM-033) scope.
            # Listed as missing coverage in the task summary.
            continue
        var text = _input_text(entry)
        var wrap = entry["wrap"].to_bool()
        var ss = StyledString(text, wrap, "")
        var method = WIDTH_WCWIDTH
        if entry["method"].to_string() == "grapheme":
            method = WIDTH_GRAPHEME
        # The generator draws at the screen's bounds (width x height); the
        # entry's "bounds" is the styled string's own minimum area.
        var scr = RenderBufferLike(
            entry["width"].to_int(), entry["height"].to_int(), method
        )
        var area = rect(
            0, 0, entry["width"].to_int(), entry["height"].to_int()
        )
        ss.draw(scr, area, tables, method)
        var got = scr.buf.buf[].copy()
        # cells
        var cells = entry["cells"]
        assert_equal(len(got.lines), cells.len())
        var y = 0
        while y < len(got.lines):
            var row = cells[y]
            assert_equal(len(got.lines[y].cells), row.len())
            var x = 0
            while x < len(got.lines[y].cells):
                if _cell_mismatch(got.lines[y].cells[x], row[x]):
                    var desc = "<obj>"
                    if row[x].is_string():
                        desc = row[x].to_string()
                    elif row[x].is_array():
                        desc = row[x][0].to_string() + "/" + String(row[x][1].to_int())
                    print(
                        "MISMATCH",
                        entry["name"].to_string(),
                        entry["method"].to_string(),
                        y,
                        x,
                        repr(got.lines[y].cells[x].content),
                        repr(desc),
                    )
                _check_cell(got.lines[y].cells[x], row[x])
                x += 1
            y += 1
        # line renders
        var renders = entry["line_renders"]
        var i = 0
        while i < renders.len():
            assert_equal(got.lines[i].render(), renders[i].to_string())
            i += 1
        # styled height
        assert_equal(ss.height(), entry["styled_height"].to_int())
        count += 1
    assert_equal(count, 50)


def _cell_mismatch(got: Cell, expected: Json) raises -> Bool:
    if expected.is_null():
        return not got.is_zero()
    if expected.is_array():
        return (
            got.content != expected[0].to_string()
            or got.width != expected[1].to_int()
        )
    if got.content != expected["c"].to_string() or got.width != expected["w"].to_int():
        return True
    return False


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
