"""tui.style.tree — tree containers (task W2.9).

Mojo port of `charm.land/lipgloss/v2` `tree/` (`tree.go`, `renderer.go`,
`children.go`, `enumerator.go`), pinned through lipgloss `a79c946`
(tui-landscape spec 01 §4.19). Upstream is read for behaviour only
(README rule): the port reproduces the goldens committed under
`tests/goldens/lipgloss` (D16).

Design notes (D2: Mojo has no storable closures):
- Upstream `*Tree`/`Node`/`Children` pointer graphs become one arena
  `Tree` value: parallel lists of node kinds/values/hidden flags/child
  id lists, with `_me` naming this tree's own node. A subtree passed to
  `child()` is adopted by copying its arena with shifted ids, so trees
  are plain values: a subtree is snapshotted when attached (every golden
  and upstream test builds subtrees fully before attaching them).
- `Enumerator`/`Indenter`/style funcs are closed data types covering the
  upstream built-ins plus the custom behaviours the goldens and upstream
  tests pin (static text, index switch, value match, stars, per-index
  background). Arbitrary Go closures cannot be stored; a new behaviour
  gets a new kind, mirroring `Transform` in `tui.style.style`.
- `child()` reproduces upstream's early-return quirk byte for byte: an
  `int`/`float`/`bool` item (or a `[]any`/`[]string` slice item)
  converts with `%v` semantics and then *returns*, dropping every
  remaining argument of that same call (`tree/types_variadic.golden`,
  `tree/types_string_then_int.golden`).
- The unnamed-subtree rules (STY-TREE-002) are ported exactly
  (`_ensure_parent`): an empty-valued Tree adopted after a Tree sibling
  merges its children into that sibling; after a Leaf sibling it takes
  the leaf's value and replaces it. Like upstream, the merge iterates
  the subtree's offset-filtered *length* but indexes the *raw* children
  list.
- The renderer filters each hidden child that immediately follows a
  visible index before the prefix pass (STY-TREE-008), pads enumerator
  prefixes to the widest sibling (STY-TREE-009, keeping the enumerator
  style's background across the padding), extends multiline prefixes
  with `JoinVertical(Left, ...)` (STY-TREE-010) and pads lines to
  `Width` with item-styled spaces (STY-TREE-011). The root line is
  double-rendered through the root style exactly like upstream
  (`name + rootStyle.Render(spaces)` then `rootStyle.Render(line)`).
"""

from std.collections import List

from tui.style.color import color
from tui.style.layout import join_horizontal, join_vertical
from tui.style.style import BACKGROUND_KEY, Color, LEFT, Style, TOP
from tui.style.text import height, width


# ---------------------------------------------------------------------------
# Helpers


def _repeat(s: String, n: Int) -> String:
    var out = String()
    for _ in range(n):
        out += s
    return out


def _roman(n: Int) -> String:
    """Roman numeral of `n` (upstream `list.Roman` without the dot)."""
    var values: List[Int] = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
    var symbols: List[String] = [
        "M",
        "CM",
        "D",
        "CD",
        "C",
        "XC",
        "L",
        "XL",
        "X",
        "IX",
        "V",
        "IV",
        "I",
    ]
    var out = String()
    var v = n
    for i in range(13):
        while v >= values[i]:
            out += symbols[i]
            v -= values[i]
    return out


def _alphabet_label(n: Int) -> String:
    """Bijective base-26 label of `n` (A..Z, AA..ZZ, AAA..)."""
    var letters = List[UInt8]()
    var v = n
    while v > 0:
        v -= 1
        letters.append(UInt8(65 + v % 26))
        v = v // 26
    var out = String()
    var i = len(letters) - 1
    while i >= 0:
        out += String(Codepoint(letters[i]))
        i -= 1
    return out


# ---------------------------------------------------------------------------
# Closed callback types (D2)


