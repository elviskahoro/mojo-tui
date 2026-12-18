"""tui.bubbles.tree: collapsible tree model (spec 03 CMP-TREE).

Upstream: charm.land/bubbles/v2 tree/tree.go, read for behaviour only.
Nodes live in an arena owned by the model (CMP-TREE-023); `NodeIdx` is an
index. Rendering uses the default lipgloss enumerator and indenter unless a node
carries its own: custom enumerators, indenters and per-child style funcs are
data (`Enumerator`, `Indenter`, `TreeStyleFn` from `tui.style.tree`, see
docs/decisions/w0-3-stored-callbacks.md) because Mojo 1.2 cannot store
functions in a struct. Styles are plain `Style`s (`TreeStyles`).
"""

from std.collections import List

from tui.bubbles.help import Help as HelpModel, KeyMap
from tui.bubbles.key import Binding
from tui.bubbles.viewport import Viewport
from tui.style import (
    Style,
    color,
    height as cell_height,
    join_vertical,
    light_dark,
    width as cell_width,
)
from tui.style.style import LEFT
from tui.style.tree import (
    Enumerator,
    Indenter,
    TreeStyleFn,
    TREE_ENUM_DEFAULT,
    TREE_INDENT_DEFAULT,
    TREE_STYLE_EMPTY,
)

comptime NodeIdx = Int  # raw arena index used by the model's index API


comptime ENUM_DEFAULT = 0
comptime ENUM_ROUNDED = 1
comptime INDENT_DEFAULT = 0
comptime INDENT_TWO_SPACES = 1


struct _Node(Copyable, Movable):
    var value: String
    var children: List[Int]
    var is_parent_kind: Bool  # created via Root/NewNode
    var open: Bool
    var y_offset: Int
    var line_offset: Int
    # Per-node overrides for this node's children (CMP-TREE-007).
    var has_enum: Bool
    var enum_: Enumerator
    var has_indent: Bool
    var indent_: Indenter
    var has_enum_style: Bool
    var enum_style: TreeStyleFn
    var has_indent_style: Bool
    var indent_style: TreeStyleFn
    var has_item_style: Bool
    var item_style: TreeStyleFn

    def __init__(out self, value: String, parent_kind: Bool):
        self.value = value
        self.children = List[Int]()
        self.is_parent_kind = parent_kind
        self.open = True
        self.y_offset = 0
        self.line_offset = 0
        self.has_enum = False
        self.enum_ = Enumerator(TREE_ENUM_DEFAULT)
        self.has_indent = False
        self.indent_ = Indenter(TREE_INDENT_DEFAULT)
        self.has_enum_style = False
        self.enum_style = TreeStyleFn(TREE_STYLE_EMPTY)
        self.has_indent_style = False
        self.indent_style = TreeStyleFn(TREE_STYLE_EMPTY)
        self.has_item_style = False
        self.item_style = TreeStyleFn(TREE_STYLE_EMPTY)


struct NodeRef(Copyable, Movable):
    """A thin handle to a node in a `TreeBuilder` arena (CMP-TREE-023)."""

    var id: Int

    def __init__(out self, id: Int):
        self.id = id


struct TreeBuilder(Movable):
    """Arena builder for a `Tree` (CMP-TREE-023): `root`, `child`, `children`
    return `NodeRef`s; hand the builder to `Tree(builder^, w, h)`."""

    var _nodes: List[_Node]

    def __init__(out self):
        self._nodes = List[_Node]()
        self._nodes.append(_Node("<nil>", True))

    def root(mut self, value: String) -> NodeRef:
        """Set the root's value and return its ref."""
        self._nodes[0].value = value
        return NodeRef(0)

    def child(
        mut self, parent: NodeRef, value: String, is_parent: Bool = False
    ) -> NodeRef:
        """Append one child (a root-kind node if `is_parent`)."""
        self._nodes.append(_Node(value, is_parent))
        var idx = len(self._nodes) - 1
        self._nodes[parent.id].children.append(idx)
        return NodeRef(idx)

    def children(mut self, parent: NodeRef, values: List[String]):
        """Append plain leaf children in order."""
        for v in values:
            _ = self.child(parent, v)

    def value_of(self, n: NodeRef) -> String:
        return self._nodes[n.id].value

    def size(self) -> Int:
        return len(self._nodes)


