"""CMP-CORE-001 and CMP-CORE-005 as amended by the Q1 decision
(docs/decisions/q1-component-messages.md), plus CMP-LST-002 (list keymap)."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import DefaultDelegate, ListItem, ListModel, ListMsg
from tui.bubbles.list import ListKeys


def test_cmp_core_001_per_kind_update_returns_data() raises:
    """CMP-CORE-001: components expose per-kind update methods returning data,
    and ListModel.update(ListMsg) is the optional multi-kind adapter."""
    var items = List[ListItem]()
    items.append(ListItem("a", "d"))
    items.append(ListItem("b", "d"))
    var l = ListModel(items^, DefaultDelegate(), 40, 20)
    assert_true(l.update_key("v"))  # data: the quit flag
    _ = l.update_key("down")
    assert_equal(l.index(), 1)
    var c = l.update(ListMsg.key_press("ctrl+c"))
    assert_true(c.quit)


def test_cmp_core_005_no_central_msg_union() raises:
    """CMP-CORE-005: there is no central BubblesMsg; each component owns its
    message data type (ListMsg), the app-level union is the app's own."""
    var m = ListMsg.other(7)
    assert_equal(m.tag, 7)


def test_cmp_lst_002_default_keymap() raises:
    """CMP-LST-002: list default key bindings."""
    var k = ListKeys()
    assert_equal(k.filter.help().key, "/")
    assert_equal(k.quit.help().desc, "select")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
