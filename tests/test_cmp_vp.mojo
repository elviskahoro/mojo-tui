"""CMP-VP-001, 004..011, 013..015, 019, 021..030: viewport scrolling, content
and view, step by step against tests/goldens/bubbles/viewport
(charmbracelet/bubbles@1deada9, D16)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Viewport
from tui.bubbles.viewport import GUTTER_NUMBERED, LS_ALTERNATING
from tui.style import Style, color

from tests.bubbles_viewport_data import (
    horizontal_wide_chars_steps,
    scroll_keys_mouse_steps,
    set_content_rows,
    softwrap_gutter_steps,
    style_line_func_golden,
    zero_sizes_rows,
)

comptime FIELDS = 11


def b(flag: Bool) -> String:
    return "1" if flag else "0"


def check_step(rows: List[String], i: Int, v: Viewport) raises:
    var base = i * FIELDS
    var name = rows[base]
    assert_equal(String(v.y_offset), rows[base + 1], name + " y_offset")
    assert_equal(String(v.x_offset), rows[base + 2], name + " x_offset")
    assert_equal(b(v.at_top()), rows[base + 3], name + " at_top")
    assert_equal(b(v.at_bottom()), rows[base + 4], name + " at_bottom")
    assert_equal(b(v.past_bottom()), rows[base + 5], name + " past_bottom")
    var sp = v.scroll_percent() - Float64(rows[base + 6])
    var hp = v.horizontal_scroll_percent() - Float64(rows[base + 7])
    assert_true(sp < 1e-12 and sp > -1e-12, name + " scroll_percent")
    assert_true(hp < 1e-12 and hp > -1e-12, name + " horizontal_scroll_percent")
    assert_equal(String(v.total_line_count()), rows[base + 8], name + " total")
    assert_equal(String(v.visible_line_count()), rows[base + 9], name + " visible")
    assert_equal(v.view(), rows[base + 10], name + " view")


def numbered(n: Int, prefix: String, pad: Bool = True) -> String:
    var out = String()
    for i in range(1, n + 1):
        if i > 1:
            out += "\n"
        var num = String(i)
        if pad and i < 10:
            num = "0" + num.copy()
        out += prefix + num
    return out


def test_cmp_vp_scroll_keys_mouse() raises:
    """CMP-VP-001, 003, 008, 013, 021..024, 026, 028, 029."""
    var rows = scroll_keys_mouse_steps()
    var v = Viewport(20, 6)
    v.set_content(numbered(30, "line "))
    var i = 0
    check_step(rows, i, v)
    var keys = String("j down k up space f pgdown d ctrl+d u b pgup ctrl+u k").split(
        " "
    )
    for k in keys:
        v.update_key(String(k))
        i += 1
        check_step(rows, i, v)
    v.update_wheel("down")
    i += 1
    check_step(rows, i, v)
    v.update_wheel("down")
    i += 1
    check_step(rows, i, v)
    v.update_wheel("up")
    i += 1
    check_step(rows, i, v)
    _ = v.goto_bottom()
    i += 1
    check_step(rows, i, v)
    v.scroll_down(5)
    i += 1
    check_step(rows, i, v)
    v.set_y_offset(-4)
    i += 1
    check_step(rows, i, v)
    v.set_y_offset(99)
    i += 1
    check_step(rows, i, v)
    _ = v.goto_top()
    i += 1
    check_step(rows, i, v)
    v.mouse_wheel_enabled = False
    v.update_wheel("down")
    i += 1
    check_step(rows, i, v)
    v.set_content(numbered(3, "short ", False))
    i += 1
    check_step(rows, i, v)


def test_cmp_vp_horizontal_wide_chars() raises:
    """CMP-VP-019, 025, 026, 029: cuts keep double-width cells whole."""
    var rows = horizontal_wide_chars_steps()
    var v = Viewport(7, 4)
    v.set_content("abc世界def日本語ghi\n0123456789abcdefghij\n😀x😀y😀z😀\nshort")
    v.set_horizontal_step(1)
    var i = 0
    check_step(rows, i, v)
    for _ in range(6):
        v.update_key("right")
        i += 1
        check_step(rows, i, v)
    v.set_x_offset(100)
    i += 1
    check_step(rows, i, v)
    v.update_key("h")
    i += 1
    check_step(rows, i, v)
    v.set_horizontal_step(-3)
    v.update_key("left")
    i += 1
    check_step(rows, i, v)
    v.set_horizontal_step(6)
    v.update_wheel("left")
    i += 1
    check_step(rows, i, v)
    v.update_wheel("down", True)
    i += 1
    check_step(rows, i, v)


def test_cmp_vp_zero_sizes() raises:
    """CMP-VP-015, 030: tiny and zero sizes, with and without soft wrap."""
    var rows = zero_sizes_rows()
    for i in range(0, len(rows), 5):
        var v = Viewport(Int(rows[i]), Int(rows[i + 1]))
        v.soft_wrap = rows[i + 2] == "1"
        v.set_content("hello world\nsecond")
        var tag = rows[i] + "x" + rows[i + 1] + " wrap=" + rows[i + 2]
        assert_equal(v.view(), rows[i + 3], tag)
        assert_equal(String(v.visible_line_count()), rows[i + 4], tag)


def test_cmp_vp_set_content() raises:
    """CMP-VP-006, 007, 009: CRLF splitting and the single empty line."""
    var rows = set_content_rows()
    var v = Viewport(10, 4)
    var lines = List[String]()
    lines.append("a\r\nb")
    lines.append("c\rd")
    lines.append("e")
    v.set_content_lines(lines)
    assert_equal(v.get_content(), rows[0])
    assert_equal(String(v.total_line_count()), rows[1])
    assert_equal(v.view(), rows[2])
    var one = List[String]()
    one.append("")
    v.set_content_lines(one)
    assert_equal(v.get_content(), rows[3])
    assert_equal(String(v.total_line_count()), rows[4])
    assert_equal(v.view(), rows[5])


def test_cmp_vp_softwrap_gutter() raises:
    """CMP-VP-005, 011, 014, 018, 020, 025: numbered gutter with soft-wrap
    markers; the gutter width comes from the zero context."""
    var rows = softwrap_gutter_steps()
    var v = Viewport(16, 6)
    v.soft_wrap = True
    v.left_gutter.kind = GUTTER_NUMBERED
    v.set_content("The quick brown fox jumps over the lazy dog.\n\n世界世界世界世界世界世界\nend")
    check_step(rows, 0, v)
    for i in range(4):
        v.update_key("j")
        check_step(rows, i + 1, v)
    v.set_x_offset(3)
    check_step(rows, 5, v)


def test_cmp_vp_style_line_func() raises:
    """CMP-VP-016: alternating per-line styles by absolute index."""
    var v = Viewport(16, 5)
    v.style_line_func.kind = LS_ALTERNATING
    v.style_line_func.even = Style().foreground(color("#5ad4e6"))
    v.style_line_func.odd = Style().background(color("#222222"))
    var body = String()
    for i in range(1, 9):
        if i > 1:
            body += "\n"
        body += "row " + String(i)
    v.set_content(body)
    v.scroll_down(1)
    assert_equal(v.view(), style_line_func_golden()[0])


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
