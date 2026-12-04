"""tui.bubbles.tree: collapsible tree model (spec 03 CMP-TREE).

Upstream: charm.land/bubbles/v2 tree/tree.go, read for behaviour only.
Nodes live in an arena owned by the model (CMP-TREE-023); `NodeRef` is an
index. Rendering uses the default lipgloss enumerator and indenter (custom
enumerators/indenters and per-child style funcs are not ported: Mojo 1.2
cannot store functions in a struct). Styles are plain `Style`s.
"""

from std.collections import List

from tui.bubbles.help import Help as HelpModel
from tui.bubbles.key import Binding
from tui.bubbles.viewport import Viewport
from tui.style import Style, height as cell_height, join_vertical, width as cell_width
from tui.style.style import LEFT

comptime NodeRef = Int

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

    def __init__(out self, value: String, parent_kind: Bool):
        self.value = value
        self.children = List[Int]()
        self.is_parent_kind = parent_kind
        self.open = True
        self.y_offset = 0
        self.line_offset = 0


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


struct Tree(Movable):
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
    var viewport: Viewport
    var help_style: Style
    var cursor_style: Style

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
        self.viewport = Viewport(width, height)
        self.help_style = Style().padding_top(1)
        self.cursor_style = Style().padding_right(1)
        self._relayout()

    # -- building (CMP-TREE-001, 002) -------------------------------------------

    def set_root(mut self, value: String) raises:
        self._nodes[0].value = value
        self._relayout()

    def add_parent(mut self, parent: NodeRef, value: String) raises -> NodeRef:
        """A root-kind child (`tree.Root(v)` passed to `Child`)."""
        self._nodes.append(_Node(value, True))
        var idx = len(self._nodes) - 1
        self._nodes[parent].children.append(idx)
        self._relayout()
        return idx

    def add_leaf(mut self, parent: NodeRef, value: String) raises -> NodeRef:
        """A plain value child, wrapped in a leaf node."""
        self._nodes.append(_Node(value, False))
        var idx = len(self._nodes) - 1
        self._nodes[parent].children.append(idx)
        self._relayout()
        return idx

    def close(mut self, n: NodeRef) raises:
        self._nodes[n].open = False
        self._relayout()

    def open_node(mut self, n: NodeRef) raises:
        self._nodes[n].open = True
        self._relayout()

    # -- layout / rendering (CMP-TREE-004, 012, 017) ---------------------------------

    def _label(self, n: Int) -> String:
        if self._nodes[n].is_parent_kind:
            var ch = self.open_character
            if not self._nodes[n].open:
                ch = self.closed_character
            if ch != "":
                return ch + " " + self._nodes[n].value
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
        enum: String,
        ind: String,
        mut lines: List[String],
        mut y: Int,
    ):
        var label = _split(self._label(n))
        self._nodes[n].y_offset = y
        self._nodes[n].line_offset = len(lines)
        y += 1
        for i in range(len(label)):
            if i == 0:
                lines.append(prefix + enum + label[i])
            else:
                lines.append(prefix + ind + label[i])
        if not self._nodes[n].open:
            return
        var kids = self._nodes[n].children.copy()
        for i in range(len(kids)):
            var last = i == len(kids) - 1
            var child_prefix = prefix + ind
            self._walk(
                kids[i],
                child_prefix,
                "└──" if last else "├──",
                "   " if last else "│  ",
                lines,
                y,
            )

    def _relayout(mut self) raises:
        if self._y > self.size() - 1:
            self._y = self.size() - 1
        if self._y < 0:
            self._y = 0
        var lines = List[String]()
        var y = 0
        self._walk(0, "", "", "", lines, y)
        var cursor_w = (
            cell_width(
                self.cursor_style.copy().render(self.cursor_character)
            ) if self.cursor_character
            != "" else 0
        )
        var tree_w = self._w - cursor_w
        if tree_w < 0:
            tree_w = 0
        var sel_line = self._line_of(self._y)
        var cursor_col = List[String]()
        var blank = String()
        for _ in range(cursor_w):
            blank += " "
        for i in range(len(lines)):
            if cursor_w > 0 and i == sel_line:
                cursor_col.append(
                    self.cursor_style.copy().render(self.cursor_character)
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

    def value_of(self, n: NodeRef) -> String:
        return self._nodes[n].value

    def line_offset_of(self, n: NodeRef) -> Int:
        return self._nodes[n].line_offset

    def node_at(self, y: Int) -> NodeRef:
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

    def _short_keys(self) -> List[Binding]:
        var out = List[Binding]()
        out.append(_binding("down,j,ctrl+n", "↓/j", "down"))
        out.append(_binding("up,k,ctrl+p", "↑/k", "up"))
        out.append(_binding("enter", "⏎", "toggle"))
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
        out.append(g4^)
        return out^

    def _help_block(self) raises -> String:
        var text = self.help.view(self._short_keys(), self._full_keys())
        return self.help_style.copy().render(text)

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