struct TreeStyles(Copyable, Movable):
    """CMP-TREE-005/011 style set; every field defaults to an empty style."""

    var node: Style
    var selected_node: Style
    var root_node: Style
    var parent_node: Style
    var cursor: Style
    var enumerator: Style
    var selected_enumerator: Style
    var indenter: Style
    var open_indicator: Style
    var help: Style

    def __init__(out self):
        self.node = Style()
        self.selected_node = Style()
        self.root_node = Style()
        self.parent_node = Style()
        self.cursor = Style().padding_right(1)
        self.enumerator = Style()
        self.selected_enumerator = Style()
        self.indenter = Style()
        self.open_indicator = Style()
        self.help = Style().padding_top(1)

    @staticmethod
    def default_styles(is_dark: Bool = True) raises -> TreeStyles:
        """CMP-TREE-010 `DefaultStyles(isDark)`: bubbles tree/styles.go."""
        var ld = light_dark(is_dark)
        var very_subdued = ld(color("#DDDADA"), color("#3C3C3C"))
        var subdued = ld(color("#9B9B9B"), color("#5C5C5C"))
        var s = TreeStyles()
        s.node = Style().foreground(ld(color("#9B9B9B"), color("#B0B0B0")))
        s.selected_node = Style().foreground(ld(color("249"), color("212"))).bold(True)
        s.root_node = Style().foreground(color("#EE6FF8"))
        s.parent_node = Style().foreground(ld(color("90"), color("99")))
        s.cursor = (
            Style()
            .padding_right(1)
            .foreground(ld(color("249"), color("212")))
            .bold(True)
        )
        s.enumerator = Style().foreground(very_subdued)
        s.selected_enumerator = Style().foreground(very_subdued)
        s.indenter = Style().foreground(very_subdued)
        s.open_indicator = Style().foreground(subdued)
        return s^


def _styled(st: Style, text: String) raises -> String:
    if text == "":
        return ""
    return st.copy().render(text)


def _split(s: String) -> List[String]:
    var out = List[String]()
    for p in s.split("\n"):
        out.append(String(p))
    return out^


def _binding(keys: String, hk: String, hd: String) -> Binding:
    var ks = List[String]()
    for k in keys.split(","):
        ks.append(String(k))
    return Binding(ks, hk, hd)


