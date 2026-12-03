"""CMP-LST-001, 003, 005, 007..012, 031..041 (unfiltered list): default
delegate rendering, pagination, navigation and help, against
tests/goldens/bubbles/list (charmbracelet/bubbles@1deada9, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import DefaultDelegate, ListItem, ListModel
from tui.term.seq import strip

from tests.bubbles_list_data import (
    navigation_finite_steps,
    navigation_infinite_steps,
    plain_views,
)

comptime NAMES = "Apple,Apricot,Avocado,Banana,Blackberry,Blueberry,Cherry,Clementine,Coconut,Cranberry,Date,Dragonfruit,Elderberry,Fig,Grape,Grapefruit,Guava,Kiwi,Lemon,Lime,Lychee,Mango,Melon,Nectarine,Papaya"


def fruits(n: Int) -> List[ListItem]:
    var names = String(NAMES).split(",")
    var out = List[ListItem]()
    for i in range(n):
        var name = String(names[i % len(names)])
        out.append(
            ListItem(name, "Fruit number " + String(i + 1) + ", a " + name.lower())
        )
    return out^


def new_list(n: Int, w: Int, h: Int) raises -> ListModel:
    var l = ListModel(fruits(n), DefaultDelegate(), w, h)
    l.title = "Fruits"
    l.set_size(w, h)
    return l^


def load() -> Dict[String, String]:
    var raw = plain_views()
    var d = Dict[String, String]()
    for i in range(0, len(raw), 2):
        d[raw[i]] = raw[i + 1]
    return d^


def is_view(l: ListModel, name: String, gs: Dict[String, String]) raises:
    assert_true(name in gs, "missing golden " + name)
    assert_equal(strip(l.view()), gs[name], name)


def test_cmp_lst_static_views() raises:
    """CMP-LST-001, 003, 007, 011, 033, 034..041, 042."""
    var gs = load()
    is_view(new_list(0, 40, 20), "default_00_items_40x20", gs)
    is_view(new_list(1, 40, 20), "default_01_items_40x20", gs)
    is_view(new_list(25, 40, 20), "default_25_items_40x20", gs)
    var nosize = ListModel(fruits(25), DefaultDelegate(), 40, 20)
    is_view(nosize, "new_without_setsize_25_items", gs)
    var sel = new_list(25, 40, 20)
    sel.select(7)
    is_view(sel, "default_25_items_selected_7", gs)
    sel.help.show_all = True
    is_view(sel, "help_full", gs)
    var key = new_list(25, 40, 20)
    _ = key.update_key("?")
    is_view(key, "help_full_via_key", gs)
    is_view(new_list(25, 40, 12), "narrow_height_12", gs)
    is_view(new_list(25, 24, 20), "narrow_width_24", gs)
    var d = DefaultDelegate()
    d.show_description = False
    d.set_spacing(0)
    var c = ListModel(fruits(25), d^, 40, 14)
    c.title = "Compact"
    is_view(c, "compact_no_description", gs)


def nav(infinite: Bool, rows: List[String]) raises:
    var l = new_list(7, 40, 14)
    l.infinite_scrolling = infinite
    var i = 0
    var keys = String(
        "up k down down down down down down down down l h G g end home"
    ).split(" ")

    def snap(l: ListModel, rows: List[String], i: Int) raises:
        var b = i * 6
        assert_equal(String(l.index()), rows[b + 2], rows[b] + " index")
        assert_equal(String(l.paginator.page), rows[b + 3], rows[b] + " page")
        assert_equal(strip(l.view()), rows[b + 5], rows[b] + " view")

    snap(l, rows, 0)
    for k in keys:
        i += 1
        _ = l.update_key(String(k))
        snap(l, rows, i)


def test_cmp_lst_navigation() raises:
    """CMP-LST-009, 010, 011: cursor, paging and infinite scrolling."""
    nav(False, navigation_finite_steps())
    nav(True, navigation_infinite_steps())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