comptime TREE_ENUM_DEFAULT: UInt8 = 0
comptime TREE_ENUM_ROUNDED: UInt8 = 1
comptime TREE_ENUM_BULLET: UInt8 = 2
comptime TREE_ENUM_ARABIC: UInt8 = 3
comptime TREE_ENUM_ROMAN: UInt8 = 4
comptime TREE_ENUM_ALPHABET: UInt8 = 5
comptime TREE_ENUM_ASTERISK: UInt8 = 6
comptime TREE_ENUM_DASH: UInt8 = 7
comptime TREE_ENUM_STARS: UInt8 = 8
comptime TREE_ENUM_STATIC: UInt8 = 9
comptime TREE_ENUM_INDEX_SWITCH: UInt8 = 10
comptime TREE_ENUM_VALUE_IF: UInt8 = 11
comptime TREE_ENUM_ROMAN_PLAIN: UInt8 = 12

comptime TREE_INDENT_DEFAULT: UInt8 = 0
comptime TREE_INDENT_STATIC: UInt8 = 1


struct Enumerator(Copyable, Movable):
    """A tree/list enumerator as data (upstream `func(Children, int) string`).

    Kinds: the two tree enumerators (`├──`/`└──` and `├──`/`╰──`), the six
    list built-ins, and the custom behaviours pinned by the goldens and
    upstream tests: `static` text, `index_switch` (text_a at `index`,
    text_b otherwise — e.g. the `│\\n│` multiline prefixes), `value_if`
    (text_a when the child's value matches, text_b otherwise), `stars`
    (`*` repeated i+1) and `roman_plain` (roman of i+1, no dot).
    """

    var kind: UInt8
    var text: String
    var index: Int
    var text_a: String
    var text_b: String
    var value: String

    def __init__(out self, kind: UInt8):
        self.kind = kind
        self.text = ""
        self.index = 0
        self.text_a = ""
        self.text_b = ""
        self.value = ""

    def __init__(out self, kind: UInt8, text: String):
        self.kind = kind
        self.text = text
        self.index = 0
        self.text_a = ""
        self.text_b = ""
        self.value = ""

    def __init__(out self, kind: UInt8, index: Int, text_a: String, text_b: String):
        self.kind = kind
        self.text = ""
        self.index = index
        self.text_a = text_a
        self.text_b = text_b
        self.value = ""

    def __init__(out self, kind: UInt8, value: String, text_a: String, text_b: String):
        self.kind = kind
        self.text = ""
        self.index = 0
        self.text_a = text_a
        self.text_b = text_b
        self.value = value

    def copy(self) -> Self:
        var out = Enumerator(self.kind)
        out.text = self.text
        out.index = self.index
        out.text_a = self.text_a
        out.text_b = self.text_b
        out.value = self.value
        return out^

    def enumerate(self, num_children: Int, index: Int, child_value: String) -> String:
        """The enumerator call: given the (hidden-filtered) sibling count,
        the item index and the item's value, return the prefix."""
        if self.kind == TREE_ENUM_DEFAULT:
            if num_children - 1 == index:
                return "└──"
            return "├──"
        if self.kind == TREE_ENUM_ROUNDED:
            if num_children - 1 == index:
                return "╰──"
            return "├──"
        if self.kind == TREE_ENUM_BULLET:
            return "•"
        if self.kind == TREE_ENUM_ARABIC:
            return String(index + 1) + "."
        if self.kind == TREE_ENUM_ROMAN:
            return _roman(index + 1) + "."
        if self.kind == TREE_ENUM_ALPHABET:
            return _alphabet_label(index + 1) + "."
        if self.kind == TREE_ENUM_ASTERISK:
            return "*"
        if self.kind == TREE_ENUM_DASH:
            return "-"
        if self.kind == TREE_ENUM_STARS:
            return _repeat("*", index + 1)
        if self.kind == TREE_ENUM_STATIC:
            return self.text
        if self.kind == TREE_ENUM_INDEX_SWITCH:
            if index == self.index:
                return self.text_a
            return self.text_b
        if self.kind == TREE_ENUM_VALUE_IF:
            if child_value == self.value:
                return self.text_a
            return self.text_b
        if self.kind == TREE_ENUM_ROMAN_PLAIN:
            return _roman(index + 1)
        return ""


