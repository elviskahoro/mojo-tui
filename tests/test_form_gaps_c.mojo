"""FORM-170 (picker with_height) and FORM-228 (spinner init). FORM-056 and 171 are covered in test_form_gaps_d.
234 and 235 are not implemented yet (see issue #371)."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.huh.filepicker import FilePickerState
from tui.huh.spinner import HuhSpinner


def test_form_170_with_height() raises:
    """FORM-170: 0 changes nothing; else h - title - description - 1."""
    var fp = FilePickerState.empty()
    fp.with_height(0, 1, 1)
    assert_equal(fp.height, 0)
    fp.with_height(20, 1, 1)
    assert_equal(fp.height, 17)
    fp.with_height(0, 1, 1)
    assert_equal(fp.height, 17)
    fp.with_height(10, 1, 0)
    assert_equal(fp.height, 8)


def test_form_228_spinner_init() raises:
    """FORM-228: init asks for the background, ticks, runs the action."""
    var sp = HuhSpinner()
    var with_action = sp.init_plan(True)
    assert_true(with_action.requests_background_color)
    assert_true(with_action.starts_ticking)
    assert_true(with_action.runs_action)
    var none = sp.init_plan(False)
    assert_true(none.requests_background_color)
    assert_true(none.starts_ticking)
    assert_false(none.runs_action)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
