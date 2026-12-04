"""tui.bubbles.viewport: scrollable viewport model (spec 03 CMP-VP).

Upstream: charm.land/bubbles/v2 viewport/viewport.go, read for behaviour only.

Covered here: construction and sizing, content, line accounting (with soft
wrap), visible lines (cut, soft wrap, fill height), scrolling, percents, key
and mouse-wheel handling and `view`. Not covered yet: gutter and per-line
style functions (Mojo 1.2 cannot store functions in a struct), highlights
(CMP-VP-032..037) and `ensure_visible` with highlights.
"""

from std.collections import List

from tui.style import Style, width as cell_width
from tui.style.text import _cut
from tui.term.width import WidthTables

comptime DEFAULT_WHEEL_DELTA = 3
comptime DEFAULT_HORIZONTAL_STEP = 6


def _split_lines(s: String) -> List[String]:
    var out = List[String]()
    for part in s.split("\n"):
        out.append(String(part))
    return out^


comptime GUTTER_NONE = 0
comptime GUTTER_NUMBERED = 1


struct GutterFunc(Copyable, Movable):
    """CMP-VP-020 as data (docs/decisions/w0-3-stored-callbacks.md): either no
    gutter or numbered lines (`%<w>d<sep>`), a marker for soft-wrapped
    continuation rows and a marker for rows past the last line."""

    var kind: Int
    var number_width: Int
    var sep: String
    var soft: String
    var past_end: String

    def __init__(out self):
        self.kind = GUTTER_NONE
        self.number_width = 3
        self.sep = " │ "
        self.soft = "   ┆ "
        self.past_end = "   ~ "

    def eval(self, index: Int, total: Int, soft: Bool) -> String:
        if self.kind == GUTTER_NONE:
            return String()
        if soft:
            return self.soft
        if index >= total:
            return self.past_end
        var n = String(index + 1)
        while n.byte_length() < self.number_width:
            n = " " + n
        return n + self.sep


comptime LS_NONE = 0
comptime LS_ALTERNATING = 1


struct LineStyleFunc(Copyable, Movable):
    """CMP-VP-016 as data: styles chosen by the absolute line index."""

    var kind: Int
    var even: Style
    var odd: Style

    def __init__(out self):
        self.kind = LS_NONE
        self.even = Style()
        self.odd = Style()

    def style_for(self, index: Int) -> Style:
        if index % 2 == 0:
            return self.even.copy()
        return self.odd.copy()


