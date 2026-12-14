"""CMP-LST-022, 032, 033, 042, 043: list filter state accessors, help key
lists and the default delegate's render rules."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles import Binding, DefaultDelegate, ListItem, ListModel
from tui.bubbles.list import filter_state_string, FILTERING
from tui.style import width
from tui.term.seq import strip


def items(*titles: String) -> List[ListItem]:
    var out = List[ListItem]()
    for t in titles:
        out.append(ListItem(String(t), "desc of " + String(t)))
    return out^


def key(k: String, h: String) -> Binding:
    var ks = List[String]()
    ks.append(k)
    return Binding(ks, k, h)


def test_cmp_lst_022_filter_state_accessors() raises:
    """CMP-LST-022: FilterState/FilterValue/SettingFilter/IsFiltered/
    FilteringEnabled and FilterState.String()."""
    var l = ListModel(items("Apple", "Banana", "Cherry"), DefaultDelegate(), 40, 20)
    assert_equal(filter_state_string(l.filter_state), "unfiltered")
    assert_false(l.setting_filter())
    assert_false(l.is_filtered())
    assert_true(l.filtering_enabled())
    assert_equal(l.filter_value(), "")
    _ = l.update_key("/")
    assert_equal(filter_state_string(l.filter_state), "filtering")
    assert_true(l.setting_filter())
    _ = l.update_key("a", "a")
    assert_equal(l.filter_value(), "a")
    _ = l.update_key("enter")
    assert_equal(filter_state_string(l.filter_state), "filter applied")
    assert_true(l.is_filtered())
    assert_false(l.setting_filter())
    l.set_filtering_enabled(False)
    assert_false(l.filtering_enabled())


def test_cmp_lst_032_short_help_order() raises:
    """CMP-LST-032: up, down, delegate short help (not while filtering),
    filter, clear, accept, cancel, additional keys (not while filtering),
    quit, show full help."""
    var d = DefaultDelegate()
    d.short_help_keys.append(key("x", "delegate"))
    var l = ListModel(items("Apple", "Banana"), d^, 40, 20)
    l.additional_short_help.append(key("y", "extra"))
    assert_equal(len(l._short_help()), 10)
    assert_equal(l._short_help()[2].help().desc, "delegate")
    assert_equal(l._short_help()[7].help().desc, "extra")
    assert_true(l._short_help()[3].matches("/"))
    assert_true(l._short_help()[8].matches("v"))
    assert_true(l._short_help()[9].matches("?"))
    _ = l.update_key("/")
    var f = l._short_help()
    assert_equal(len(f), 8)  # no delegate, no additional
    for b in f:
        assert_true(b.help().desc != "delegate" and b.help().desc != "extra")


def test_cmp_lst_033_full_help_groups() raises:
    """CMP-LST-033: [nav x6], delegate groups, [filter keys + additional],
    [quit, close help]."""
    var d = DefaultDelegate()
    var g = List[Binding]()
    g.append(key("x", "delegate"))
    d.full_help_keys.append(g^)
    var l = ListModel(items("Apple", "Banana"), d^, 40, 20)
    l.additional_full_help.append(key("y", "extra"))
    var h = l._full_help()
    assert_equal(len(h), 4)
    assert_equal(len(h[0]), 6)
    assert_equal(h[1][0].help().desc, "delegate")
    assert_equal(len(h[2]), 5)
    assert_equal(h[2][4].help().desc, "extra")
    assert_equal(len(h[3]), 2)
    assert_true(h[3][1].matches("?"))
    _ = l.update_key("/")
    var f = l._full_help()
    assert_equal(len(f), 3)
    assert_equal(len(f[1]), 4)


def test_cmp_lst_042_render_rules() raises:
    """CMP-LST-042: nothing for width <= 0; the title is cut to
    width - padding with an ellipsis; at most height-1 description lines."""
    var long = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    var l = ListModel(items("Apple"), DefaultDelegate(), 20, 20)
    assert_equal(l._render_item(0, ListItem(long, "d")).byte_length() > 0, True)
    var lines = strip(l._render_item(0, ListItem(long, "one\ntwo\nthree"))).split("\n")
    assert_equal(len(lines), 2)  # title + 1 description line (height 2 - 1)
    assert_equal(String(lines[0]), "│ ABCDEFGHIJKLMNOPQ…")
    assert_equal(String(lines[1]), "│ one")
    var z = ListModel(items("Apple"), DefaultDelegate(), 0, 20)
    assert_equal(z._render_item(0, ListItem("x", "y")), "")


def test_cmp_lst_043_render_state() raises:
    """CMP-LST-043: dimmed on an empty filter, selected styles, matched
    runes underlined, output `title\\ndesc` or just the title."""
    var l = ListModel(items("Cherry", "Banana"), DefaultDelegate(), 40, 20)
    var plain = l._render_item(0, l.items[0].copy())
    assert_true("\x1b[4m" not in plain)
    assert_true("\x1b[38;2;238;111;248m" in plain or "238;111;248" in plain)
    _ = l.update_key("/")
    var dim = l._render_item(1, l.items[1].copy())
    assert_true("119;119;119" in dim)  # dimmed #777777 title
    _ = l.update_key("c", "c")
    _ = l.update_key("h", "h")
    _ = l.update_key("enter")
    assert_true(l.is_filtered())
    var sel = l._render_item(0, l.visible_items()[0].copy())
    var unfiltered = ListModel(items("Cherry", "Banana"), DefaultDelegate(), 40, 20)
    assert_true(sel != unfiltered._render_item(0, unfiltered.items[0].copy()))
    assert_true(";4" in sel or "[4" in sel)  # matched runes underlined
    var d = DefaultDelegate()
    d.show_description = False
    var t = ListModel(items("Apple"), d^, 40, 20)
    assert_equal(strip(t._render_item(0, t.items[0].copy())), "│ Apple")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
