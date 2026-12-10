"""FORM-103..112: Select field state (cursor, wrapping, filter)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.select import SelectState, SEL_NEXT_FIELD, SEL_NONE


def mk(h: Int = 0) -> SelectState:
    var k: List[String] = ["Apple", "Banana", "Cherry", "Date", "Fig"]
    var s = SelectState(k)
    if h > 0:
        s.height = h
    return s^


def test_form_104_value_before_input() raises:
    """FORM-103, FORM-104: preselect and an initial value."""
    var k: List[String] = ["a", "b", "c"]
    var s = SelectState(k, 2)
    assert_equal(s.selected, 2)
    assert_equal(s.value, 2)
    assert_equal(SelectState(k).value, 0)


def test_form_105_wrap() raises:
    """FORM-105: up wraps to the last option, down to the first."""
    var s = mk(2)
    s.up()
    assert_equal(s.selected, 4)
    assert_equal(s.value, 4)
    assert_equal(s.offset, 3)
    s.down()
    assert_equal(s.selected, 0)
    assert_equal(s.offset, 0)


def test_form_106_filter_letters() raises:
    """FORM-106: k/h/j/l are typed, not moves, while filtering."""
    var s = mk()
    s.start_filter()
    s.down("j")
    assert_equal(s.selected, 0)
    s.down("down")
    assert_equal(s.selected, 1)
    s.up("k")
    assert_equal(s.selected, 1)


def test_form_107_goto() raises:
    """FORM-107: GotoBottom moves without writing the value."""
    var s = mk()
    s.goto_bottom()
    assert_equal(s.selected, 4)
    assert_equal(s.value, 0)
    s.goto_top()
    assert_equal(s.value, 0)
    s.start_filter()
    s.goto_bottom()
    assert_equal(s.selected, 0)


def test_form_108_half_page() raises:
    """FORM-108: half page clamps and never wraps."""
    var s = mk(4)
    s.half_page_down()
    assert_equal(s.selected, 2)
    s.half_page_down()
    s.half_page_down()
    assert_equal(s.selected, 4)
    s.half_page_up()
    s.half_page_up()
    s.half_page_up()
    assert_equal(s.selected, 0)


def test_form_109_next_validates() raises:
    """FORM-109: a failing validator keeps the field."""
    var s = mk()
    s.reject.append(1)
    s.down()
    assert_equal(s.next(), SEL_NONE)
    assert_true(s.err)
    s.down()
    assert_equal(s.next(), SEL_NEXT_FIELD)
    assert_false(s.err)


def test_form_111_112_filter() raises:
    """FORM-111, FORM-112: case-insensitive substring; cursor resets."""
    var s = mk()
    s.down()
    s.down()
    s.start_filter()
    s.set_filter_text("AN")
    assert_equal(len(s.filtered), 1)
    assert_equal(s.keys[s.filtered[0]], "Banana")
    assert_equal(s.selected, 0)
    s.set_filter_text("zzz")
    assert_equal(len(s.filtered), 0)
    s.set_filter()
    assert_equal(len(s.filtered), 5)
    assert_equal(s.filter, "")
    assert_false(s.filtering)


def test_form_070_071_set_options() raises:
    """FORM-070, FORM-071: new options clear the filter, clamp the cursor and
    rewrite the value (the Select value follows the new first option)."""
    var s = mk()
    s.goto_bottom()
    s.filter = "a"
    s.start_filter()
    var fresh: List[String] = ["X", "Y"]
    s.set_options(fresh)
    assert_equal(s.filter, "")
    assert_false(s.filtering)
    assert_equal(len(s.filtered), 2)
    assert_equal(s.selected, 1)
    assert_equal(s.value, 1)
    var one: List[String] = ["only"]
    s.set_options(one)
    assert_equal(s.selected, 0)
    assert_equal(s.value, 0)
    s.set_options(fresh, 0)
    assert_equal(s.keys[s.value], "X")


def test_form_123_hovered_is_the_option_under_the_cursor() raises:
    """FORM-123: hovered() is the option under the cursor, none when nothing
    is visible."""
    var keys: List[String] = ["a", "b", "c"]
    var s = SelectState(keys.copy())
    assert_equal(s.hovered().value(), 0)
    s.down()
    assert_equal(s.hovered().value(), 1)
    s.start_filter()
    s.set_filter_text("zzz")
    assert_true(s.hovered() == None)
    var empty = SelectState(List[String]())
    assert_true(empty.hovered() == None)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
