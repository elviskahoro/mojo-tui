"""FORM-102, FORM-129, FORM-145, FORM-216: field defaults, blur validation and
the synchronous embedding contract (coverage gaps from the #57/#58 audits)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.form import Form, FormField
from tui.huh.multiselect import MultiSelectState, MS_NONE, MS_NEXT_FIELD
from tui.huh.nav import STATE_ABORTED, STATE_COMPLETED
from tui.huh.screen import multiselect_lines, select_lines
from tui.huh.select import SelectState


def _keys() -> List[String]:
    var k: List[String] = ["Apple", "Banana", "Cherry"]
    return k^


def test_form_102_select_defaults() raises:
    """FORM-102: a Select starts with filtering off, no filter text, a
    validator that always passes, and shows the `/` prompt when filtering."""
    var s = SelectState(_keys())
    assert_false(s.filtering)
    assert_equal(s.filter, "")
    assert_equal(len(s.reject), 0)
    assert_equal(s.next(), 1)  # SEL_NEXT_FIELD: validation passes
    assert_false(s.err)
    s.start_filter()
    s.set_filter_text("an")
    var lines = select_lines("T", "", s.keys, s.filtered, s.selected, True, s.filter)
    assert_equal(lines[0], "/an")


def test_form_129_multiselect_defaults() raises:
    """FORM-129: a MultiSelect starts with no limit, filterable (filter text
    narrows the options) and the `/` filter prompt."""
    var p: List[Bool] = [False, False, False]
    var m = MultiSelectState(_keys(), p)
    assert_equal(m.limit, 0)
    assert_false(m.filtering)
    m.set_filter_text("an")
    assert_equal(len(m.filtered), 1)
    var lines = multiselect_lines(
        "T", "", m.keys, m.filtered, m.cursor, m.on, True, m.filter
    )
    assert_equal(lines[0], "/an")
    # No limit: every option can be toggled on.
    var m2 = MultiSelectState(_keys(), p)
    for i in range(3):
        m2.cursor = i
        m2.toggle()
    assert_equal(m2.count(), 3)


def test_form_145_multiselect_focus_blur_write_and_validate() raises:
    """FORM-145: the value is written live (focus shows what was preselected),
    and leaving the field (blur by next/prev) validates it."""
    var p: List[Bool] = [False, True, False]
    var m = MultiSelectState(_keys(), p)
    var v = m.values()
    assert_equal(len(v), 1)
    assert_equal(v[0], 1)
    m.min_selected = 2
    assert_equal(m.next(), MS_NONE)
    assert_true(m.err)
    m.cursor = 0
    m.toggle()
    assert_equal(m.prev(), 2)  # MS_PREV_FIELD once valid
    assert_false(m.err)
    m.toggle()
    assert_equal(m.prev(), MS_NONE)
    assert_true(m.err)


def test_form_216_embedded_api_is_synchronous() raises:
    """FORM-216: every call into the form returns with its effect already
    applied; there is no pending work or thread to wait for."""
    var g = List[FormField]()
    g.append(FormField.input("a"))
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.key("x")
    assert_equal(f.groups[0][0].value(), "x")
    assert_false(f.done())
    f.key("enter")
    assert_true(f.done())
    assert_equal(f.nav.state, STATE_COMPLETED)


def test_form_213_embedded_complete_and_abort_do_not_quit() raises:
    """FORM-213: an embedded form has no submit/cancel command; completing or
    aborting only moves the state machine and never quits the host."""
    for abort in range(2):
        var g = List[FormField]()
        g.append(FormField.input("a"))
        var gs = List[List[FormField]]()
        gs.append(g^)
        var f = Form(gs^)
        if abort == 1:
            f.key("ctrl+c")
            assert_equal(f.nav.state, STATE_ABORTED)
        else:
            f.key("enter")
            assert_equal(f.nav.state, STATE_COMPLETED)
        assert_true(f.done())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
