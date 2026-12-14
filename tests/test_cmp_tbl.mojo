"""CMP-TBL-003, 001, 002, 004..015: table rendering, navigation and accessors,
against tests/goldens/bubbles/table (charmbracelet/bubbles@1deada9, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Column, Table, TableStyles
from tui.style import Style, color
from tui.term.seq import strip

from tests.bubbles_table_data import navigation_rows, simple_rows, table_goldens


def load() -> Dict[String, String]:
    var raw = table_goldens()
    var d = Dict[String, String]()
    for i in range(0, len(raw), 2):
        d[raw[i]] = raw[i + 1]
    return d^


def check(name: String, got: String, gs: Dict[String, String]) raises:
    assert_true(name in gs, "missing golden " + name)
    assert_equal(got, gs[name], name)
    var plain = name + ".plain"
    if plain in gs:
        assert_equal(strip(got), gs[plain], plain)


def cols3() -> List[Column]:
    var c = List[Column]()
    c.append(Column("#", 3))
    c.append(Column("Name", 16))
    c.append(Column("Stars", 6))
    return c^


def rows20() -> List[List[String]]:
    var rows = List[List[String]]()
    for i in range(1, 21):
        var stars = String()
        for _ in range(i % 7):
            stars += "*"
        var r = List[String]()
        r.append(String(i))
        r.append("Item number " + String(i))
        r.append(stars)
        rows.append(r^)
    return rows^


def table20() raises -> Table:
    var t = Table()
    t.set_columns(cols3())
    t.set_rows(rows20())
    t.set_height(7)
    t.set_width(31)
    t.focus()
    return t^


def test_cmp_tbl_default_styles_and_navigation() raises:
    """CMP-TBL-001, 002, 004, 007, 008, 009, 010, 011, 012, 014, 015."""
    var gs = load()
    var t = table20()
    check("default_styles_focused", t.view(), gs)
    var nav = navigation_rows()
    var i = 0
    assert_equal(String(t.cursor()), nav[1], "initial cursor")
    assert_equal(strip(t.view()), nav[2], "initial view")
    var keys = String(
        "down j j j j j j pgdown f space d ctrl+d up k b pgup u ctrl+u G end g home"
    ).split(" ")
    i = 1
    for k in keys:
        t.update_key(String(k))
        assert_equal(String(t.cursor()), nav[i * 3 + 1], String(k) + " cursor")
        assert_equal(strip(t.view()), nav[i * 3 + 2], String(k) + " view")
        i += 1
    t.blur()
    t.update_key("down")
    assert_equal(String(t.cursor()), nav[i * 3 + 1], "blurred ignores keys")
    assert_equal(strip(t.view()), nav[i * 3 + 2])
    i += 1
    t.move_down(3)
    assert_equal(String(t.cursor()), nav[i * 3 + 1], "MoveDown while blurred")
    assert_equal(strip(t.view()), nav[i * 3 + 2])
    i += 1
    t.set_cursor(50)
    assert_equal(String(t.cursor()), nav[i * 3 + 1], "SetCursor clamps")
    assert_equal(strip(t.view()), nav[i * 3 + 2])


def test_cmp_tbl_explicit_styles() raises:
    """CMP-TBL-005, 015, 018."""
    var gs = load()
    var t = Table()
    t.set_columns(cols3())
    var rows = rows20()
    var five = List[List[String]]()
    for i in range(5):
        five.append(rows[i].copy())
    t.set_rows(five)
    t.set_height(5)
    t.set_width(31)
    var st = TableStyles()
    st.header = Style().bold(True).padding(0, 1).foreground(color("#5ad4e6"))
    st.cell = Style().padding(0, 1)
    st.selected = Style().bold(True).foreground(color("#fce566"))
    t.set_styles(st^)
    t.focus()
    t.move_down(2)
    check("explicit_styles", t.view(), gs)


def test_cmp_tbl_truncation_and_from_values() raises:
    """CMP-TBL-013, 014, 015: wide/ANSI truncation, FromValues, empty rows."""
    var gs = load()
    var t = Table()
    var c = List[Column]()
    c.append(Column("Wide title 世界", 8))
    c.append(Column("Hidden", 0))
    c.append(Column("Emoji", 5))
    t.set_columns(c)
    var rows = List[List[String]]()
    var r1 = List[String]()
    r1.append("日本語のテキスト")
    r1.append("never shown")
    r1.append("😀😀😀")
    rows.append(r1^)
    var r2 = List[String]()
    r2.append("\x1b[38;2;252;97;141mstyled red value\x1b[m")
    r2.append("x")
    r2.append("ok")
    rows.append(r2^)
    t.set_rows(rows)
    t.set_height(4)
    t.set_width(20)
    check("truncation_wide_ansi", t.view(), gs)
    var f = Table()
    var fc = List[Column]()
    fc.append(Column("A", 4))
    fc.append(Column("B", 4))
    f.set_columns(fc)
    f.set_height(5)
    f.set_width(12)
    f.from_values("a1,b1\na2,b2\na3,b3", ",")
    check("from_values", f.view(), gs)
    var empty = simple_rows()
    f.set_rows(List[List[String]]())
    assert_equal(String(f.cursor()), empty[0], "empty rows cursor")
    assert_equal(len(f.selected_row()), 0)
    assert_equal(strip(f.view()), empty[1])
    var z = Table()
    z.set_columns(cols3())
    var three = List[List[String]]()
    for i in range(3):
        three.append(rows20()[i].copy())
    z.set_rows(three)
    z.set_height(4)
    assert_equal(z.view(), empty[2], "zero viewport width")
    assert_equal(String(z.height()), empty[3])
    var h = Table()
    h.set_height(10)
    assert_equal(h.height(), 9, "CMP-TBL-006: empty header view has height 1")


def test_cmp_tbl_003_help() raises:
    """CMP-TBL-003: ShortHelp = [LineUp, LineDown]; FullHelp = two rows of four;
    HelpView() = Help.View(KeyMap)."""
    var t = Table()
    var sh = t.short_help()
    assert_equal(len(sh), 2)
    assert_equal(sh[0].help().desc, "up")
    assert_equal(sh[1].help().desc, "down")
    var fh = t.full_help()
    assert_equal(len(fh), 2)
    assert_equal(len(fh[0]), 4)
    assert_equal(len(fh[1]), 4)
    assert_equal(fh[0][2].help().desc, "go to start")
    assert_equal(fh[1][3].help().desc, "½ page down")
    assert_equal(t.help_view(), t.help.view(t.short_help(), t.full_help()))
    t.help.show_all = True
    assert_true("go to end" in strip(t.help_view()))


def biscuit_table(w: Int, h: Int) raises -> Table:
    var c = List[Column]()
    c.append(Column("Name", 25))
    c.append(Column("Country of Origin", 16))
    c.append(Column("Dunk-able", 12))
    var rows = List[List[String]]()
    var data = String(
        "Chocolate Digestives,UK,Yes;Tim Tams,Australia,No;Hobnobs,UK,Yes"
    ).split(";")
    for d in data:
        var r = List[String]()
        for f in String(d).split(","):
            r.append(String(f))
        rows.append(r^)
    var t = Table()
    t.set_columns(c^)
    t.set_rows(rows^)
    t.set_height(h)
    t.set_width(w)
    return t^


def test_cmp_tbl_017_upstream_skipped_width_less_than_columns() raises:
    """CMP-TBL-017: what upstream actually renders for the skipped
    Width_less_than_columns case (width 30, height 15, plain text)."""
    var gs = load()
    var name = "upstream_skipped_width_less_than_columns"
    assert_true(name in gs, "missing golden " + name)
    var t = biscuit_table(30, 15)
    assert_equal(strip(t.view()), gs[name], name)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