struct Indenter(Copyable, Movable):
    """A tree indenter as data: the default `│  `/`   ` pair or static
    text (the list default is a single space, custom tests use `→ `)."""

    var kind: UInt8
    var text: String

    def __init__(out self, kind: UInt8):
        self.kind = kind
        self.text = ""

    def __init__(out self, kind: UInt8, text: String):
        self.kind = kind
        self.text = text

    def copy(self) -> Self:
        var out = Indenter(self.kind)
        out.text = self.text
        return out^

    def indent(self, num_children: Int, index: Int) -> String:
        if self.kind == TREE_INDENT_DEFAULT:
            if num_children - 1 == index:
                return "   "
            return "│  "
        return self.text


comptime TREE_STYLE_STATIC: UInt8 = 0
comptime TREE_STYLE_EMPTY: UInt8 = 1
comptime TREE_STYLE_HIGHLIGHT: UInt8 = 2
comptime TREE_STYLE_BG_PAD: UInt8 = 3


struct TreeStyleFn(Copyable, Movable):
    """A tree/list style func as data (D2).

    `static` returns one style for every index (also the renderer
    default, `PaddingRight(1)`); `empty` is the `StyleFunc(nil)`
    fallback (STY-TREE-013); `highlight` styles only `index`;
    `bg_pad` builds `Background(Color(i+1)).PaddingRight(i)` per index.
    """

    var kind: UInt8
    var index: Int
    var style: Style

    def __init__(out self, kind: UInt8):
        self.kind = kind
        self.index = 0
        self.style = Style()

    def __init__(out self, kind: UInt8, style: Style):
        self.kind = kind
        self.index = 0
        self.style = style.copy()

    def __init__(out self, kind: UInt8, index: Int, style: Style):
        self.kind = kind
        self.index = index
        self.style = style.copy()

    def copy(self) -> Self:
        var out = TreeStyleFn(self.kind)
        out.index = self.index
        out.style = self.style.copy()
        return out^

    def style_for(self, index: Int) raises -> Style:
        if self.kind == TREE_STYLE_STATIC:
            return self.style.copy()
        if self.kind == TREE_STYLE_HIGHLIGHT:
            if index == self.index:
                return self.style.copy()
            return Style()
        if self.kind == TREE_STYLE_BG_PAD:
            var c = color(String(index + 1))
            return Style().background(c).padding_right(index)
        return Style()


# ---------------------------------------------------------------------------
# Renderer (renderer.go)


struct TreeRenderer(Copyable, Movable):
    """Per-node renderer state. `configured` mirrors upstream `r != nil`:
    a child subtree renders with its own renderer only if some
    style/enumerator/indenter/width setter touched it (STY-TREE-012)."""

    var configured: Bool
    var enumerator: Enumerator
    var indenter: Indenter
    var enum_style: TreeStyleFn
    var indenter_style: TreeStyleFn
    var item_style: TreeStyleFn
    var root_style: Style
    var width: Int

    def __init__(out self):
        self.configured = False
        self.enumerator = Enumerator(TREE_ENUM_DEFAULT)
        self.indenter = Indenter(TREE_INDENT_DEFAULT)
        self.enum_style = TreeStyleFn(TREE_STYLE_STATIC, Style().padding_right(1))
        self.indenter_style = TreeStyleFn(TREE_STYLE_STATIC, Style().padding_right(1))
        self.item_style = TreeStyleFn(TREE_STYLE_EMPTY)
        self.root_style = Style()
        self.width = 0

    def copy(self) -> Self:
        var out = TreeRenderer()
        out.configured = self.configured
        out.enumerator = self.enumerator.copy()
        out.indenter = self.indenter.copy()
        out.enum_style = self.enum_style.copy()
        out.indenter_style = self.indenter_style.copy()
        out.item_style = self.item_style.copy()
        out.root_style = self.root_style.copy()
        out.width = self.width
        return out^


# ---------------------------------------------------------------------------
# Tree (tree.go) — the node arena


comptime TREE_NODE_TREE: UInt8 = 0
comptime TREE_NODE_LEAF: UInt8 = 1


