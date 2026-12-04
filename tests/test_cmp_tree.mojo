"""CMP-TREE-001..006, 008, 009, 012..021 (default enumerator): tree rendering,
navigation with scroll-off, toggling and help, against
tests/goldens/bubbles/tree (charmbracelet/bubbles@1deada9, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Tree
from tui.bubbles.tree import ENUM_ROUNDED, INDENT_TWO_SPACES
from tui.term.seq import strip

from tests.bubbles_tree_data import (
    multiline_nodes_steps,
    navigation_scrolloff_steps,
    plain_views,
    toggle_open_close_steps,
)

comptime F = 7


def charm(width: Int, height: Int) raises -> Tree:
    var t = Tree(width, height)
    t.set_root("~/charm")
    _ = t.add_leaf(0, "ayman")
    var bash = t.add_parent(0, "bash")
    var tools = t.add_parent(bash, "tools")
    _ = t.add_leaf(tools, "zsh")
    _ = t.add_leaf(tools, "doom-emacs")
    var carlos = t.add_parent(0, "carlos")
    var emotes = t.add_parent(carlos, "emotes")
    _ = t.add_leaf(emotes, "chefkiss.png")
    _ = t.add_leaf(emotes, "kekw.png")
    _ = t.add_leaf(0, "maas")
    return t^


def big(width: Int, height: Int) raises -> Tree:
    var t = Tree(width, height)
    t.set_root("project")
    for i in range(1, 5):
        var d = t.add_parent(0, "dir" + String(i))
        for j in range(1, 5):
            _ = t.add_leaf(d, "file" + String(i) + "_" + String(j) + ".go")
    _ = t.add_leaf(0, "LICENSE")
    _ = t.add_leaf(0, "README.md")
    return t^


def load() -> Dict[String, String]:
    var raw = plain_views()
    var d = Dict[String, String]()
    for i in range(0, len(raw), 2):
        d[raw[i]] = raw[i + 1]
    return d^


def is_view(mut t: Tree, name: String, gs: Dict[String, String]) raises:
    assert_true(name in gs, "missing golden " + name)
    assert_equal(strip(t.view()), gs[name], name)


def snap(mut t: Tree, rows: List[String], i: Int) raises:
    var b = i * F
    var tag = rows[b]
    assert_equal(String(t.y_offset()), rows[b + 1], tag + " y_offset")
    var n = t.node_at(t.y_offset())
    assert_equal(t.value_of(n), rows[b + 2], tag + " selected")
    assert_equal(String(t.line_offset_of(n)), rows[b + 3], tag + " line offset")
    assert_equal(String(t.viewport.y_offset), rows[b + 4], tag + " viewport y")
    assert_equal(String(t.size()), rows[b + 5], tag + " size")
    assert_equal(strip(t.view()), rows[b + 6], tag + " view")


def test_cmp_tree_static_views() raises:
    """CMP-TREE-001, 004, 008, 017, 018, 019, 020: default render and help."""
    var gs = load()
    var t = charm(70, 13)
    is_view(t, "charm_70x13", gs)
    var nh = charm(70, 13)
    nh.set_show_help(False)
    is_view(nh, "charm_no_help", gs)
    var fh = charm(70, 20)
    fh.update_key("?")
    is_view(fh, "charm_full_help", gs)
    var ic = Tree(40, 10)
    ic.set_root("root")
    var closed = ic.add_parent(0, "closed")
    ic.close(closed)
    _ = ic.add_leaf(closed, "hidden child 1")
    _ = ic.add_leaf(closed, "hidden child 2")
    var op = ic.add_parent(0, "open")
    _ = ic.add_leaf(op, "visible")
    is_view(ic, "initially_closed", gs)
    ic.open_character = "-"
    ic.closed_character = "+"
    ic.cursor_character = ">"
    ic.update_key("j")
    is_view(ic, "custom_characters", gs)


def test_cmp_tree_navigation_scrolloff() raises:
    """CMP-TREE-009, 013, 014, 016, 019: selection and viewport offset."""
    var rows = navigation_scrolloff_steps()
    var t = big(40, 12)
    snap(t, rows, 0)
    var keys = String(
        "j j j j j j j j j j ctrl+n down k up ctrl+p pgdown pgdown f pgup b d ctrl+d u"
        " ctrl+u G g end home space shift+g"
    ).split(" ")
    for i in range(len(keys)):
        t.update_key(String(keys[i]))
        snap(t, rows, i + 1)


def test_cmp_tree_toggle_open_close() raises:
    """CMP-TREE-003, 012, 015, 016: enter/h/l act on any selected node."""
    var rows = toggle_open_close_steps()
    var t = big(40, 30)
    snap(t, rows, 0)
    var keys = String("j enter j j enter h l k left right G enter g enter enter").split(
        " "
    )
    for i in range(len(keys)):
        t.update_key(String(keys[i]))
        snap(t, rows, i + 1)
    var gs = load()
    is_view(t, "after_toggles", gs)


def test_cmp_tree_multiline_nodes() raises:
    """CMP-TREE-006, 012, 017: multi-line labels, cursor on the first line."""
    var rows = multiline_nodes_steps()
    var t = Tree(70, 20)
    t.set_root("~/charm")
    _ = t.add_leaf(0, "ayman")
    _ = t.add_leaf(0, "two\nlines")
    var bash = t.add_parent(0, "bash")
    _ = t.add_leaf(bash, "zsh")
    _ = t.add_leaf(bash, "doom\nemacs")
    _ = t.add_leaf(0, "maas")
    snap(t, rows, 0)
    var n = t.size() - 1
    for i in range(n):
        t.move(1)
        snap(t, rows, i + 1)


def test_cmp_tree_enumerator_setters_do_not_change_render() raises:
    """CMP-TREE-007, 021: upstream's model-level Enumerator/Indenter leave the
    rendered tree unchanged (the golden equals the default layout)."""
    var gs = load()
    var t = charm(50, 14)
    t.set_enumerator(ENUM_ROUNDED)
    t.set_indenter(INDENT_TWO_SPACES)
    is_view(t, "rounded_enumerator_custom_indenter", gs)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
