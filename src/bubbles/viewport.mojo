"""tui.bubbles.viewport: scrollable viewport model (spec 03 CMP-VP).

Upstream: charm.land/bubbles/v2 viewport/viewport.go, read for behaviour only.

Covered here: construction and sizing, content, line accounting (with soft
wrap), visible lines (cut, soft wrap, fill height), scrolling, percents, key
and mouse-wheel handling, `view`, `ensure_visible` and highlights
(CMP-VP-032..037). Gutter and per-line style functions are data (no stored
functions in Mojo 1.2). The frame `Style` (CMP-VP-031) is the `style` field.

CMP-VP-037 (kept upstream limitation, Q11): highlight offsets are BYTE offsets
into the raw `get_content()` while widths are measured on the ANSI-stripped
content, so content that contains ANSI escapes yields wrong columns.
"""

from std.collections import List

from tui.style import Style, width as cell_width
from tui.style.text import _cut, _truncate_left, strip_ansi
from tui.term.width import (
    WidthTables,
    cluster_width,
    next_cluster_len,
    _bytes_of,
)

comptime DEFAULT_WHEEL_DELTA = 3
comptime DEFAULT_HORIZONTAL_STEP = 6


def _split_lines(s: String) -> List[String]:
    var out = List[String]()
    for part in s.split("\n"):
        out.append(String(part))
    return out^


comptime GUTTER_NONE = 0
comptime GUTTER_NUMBERED = 1
comptime GUTTER_FIXED = 2


struct GutterFunc(Copyable, Movable):
    """CMP-VP-020 as data (docs/decisions/w0-3-stored-callbacks.md): either no
    gutter or numbered lines (`%<w>d<sep>`), a marker for soft-wrapped
    continuation rows and a marker for rows past the last line."""

    var kind: Int
    var number_width: Int
    var sep: String
    var soft: String
    var past_end: String
    var fixed: String  # GUTTER_FIXED: the same text on every row

    def __init__(out self):
        self.kind = GUTTER_NONE
        self.fixed = String()
        self.number_width = 3
        self.sep = " │ "
        self.soft = "   ┆ "
        self.past_end = "   ~ "

    def eval(self, index: Int, total: Int, soft: Bool) -> String:
        if self.kind == GUTTER_NONE:
            return String()
        if self.kind == GUTTER_FIXED:
            return self.fixed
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


struct _Highlight(Copyable, Movable):
    """`highlightInfo`: start/end line and the cell range on each line."""

    var line_start: Int
    var line_end: Int
    var lines: List[Int]
    var cols: List[Int]  # start, end pairs parallel to `lines`

    def __init__(out self, line_start: Int):
        self.line_start = line_start
        self.line_end = line_start
        self.lines = List[Int]()
        self.cols = List[Int]()

    def put(mut self, line: Int, start: Int, end: Int):
        for i in range(len(self.lines)):
            if self.lines[i] == line:
                self.cols[2 * i] = start
                self.cols[2 * i + 1] = end
                return
        self.lines.append(line)
        self.cols.append(start)
        self.cols.append(end)

    def find(self, line: Int) -> Int:
        for i in range(len(self.lines)):
            if self.lines[i] == line:
                return i
        return -1

    def coords(self) -> Tuple[Int, Int, Int]:
        for ln in range(self.line_start, self.line_end + 1):
            var i = self.find(ln)
            if i >= 0:
                return Tuple(ln, self.cols[2 * i], self.cols[2 * i + 1])
        return Tuple(self.line_start, 0, 0)


def _parse_matches(
    content: String, matches: List[Tuple[Int, Int]]
) -> List[_Highlight]:
    """CMP-VP-033: byte ranges into `content` to per-line cell ranges."""
    var out = List[_Highlight]()
    if len(matches) == 0:
        return out^
    var raw = _bytes_of(content)
    var buf = _bytes_of(strip_ansi(content))
    var t = WidthTables()
    var line = 0
    var gpos = 0
    var prev_off = 0
    var bpos = 0
    var gi = 0  # byte index in the stripped buffer
    for m in matches:
        var bstart = m[0]
        var bend = m[1]
        var hi = _Highlight(0)
        while bstart > bpos:
            if gi >= len(buf):
                break
            var clen = next_cluster_len(t, buf, gi)
            var w = cluster_width(t, buf, gi, clen, False)
            if bpos < len(raw) and raw[bpos] == 10:
                prev_off = gpos + 1
                line += 1
            gpos += w if w > 1 else 1
            bpos += clen
            gi += clen
        hi.line_start = line
        hi.line_end = line
        var gstart = gpos
        while bend > bpos:
            if gi >= len(buf):
                break
            var clen = next_cluster_len(t, buf, gi)
            var w = cluster_width(t, buf, gi, clen, False)
            if bpos < len(raw) and raw[bpos] == 10:
                var cs = gstart - prev_off
                if cs < 0:
                    cs = 0
                var ce = gpos - prev_off + 1
                if ce < cs:
                    ce = cs
                if ce > cs:
                    hi.put(line, cs, ce)
                    hi.line_end = line
                prev_off = gpos + 1
                line += 1
            gpos += w if w > 1 else 1
            bpos += clen
            gi += clen
        if bpos == bend:
            var cs = gstart - prev_off
            if cs < 0:
                cs = 0
            var ce = gpos - prev_off
            if ce < cs:
                ce = cs
            if ce > cs:
                hi.put(line, cs, ce)
                hi.line_end = line
        out.append(hi^)
    return out^