struct Tree(Copyable, Movable):
    """A tree node: an arena of nodes (kinds, values, hidden flags, child
    id lists, offsets, renderers) plus `_me`, this node's own id."""

    var _kinds: List[UInt8]
    var _values: List[String]
    var _hidden: List[Bool]
    var _kids: List[List[Int]]
    var _offs: List[Tuple[Int, Int]]
    var _rend: List[TreeRenderer]
    var _me: Int

    def __init__(out self):
        """`tree.New()`: one empty tree node."""
        self._kinds = List[UInt8]()
        self._kinds.append(TREE_NODE_TREE)
        self._values = List[String]()
        self._values.append("")
        self._hidden = List[Bool]()
        self._hidden.append(False)
        self._kids = List[List[Int]]()
        self._kids.append(List[Int]())
        self._offs = List[Tuple[Int, Int]]()
        self._offs.append((0, 0))
        self._rend = List[TreeRenderer]()
        self._rend.append(TreeRenderer())
        self._me = 0

    def copy(self) -> Self:
        var out = Tree()
        out._kinds = self._kinds.copy()
        out._values = self._values.copy()
        out._hidden = self._hidden.copy()
        out._kids = List[List[Int]]()
        for i in range(len(self._kids)):
            out._kids.append(self._kids[i].copy())
        out._offs = self._offs.copy()
        out._rend = List[TreeRenderer]()
        for i in range(len(self._rend)):
            out._rend.append(self._rend[i].copy())
        out._me = self._me
        return out^

    # -- node accessors -----------------------------------------------------

    def value(self) -> String:
        return self._values[self._me]

    def hidden(self) -> Bool:
        return self._hidden[self._me]

    def _children_ids_of(self, node: Int) -> List[Int]:
        """`Children()`: the offset-filtered view `[start, len - end)`."""
        var out = List[Int]()
        var kids = self._kids[node].copy()
        var start = self._offs[node][0]
        var stop = len(kids) - self._offs[node][1]
        var i = start
        while i < stop:
            out.append(kids[i])
            i += 1
        return out^

    def children_ids(self) -> List[Int]:
        return self._children_ids_of(self._me)

    # -- builders (value semantics; each returns an updated copy) ----------

    def hide(self, hide: Bool) -> Self:
        var out = self.copy()
        out._hidden[out._me] = hide
        return out^

    def offset(self, start: Int, end: Int) -> Self:
        """`Offset(start, end)`: skip `start` children from the beginning
        and `end` from the end, both clamped to `[0, len]` (STY-TREE-004)."""
        var out = self.copy()
        var length = len(out._kids[out._me])
        var s = start
        var e = end
        if s < 0:
            s = 0
        if e < 0:
            e = 0
        if s > length:
            s = length
        if e > length:
            e = length
        out._offs[out._me] = (s, e)
        return out^

    def root(self, root: String) -> Self:
        var out = self.copy()
        out._values[out._me] = root
        return out^

    def root_int(self, root: Int) -> Self:
        var out = self.copy()
        out._values[out._me] = String(root)
        return out^

    def root_float(self, root: Float64) -> Self:
        var out = self.copy()
        out._values[out._me] = String(root)
        return out^

    def root_bool(self, root: Bool) -> Self:
        var out = self.copy()
        out._values[out._me] = "true" if root else "false"
        return out^

    def root_none(self) -> Self:
        var out = self.copy()
        out._values[out._me] = ""
        return out^

    def root_tree(self, sub: Tree) -> Self:
        """`Root(*Tree)`: take the subtree's value, then append its raw
        children directly (no auto-nesting, no renderer adoption)."""
        var out = self.copy()
        out._values[out._me] = sub._values[sub._me]
        for cid in sub._kids[sub._me]:
            var new_id = out._adopt_subtree(sub, cid)
            out._kids[out._me].append(new_id)
        return out^

    def set_value(self, root: String) -> Self:
        return self.root(root)

    # -- child attachment (tree.go Child + ensureParent) --------------------

    def _adopt_subtree(mut self, sub: Tree, sub_node: Int) -> Int:
        """Copy `sub`'s arena into `self`, returning the new id of
        `sub_node` (all of sub's internal ids shift by the old length)."""
        var shift = len(self._kinds)
        for i in range(len(sub._kinds)):
            self._kinds.append(sub._kinds[i])
            self._values.append(sub._values[i])
            self._hidden.append(sub._hidden[i])
            var kids = List[Int]()
            for k in sub._kids[i]:
                kids.append(k + shift)
            self._kids.append(kids^)
            self._offs.append(sub._offs[i])
            self._rend.append(sub._rend[i].copy())
        return shift + sub_node

    def _append_leaf(mut self, parent: Int, value: String, hidden: Bool):
        self._kinds.append(TREE_NODE_LEAF)
        self._values.append(value)
        self._hidden.append(hidden)
        self._kids.append(List[Int]())
        self._offs.append((0, 0))
        self._rend.append(TreeRenderer())
        self._kids[parent].append(len(self._kinds) - 1)

    def _ensure_parent(
        mut self, parent: Int, item: Tree, item_node: Int
    ) -> Tuple[Int, Int]:
        """`ensureParent`: the unnamed-subtree rules (STY-TREE-002).

        Returns `(new_item_id, remove_index)`; `remove_index >= 0` means
        the previous sibling at that index is replaced by the new item.
        """
        if item._values[item_node] != "" or len(self._kids[parent]) == 0:
            return (self._adopt_subtree(item, item_node), -1)
        var kids = self._kids[parent].copy()
        var j = len(kids) - 1
        var sibling = kids[j]
        if self._kinds[sibling] == TREE_NODE_TREE:
            # Append the item's children to the sibling tree, each through
            # the full Child switch (auto-nesting applies at that level).
            # Upstream iterates the offset-filtered length but indexes the
            # raw children list; reproduce that exactly.
            var raw = item._kids[item_node].copy()
            var filtered_len = len(item._children_ids_of(item_node))
            var i = 0
            while i < filtered_len and i < len(raw):
                var cid = raw[i]
                if item._kinds[cid] == TREE_NODE_TREE:
                    var res = self._ensure_parent(sibling, item, cid)
                    if res[1] >= 0:
                        _ = self._kids[sibling].pop(res[1])
                    self._kids[sibling].append(res[0])
                else:
                    self._append_leaf(sibling, item._values[cid], item._hidden[cid])
                i += 1
            return (sibling, j)
        if self._kinds[sibling] == TREE_NODE_LEAF:
            var adopted = self._adopt_subtree(item, item_node)
            self._values[adopted] = self._values[sibling]
            return (adopted, j)
        return (self._adopt_subtree(item, item_node), -1)

    def _child_one_under(mut self, parent: Int, it: TreeItem) -> Bool:
        """Process one `Child` argument against `parent`'s children list.
        Returns True when upstream's early return fires (the remaining
        arguments of the enclosing call are dropped)."""
        if it.kind == TREE_ITEM_NIL:
            return False
        if it.kind == TREE_ITEM_TREE:
            var res = self._ensure_parent(parent, it.tree, it.tree._me)
            if res[1] >= 0:
                _ = self._kids[parent].pop(res[1])
            self._kids[parent].append(res[0])
            return False
        if it.kind == TREE_ITEM_CHILDREN:
            for v in it.strings:
                self._append_leaf(parent, v, False)
            return False
        if it.kind == TREE_ITEM_STR:
            self._append_leaf(parent, it.text, False)
            return False
        if it.kind == TREE_ITEM_LEAF:
            self._append_leaf(parent, it.text, it.hidden)
            return False
        if it.kind == TREE_ITEM_SLICE:
            # Upstream: `[]string` converts to `[]any`, then both arms do
            # `return t.Child(item...)` — flatten through the full switch
            # (early returns propagate) and then stop.
            var subs = List[AnyItem]()
            for v in it.strings:
                subs.append(AnyItem(TREE_ITEM_STR, v))
            for sub in it.anys:
                subs.append(sub.copy())
            for sub in subs:
                if self._child_one_any(parent, sub):
                    break
            return True
        # int / float / bool: `%v` string, then the early return that
        # drops the rest of the call (STY-TREE-001 parity quirk).
        self._append_leaf(parent, it.text, False)
        return True

    def _child_one_any(mut self, parent: Int, sub: AnyItem) -> Bool:
        """One element of a `[]any`/`[]string` slice, through the full
        Child switch (so trees auto-nest and scalars early-return)."""
        if sub.kind == TREE_ITEM_NIL:
            return False
        if sub.kind == TREE_ITEM_TREE:
            var res = self._ensure_parent(parent, sub.tree, sub.tree._me)
            if res[1] >= 0:
                _ = self._kids[parent].pop(res[1])
            self._kids[parent].append(res[0])
            return False
        if sub.kind == TREE_ITEM_STR:
            self._append_leaf(parent, sub.text, False)
            return False
        if sub.kind == TREE_ITEM_LEAF:
            self._append_leaf(parent, sub.text, False)
            return False
        self._append_leaf(parent, sub.text, False)
        return True

    def child(self, *items: TreeItem) -> Self:
        """`Child(children...)` (STY-TREE-001, STY-TREE-002)."""
        var out = self.copy()
        for it in items:
            if out._child_one_under(out._me, it):
                return out^
        return out^

    # -- style / renderer builders ------------------------------------------

    def _with_renderer(self) -> Self:
        var out = self.copy()
        out._rend[out._me].configured = True
        return out^

    def enumerator(self, e: Enumerator) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].enumerator = e.copy()
        return out^

    def indenter(self, i: Indenter) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].indenter = i.copy()
        return out^

    def enumerator_style(self, style: Style) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].enum_style = TreeStyleFn(TREE_STYLE_STATIC, style)
        return out^

    def enumerator_style_func(self, style_fn: TreeStyleFn) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].enum_style = style_fn.copy()
        return out^

    def indenter_style(self, style: Style) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].indenter_style = TreeStyleFn(TREE_STYLE_STATIC, style)
        return out^

    def indenter_style_func(self, style_fn: TreeStyleFn) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].indenter_style = style_fn.copy()
        return out^

    def item_style(self, style: Style) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].item_style = TreeStyleFn(TREE_STYLE_STATIC, style)
        return out^

    def item_style_func(self, style_fn: TreeStyleFn) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].item_style = style_fn.copy()
        return out^

    def root_style(self, style: Style) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].root_style = style.copy()
        return out^

    def width(self, w: Int) -> Self:
        var out = self._with_renderer()
        out._rend[out._me].width = w
        return out^

    # -- rendering (renderer.go render) -------------------------------------

    def _bg_of(self, s: Style) -> Color:
        if s._is_set(BACKGROUND_KEY):
            return s._get_color_opt(BACKGROUND_KEY).value()
        return Color.none()

    def _render_node(
        self, node: Int, root: Bool, prefix: String, rend: TreeRenderer
    ) raises -> String:
        if self._hidden[node]:
            return ""
        var strs = List[String]()
        var kids = self._children_ids_of(node)

        # Root line (STY-TREE-007): rendered through the root style twice,
        # exactly like upstream (name + rootStyle.Render(pad) wrapped in
        # rootStyle.Render again).
        var name = self._values[node]
        if name != "" and root:
            var line = rend.root_style.render(name)
            var pad = rend.width - width(line)
            if pad > 0:
                line = name + rend.root_style.render(_repeat(" ", pad))
            strs.append(rend.root_style.render(line))

        # Prefix pass (STY-TREE-008): remove each hidden child that
        # immediately follows a visible index so "last" detection ignores
        # them; the loop runs to the *original* length like Go's fixed
        # `range n` while the list shrinks underneath.
        var n = len(kids)
        var max_len = 0
        var i = 0
        while i < n:
            if i < len(kids) - 1 and self._hidden[kids[i + 1]]:
                _ = kids.pop(i + 1)
            var child_value = ""
            if i < len(kids):
                child_value = self._values[kids[i]]
            var pfx = rend.enum_style.style_for(i).render(
                rend.enumerator.enumerate(len(kids), i, child_value)
            )
            if width(pfx) > max_len:
                max_len = width(pfx)
            i += 1

        # Item pass.
        for i in range(len(kids)):
            var child = kids[i]
            if self._hidden[child]:
                continue
            var enum_style = rend.enum_style.style_for(i)
            var indent = rend.indenter_style.style_for(i).render(
                rend.indenter.indent(len(kids), i)
            )
            var node_prefix = enum_style.render(
                rend.enumerator.enumerate(len(kids), i, self._values[child])
            )
            # Preserve the enumerator background across the alignment
            # padding (STY-TREE-009).
            var enum_bg_style = Style().background(self._bg_of(enum_style))
            var l = max_len - width(node_prefix)
            if l > 0:
                node_prefix = enum_bg_style.render(_repeat(" ", l)) + (
                    node_prefix.copy()
                )
            var item = rend.item_style.style_for(i).render(self._values[child])
            var multiline_prefix = enum_bg_style.render(prefix)
            # Multiline items: extend the prefixes with JoinVertical(Left)
            # until they are as tall as the item (STY-TREE-010).
            while height(item) > height(node_prefix):
                node_prefix = join_vertical(LEFT, node_prefix, indent)
            while height(node_prefix) > height(multiline_prefix):
                multiline_prefix = join_vertical(LEFT, multiline_prefix, prefix)
            var line = join_horizontal(TOP, multiline_prefix, node_prefix, item)
            var pad = rend.width - width(line)
            if pad > 0:
                line = line + rend.item_style.style_for(i).render(_repeat(" ", pad))
            strs.append(line)

            # Subtrees render with their own renderer when one was
            # configured, else the parent's (STY-TREE-012).
            var child_rend = rend.copy()
            if self._kinds[child] == TREE_NODE_TREE and self._rend[child].configured:
                child_rend = self._rend[child].copy()
            var s = self._render_node(child, False, prefix + indent, child_rend)
            if s != "":
                strs.append(s)

        var out = String()
        for i in range(len(strs)):
            if i > 0:
                out += "\n"
            out += strs[i]
        return out

    def __str__(self) raises -> String:
        var rend = self._rend[self._me].copy()
        if not rend.configured:
            rend = TreeRenderer()
        return self._render_node(self._me, True, "", rend)

    def render(self) raises -> String:
        return self.__str__()


