"""FORM-238: Selector saturates, ignores bad indices, stops ranges early."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.selector import Selector


def _three() -> Selector[Int]:
    var l = List[Int]()
    l.append(10)
    l.append(20)
    l.append(30)
    return Selector[Int](l^)


def test_form_238_next_prev_saturate() raises:
    var s = _three()
    assert_true(s.on_first())
    s.prev()
    assert_equal(s.index, 0)
    s.next()
    s.next()
    s.next()
    s.next()
    assert_equal(s.index, 2)
    assert_true(s.on_last())
    assert_equal(s.selected(), 30)


def test_form_238_set_index_ignores_out_of_range() raises:
    var s = _three()
    s.set_index(1)
    s.set_index(3)
    s.set_index(-1)
    assert_equal(s.index, 1)
    assert_equal(s.total(), 3)
    assert_false(s.empty())


def _stop_at_20(i: Int, v: Int) -> Bool:
    return v != 20


def test_form_238_range_stops_when_false() raises:
    var s = _three()
    s.range(_stop_at_20)
    s.reverse_range(_stop_at_20)
    s.append(40)
    assert_equal(s.total(), 4)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
