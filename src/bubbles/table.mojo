"""tui.bubbles.table: scrollable table model (spec 03 CMP-TBL).

Upstream: charm.land/bubbles/v2 table/table.go, read for behaviour only.
Options are plain setters applied in call order (`set_columns` before
`set_height`, as CMP-TBL-006 requires). The message-type `Update` wiring are not part of this slice; `update_key`
takes the key string.
"""

from std.collections import List

from tui.bubbles.help import Help as HelpModel, KeyMap
from tui.bubbles.key import Binding
from tui.bubbles.viewport import Viewport
from tui.style import (
    Style,
    color,
    height as cell_height,
    join_horizontal,
    join_vertical,
    truncate,
)
from tui.style.style import LEFT, TOP


@fieldwise_init
struct Column(Copyable, Movable):
    var title: String
    var width: Int


struct Styles(Copyable, Movable):
    """CMP-TBL-004."""

    var header: Style
    var cell: Style
    var selected: Style

    def __init__(out self) raises:
        self.header = Style().bold(True).padding(0, 1)
        self.cell = Style().padding(0, 1)
        self.selected = Style().bold(True).foreground(color("212"))


def _clamp(v: Int, low: Int, high: Int) -> Int:
    """Non-swapping clamp: `min(max(v, low), high)` (CMP-TBL-011)."""
    var x = v if v > low else low
    return x if x < high else high


def _kb(keys: String, hk: String, hd: String) -> Binding:
    var ks = List[String]()
    for k in keys.split(","):
        ks.append(String(k))
    return Binding(ks, hk, hd)