# ---------------------------------------------------------------------------
# TreeItem — the `any` of Child/Item arguments (D2 closed data type)


comptime TREE_ITEM_NIL: UInt8 = 0
comptime TREE_ITEM_STR: UInt8 = 1
comptime TREE_ITEM_TREE: UInt8 = 2
comptime TREE_ITEM_LEAF: UInt8 = 3
comptime TREE_ITEM_INT: UInt8 = 4
comptime TREE_ITEM_FLOAT: UInt8 = 5
comptime TREE_ITEM_BOOL: UInt8 = 6
comptime TREE_ITEM_SLICE: UInt8 = 7
comptime TREE_ITEM_CHILDREN: UInt8 = 8


struct AnyItem(Copyable, Movable):
    """One element of a `[]any`/`[]string` slice argument."""

    var kind: UInt8
    var text: String
    var tree: Tree

    def __init__(out self, kind: UInt8, text: String):
        self.kind = kind
        self.text = text
        self.tree = Tree()

    def __init__(out self, t: Tree):
        self.kind = TREE_ITEM_TREE
        self.text = ""
        self.tree = t.copy()

    def copy(self) -> Self:
        var out = AnyItem(self.kind, self.text)
        out.tree = self.tree.copy()
        return out^


struct TreeItem(Copyable, Movable):
    """One `Child`/`Item` argument. Implicit constructors cover the plain
    Go values (string, int, float, bool, Tree); explicit constructors
    cover nil, hidden leaves, `[]any`/`[]string` slices and Children
    collections (which this port models as leaf values, the only shape
    the goldens and upstream tests use)."""

    var kind: UInt8
    var text: String
    var hidden: Bool
    var tree: Tree
    var strings: List[String]
    var anys: List[AnyItem]

    def __init__(out self):
        self.kind = TREE_ITEM_NIL
        self.text = ""
        self.hidden = False
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    @implicit
    def __init__(out self, s: String):
        self.kind = TREE_ITEM_STR
        self.text = s
        self.hidden = False
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    @implicit
    def __init__(out self, t: Tree):
        self.kind = TREE_ITEM_TREE
        self.text = ""
        self.hidden = False
        self.tree = t.copy()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    @implicit
    def __init__(out self, i: Int):
        self.kind = TREE_ITEM_INT
        self.text = String(i)
        self.hidden = False
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    @implicit
    def __init__(out self, f: Float64):
        self.kind = TREE_ITEM_FLOAT
        self.text = String(f)
        self.hidden = False
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    @implicit
    def __init__(out self, b: Bool):
        self.kind = TREE_ITEM_BOOL
        self.text = "true" if b else "false"
        self.hidden = False
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    def __init__(out self, kind: UInt8, text: String):
        self.kind = kind
        self.text = text
        self.hidden = False
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    def __init__(out self, kind: UInt8, text: String, hidden: Bool):
        self.kind = kind
        self.text = text
        self.hidden = hidden
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = List[AnyItem]()

    def __init__(out self, kind: UInt8, strings: List[String]):
        self.kind = kind
        self.text = ""
        self.hidden = False
        self.tree = Tree()
        self.strings = strings.copy()
        self.anys = List[AnyItem]()

    def __init__(out self, kind: UInt8, anys: List[AnyItem]):
        self.kind = kind
        self.text = ""
        self.hidden = False
        self.tree = Tree()
        self.strings = List[String]()
        self.anys = anys.copy()

    def is_nil(self) -> Bool:
        return self.kind == TREE_ITEM_NIL

    def children_length(self) -> Int:
        """`Children.Length()` for a CHILDREN item."""
        return len(self.strings)

    def child_at(self, i: Int) -> TreeItem:
        """`Children.At(i)` for a CHILDREN item: the nil item out of
        range."""
        if i >= 0 and i < len(self.strings):
            return TreeItem(TREE_ITEM_STR, self.strings[i])
        return TreeItem(TREE_ITEM_NIL, "")

    def copy(self) -> Self:
        var out = TreeItem()
        out.kind = self.kind
        out.text = self.text
        out.hidden = self.hidden
        out.tree = self.tree.copy()
        out.strings = self.strings.copy()
        var anys = List[AnyItem]()
        for i in range(len(self.anys)):
            anys.append(self.anys[i].copy())
        out.anys = anys^
        return out^


