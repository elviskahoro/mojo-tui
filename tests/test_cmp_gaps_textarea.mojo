"""CMP-TA-022, 030, 040, 044, 060, 061: upstream TestVerticalScrolling,
TestWordWrapOverflowing and TestValueSoftWrap, viewport scrolling, unfocused
updates, selection copy and the mouse selection API."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import TextArea
from tui.term.seq import strip


def new_textarea() raises -> TextArea:
    var t = TextArea()
    t.prompt = "> "
    t.placeholder = "Hello, World!"
    t.focus()
    return t^


def type_text(mut t: TextArea, s: String) raises:
    for r in s.codepoint_slices():
        t.update_key(String(r), String(r))
        _ = t.view()


def test_cmp_ta_022_vertical_scrolling() raises:
    """CMP-TA-022: TestVerticalScrolling."""
    var t = new_textarea()
    t.prompt = ""
    t.show_line_numbers = False
    t.set_height(1)
    t.set_width(20)
    t.char_limit = 100
    type_text(t, "This is a really long line that should wrap around the text area.")
    var view = t.view()
    assert_true("the text area." in view)
    var lines = List[String]()
    lines.append("This is a really")
    lines.append("long line that")
    lines.append("should wrap around")
    lines.append("the text area.")
    _ = t.viewport.goto_top()
    for ln in lines:
        assert_true(ln in t.view(), "scrolled view lacks " + ln)
        t.viewport.scroll_down(1)


def test_cmp_ta_022_word_wrap_overflowing() raises:
    """CMP-TA-022: TestWordWrapOverflowing; a cascading wrap never makes the
    last line wider than the text area."""
    var t = new_textarea()
    t.set_height(3)
    t.set_width(20)
    t.char_limit = 500
    type_text(t, "Testing Testing Testing Testing Testing Testing Testing Testing")
    t.set_cursor_column(0)
    t.move_to_begin()
    type_text(t, "Testing")
    assert_true(t.line_info().width <= 20)


def test_cmp_ta_022_value_soft_wrap() raises:
    """CMP-TA-022: TestValueSoftWrap; soft wrapping never changes the value."""
    var t = new_textarea()
    t.set_width(16)
    t.set_height(10)
    t.char_limit = 500
    var input = "Testing Testing Testing Testing Testing Testing Testing Testing"
    type_text(t, input)
    assert_equal(t.value(), input)


def test_cmp_ta_030_reposition_and_scroll() raises:
    """CMP-TA-030: the viewport scrolls minimally to keep the cursor row
    visible; ScrollYOffset and ScrollPercent expose it."""
    var t = new_textarea()
    t.show_line_numbers = False
    t.set_width(20)
    t.set_height(3)
    for i in range(10):
        t.update_key("enter")
        t.update_key(String(i), String(i))
        _ = t.view()
    assert_equal(t.line(), 10)
    assert_equal(t.scroll_y_offset(), 8)  # 11 rows, 3 visible, cursor on last
    assert_true(t.scroll_percent() > 0.5)
    t.move_to_begin()
    _ = t.view()
    assert_equal(t.scroll_y_offset(), 0)
    assert_true(t.scroll_percent() < 0.01)
    t.update_key("down")
    t.update_key("down")
    _ = t.view()
    assert_equal(t.scroll_y_offset(), 0)  # still visible: no scrolling
    t.update_key("down")
    _ = t.view()
    assert_equal(t.scroll_y_offset(), 1)  # minimal: one row


def test_cmp_ta_040_unfocused_update_is_ignored() raises:
    """CMP-TA-040: an unfocused Update changes nothing and issues no command."""
    var t = TextArea()
    t.set_value("hello")
    assert_false(t.focused())
    t.update_key("x", "x")
    t.update_key("backspace")
    t.update_key("shift+left")
    assert_equal(t.value(), "hello")
    assert_false(t.has_selection())
    t.focus()
    t.blur()
    var before = t.column()
    t.update_key("left")
    assert_equal(t.column(), before)
    assert_false(t._cursor.focused())


def test_cmp_ta_044_update_rebuilds_view_and_repositions() raises:
    """CMP-TA-044: after a key the dynamic height is recalculated and a later
    view shows the cursor row (viewport repositioned)."""
    var t = new_textarea()
    t.show_line_numbers = False
    t.dynamic_height = True
    t.min_height = 1
    t.max_height = 3
    t.set_width(10)
    t.update_key("enter")
    assert_equal(t.height(), 2)
    t.update_key("enter")
    t.update_key("enter")
    t.update_key("enter")
    t.update_key("x", "x")
    assert_equal(t.height(), 3)
    assert_true("x" in strip(t.view()))


def test_cmp_ta_060_copy_selection() raises:
    """CMP-TA-060: CopySelection yields nothing without a selection, else the
    selected text for the clipboard write."""
    var t = new_textarea()
    t.set_value("hello\nworld")
    assert_true(t.copy_selection() is None)
    t.select_all()
    var c = t.copy_selection()
    assert_true(c is not None)
    assert_equal(c.take(), "hello\nworld")
    t.clear_selection()
    assert_true(t.copy_selection() is None)


def test_cmp_ta_061_mouse_selection_api() raises:
    """CMP-TA-061: PositionAt/BeginSelection/ExtendSelection/EndSelection."""
    var t = new_textarea()
    t.prompt = "> "
    t.show_line_numbers = False
    t.set_width(30)
    t.set_height(5)
    t.set_value("hello\nworld\n世界x")
    # gutter = prompt width 2
    var p = t.position_at(2 + 1, 0)
    assert_equal(p[0], 0)
    assert_equal(p[1], 1)
    p = t.position_at(0, 1)  # inside the gutter -> column 0
    assert_equal(p[0], 1)
    assert_equal(p[1], 0)
    p = t.position_at(40, 1)  # right of the content -> end of line
    assert_equal(p[0], 1)
    assert_equal(p[1], 5)
    p = t.position_at(5, -3)  # above -> start of buffer
    assert_equal(p[0], 0)
    assert_equal(p[1], 0)
    p = t.position_at(5, 50)  # below -> end of buffer
    assert_equal(p[0], 2)
    assert_equal(p[1], 3)
    p = t.position_at(2 + 2, 2)  # second cell of the wide rune 世
    assert_equal(p[1], 1)
    # drag
    t.extend_selection(8, 1)  # no-op before begin
    assert_false(t.has_selection())
    t.begin_selection(2 + 1, 0)
    t.extend_selection(2 + 3, 1)
    assert_true(t.has_selection())
    assert_equal(t.selected_text(), "ello\nwor")
    t.end_selection()
    assert_equal(t.selected_text(), "ello\nwor")
    t.extend_selection(2 + 4, 1)  # drag over: ignored
    assert_equal(t.selected_text(), "ello\nwor")
    # a click without a drag clears
    t.begin_selection(2, 0)
    t.end_selection()
    assert_false(t.has_selection())
    # with line numbers, the digit column widens the gutter
    t.show_line_numbers = True
    t.set_width(30)
    var q = t.position_at(2 + 4 + 2, 0)  # digits(99)=2, +2 padding
    assert_equal(q[1], 2)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
