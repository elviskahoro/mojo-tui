"""CMP-TREE-001..009, 011..021 (default enumerator): tree rendering,
navigation with scroll-off, toggling and help, against
tests/goldens/bubbles/tree (charmbracelet/bubbles@1deada9, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.bubbles import Tree
from tui.bubbles.key import Binding
from tui.bubbles.tree import NodeRef, TreeBuilder, TreeStyles
from tui.style import Style, color
from tui.style.tree import (
    Enumerator,
    Indenter,
    TreeStyleFn,
    TREE_ENUM_ROUNDED,
    TREE_ENUM_STATIC,
    TREE_INDENT_STATIC,
    TREE_STYLE_STATIC,
    TREE_STYLE_HIGHLIGHT,
)
from tui.bubbles.tree import ENUM_ROUNDED, INDENT_TWO_SPACES
from tui.term.seq import strip

from tests.bubbles_tree_data import (
    multiline_nodes_steps,
    navigation_scrolloff_steps,
    plain_views,
    raw_views,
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


def monokai() raises -> TreeStyles:
    var s = TreeStyles()
    s.node = Style().foreground(color("#f7f1ff"))
    s.selected_node = Style().bold(True).foreground(color("#fce566"))
    s.root_node = Style().foreground(color("#5ad4e6"))
    s.parent_node = Style().foreground(color("#948ae3"))
    s.cursor = Style().foreground(color("#fce566")).padding_right(1)
    s.enumerator = Style().foreground(color("#69676c"))
    s.selected_enumerator = Style().foreground(color("#fce566"))
    s.indenter = Style().foreground(color("#69676c"))
    s.open_indicator = Style().foreground(color("#8b888f"))
    return s^


def test_cmp_tree_explicit_styles() raises:
    """CMP-TREE-005, 011: SetStyles precedence selected > root > parent > node,
    byte-exact against the raw goldens."""
    var raw = raw_views()
    var t = charm(70, 13)
    t.set_styles(monokai())
    assert_equal(t.view(), raw[1], "charm_explicit_styles")
    t.move(1)
    t.move(1)
    assert_equal(t.view(), raw[3], "charm_explicit_styles_selected_parent")


def test_cmp_tree_custom_enumerator_indenter_and_style_funcs() raises:
    """CMP-TREE-007: per-node enumerator/indenter kinds and per-child style
    funcs as data."""
    var t = Tree(30, 8)
    t.set_show_help(False)
    t.set_root("r")
    _ = t.add_leaf(0, "a")
    var b = t.add_parent(0, "b")
    _ = t.add_leaf(b, "c")
    t.set_node_enumerator(0, Enumerator(TREE_ENUM_ROUNDED))
    t.set_node_enumerator(b, Enumerator(TREE_ENUM_STATIC, "* "))
    t.set_node_indenter(0, Indenter(TREE_INDENT_STATIC, "  "))
    var lines = strip(t.view()).split("\n")
    assert_equal(String(lines[1]).rstrip(), "  ├──a")
    assert_equal(String(lines[2]).rstrip(), "  ╰──▼ b")
    assert_equal(String(lines[3]).rstrip(), "    * c")
    t.set_node_item_style(0, TreeStyleFn(TREE_STYLE_HIGHLIGHT, 0, Style().bold(True)))
    assert_true("\x1b[1m" in t.view())


def test_cmp_tree_010_default_styles_raw_golden() raises:
    """CMP-TREE-010: the default (dark) styles render byte-exact against the
    raw upstream golden tree/charm_70x13.golden."""
    var want: String
    with open("tests/goldens/bubbles/tree/charm_70x13.golden", "r") as f:
        want = f.read()
    var t = charm(70, 13)
    assert_equal(t.view(), want)
    var d = TreeStyles.default_styles(False)
    var l = Tree(70, 13)
    l.set_styles(d^)
    assert_true(l.view().byte_length() > 0)


def _bind(k: String, h: String, d: String) -> Binding:
    var ks = List[String]()
    ks.append(k)
    return Binding(ks, h, d)


def test_cmp_tree_022_additional_help_goldens() raises:
    """CMP-TREE-022 (TestTree 70x13 is checked in static_views; this is
    TestTreeAdditionalHelp), CMP-TREE-020, CMP-TREE-021: additional short and
    full help keys against the stripped goldens."""
    var gs = load()
    var t = charm(70, 16)
    var sk = List[Binding]()
    sk.append(_bind("a", "a", "add"))
    t.set_additional_short_help_keys(sk^)
    var fk = List[Binding]()
    fk.append(_bind("x", "x", "delete"))
    t.set_additional_full_help_keys(fk^)
    is_view(t, "additional_help_short", gs)
    t.update_key("?")
    is_view(t, "additional_help_full", gs)


def test_cmp_tree_023_builder_and_index_api_agree() raises:
    """CMP-TREE-023: TreeBuilder/NodeRef build the same arena as the index API."""
    var b = TreeBuilder()
    var root = b.root("root")
    var dir = b.child(root, "dir", True)
    var names = List[String]()
    names.append("a")
    names.append("b")
    b.children(dir, names)
    _ = b.child(root, "leaf")
    assert_equal(b.size(), 5)
    assert_equal(b.value_of(NodeRef(dir.id)), "dir")
    var viaB = Tree(b^, 30, 10)

    var viaI = Tree(30, 10)
    viaI.set_root("root")
    var d = viaI.add_parent(0, "dir")
    _ = viaI.add_leaf(d, "a")
    _ = viaI.add_leaf(d, "b")
    _ = viaI.add_leaf(0, "leaf")
    assert_equal(viaB.size(), viaI.size())
    assert_equal(viaB.view(), viaI.view())
    # The index API still works on a builder-made model.
    _ = viaB.add_leaf(0, "more")
    assert_equal(viaB.size(), viaI.size() + 1)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
