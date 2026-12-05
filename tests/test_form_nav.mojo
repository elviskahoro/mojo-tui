"""FORM-033..049: form/group navigation (hidden groups, skippable fields,
positions, abort)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.nav import (
    FormNav,
    NavGroup,
    NAV_NONE,
    NAV_NEXT_GROUP,
    STATE_ABORTED,
    STATE_COMPLETED,
    STATE_NORMAL,
)


def grp(skips: List[Bool]) -> NavGroup:
    return NavGroup(skips)


def test_form_035_skips_hidden_groups() raises:
    """FORM-035, FORM-037: next/prev land on non-hidden groups; all hidden submits."""
    var gs = List[NavGroup]()
    gs.append(grp([False]))
    var h = grp([False])
    h.hidden = True
    gs.append(h^)
    gs.append(grp([False]))
    var f = FormNav(gs^)
    _ = f.init()
    _ = f.next_group()
    assert_equal(f.index, 2)
    _ = f.prev_group()
    assert_equal(f.index, 0)
    f.groups[2].hidden = True
    _ = f.next_group()
    assert_equal(f.state, STATE_COMPLETED)


def test_form_033_error_blocks() raises:
    """FORM-033: a field error blocks group navigation."""
    var gs = List[NavGroup]()
    gs.append(grp([False]))
    gs.append(grp([False]))
    var f = FormNav(gs^)
    f.groups[0].has_error = True
    _ = f.next_group()
    assert_equal(f.index, 0)
    f.groups[0].has_error = False
    _ = f.next_group()
    assert_equal(f.index, 1)


def test_form_042_field_skipping() raises:
    """FORM-042: skippable fields are passed; reaching the end moves group."""
    var gs = List[NavGroup]()
    gs.append(grp([False, True, False, True]))
    gs.append(grp([False]))
    var f = FormNav(gs^)
    _ = f.init()
    assert_equal(f.groups[0].focused, 0)
    _ = f.next_field()
    assert_equal(f.groups[0].index, 2)
    assert_equal(f.groups[0].focused, 2)
    _ = f.next_field()
    assert_equal(f.index, 1)
    _ = f.prev_field()
    assert_equal(f.index, 0)


def test_form_041_init_steps_off_skip() raises:
    """FORM-041: a skippable first field is stepped over on init."""
    var gs = List[NavGroup]()
    gs.append(grp([True, False]))
    var f = FormNav(gs^)
    _ = f.init()
    assert_equal(f.groups[0].index, 1)


def test_form_018_empty_and_040() raises:
    """FORM-018, FORM-040: zero groups complete; all-empty groups complete on next."""
    var f = FormNav(List[NavGroup]())
    assert_false(f.init())
    assert_equal(f.state, STATE_COMPLETED)
    var gs = List[NavGroup]()
    gs.append(grp(List[Bool]()))
    var g = FormNav(gs^)
    assert_true(g.init())
    _ = g.next_group()
    assert_equal(g.state, STATE_COMPLETED)


def test_form_045_positions() raises:
    """FORM-045, FORM-046: first/last non-skippable field, non-hidden groups."""
    var gs = List[NavGroup]()
    var h = grp([False])
    h.hidden = True
    gs.append(h^)
    gs.append(grp([True, False, False, True]))
    gs.append(grp([False]))
    var f = FormNav(gs^)
    var p = f.position(1, 1)
    assert_equal(p.first_field, 1)
    assert_equal(p.last_field, 2)
    assert_equal(p.first_group, 1)
    assert_equal(p.last_group, 2)
    assert_true(p.is_first())
    assert_false(p.is_last())
    assert_true(f.position(2, 0).is_last())


def test_form_025_quit_and_027() raises:
    """FORM-025, FORM-027: quit aborts; afterwards navigation is ignored."""
    var gs = List[NavGroup]()
    gs.append(grp([False]))
    gs.append(grp([False]))
    var f = FormNav(gs^)
    f.quit()
    assert_equal(f.state, STATE_ABORTED)
    assert_equal(f.next_group(), NAV_NONE)
    assert_equal(f.index, 0)


def test_form_013_results_stored_on_next_only() raises:
    """FORM-013, FORM-014: next stores under the key; prev does not; empty key ok."""
    var gs = List[NavGroup]()
    var g = grp([False, False])
    g.keys[0] = "a"
    g.values[0] = "1"
    g.keys[1] = ""
    g.values[1] = "2"
    gs.append(g^)
    var f = FormNav(gs^)
    _ = f.init()
    _ = f.prev_field()
    assert_false(f.results.has("a"))
    _ = f.next_field()
    assert_equal(f.results.get_string("a"), "1")
    assert_false(f.results.has(""))
    f.groups[0].values[1] = "2b"
    _ = f.next_field()
    assert_equal(f.results.get_string(""), "2b")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