struct Tree(KeyMap, Movable):
    var _nodes: List[_Node]
    var _y: Int  # selected pre-order index (CMP-TREE-005)
    var _w: Int
    var _h: Int
    var enumerator: Int
    var indenter: Int
    var open_character: String
    var closed_character: String
    var cursor_character: String
    var scroll_off: Int
    var show_help: Bool
    var help: HelpModel
    var additional_short_keys: List[Binding]
    var additional_full_keys: List[Binding]
    var viewport: Viewport
    var styles: TreeStyles

    def __init__(out self, width: Int, height: Int) raises:
        """A model with an empty `NewNode()` root (renders `<nil>`)."""
        self._nodes = List[_Node]()
        self._nodes.append(_Node("<nil>", True))
        self._y = 0
        self._w = width
        self._h = height
        self.enumerator = ENUM_DEFAULT
        self.indenter = INDENT_DEFAULT
        self.open_character = "▼"
        self.closed_character = "▶"
        self.cursor_character = "→"
        self.scroll_off = 5
        self.show_help = True
        self.help = HelpModel()
        self.help.set_width(width)  # CMP-TREE-020: help truncates at the width
        self.additional_short_keys = List[Binding]()
        self.additional_full_keys = List[Binding]()
        self.viewport = Viewport(width, height)
        self.styles = TreeStyles.default_styles()
        self._relayout()

    def __init__(out self, var builder: TreeBuilder, width: Int, height: Int) raises:
        """A model over a `TreeBuilder` arena (CMP-TREE-023); the index API
        (`add_parent`, `add_leaf`, ...) keeps working on it."""
        var nodes = builder._nodes.copy()
        self = Self(width, height)
        self._nodes = nodes^
        self._relayout()

    # -- building (CMP-TREE-001, 002) -------------------------------------------

    def set_root(mut self, value: String) raises:
        self._nodes[0].value = value
        self._relayout()

    def add_parent(mut self, parent: NodeIdx, value: String) raises -> NodeIdx:
        """A root-kind child (`tree.Root(v)` passed to `Child`)."""
        self._nodes.append(_Node(value, True))
        var idx = len(self._nodes) - 1
        self._nodes[parent].children.append(idx)
        self._relayout()
        return idx

    def add_leaf(mut self, parent: NodeIdx, value: String) raises -> NodeIdx:
        """A plain value child, wrapped in a leaf node."""
        self._nodes.append(_Node(value, False))
        var idx = len(self._nodes) - 1
        self._nodes[parent].children.append(idx)
        self._relayout()
        return idx

    def close(mut self, n: NodeIdx) raises:
        self._nodes[n].open = False
        self._relayout()

    def open_node(mut self, n: NodeIdx) raises:
        self._nodes[n].open = True
        self._relayout()

    # -- layout / rendering (CMP-TREE-004, 012, 017) ---------------------------------

    def _indicator(self, n: Int) -> String:
        var ch = self.open_character
        if not self._nodes[n].open:
            ch = self.closed_character
        if ch != "":
            return ch + " "
        return ""

    def _label_text(self, n: Int) -> String:
        return self._nodes[n].value

    def size(self) -> Int:
        return self._count(0)

    def _count(self, n: Int) -> Int:
        var total = 1
        if self._nodes[n].open:
            for c in self._nodes[n].children:
                total += self._count(c)
        return total

    def _walk(
        mut self,
        n: Int,
        prefix: String,
        enum_text: String,
        enum_style: Style,
        enum_forced: Bool,
        ind: String,
        ind_style: Style,
        item_override: Optional[Style],
        tree_w: Int,
        mut lines: List[String],
        mut y: Int,
    ) raises:
        var label = _split(self._label_text(n))
        var is_sel = y == self._y
        var st = self.styles.node.copy()
        if y == 0:
            st = self.styles.root_node.copy()
            if is_sel:
                st = st.inherit(self.styles.selected_node)
        elif is_sel:
            st = self.styles.selected_node.copy()
        elif self._nodes[n].is_parent_kind:
            st = self.styles.parent_node.copy()
        if item_override:
            st = item_override.value().copy()
        var estyle = enum_style.copy()
        if is_sel and not enum_forced:
            estyle = self.styles.selected_enumerator.copy()
        self._nodes[n].y_offset = y
        self._nodes[n].line_offset = len(lines)
        y += 1
        for i in range(len(label)):
            var head = prefix
            var ind_piece = _styled(ind_style, ind)
            if i == 0:
                head += _styled(estyle, enum_text)
            else:
                head += ind_piece
            var text = ""
            if i == 0 and self._nodes[n].is_parent_kind and self._indicator(n) != "":
                text = self.styles.open_indicator.copy().render(self._indicator(n))
            text += st.copy().render(label[i])
            var row_w = cell_width(head) + cell_width(text)
            var fill = tree_w - row_w
            var spaces = String()
            for _ in range(fill):
                spaces += " "
            if y - 1 == 0 and i == 0:
                # The root's padding lives inside its own style.
                text += st.copy().render(spaces) if fill > 0 else ""
                lines.append(head + st.copy().render(text))
            else:
                var body = st.copy().render(text)
                if fill > 0:
                    body += st.copy().render(spaces)
                lines.append(head + body)
        if not self._nodes[n].open:
            return
        var kids = self._nodes[n].children.copy()
        var cfg = self._nodes[n].has_enum
        var count = len(kids)
        for i in range(count):
            var kid = kids[i]
            var e = self._nodes[n].enum_.copy() if cfg else Enumerator(
                TREE_ENUM_DEFAULT
            )
            var di = (
                self._nodes[n]
                .indent_.copy() if self._nodes[n]
                .has_indent else Indenter(TREE_INDENT_DEFAULT)
            )
            var es = self.styles.enumerator.copy()
            if self._nodes[n].has_enum_style:
                es = self._nodes[n].enum_style.style_for(i)
            var isty = self.styles.indenter.copy()
            if self._nodes[n].has_indent_style:
                isty = self._nodes[n].indent_style.style_for(i)
            var ov = Optional[Style]()
            if self._nodes[n].has_item_style:
                ov = Optional[Style](self._nodes[n].item_style.style_for(i))
            var child_prefix = prefix + _styled(ind_style, ind)
            self._walk(
                kid,
                child_prefix,
                e.enumerate(count, i, self._nodes[kid].value),
                es,
                self._nodes[n].has_enum_style,
                di.indent(count, i),
                isty,
                ov,
                tree_w,
                lines,
                y,
            )

    def _relayout(mut self) raises:
        if self._y > self.size() - 1:
            self._y = self.size() - 1
        if self._y < 0:
            self._y = 0
        var cursor_w = (
            cell_width(
                self.styles.cursor.copy().render(self.cursor_character)
            ) if self.cursor_character
            != "" else 0
        )
        var tree_w = self._w - cursor_w
        if tree_w < 0:
            tree_w = 0
        var lines = List[String]()
        var y = 0
        self._walk(
            0,
            "",
            "",
            Style(),
            True,
            "",
            Style(),
            Optional[Style](),
            tree_w,
            lines,
            y,
        )
        var sel_line = self._line_of(self._y)
        var cursor_col = List[String]()
        var blank = String()
        if cursor_w > 0:
            var spaces = String()
            for _ in range(cell_width(self.cursor_character)):
                spaces += " "
            blank = self.styles.cursor.copy().render(spaces)
        for i in range(len(lines)):
            if cursor_w > 0 and i == sel_line:
                cursor_col.append(
                    self.styles.cursor.copy().render(self.cursor_character)
                )
            else:
                cursor_col.append(blank)
        var body = String()
        for i in range(len(lines)):
            var row = lines[i]
            while cell_width(row) < tree_w:
                row += " "
            body += (
                ("\n" if i > 0 else "") + (cursor_col[i] if cursor_w > 0 else "") + row
            )
        self.viewport.set_width(self._w)
        var vh = self._h - self._help_height()
        self.viewport.set_height(vh)
        self.viewport.set_content(body)
        self._follow_cursor()

    def _line_of(self, y: Int) -> Int:
        if y < 0 or y >= self.size():
            return 0
        return self._nodes[self.node_at(y)].line_offset

    def value_of(self, n: NodeIdx) -> String:
        return self._nodes[n].value

    def line_offset_of(self, n: NodeIdx) -> Int:
        return self._nodes[n].line_offset

    def node_at(self, y: Int) -> NodeIdx:
        var order = List[Int]()
        self._preorder(0, order)
        return order[y]

    def _preorder(self, n: Int, mut out: List[Int]):
        out.append(n)
        if self._nodes[n].open:
            for c in self._nodes[n].children:
                self._preorder(c, out)

    def _help_height(self) -> Int:
        if not self.show_help:
            return 0
        try:
            return cell_height(self._help_block())
        except:
            return 0

    def set_additional_short_help_keys(mut self, var keys: List[Binding]):
        """CMP-TREE-021: shown after Toggle in the short help (CMP-TREE-020)."""
        self.additional_short_keys = keys^

    def set_additional_full_help_keys(mut self, var keys: List[Binding]):
        """CMP-TREE-021: an extra group before CloseFullHelp (CMP-TREE-020)."""
        self.additional_full_keys = keys^

    def short_help(self) -> List[Binding]:
        return self._short_keys()

    def full_help(self) -> List[List[Binding]]:
        return self._full_keys()

    def _short_keys(self) -> List[Binding]:
        var out = List[Binding]()
        out.append(_binding("down,j,ctrl+n", "↓/j", "down"))
        out.append(_binding("up,k,ctrl+p", "↑/k", "up"))
        out.append(_binding("enter", "⏎", "toggle"))
        for b in self.additional_short_keys:
            out.append(b.copy())
        out.append(_binding("?", "?", "more"))
        return out^

    def _full_keys(self) -> List[List[Binding]]:
        var g1 = List[Binding]()
        g1.append(_binding("down,j,ctrl+n", "↓/j", "down"))
        g1.append(_binding("up,k,ctrl+p", "↑/k", "up"))
        g1.append(_binding("l,right", "→/l", "open"))
        g1.append(_binding("h,left", "←/h", "close"))
        g1.append(_binding("enter", "⏎", "toggle"))
        var g2 = List[Binding]()
        g2.append(_binding("pgdown, ,f", "f/pgdn", "page down"))
        g2.append(_binding("pgup,b", "b/pgup", "page up"))
        g2.append(_binding("d,ctrl+d", "d", "½ page down"))
        g2.append(_binding("u,ctrl+u", "u", "½ page up"))
        var g3 = List[Binding]()
        g3.append(_binding("g,home", "g", "top"))
        g3.append(_binding("G,shift+g,end", "G", "bottom"))
        var g4 = List[Binding]()
        g4.append(_binding("?", "?", "close help"))
        var out = List[List[Binding]]()
        out.append(g1^)
        out.append(g2^)
        out.append(g3^)
        if len(self.additional_full_keys) > 0:
            var extra = List[Binding]()
            for b in self.additional_full_keys:
                extra.append(b.copy())
            out.append(extra^)
        out.append(g4^)
        return out^

    def _help_block(self) raises -> String:
        var text = self.help.view(self._short_keys(), self._full_keys())
        return self.styles.help.copy().render(text)

    # -- navigation (CMP-TREE-013 .. CMP-TREE-016) ------------------------------------------

    def y_offset(self) -> Int:
        return self._y

    def set_y_offset(mut self, n: Int) raises:
        var m = self.size() - 1
        self._y = 0 if n < 0 else (m if n > m else n)
        self._relayout()

    def _follow_cursor(mut self):
        """CMP-TREE-014: keep the selected line `scroll_off` (capped at half
        the viewport) from the edges."""
        var vh = self.viewport.height()
        var off = self.scroll_off
        if off > vh // 2:
            off = vh // 2
        var line = self._line_of(self._y)
        var top = self.viewport.y_offset
        if line < top + off:
            self.viewport.set_y_offset(line - off)
        elif line > top + vh - 1 - off:
            self.viewport.set_y_offset(line - (vh - 1 - off))

    def move(mut self, n: Int) raises:
        self.set_y_offset(self._y + n)

    def update_key(mut self, key: String) raises:
        if key == "down" or key == "j" or key == "ctrl+n":
            self.move(1)
        elif key == "up" or key == "k" or key == "ctrl+p":
            self.move(-1)
        elif key == "pgdown" or key == " " or key == "f":
            self.move(self.viewport.height())
        elif key == "pgup" or key == "b":
            self.move(-self.viewport.height())
        elif key == "d" or key == "ctrl+d":
            self.move(self.viewport.height() // 2)
        elif key == "u" or key == "ctrl+u":
            self.move(-(self.viewport.height() // 2))
        elif key == "g" or key == "home":
            self.set_y_offset(0)
        elif key == "G" or key == "shift+g" or key == "end":
            self.set_y_offset(self.size() - 1)
        elif key == "enter":
            var n = self.node_at(self._y)
            self._nodes[n].open = not self._nodes[n].open
            self._relayout()
        elif key == "l" or key == "right":
            var n = self.node_at(self._y)
            self._nodes[n].open = True
            self._relayout()
        elif key == "h" or key == "left":
            var n = self.node_at(self._y)
            self._nodes[n].open = False
            self._relayout()
        elif key == "?":
            # Upstream only flips ShowAll: the viewport keeps the height it
            # was sized with, so the view grows by the extra help rows.
            self.help.show_all = not self.help.show_all

    def set_styles(mut self, var styles: TreeStyles) raises:
        """CMP-TREE-011: install an explicit style set and re-render."""
        self.styles = styles^
        self._relayout()

    def set_node_enumerator(mut self, n: NodeIdx, var e: Enumerator) raises:
        """CMP-TREE-007: enumerator for the children of `n`."""
        self._nodes[n].has_enum = True
        self._nodes[n].enum_ = e^
        self._relayout()

    def set_node_indenter(mut self, n: NodeIdx, var i: Indenter) raises:
        """CMP-TREE-007: indenter for the children of `n`."""
        self._nodes[n].has_indent = True
        self._nodes[n].indent_ = i^
        self._relayout()

    def set_node_enumerator_style(mut self, n: NodeIdx, var f: TreeStyleFn) raises:
        """CMP-TREE-007: per-child enumerator style func for `n`'s children."""
        self._nodes[n].has_enum_style = True
        self._nodes[n].enum_style = f^
        self._relayout()

    def set_node_indenter_style(mut self, n: NodeIdx, var f: TreeStyleFn) raises:
        """CMP-TREE-007: per-child indenter style func for `n`'s children."""
        self._nodes[n].has_indent_style = True
        self._nodes[n].indent_style = f^
        self._relayout()

    def set_node_item_style(mut self, n: NodeIdx, var f: TreeStyleFn) raises:
        """CMP-TREE-007: per-child item style func for `n`'s children."""
        self._nodes[n].has_item_style = True
        self._nodes[n].item_style = f^
        self._relayout()

    def set_enumerator(mut self, kind: Int):
        """CMP-TREE-007/021 as data (docs/decisions/w0-3-stored-callbacks.md).
        Upstream's `Model.Enumerator` does not change the rendered nodes (the
        `rounded_enumerator_custom_indenter` golden is identical to the
        default render), so the kind is stored and rendering is unchanged."""
        self.enumerator = kind

    def set_indenter(mut self, kind: Int):
        """See `set_enumerator`."""
        self.indenter = kind

    def set_show_help(mut self, v: Bool) raises:
        self.show_help = v
        self._relayout()

    def view(self) raises -> String:
        var vp = self.viewport.view()
        if self.show_help:
            return join_vertical(LEFT, vp, self._help_block())
        return vp
