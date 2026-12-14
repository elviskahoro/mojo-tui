"""CMP-LST-023, 025, 029, 045: `ListModel.update(msg)` dispatcher, delegate
`update` as `DelegateResult` data, and the spinner."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import DefaultDelegate, ListItem, ListModel, ListMsg
from tui.bubbles.list import (
    DELEGATE_UPDATE_REMOVE_ON_KEY,
    DELEGATE_UPDATE_STATUS_ON_KEY,
    FILTERING,
)


def items(n: Int) -> List[ListItem]:
    var out = List[ListItem]()
    for i in range(n):
        out.append(ListItem("item" + String(i), "d"))
    return out^


def test_cmp_lst_023_force_quit_first() raises:
    """CMP-LST-023: ForceQuit wins before anything else."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    var c = l.update(ListMsg.key_press("ctrl+c"))
    assert_true(c.quit)


def test_cmp_lst_023_quit_and_filter_blink() raises:
    """CMP-LST-023: quit key quits while browsing; filter key asks for blink."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    var c = l.update(ListMsg.key_press("/"))
    assert_true(c.blink)
    assert_equal(l.filter_state, FILTERING)
    var l2 = ListModel(items(3), DefaultDelegate(), 40, 20)
    assert_true(l2.update(ListMsg.key_press("v")).quit)


def test_cmp_lst_023_filter_matches_msg_replaces_matches() raises:
    """CMP-LST-023: FilterMatchesMsg is handled first and returns no cmd."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    _ = l.update(ListMsg.key_press("/"))
    var idx = List[Int]()
    idx.append(2)
    var runes = List[List[Int]]()
    runes.append(List[Int]())
    var c = l.update(ListMsg.filter_matches(idx^, runes^))
    assert_true(c.is_empty())
    assert_equal(len(l.visible_items()), 1)
    assert_equal(l.visible_items()[0].title, "item2")


def test_cmp_lst_023_status_timeout_clears_message() raises:
    """CMP-LST-023/028: the timeout message hides the status message."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    var c = l.new_status_message("hi")
    assert_true(c.status_timeout_ns > 0)
    assert_equal(l.status_message, "hi")
    _ = l.update(ListMsg.status_timeout())
    assert_equal(l.status_message, "")


def test_cmp_lst_025_non_key_msg_reaches_delegate() raises:
    """CMP-LST-025: while browsing a non-key msg reaches the delegate (no
    built-in kind acts on it, but the cursor clamp still runs)."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    var r = l.delegate.update(ListMsg.other(7), 0)
    assert_equal(r.remove_index, -1)
    l.select(2)
    var c = l.update(ListMsg.other(7))
    assert_true(c.is_empty())
    assert_equal(l.index(), 2)


def test_cmp_lst_025_delegate_status_applied_after_key() raises:
    """CMP-LST-025: after key handling the delegate sees the same key."""
    var d = DefaultDelegate()
    d.update_kind = DELEGATE_UPDATE_STATUS_ON_KEY
    d.update_key = "enter"
    d.update_status = "chosen"
    var l = ListModel(items(3), d^, 40, 20)
    var c = l.update(ListMsg.key_press("enter"))
    assert_equal(l.status_message, "chosen")
    assert_true(c.status_timeout_ns > 0)


def test_cmp_lst_045_remove_result_clamps_cursor() raises:
    """CMP-LST-045: a remove DelegateResult is applied, then the cursor is
    clamped."""
    var d = DefaultDelegate()
    d.update_kind = DELEGATE_UPDATE_REMOVE_ON_KEY
    d.update_key = "x"
    var l = ListModel(items(3), d^, 40, 20)
    l.select(2)
    _ = l.update(ListMsg.key_press("x"))
    assert_equal(len(l.items), 2)
    assert_equal(l.index(), 1)
    _ = l.update(ListMsg.key_press("x"))
    _ = l.update(ListMsg.key_press("x"))
    assert_equal(len(l.items), 0)
    assert_equal(l.index(), 0)


def test_cmp_lst_045_delegate_result_select_and_set() raises:
    """CMP-LST-045: select and set_item results are applied."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    var r = l.delegate.update(ListMsg.other(0), 0)
    r.select_index = 1
    r.set_index = 1
    r.set_item = ListItem("new", "d")
    var c = l.update(ListMsg.other(0))
    assert_true(c.is_empty())
    l._apply_delegate_result(r, c)
    assert_equal(l.index(), 1)
    assert_equal(l.items[1].title, "new")


def test_cmp_lst_029_spinner_start_toggle_stop() raises:
    """CMP-LST-029: start returns a tick cmd; toggle flips; stop hides."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    assert_false(l.show_spinner())
    var c = l.start_spinner()
    assert_true(l.show_spinner())
    assert_true(c.spinner_tick)
    assert_true(l.toggle_spinner().is_empty())
    assert_false(l.show_spinner())
    assert_true(l.toggle_spinner().spinner_tick)
    l.stop_spinner()
    assert_false(l.show_spinner())


def test_cmp_lst_029_spinner_cmd_dropped_when_hidden() raises:
    """CMP-LST-023/029: the spinner advances on a tick but its next-tick cmd
    is kept only while the spinner is shown."""
    var l = ListModel(items(3), DefaultDelegate(), 40, 20)
    var start = l.start_spinner()
    var shown = l.update(ListMsg.spinner_tick(0, start.spinner_id, start.spinner_tag))
    assert_true(shown.spinner_tick)
    assert_equal(l.spinner.frame(), 1)
    l.stop_spinner()
    var hidden = l.update(ListMsg.spinner_tick(0, shown.spinner_id, shown.spinner_tag))
    assert_false(hidden.spinner_tick)
    assert_equal(l.spinner.frame(), 2)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