struct Table(KeyMap, Movable):
    var _cols: List[Column]
    var _rows: List[List[String]]
    var _cursor: Int
    var _focus: Bool
    var styles: Styles
    var viewport: Viewport
    var help: HelpModel
    var _start: Int
    var _end: Int

    def __init__(out self) raises:
        """CMP-TBL-001."""
        self._cols = List[Column]()
        self._rows = List[List[String]]()
        self._cursor = 0
        self._focus = False
        self.styles = Styles()
        self.viewport = Viewport(0, 20)
        self.help = HelpModel()
        self._start = 0
        self._end = 0
        self.update_viewport()

    def short_help(self) -> List[Binding]:
        """CMP-TBL-003 / CMP-HLP-010: [LineUp, LineDown]."""
        var out = List[Binding]()
        out.append(_kb("up,k", "↑/k", "up"))
        out.append(_kb("down,j", "↓/j", "down"))
        return out^

    def full_help(self) -> List[List[Binding]]:
        """CMP-TBL-003 / CMP-HLP-010."""
        var a = List[Binding]()
        a.append(_kb("up,k", "↑/k", "up"))
        a.append(_kb("down,j", "↓/j", "down"))
        a.append(_kb("home,g", "g/home", "go to start"))
        a.append(_kb("end,G", "G/end", "go to end"))
        var b = List[Binding]()
        b.append(_kb("b,pgup", "b/pgup", "page up"))
        b.append(_kb("f,pgdown,space", "f/pgdn", "page down"))
        b.append(_kb("u,ctrl+u", "u", "½ page up"))
        b.append(_kb("d,ctrl+d", "d", "½ page down"))
        var out = List[List[Binding]]()
        out.append(a^)
        out.append(b^)
        return out^

    def help_view(self) raises -> String:
        """CMP-TBL-003: `HelpView()` is `Help.View(KeyMap)`."""
        return self.help.view_keymap(self)

    # -- options / accessors (CMP-TBL-005, 006, 011) -------------------------

    def set_columns(mut self, cols: List[Column]) raises:
        self._cols = cols.copy()
        self.update_viewport()

    def set_rows(mut self, rows: List[List[String]]) raises:
        self._rows = rows.copy()
        self._cursor = _clamp(self._cursor, 0, len(self._rows) - 1)
        self.update_viewport()

    def set_width(mut self, w: Int) raises:
        self.viewport.set_width(w)
        self.update_viewport()

    def width(self) -> Int:
        return self.viewport.width()

    def height(self) -> Int:
        return self.viewport.height()

    def set_height(mut self, h: Int) raises:
        """CMP-TBL-006: an empty header view still has height 1."""
        self.viewport.set_height(h - cell_height(self._headers_view()))
        self.update_viewport()

    def set_styles(mut self, var s: Styles) raises:
        """CMP-TBL-018."""
        self.styles = s^
        self.update_viewport()

    def cursor(self) -> Int:
        return self._cursor

    def set_cursor(mut self, n: Int) raises:
        self._cursor = _clamp(n, 0, len(self._rows) - 1)
        self.update_viewport()

    def selected_row(self) -> List[String]:
        if self._cursor < 0 or self._cursor >= len(self._rows):
            return List[String]()
        return self._rows[self._cursor].copy()

    def focused(self) -> Bool:
        return self._focus

    def focus(mut self) raises:
        """CMP-TBL-008."""
        self._focus = True
        self.update_viewport()

    def blur(mut self) raises:
        self._focus = False
        self.update_viewport()

    def from_values(mut self, value: String, sep: String) raises:
        """CMP-TBL-013."""
        var rows = List[List[String]]()
        for line in value.split("\n"):
            var fields = List[String]()
            for f in String(line).split(sep):
                fields.append(String(f))
            rows.append(fields^)
        self.set_rows(rows)

    # -- navigation (CMP-TBL-007, 012) ---------------------------------------------

    def update_key(mut self, key: String) raises:
        """CMP-TBL-002/007: ignored unless focused."""
        if not self._focus:
            return
        if key == "up" or key == "k":
            self.move_up(1)
        elif key == "down" or key == "j":
            self.move_down(1)
        elif key == "b" or key == "pgup":
            self.move_up(self.viewport.height())
        elif key == "f" or key == "pgdown" or key == "space":
            self.move_down(self.viewport.height())
        elif key == "u" or key == "ctrl+u":
            self.move_up(self.viewport.height() // 2)
        elif key == "d" or key == "ctrl+d":
            self.move_down(self.viewport.height() // 2)
        elif key == "home" or key == "g":
            self.goto_top()
        elif key == "end" or key == "G":
            self.goto_bottom()

    def move_up(mut self, n: Int) raises:
        self._cursor = _clamp(self._cursor - n, 0, len(self._rows) - 1)
        var vh = self.viewport.height()
        if self._start == 0:
            self.viewport.set_y_offset(_clamp(self.viewport.y_offset, 0, self._cursor))
        elif self._start < vh:
            self.viewport.set_y_offset(
                _clamp(self.viewport.y_offset + n, 0, self._cursor)
            )
        elif self.viewport.y_offset >= 1:
            self.viewport.set_y_offset(_clamp(self.viewport.y_offset + n, 1, vh))
        self.update_viewport()

    def move_down(mut self, n: Int) raises:
        self._cursor = _clamp(self._cursor + n, 0, len(self._rows) - 1)
        self.update_viewport()
        var vh = self.viewport.height()
        var yo = self.viewport.y_offset
        if self._end == len(self._rows) and yo > 0:
            self.viewport.set_y_offset(_clamp(yo - n, 1, vh))
        elif self._cursor > (self._end - self._start) // 2 and yo > 0:
            self.viewport.set_y_offset(_clamp(yo - n, 1, self._cursor))
        elif yo > 1:
            pass
        elif self._cursor > yo + vh - 1:
            self.viewport.set_y_offset(_clamp(yo + 1, 0, 1))

    def goto_top(mut self) raises:
        self.move_up(self._cursor)

    def goto_bottom(mut self) raises:
        self.move_down(len(self._rows))

    # -- rendering (CMP-TBL-009, 010, 014, 015) -----------------------------------------

    def update_viewport(mut self) raises:
        """CMP-TBL-010."""
        var vh = self.viewport.height()
        if self._cursor >= 0:
            self._start = _clamp(self._cursor - vh, 0, self._cursor)
        else:
            self._start = 0
        self._end = _clamp(self._cursor + vh, self._cursor, len(self._rows))
        var lines = List[String]()
        for i in range(self._start, self._end):
            lines.append(self._render_row(i))
        var joined = String()
        for i in range(len(lines)):
            if i == 0:
                joined = lines[0]
            else:
                joined = join_vertical(LEFT, joined, lines[i])
        self.viewport.set_content(joined)

    def _headers_view(self) raises -> String:
        var out = String()
        var first = True
        for col in self._cols:
            if col.width <= 0:
                continue
            var cell = (
                Style()
                .width(col.width)
                .max_width(col.width)
                .inline(True)
                .render(truncate(col.title, col.width, "…"))
            )
            var styled = self.styles.header.copy().render(cell)
            if first:
                out = styled
                first = False
            else:
                out = join_horizontal(TOP, out, styled)
        return out

    def _render_row(self, r: Int) raises -> String:
        var out = String()
        var first = True
        for i in range(len(self._cols)):
            if i >= len(self._rows[r]):
                break  # CMP-TBL-016: extra values are ignored upstream-safe
            var col_width = self._cols[i].width
            if col_width <= 0:
                continue
            var cell = (
                Style()
                .width(col_width)
                .max_width(col_width)
                .inline(True)
                .render(truncate(self._rows[r][i], col_width, "…"))
            )
            var styled = self.styles.cell.copy().render(cell)
            if first:
                out = styled
                first = False
            else:
                out = join_horizontal(TOP, out, styled)
        if r == self._cursor:
            return self.styles.selected.copy().render(out)
        return out

    def view(self) raises -> String:
        return self._headers_view() + "\n" + self.viewport.view()
