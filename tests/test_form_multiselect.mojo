"""FORM-130..137, 147..149: MultiSelect and Confirm state."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.multiselect import (
    ConfirmState,
    MultiSelectState,
    MS_NEXT_FIELD,
    MS_NONE,
)


def mk() -> MultiSelectState:
    var k: List[String] = ["Lettuce", "Tomatoes", "Corn", "Salsa"]
    var p: List[Bool] = [False, True, False, True]
    return MultiSelectState(k, p)


def test_form_130_preselect() raises:
    """FORM-130: cursor starts on the first selected option."""
    var s = mk()
    assert_equal(s.cursor, 1)
    assert_equal(s.count(), 2)


def test_form_131_clamp() raises:
    """FORM-131: no wrap; j/k typed while filtering."""
    var s = mk()
    s.cursor = 0
    s.up()
    assert_equal(s.cursor, 0)
    s.cursor = 3
    s.down()
    assert_equal(s.cursor, 3)
    s.filtering = True
    s.cursor = 1
    s.down("j")
    assert_equal(s.cursor, 1)


def test_form_132_133_limit() raises:
    """FORM-132, FORM-133: limit refuses turning on, even with a filter active."""
    var s = mk()
    s.limit = 2
    s.cursor = 0
    s.toggle()
    assert_false(s.on[0])
    s.cursor = 1
    s.toggle()  # turning off is allowed
    assert_false(s.on[1])
    s.cursor = 0
    s.toggle()
    assert_true(s.on[0])
    s.set_filter_text("corn")
    s.filtering = False
    s.cursor = 0
    s.toggle()  # Corn: count is 2 (limit) -> refused (the D6 fix)
    assert_false(s.on[2])


def test_form_134_duplicate_keys() raises:
    """FORM-134: duplicate keys toggle together."""
    var k: List[String] = ["a", "b", "a"]
    var s = MultiSelectState(k, List[Bool]())
    s.toggle()
    assert_true(s.on[0] and s.on[2] and not s.on[1])


def test_form_135_select_all() raises:
    """FORM-135: all on if any off, else all off; not with a limit."""
    var s = mk()
    s.select_all_or_none()
    assert_equal(s.count(), 4)
    s.select_all_or_none()
    assert_equal(s.count(), 0)
    s.limit = 1
    s.select_all_or_none()
    assert_equal(s.count(), 0)


def test_form_136_137_values_and_validate() raises:
    """FORM-136, FORM-137: option order values; failing validator stays."""
    var s = mk()
    var v = s.values()
    assert_equal(v[0], 1)
    assert_equal(v[1], 3)
    s.min_selected = 3
    assert_equal(s.next(), MS_NONE)
    assert_true(s.err)
    s.min_selected = 1
    assert_equal(s.next(), MS_NEXT_FIELD)


def test_form_147_149_confirm() raises:
    """FORM-147..149: defaults, toggle, accept/reject, blur validation."""
    var c = ConfirmState()
    assert_equal(c.affirmative, "Yes")
    c.toggle()
    assert_true(c.value)
    c.negative = ""
    c.toggle()
    assert_true(c.value)
    assert_equal(c.reject(), MS_NEXT_FIELD)
    assert_false(c.value)
    c.reject_value = 0
    assert_false(c.err)
    c.blur()
    assert_true(c.err)


def test_form_153_confirm_string() raises:
    """FORM-153: string() is the affirmative or negative label."""
    var c = ConfirmState()
    c.affirmative = "Absolutely"
    c.negative = "Nope"
    assert_equal(c.string(), "Nope")
    c.toggle()
    assert_equal(c.string(), "Absolutely")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
