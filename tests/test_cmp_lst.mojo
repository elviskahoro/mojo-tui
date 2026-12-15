"""CMP-LST-001, 003, 005, 007..012, 031..041 (unfiltered list): default
delegate rendering, pagination, navigation and help, against
tests/goldens/bubbles/list (charmbracelet/bubbles@1deada9, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Binding, DefaultDelegate, ListItem, ListModel
from tui.term.seq import strip
from tui.bubbles.list import (
    DELEGATE_UPDATE_REMOVE_ON_KEY,
    DELEGATE_UPDATE_STATUS_ON_KEY,
    ListMsg,
)
from tui.style import Style, color
from tui.style.borders import normal_border

from tests.bubbles_list_data import (
    filter_flow_steps,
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


def is_view(mut l: ListModel, name: String, gs: Dict[String, String]) raises:
    assert_true(name in gs, "missing golden " + name)
    assert_equal(strip(l.view()), gs[name], name)


def test_cmp_lst_static_views() raises:
    """CMP-LST-001, 003, 007, 011, 033, 034..041, 042."""
    var gs = load()
    var l_default_00_items_40x20 = new_list(0, 40, 20)
    is_view(l_default_00_items_40x20, "default_00_items_40x20", gs)
    var l_default_01_items_40x20 = new_list(1, 40, 20)
    is_view(l_default_01_items_40x20, "default_01_items_40x20", gs)
    var l_default_25_items_40x20 = new_list(25, 40, 20)
    is_view(l_default_25_items_40x20, "default_25_items_40x20", gs)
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
    var l_narrow_height_12 = new_list(25, 40, 12)
    is_view(l_narrow_height_12, "narrow_height_12", gs)
    var l_narrow_width_24 = new_list(25, 24, 20)
    is_view(l_narrow_width_24, "narrow_width_24", gs)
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

    def snap(mut l: ListModel, rows: List[String], i: Int) raises:
        var b = i * 7
        assert_equal(String(l.index()), rows[b + 3], rows[b] + " index")
        assert_equal(String(l.paginator.page), rows[b + 4], rows[b] + " page")
        assert_equal(strip(l.view()), rows[b + 6], rows[b] + " view")

    snap(l, rows, 0)
    for k in keys:
        i += 1
        _ = l.update_key(String(k))
        snap(l, rows, i)


def test_cmp_lst_navigation() raises:
    """CMP-LST-009, 010, 011: cursor, paging and infinite scrolling."""
    nav(False, navigation_finite_steps())
    nav(True, navigation_infinite_steps())


def state_name(s: Int) -> String:
    if s == 0:
        return "unfiltered"
    if s == 1:
        return "filtering"
    return "filter applied"


def check_flow(mut l: ListModel, rows: List[String], i: Int) raises:
    var b = i * 7
    assert_equal(state_name(l.filter_state), rows[b + 1], rows[b] + " state")
    assert_equal(l.filter_input.value(), rows[b + 2], rows[b] + " value")
    assert_equal(String(l.index()), rows[b + 3], rows[b] + " index")
    assert_equal(String(l.paginator.page), rows[b + 4], rows[b] + " page")
    assert_equal(String(len(l.visible_items())), rows[b + 5], rows[b] + " visible")
    assert_equal(strip(l.view()), rows[b + 6], rows[b] + " view")


def test_cmp_lst_filter_flow() raises:
    """CMP-LST-004, 005, 017..022, 024, 026, 027, 036: filtering by keys."""
    var rows = filter_flow_steps()
    var gs = load()
    var l = new_list(25, 40, 20)

    check_flow(l, rows, 0)
    _ = l.update_key("/")
    check_flow(l, rows, 1)
    is_view(l, "filtering_empty", gs)
    _ = l.update_key("a", "a")
    check_flow(l, rows, 2)
    _ = l.update_key("p", "p")
    check_flow(l, rows, 3)
    is_view(l, "filtering_matches", gs)
    _ = l.update_key("down")
    check_flow(l, rows, 4)
    _ = l.update_key("enter")
    check_flow(l, rows, 5)
    is_view(l, "filter_applied", gs)
    _ = l.update_key("down")
    check_flow(l, rows, 6)
    _ = l.update_key("esc")
    check_flow(l, rows, 7)
    _ = l.update_key("/")
    _ = l.update_key("z", "z")
    _ = l.update_key("z", "z")
    _ = l.update_key("q", "q")
    check_flow(l, rows, 8)
    is_view(l, "filtering_nothing_matched", gs)
    _ = l.update_key("enter")
    check_flow(l, rows, 9)
    _ = l.update_key("/")
    _ = l.update_key("esc")
    check_flow(l, rows, 10)


def test_cmp_lst_status_variants() raises:
    """CMP-LST-031, 036, 038: singular, custom names, truncated filter."""
    var gs = load()
    var one = new_list(1, 40, 10)
    is_view(one, "status_one_item", gs)
    var c = new_list(3, 40, 10)
    c.set_status_bar_item_name("fruit", "fruits")
    c.set_filter_text("ch")
    is_view(c, "status_custom_name_filtered", gs)
    var long = new_list(25, 40, 20)
    long.set_filter_text("a very long filter text")
    is_view(long, "status_long_filter_truncated", gs)
    var none = new_list(0, 40, 10)
    none.set_status_bar_item_name("fruit", "fruits")
    is_view(none, "no_items_custom_name", gs)


def test_cmp_lst_chrome_and_help_keys() raises:
    """CMP-LST-006, 028, 031, 032, 034, 035: show flags, additional help
    keys, disabled quit, status message."""
    var gs = load()
    var a = new_list(3, 50, 12)
    var keys = List[String]()
    keys.append("a")
    a.additional_short_help.append(Binding(keys, "a", "add"))
    a.disable_quit_keybindings()
    is_view(a, "additional_help_no_quit", gs)
    var h = new_list(3, 40, 12)
    h.set_show_title(False)
    h.set_show_status_bar(False)
    h.set_show_help(False)
    h.set_show_pagination(False)
    is_view(h, "all_chrome_hidden", gs)
    h.set_filtering_enabled(False)
    is_view(h, "all_chrome_hidden_no_filtering", gs)
    var m = new_list(5, 40, 14)
    m.set_status_message("Added Apple")
    is_view(m, "status_message", gs)
    var t = new_list(5, 30, 14)
    t.set_status_message("A status message far too long for the title bar")
    is_view(t, "status_message_truncated", gs)


def joined(l: ListModel) -> String:
    return ",".join(l.enabled_key_names())


def test_cmp_lst_key_enablement() raises:
    """CMP-LST-004, 005: which bindings are enabled in each state."""
    assert_equal(
        joined(new_list(0, 40, 20)), "ShowFullHelp,CloseFullHelp,Quit,ForceQuit"
    )
    var common = "CursorUp,CursorDown,NextPage,PrevPage,GoToStart,GoToEnd,Filter,ShowFullHelp,CloseFullHelp,Quit,ForceQuit"
    assert_equal(joined(new_list(5, 40, 20)), common)
    assert_equal(joined(new_list(25, 40, 20)), common)
    var l = new_list(25, 40, 20)
    _ = l.update_key("/")
    assert_equal(joined(l), "CancelWhileFiltering,ForceQuit")
    _ = l.update_key("a", "a")
    assert_equal(joined(l), "CancelWhileFiltering,AcceptWhileFiltering,ForceQuit")
    _ = l.update_key("enter")
    assert_equal(
        joined(l),
        "CursorUp,CursorDown,NextPage,PrevPage,GoToStart,GoToEnd,Filter,ClearFilter,ShowFullHelp,CloseFullHelp,Quit,ForceQuit",
    )


def test_cmp_lst_item_ops() raises:
    """CMP-LST-013, 014: set, insert (append / clamp) and remove."""
    var l = new_list(3, 40, 20)
    l.insert_item(1, ListItem("New", "d"))
    assert_equal(l.items[1].title, "New")
    assert_equal(len(l.items), 4)
    l.insert_item(99, ListItem("Last", "d"))
    assert_equal(l.items[4].title, "Last")
    l.insert_item(-5, ListItem("First", "d"))
    assert_equal(l.items[0].title, "First")
    l.remove_item(99)
    assert_equal(len(l.items), 6)
    l.remove_item(0)
    assert_equal(l.items[0].title, "Apple")
    l.set_item(0, ListItem("Changed", "x"))
    assert_equal(l.items[0].title, "Changed")
    l.set_items(fruits(2))
    assert_equal(len(l.items), 2)


def test_cmp_lst_017_unsorted_filter_kind() raises:
    """CMP-LST-017 (#123): the filter choice is data; the unsorted kind keeps
    source order while the default sorts by score."""
    from tui.bubbles.list import FILTER_UNSORTED

    var d = new_list(25, 40, 20)
    d.set_filter_text("an")
    var u = new_list(25, 40, 20)
    u.filter_kind = FILTER_UNSORTED
    u.set_filter_text("an")
    var du = d.visible_items()
    var uu = u.visible_items()
    # fuzzy_filter_ranks.json, term "an": unsorted [3,9,11,21,23], sorted
    # [21,3,9,11,23] (indexes into the 25 fruit names).
    assert_equal(len(du), 5)
    assert_equal(len(uu), 5)
    assert_equal(uu[0].title, "Banana")
    assert_equal(uu[3].title, "Mango")
    assert_equal(du[0].title, "Mango")
    assert_equal(du[1].title, "Banana")


def test_cmp_lst_044_delegate_help_and_update_as_data() raises:
    """CMP-LST-044 (#123): delegate help lists and update kind are data."""
    from tui.bubbles.list import DELEGATE_UPDATE_STATUS_ON_KEY

    var d = DefaultDelegate()
    assert_equal(len(d.short_help()), 0)
    assert_equal(len(d.full_help()), 0)
    assert_equal(d.update_status_for("enter"), "")
    d.short_help_keys.append(Binding(["enter"], "enter", "choose"))
    var grp = List[Binding]()
    grp.append(Binding(["x"], "x", "remove"))
    d.full_help_keys.append(grp^)
    d.update_kind = DELEGATE_UPDATE_STATUS_ON_KEY
    d.update_key = "enter"
    d.update_status = "chosen"
    assert_equal(len(d.short_help()), 1)
    assert_equal(len(d.full_help()[0]), 1)
    assert_equal(d.update_status_for("enter"), "chosen")
    assert_equal(d.update_status_for("x"), "")


def test_cmp_lst_016_matches_for_item() raises:
    """CMP-LST-016: matched rune indexes per visible item; empty when
    unfiltered or out of range."""
    var l = new_list(25, 40, 20)
    assert_equal(len(l.matches_for_item(0)), 0)
    l.set_filter_text("an")
    assert_true(len(l.matches_for_item(0)) >= 2)
    assert_equal(len(l.matches_for_item(100)), 0)


def test_cmp_lst_030_set_size_sizes_filter_input() raises:
    """CMP-LST-030: set_size stores the size and the filter input width is
    width - prompt width - spinner width."""
    var l = new_list(25, 40, 20)
    var w1 = l.filter_input.width()
    l.set_size(60, 20)
    assert_equal(l.filter_input.width() - w1, 20)


def read_golden(name: String) raises -> String:
    with open("tests/goldens/bubbles/list/" + name, "r") as f:
        return f.read()


def explicit_list() raises -> ListModel:
    var l = new_list(6, 40, 14)
    var d = DefaultDelegate()
    d.styles.normal_title = Style().foreground(color("#f7f1ff")).padding(0, 0, 0, 2)
    d.styles.normal_desc = Style().foreground(color("#8b888f")).padding(0, 0, 0, 2)
    d.styles.selected_title = (
        Style()
        .border(normal_border(), False, False, False, True)
        .border_foreground(color("#948ae3"))
        .foreground(color("#948ae3"))
        .padding(0, 0, 0, 1)
    )
    d.styles.selected_desc = (
        Style()
        .border(normal_border(), False, False, False, True)
        .border_foreground(color("#948ae3"))
        .foreground(color("#8b888f"))
        .padding(0, 0, 0, 1)
    )
    d.styles.filter_match = Style().underline(True).foreground(color("#fce566"))
    l.set_delegate(d^)
    l.styles.title = (
        Style().background(color("#5ad4e6")).foreground(color("#222222")).padding(0, 1)
    )
    return l^


def test_cmp_lst_041_043_explicit_styles_raw_goldens() raises:
    """CMP-LST-041, 043: explicit delegate and title styles, byte-exact."""
    var l = explicit_list()
    assert_equal(l.view(), read_golden("explicit_styles.golden"))
    l.set_filter_text("ap")
    assert_equal(l.view(), read_golden("explicit_styles_filter_applied.golden"))


def test_cmp_lst_028_status_message_timeout() raises:
    """CMP-LST-028, 045: a delegate status sets the message and asks for a
    timeout cmd; the timeout message clears it."""
    var l = new_list(5, 40, 20)
    var d = DefaultDelegate()
    d.update_kind = DELEGATE_UPDATE_STATUS_ON_KEY
    d.update_key = "x"
    d.update_status = "hello"
    l.set_delegate(d^)
    var c = l.update(ListMsg.key_press("x"))
    assert_equal(l.status_message, "hello")
    assert_true(c.status_timeout_ns > 0)
    _ = l.update(ListMsg.status_timeout())
    assert_equal(l.status_message, "")


def test_cmp_lst_040_045_custom_delegate_remove() raises:
    """CMP-LST-040, 045 (#123): a remove update kind removes the selected
    item and sets a status."""
    var l = new_list(5, 40, 20)
    var d = DefaultDelegate()
    d.update_kind = DELEGATE_UPDATE_REMOVE_ON_KEY
    d.update_key = "x"
    d.update_status = "gone"
    l.set_delegate(d^)
    _ = l.update(ListMsg.key_press("x"))
    assert_equal(len(l.items), 4)
    assert_equal(l.items[0].title, "Apricot")
    assert_equal(l.status_message, "gone")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