struct Viewport(Movable):
    """One viewport (CMP-VP-001)."""

    var _width: Int
    var _height: Int
    var _lines: List[String]
    var _longest: Int
    var y_offset: Int
    var x_offset: Int
    var soft_wrap: Bool
    var fill_height: Bool
    var mouse_wheel_enabled: Bool
    var mouse_wheel_delta: Int
    var _horizontal_step: Int
    var left_gutter: GutterFunc
    var style_line_func: LineStyleFunc

    def __init__(out self, width: Int = 0, height: Int = 0):
        self._width = width
        self._height = height
        self._lines = List[String]()
        self._longest = 0
        self.y_offset = 0
        self.x_offset = 0
        self.soft_wrap = False
        self.fill_height = False
        self.mouse_wheel_enabled = True
        self.mouse_wheel_delta = DEFAULT_WHEEL_DELTA
        self._horizontal_step = DEFAULT_HORIZONTAL_STEP
        self.left_gutter = GutterFunc()
        self.style_line_func = LineStyleFunc()

    # -- sizing (CMP-VP-004, CMP-VP-005) -----------------------------------

    def width(self) -> Int:
        return self._width

    def height(self) -> Int:
        return self._height

    def set_width(mut self, w: Int):
        self._width = w

    def set_height(mut self, h: Int):
        self._height = h

    def _max_width(self) -> Int:
        """CMP-VP-005: the gutter width comes from the zero-value context, so
        a numbered gutter reserves its past-the-end marker's width."""
        var w = self._width - cell_width(self.left_gutter.eval(0, 0, False))
        return w if w > 0 else 0

    def _max_height(self) -> Int:
        return self._height if self._height > 0 else 0

    # -- content (CMP-VP-006 .. CMP-VP-009) ----------------------------------

    def set_content(mut self, s: String):
        self.set_content_lines(_split_lines(s))

    def set_content_lines(mut self, lines: List[String]):
        """A single empty line means no lines; embedded `\\r\\n` split in
        place (a bare `\\r` is kept, per the goldens)."""
        self._lines = List[String]()
        if len(lines) == 1 and cell_width(lines[0]) == 0:
            pass
        else:
            for line in lines:
                if line.find("\n") >= 0:
                    var norm = String(line).replace("\r\n", "\n")
                    for part in norm.split("\n"):
                        self._lines.append(String(part))
                else:
                    self._lines.append(line)
        self._longest = 0
        for line in self._lines:
            var w = cell_width(line)
            if w > self._longest:
                self._longest = w
        if self.y_offset > self.max_y_offset():
            self.set_y_offset(self.max_y_offset())

    def get_content(self) -> String:
        return "\n".join(self._lines)

    # -- line accounting (CMP-VP-010 .. CMP-VP-014) ----------------------------

    def _line_height(self, line: String) -> Int:
        var mw = self._max_width()
        if mw == 0:
            return 1  # CMP-VP-012 deviation: no division by zero
        var w = cell_width(line)
        var h = (w + mw - 1) // mw
        return h if h > 1 else 1

    def total_line_count(self) -> Int:
        if not self.soft_wrap:
            return len(self._lines)
        var total = 0
        for line in self._lines:
            total += self._line_height(line)
        return total

    def max_y_offset(self) -> Int:
        var m = self.total_line_count() - self._height
        return m if m > 0 else 0

    def max_x_offset(self) -> Int:
        var m = self._longest - self._width
        return m if m > 0 else 0

    def _first_visible(self) -> Tuple[Int, Int]:
        """(first logical line, wrapped-row offset inside it)."""
        if not self.soft_wrap:
            var i = self.y_offset
            if i > len(self._lines):
                i = len(self._lines)
            return Tuple(i, 0)
        var rows = 0
        for i in range(len(self._lines)):
            var h = self._line_height(self._lines[i])
            if rows + h > self.y_offset:
                return Tuple(i, self.y_offset - rows)
            rows += h
        return Tuple(len(self._lines), 0)

    # -- visible lines (CMP-VP-015 .. CMP-VP-019) --------------------------------

    def _gutter(self, lines: List[String], total: Int, ridx: Int) -> List[String]:
        if self.left_gutter.kind == GUTTER_NONE:
            return lines.copy()
        var out = List[String]()
        for i in range(len(lines)):
            out.append(self.left_gutter.eval(i + ridx, total, False) + lines[i])
        return out^

    def visible_lines(self) raises -> List[String]:
        var mh = self._max_height()
        var mw = self._max_width()
        if mh == 0 or mw == 0:
            return List[String]()
        var total = self.total_line_count()
        var first = self._first_visible()
        var ridx = first[0]
        var voffset = first[1]
        var lines = List[String]()
        if total > 0:
            var end = ridx + mh
            if end > len(self._lines):
                end = len(self._lines)
            if end < ridx:
                end = ridx
            for i in range(ridx, end):
                var line = self._lines[i]
                if self.style_line_func.kind != LS_NONE:
                    line = self.style_line_func.style_for(i).render(line)
                lines.append(line)
        if self.fill_height:
            while len(lines) < mh:
                lines.append(String())
        if self.x_offset == 0 and self._longest <= mw:
            return self._gutter(lines, total, ridx)
        var t = WidthTables()
        if self.soft_wrap:
            var wrapped = List[String]()
            for i in range(len(lines)):
                var line = lines[i]
                var lw = cell_width(line)
                if lw <= mw:
                    wrapped.append(self.left_gutter.eval(i + ridx, total, False) + line)
                    continue
                var idx = 0
                while lw > idx:
                    var piece = _cut(t, line, idx, mw + idx)
                    wrapped.append(
                        self.left_gutter.eval(i + ridx, total, idx > 0) + piece
                    )
                    idx += mw
            var stop = voffset + mh
            if stop > len(wrapped):
                stop = len(wrapped)
            var out = List[String]()
            for i in range(voffset, stop):
                out.append(wrapped[i])
            return out^
        var cut = List[String]()
        for line in lines:
            cut.append(_cut(t, line, self.x_offset, self.x_offset + mw))
        return self._gutter(cut, total, ridx)

    def visible_line_count(self) raises -> Int:
        return len(self.visible_lines())

    # -- scrolling (CMP-VP-021 .. CMP-VP-026) -------------------------------------

    def set_y_offset(mut self, n: Int):
        var m = self.max_y_offset()
        self.y_offset = 0 if n < 0 else (m if n > m else n)

    def at_top(self) -> Bool:
        return self.y_offset <= 0

    def at_bottom(self) -> Bool:
        return self.y_offset >= self.max_y_offset()

    def past_bottom(self) -> Bool:
        return self.y_offset > self.max_y_offset()

    def scroll_down(mut self, n: Int):
        if self.at_bottom() or n == 0 or len(self._lines) == 0:
            return
        self.set_y_offset(self.y_offset + n)

    def scroll_up(mut self, n: Int):
        if self.at_top() or n == 0 or len(self._lines) == 0:
            return
        self.set_y_offset(self.y_offset - n)

    def page_down(mut self):
        if not self.at_bottom():
            self.scroll_down(self._height)

    def page_up(mut self):
        if not self.at_top():
            self.scroll_up(self._height)

    def half_page_down(mut self):
        if not self.at_bottom():
            self.scroll_down(self._height // 2)

    def half_page_up(mut self):
        if not self.at_top():
            self.scroll_up(self._height // 2)

    def goto_top(mut self) raises -> List[String]:
        if self.at_top():
            return List[String]()
        self.set_y_offset(0)
        return self.visible_lines()

    def goto_bottom(mut self) raises -> List[String]:
        self.set_y_offset(self.max_y_offset())
        return self.visible_lines()

    def set_x_offset(mut self, n: Int):
        if self.soft_wrap:
            return
        var m = self.max_x_offset()
        self.x_offset = 0 if n < 0 else (m if n > m else n)

    def scroll_left(mut self, n: Int):
        self.set_x_offset(self.x_offset - n)

    def scroll_right(mut self, n: Int):
        self.set_x_offset(self.x_offset + n)

    def set_horizontal_step(mut self, n: Int):
        self._horizontal_step = n if n > 0 else 0

    def horizontal_step(self) -> Int:
        return self._horizontal_step

    def scroll_percent(self) -> Float64:
        var total = self.total_line_count()
        if self._height >= total:
            return 1.0
        var v = Float64(self.y_offset) / Float64(total - self._height)
        return 0.0 if v < 0.0 else (1.0 if v > 1.0 else v)

    def horizontal_scroll_percent(self) -> Float64:
        if self.x_offset >= self._longest - self._width:
            return 1.0
        var v = Float64(self.x_offset) / Float64(self._longest - self._width)
        return 0.0 if v < 0.0 else (1.0 if v > 1.0 else v)

    # -- input (CMP-VP-003, CMP-VP-028, CMP-VP-029) ---------------------------------

    def update_key(mut self, key: String):
        """Default key map, in upstream's order."""
        if key == "pgdown" or key == "space" or key == "f":
            self.page_down()
        elif key == "pgup" or key == "b":
            self.page_up()
        elif key == "d" or key == "ctrl+d":
            self.half_page_down()
        elif key == "u" or key == "ctrl+u":
            self.half_page_up()
        elif key == "down" or key == "j":
            self.scroll_down(1)
        elif key == "up" or key == "k":
            self.scroll_up(1)
        elif key == "left" or key == "h":
            self.scroll_left(self._horizontal_step)
        elif key == "right" or key == "l":
            self.scroll_right(self._horizontal_step)

    def update_wheel(mut self, button: String, shift: Bool = False):
        """`down`, `up`, `left`, `right` wheel buttons (CMP-VP-029)."""
        if not self.mouse_wheel_enabled:
            return
        if button == "down":
            if shift:
                self.scroll_right(self._horizontal_step)
            else:
                self.scroll_down(self.mouse_wheel_delta)
        elif button == "up":
            if shift:
                self.scroll_left(self._horizontal_step)
            else:
                self.scroll_up(self.mouse_wheel_delta)
        elif button == "left":
            self.scroll_left(self._horizontal_step)
        elif button == "right":
            self.scroll_right(self._horizontal_step)

    # -- view (CMP-VP-030) -------------------------------------------------------------

    def view(self) raises -> String:
        if self._width == 0 or self._height == 0:
            return String()
        var body = "\n".join(self.visible_lines())
        return Style().width(self._width).height(self._height).render(body)