def tree_item_nil() -> TreeItem:
    """The `nil` child argument (skipped by `Child`)."""
    return TreeItem(TREE_ITEM_NIL, "")


def tree_leaf(value: String, hidden: Bool) -> TreeItem:
    """`tree.NewLeaf(value, hidden)` — a Node child with its own hidden
    flag, appended directly like upstream's `case Node`."""
    return TreeItem(TREE_ITEM_LEAF, value, hidden)


def tree_leaf_none(hidden: Bool) -> TreeItem:
    """`tree.NewLeaf(nil, hidden)`: value `""` (STY-TREE-015)."""
    return TreeItem(TREE_ITEM_LEAF, "", hidden)


def tree_strings(vals: List[String]) -> TreeItem:
    """A `[]string` child: flattened through the full Child switch."""
    return TreeItem(TREE_ITEM_SLICE, vals.copy())


def tree_anys(vals: List[AnyItem]) -> TreeItem:
    """A `[]any` child: flattened through the full Child switch."""
    return TreeItem(TREE_ITEM_SLICE, vals.copy())


def tree_string_data(*vals: String) -> TreeItem:
    """`tree.NewStringData(vals...)`: leaves in a Children collection
    (appended directly, no auto-nesting)."""
    var items = List[String]()
    for v in vals:
        items.append(v)
    return TreeItem(TREE_ITEM_CHILDREN, items)


def tree_filter_skip(data: TreeItem, skip: Int) -> TreeItem:
    """`tree.NewFilter(data).Filter(i != skip)` materialised (D2)."""
    var kept = List[String]()
    for i in range(len(data.strings)):
        if i != skip:
            kept.append(data.strings[i])
    return TreeItem(TREE_ITEM_CHILDREN, kept)


# ---------------------------------------------------------------------------
# NodeChildren behaviours used directly by tests (children.go)


struct NodeChildrenView(Copyable, Movable):
    """Direct exposure of `NodeChildren.At/Length/Remove` for
    STY-TREE-014/015 (out-of-range Remove is a no-op, out-of-range At
    returns none)."""

    var items: List[String]

    def __init__(out self, items: List[String]):
        self.items = items.copy()

    def length(self) -> Int:
        return len(self.items)

    def at(self, i: Int) -> Optional[String]:
        if i >= 0 and i < len(self.items):
            return self.items[i]
        return Optional[String](None)

    def remove(self, i: Int) -> Self:
        var items = self.items.copy()
        if i >= 0 and i < len(items):
            _ = items.pop(i)
        return NodeChildrenView(items)