def _style_cell_ranges(
    s: String, starts: List[Int], ends: List[Int], style: Style
) raises -> String:
    """`lipgloss.StyleRanges` over parallel start/end lists (STY-182)."""
    if len(starts) == 0:
        return s
    var t = WidthTables()
    var buf = String()
    var last = 0
    var stripped = strip_ansi(s)
    for i in range(len(starts)):
        if starts[i] > last:
            buf += _cut(t, s, last, starts[i])
        var piece = _cut(t, stripped, starts[i], ends[i])
        buf += style.render(piece)
        last = ends[i]
    buf += _truncate_left(t, s, last, "")
    return buf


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
    var style: Style
    var highlight_style: Style
    var selected_highlight_style: Style
    var _highlights: List[_Highlight]
    var _hi_idx: Int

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
        self.style = Style()
        self.highlight_style = Style()
        self.selected_highlight_style = Style()
        self._highlights = List[_Highlight]()
        self._hi_idx = -1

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
        var w = (
            self._width
            - self.style.get_horizontal_frame_size()
            - cell_width(self.left_gutter.eval(0, 0, False))
        )
        return w if w > 0 else 0

    def _max_height(self) -> Int:
        var h = self._height - self.style.get_vertical_frame_size()
        return h if h > 0 else 0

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
                if line.find("\n").or_else(-1) >= 0:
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
        self.clear_highlights()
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
        var m = (
            self.total_line_count()
            - self._height
            + self.style.get_vertical_frame_size()
        )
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
            lines = self._highlight_lines(lines, ridx)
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

    def _highlight_lines(self, lines: List[String], offset: Int) raises -> List[String]:
        """CMP-VP-035: HighlightStyle on every range, then the selected one."""
        if len(self._highlights) == 0:
            return lines.copy()
        var out = List[String]()
        for i in range(len(lines)):
            var starts = List[Int]()
            var ends = List[Int]()
            for h in self._highlights:
                var k = h.find(i + offset)
                if k < 0:
                    continue
                if h.cols[2 * k] == 0 and h.cols[2 * k + 1] == 0:
                    continue
                starts.append(h.cols[2 * k])
                ends.append(h.cols[2 * k + 1])
            var line = _style_cell_ranges(lines[i], starts, ends, self.highlight_style)
            if self._hi_idx >= 0:
                var k = self._highlights[self._hi_idx].find(i + offset).or_else(-1)
                if k >= 0:
                    var sh = self._highlights[self._hi_idx].copy()
                    var ss = List[Int]()
                    var se = List[Int]()
                    ss.append(sh.cols[2 * k])
                    se.append(sh.cols[2 * k + 1])
                    line = _style_cell_ranges(
                        line, ss, se, self.selected_highlight_style
                    )
            out.append(line)
        return out^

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

    # -- ensure visible and highlights (CMP-VP-027, CMP-VP-032 .. 036) ----------

    def ensure_visible(mut self, line: Int, colstart: Int, colend: Int):
        if colend <= self._max_width():
            self.set_x_offset(0)
        else:
            self.set_x_offset(colstart - self._horizontal_step)
        if line < self.y_offset or line >= self.y_offset + self._max_height():
            self.set_y_offset(line)

    def set_highlights(mut self, matches: List[Tuple[Int, Int]]):
        """CMP-VP-032: byte ranges `[start, end)` into `get_content()`."""
        if len(matches) == 0 or len(self._lines) == 0:
            return
        self._highlights = _parse_matches(self.get_content(), matches)
        self._hi_idx = -1
        for i in range(len(self._highlights)):
            if self._highlights[i].line_start >= self.y_offset:
                self._hi_idx = i
                break
        self._show_highlight()

    def clear_highlights(mut self):
        self._highlights = List[_Highlight]()
        self._hi_idx = -1

    def _show_highlight(mut self):
        if self._hi_idx == -1:
            return
        var c = self._highlights[self._hi_idx].coords()
        self.ensure_visible(c[0], c[1], c[2])

    def highlight_next(mut self):
        var n = len(self._highlights)
        if n == 0:
            return
        self._hi_idx = (self._hi_idx + 1) % n
        self._show_highlight()

    def highlight_previous(mut self):
        var n = len(self._highlights)
        if n == 0:
            return
        self._hi_idx = (self._hi_idx - 1 + n) % n
        self._show_highlight()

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
        var w = self._width
        var h = self._height
        var sw = self.style.get_width()
        var sh = self.style.get_height()
        if sw != 0 and sw < w:
            w = sw
        if sh != 0 and sh < h:
            h = sh
        if w == 0 or h == 0:
            return String()
        var cw = w - self.style.get_horizontal_frame_size()
        var ch = h - self.style.get_vertical_frame_size()
        var body = "\n".join(self.visible_lines())
        var inner = Style().width(cw).height(ch).render(body)
        return self.style.unset_width().unset_height().render(inner)
