"""tui.style.list — list containers (task W2.9).

Mojo port of `charm.land/lipgloss/v2` `list/` (`list.go`,
`enumerator.go`), pinned through lipgloss `a79c946` (tui-landscape spec
01 §4.18). Upstream is read for behaviour only (README rule): the port
reproduces the goldens committed under `tests/goldens/lipgloss` (D16).

A `TextList` (upstream `list.List`; renamed to avoid the `std.collections.List` clash, like W1.8's cellcolor rename) is a thin wrapper over `tui.style.tree.Tree` with no root,
exactly like upstream: `new` attaches the items, then sets the `Bullet`
enumerator and the single-space indenter (STY-LST-001). Every setter
forwards to the underlying tree (STY-LST-005); nested lists are trees
with their own renderer, so they keep their own enumerator/indenter and
inherit everything else from the parent's renderer
(`list/nested.golden`, `list/custom_indenter.golden`).

The built-in enumerators live on `tui.style.tree.Enumerator`
(`bullet`, `arabic`, `roman`, `alphabet`, `asterisk`, `dash`,
STY-LST-003); right-alignment to the widest enumerator falls out of the
tree renderer's prefix padding (STY-LST-004).
"""

from std.collections import List

from tui.style.style import Style
from tui.style.tree import (
    TREE_ENUM_ALPHABET,
    TREE_ENUM_ARABIC,
    TREE_ENUM_ASTERISK,
    TREE_ENUM_BULLET,
    TREE_ENUM_DASH,
    TREE_ENUM_ROMAN,
    TREE_INDENT_STATIC,
    Enumerator,
    Indenter,
    Tree,
    TreeItem,
    TreeStyleFn,
)


struct TextList(Copyable, Movable):
    """A list: a tree with no root, bullet enumerator and single-space
    indenter (STY-LST-001)."""

    var _tree: Tree

    def __init__(out self, *items: TreeItem):
        """`list.New(items...)` (STY-LST-001, STY-LST-002)."""
        self._tree = Tree()
        for it in items:
            self._tree = self._tree.child(it)
        self._tree = self._tree.enumerator(Enumerator(TREE_ENUM_BULLET)).indenter(
            Indenter(TREE_INDENT_STATIC, " ")
        )

    def __init__(out self, items: List[TreeItem]):
        """`list.New(items...)` from a list (Mojo has no variadic
        spread)."""
        self._tree = Tree()
        for it in items:
            self._tree = self._tree.child(it)
        self._tree = self._tree.enumerator(Enumerator(TREE_ENUM_BULLET)).indenter(
            Indenter(TREE_INDENT_STATIC, " ")
        )

    def copy(self) -> Self:
        var out = TextList()
        out._tree = self._tree.copy()
        return out^

    def to_item(self) -> TreeItem:
        """This list as a tree child argument (upstream passes the inner
        `*tree.Tree` by pointer; the port snapshots it, D2 value
        semantics)."""
        return TreeItem(self._tree)

    # -- forwarding API (STY-LST-005) ---------------------------------------

    def hidden(self) -> Bool:
        return self._tree.hidden()

    def hide(self, hide: Bool) -> Self:
        var out = self.copy()
        out._tree = out._tree.hide(hide)
        return out^

    def offset(self, start: Int, end: Int) -> Self:
        var out = self.copy()
        out._tree = out._tree.offset(start, end)
        return out^

    def value(self) -> String:
        return self._tree.value()

    def item(self, x: TreeItem) -> Self:
        """`Item(item)`: a nested list arrives as its tree; anything else
        goes through the tree's full Child switch (auto-nesting
        included)."""
        var out = self.copy()
        out._tree = out._tree.child(x)
        return out^

    def items(self, xs: List[TreeItem]) -> Self:
        var out = self.copy()
        for x in xs:
            out._tree = out._tree.child(x)
        return out^

    def enumerator(self, e: Enumerator) -> Self:
        var out = self.copy()
        out._tree = out._tree.enumerator(e)
        return out^

    def indenter(self, i: Indenter) -> Self:
        var out = self.copy()
        out._tree = out._tree.indenter(i)
        return out^

    def enumerator_style(self, style: Style) -> Self:
        var out = self.copy()
        out._tree = out._tree.enumerator_style(style)
        return out^

    def enumerator_style_func(self, style_fn: TreeStyleFn) -> Self:
        var out = self.copy()
        out._tree = out._tree.enumerator_style_func(style_fn)
        return out^

    def indenter_style(self, style: Style) -> Self:
        var out = self.copy()
        out._tree = out._tree.indenter_style(style)
        return out^

    def indenter_style_func(self, style_fn: TreeStyleFn) -> Self:
        var out = self.copy()
        out._tree = out._tree.indenter_style_func(style_fn)
        return out^

    def item_style(self, style: Style) -> Self:
        var out = self.copy()
        out._tree = out._tree.item_style(style)
        return out^

    def item_style_func(self, style_fn: TreeStyleFn) -> Self:
        var out = self.copy()
        out._tree = out._tree.item_style_func(style_fn)
        return out^

    def __str__(self) raises -> String:
        return self._tree.__str__()

    def string(self) raises -> String:
        return self._tree.__str__()


# Built-in enumerators as shorthands (list.Alphabet, list.Arabic, ...).


def alphabet_enumerator() -> Enumerator:
    """`list.Alphabet`: bijective base-26 labels, `A.` `B.` ... `AA.`"""
    return Enumerator(TREE_ENUM_ALPHABET)


def arabic_enumerator() -> Enumerator:
    """`list.Arabic`: `1.` `2.` `3.` ..."""
    return Enumerator(TREE_ENUM_ARABIC)


def roman_enumerator() -> Enumerator:
    """`list.Roman`: `I.` `II.` `III.` ... (roman of index+1)."""
    return Enumerator(TREE_ENUM_ROMAN)


def bullet_enumerator() -> Enumerator:
    """`list.Bullet`: `•` for every item."""
    return Enumerator(TREE_ENUM_BULLET)


def asterisk_enumerator() -> Enumerator:
    """`list.Asterisk`: `*` for every item."""
    return Enumerator(TREE_ENUM_ASTERISK)


def dash_enumerator() -> Enumerator:
    """`list.Dash`: `-` for every item."""
    return Enumerator(TREE_ENUM_DASH)
