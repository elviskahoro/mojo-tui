"""tui.term.buffer: lines, buffers, render buffers (00 §4.12, task W1.8).

Port of ultraviolet/buffer.go @ a45b7c8: `Line` (wide-cell placement and
overwrite rules), `Buffer` (resize, insert/delete line/cell [area],
fill/clear/clone, area clipping), `RenderBuffer` (per-line touched ranges on
every mutation) and `TrimSpace`. `Rect` mirrors image.Rectangle (min/max
corners). Cells passed as `Optional[Cell]` where Go passes nullable
pointers; `None` writes EmptyCell.

Requirement IDs: TERM-113 (hyperlink rendering), TERM-116..TERM-127
(00 §4.12).
"""

from std.collections import List, Optional

from std.memory import ArcPointer

from tui.term.cell import (
    RESET_STYLE,
    Cell,
    Link,
    Style,
    WidthMethod,
    empty_cell,
)


# ---------------------------------------------------------------------------
# Rect (image.Rectangle)
# ---------------------------------------------------------------------------


@fieldwise_init
struct Rect(Copyable, Movable, ImplicitlyCopyable):
    """A rectangle between min (inclusive) and max (exclusive) corners."""

    var min_x: Int
    var min_y: Int
    var max_x: Int
    var max_y: Int

    def __eq__(self, other: Rect) -> Bool:
        return (
            self.min_x == other.min_x
            and self.min_y == other.min_y
            and self.max_x == other.max_x
            and self.max_y == other.max_y
        )

    def dx(self) -> Int:
        return self.max_x - self.min_x

    def dy(self) -> Int:
        return self.max_y - self.min_y

    def is_empty(self) -> Bool:
        return self.min_x >= self.max_x or self.min_y >= self.max_y

    def in_(self, other: Rect) -> Bool:
        return (
            self.min_x >= other.min_x
            and self.min_y >= other.min_y
            and self.max_x <= other.max_x
            and self.max_y <= other.max_y
        )

    def overlaps(self, other: Rect) -> Bool:
        return (
            self.min_x < other.max_x
            and self.max_x > other.min_x
            and self.min_y < other.max_y
            and self.max_y > other.min_y
        )


def rect(x: Int, y: Int, w: Int, h: Int) -> Rect:
    """Rect(x, y, w, h): min (x, y), max (x+w, y+h)."""
    return Rect(x, y, x + w, y + h)


# ---------------------------------------------------------------------------
# Line (TERM-116..TERM-121)
# ---------------------------------------------------------------------------


struct Line(Copyable, Movable):
    """A row of cells."""

    var cells: List[Cell]

    def __init__(out self, width: Int):
        self.cells = List[Cell](capacity=width)
        var i = 0
        while i < width:
            self.cells.append(empty_cell())
            i += 1

    def __init__(out self):
        self.cells = List[Cell]()

    def width(self) -> Int:
        return len(self.cells)

    def at(self, x: Int) -> Optional[Cell]:
        if x < 0 or x >= len(self.cells):
            return Optional[Cell](None)
        return Optional[Cell](self.cells[x])

    def set(mut self, x: Int, c: Optional[Cell]):
        """TERM-116..TERM-120: wide-cell placement and overwrite rules."""
        var line_width = len(self.cells)
        if x < 0 or x >= line_width:
            return
        var prev = self.at(x)
        if prev != None:
            var pw = prev.value().width
            if pw > 1:
                # Writing to the first wide cell: blank the whole cell,
                # keeping its style (TERM-117).
                var j = 0
                while j < pw and x + j < line_width:
                    self.cells[x + j] = prev.value()
                    self.cells[x + j].content = " "
                    self.cells[x + j].width = 1
                    j += 1
            elif pw == 0:
                # Writing to a wide cell placeholder: blank the owning
                # wide cell (TERM-117).
                var j = 1
                while x - j >= 0:
                    var wide = self.at(x - j)
                    if wide != None:
                        var ww = wide.value().width
                        if ww > 1 and j < ww:
                            var k = 0
                            while k < ww:
                                self.cells[x - j + k] = wide.value()
                                self.cells[x - j + k].content = " "
                                self.cells[x - j + k].width = 1
                                k += 1
                            break
                    j += 1
        if c == None:
            # TERM-118: nil cells are blank empty cells.
            self.cells[x] = empty_cell()
            return
        self.cells[x] = c.value()
        var cw = c.value().width
        if x + cw > line_width:
            # TERM-119: too-wide cell -> styled blanks up to the edge.
            var i = 0
            while i < cw and x + i < line_width:
                self.cells[x + i] = c.value()
                self.cells[x + i].content = " "
                self.cells[x + i].width = 1
                i += 1
            return
        if cw > 1:
            # TERM-120: w-1 zero-width placeholders after the wide cell.
            var j = 1
            while j < cw and x + j < line_width:
                self.cells[x + j] = Cell()
                j += 1

    def string(self) -> String:
        """TERM-121: content, skipping placeholders, trailing spaces trimmed."""
        var buf = String()
        var pending = String()
        for c in self.cells:
            if c.is_zero():
                continue
            if c == empty_cell():
                pending += " "
                continue
            if pending.byte_length() > 0:
                buf += pending
                pending = String()
            buf += c.content
        return buf

    def render(self) -> String:
        """TERM-121: full SGR/OSC 8 rendering, preserving written spaces."""
        var buf = String()
        _render_line(buf, self)
        return buf


def _render_line(mut buf: String, l: Line):
    var pen = Style()
    var link = Link()
    var pending = String()
    for c in l.cells:
        if c.is_zero():
            continue
        if c == empty_cell():
            if not pen.is_zero():
                buf += RESET_STYLE
                pen = Style()
            if not link.is_zero():
                buf += "\x1b]8;;\x07"
                link = Link()
            pending += " "
            continue
        if pending.byte_length() > 0:
            buf += pending
            pending = String()
        if c.style.is_zero() and not pen.is_zero():
            buf += RESET_STYLE
            pen = Style()
        if not (c.style == pen):
            # TERM-111 diff sequence.
            buf += c.style.diff(Optional[Style](pen))
            pen = c.style
        # TERM-113: OSC 8 hyperlinks.
        if not (c.link == link) and link.url.byte_length() > 0:
            buf += "\x1b]8;;\x07"
            link = Link()
        if not (c.link == link):
            buf += "\x1b]8;" + c.link.params + ";" + c.link.url + "\x07"
            link = c.link
        buf += c.content
    if pending.byte_length() > 0:
        buf += pending
    if link.url.byte_length() > 0:
        buf += "\x1b]8;;\x07"
    if not pen.is_zero():
        buf += RESET_STYLE


# ---------------------------------------------------------------------------
# Buffer (TERM-122..TERM-124)
# ---------------------------------------------------------------------------


struct Buffer(Copyable, Movable):
    """A screen-sized grid of cells."""

    var lines: List[Line]

    def __init__(out self, width: Int, height: Int):
        self.lines = List[Line](capacity=height)
        var y = 0
        while y < height:
            self.lines.append(Line(width))
            y += 1

    def __init__(out self):
        self.lines = List[Line]()

    def width(self) -> Int:
        if len(self.lines) == 0:
            return 0
        return self.lines[0].width()

    def height(self) -> Int:
        return len(self.lines)

    def bounds(self) -> Rect:
        return rect(0, 0, self.width(), self.height())

    def line(self, y: Int) -> Optional[Line]:
        if y < 0 or y >= len(self.lines):
            return Optional[Line](None)
        return Optional[Line](self.lines[y].copy())

    def cell_at(self, x: Int, y: Int) -> Optional[Cell]:
        if y < 0 or y >= len(self.lines):
            return Optional[Cell](None)
        return self.lines[y].at(x)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]):
        if y < 0 or y >= len(self.lines):
            return
        self.lines[y].set(x, c)

    def string(self) -> String:
        var buf = String()
        var i = 0
        while i < len(self.lines):
            if i > 0:
                buf += "\n"
            buf += self.lines[i].string()
            i += 1
        return buf

    def render(self) -> String:
        var buf = String()
        var i = 0
        while i < len(self.lines):
            if i > 0:
                buf += "\n"
            _render_line(buf, self.lines[i])
            i += 1
        return buf

    def resize(mut self, width: Int, height: Int):
        """TERM-122: preserve overlapping content; new cells are EmptyCell."""
        var cur_width = self.width()
        var cur_height = self.height()
        if cur_width == width and cur_height == height:
            return
        if width > cur_width:
            var i = 0
            while i < len(self.lines):
                var j = cur_width
                while j < width:
                    self.lines[i].cells.append(empty_cell())
                    j += 1
                i += 1
        elif width < cur_width:
            var i = 0
            while i < len(self.lines):
                while len(self.lines[i].cells) > width:
                    var _ = self.lines[i].cells.pop()
                i += 1
        if height > len(self.lines):
            var i = len(self.lines)
            while i < height:
                self.lines.append(Line(width))
                i += 1
        elif height < len(self.lines):
            while len(self.lines) > height:
                var _ = self.lines.pop()

    def fill(mut self, c: Optional[Cell]):
        self.fill_area(c, self.bounds())

    def fill_area(mut self, c: Optional[Cell], area: Rect):
        """TERM-124: fill on the intersection with bounds (clipped)."""
        var cell_width = 1
        if c != None and c.value().width > 1:
            cell_width = c.value().width
        var y = area.min_y
        while y < area.max_y:
            var x = area.min_x
            while x < area.max_x:
                self.set_cell(x, y, c)
                x += cell_width
            y += 1

    def clear(mut self):
        """TERM-124: fill with space cells."""
        var area = self.bounds()
        var y = area.min_y
        while y < area.max_y:
            var x = area.min_x
            while x < area.max_x:
                self.lines[y].cells[x] = empty_cell()
                x += 1
            y += 1

    def clear_area(mut self, area: Rect):
        self.fill_area(Optional[Cell](None), area)

    def clone_area(self, area: Rect) -> Optional[Buffer]:
        """TERM-124: clone the area (nil when it escapes the bounds)."""
        var bounds = self.bounds()
        if not area.in_(bounds):
            return Optional[Buffer](None)
        var n = Buffer(area.dx(), area.dy())
        var y = area.min_y
        while y < area.max_y:
            var x = area.min_x
            while x < area.max_x:
                var c = self.cell_at(x, y)
                if c == None or c.value().is_zero():
                    x += 1
                    continue
                n.set_cell(x - area.min_x, y - area.min_y, c)
                var w = c.value().width
                if w <= 0:
                    w = 1
                x += w
            y += 1
        return Optional[Buffer](n^)

    def clone(self) raises -> Buffer:
        var area = self.bounds()
        var c = self.clone_area(area)
        if c != None:
            var cloned = c[].copy()
            return cloned^
        return Buffer()

    def insert_line(mut self, y: Int, n: Int, c: Optional[Cell]):
        self.insert_line_area(y, n, c, self.bounds())

    def insert_line_area(
        mut self, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        """TERM-123: IL behavior — push lines out of the area, lose them."""
        if n <= 0 or y < area.min_y or y >= area.max_y or y >= self.height():
            return
        var count = n
        if y + count > area.max_y:
            count = area.max_y - y
        var i = area.max_y - 1
        while i >= y + count:
            var x = area.min_x
            while x < area.max_x:
                self.lines[i].cells[x] = self.lines[i - count].cells[x]
                x += 1
            i -= 1
        var j = y
        while j < y + count:
            var x = area.min_x
            while x < area.max_x:
                self.set_cell(x, j, c)
                x += 1
            j += 1

    def delete_line(mut self, y: Int, n: Int, c: Optional[Cell]):
        self.delete_line_area(y, n, c, self.bounds())

    def delete_line_area(
        mut self, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        """TERM-123: DL behavior — shift up, blank lines at the bottom."""
        if n <= 0 or y < area.min_y or y >= area.max_y or y >= self.height():
            return
        var count = n
        if count > area.max_y - y:
            count = area.max_y - y
        var dst = y
        while dst < area.max_y - count:
            var src = dst + count
            var x = area.min_x
            while x < area.max_x:
                self.lines[dst].cells[x] = self.lines[src].cells[x]
                x += 1
            dst += 1
        var i = area.max_y - count
        while i < area.max_y:
            var x = area.min_x
            while x < area.max_x:
                self.set_cell(x, i, c)
                x += 1
            i += 1

    def insert_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]):
        self.insert_cell_area(x, y, n, c, self.bounds())

    def insert_cell_area(
        mut self, x: Int, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        """TERM-123: ICH behavior — shift right within the area."""
        if (
            n <= 0
            or y < area.min_y
            or y >= area.max_y
            or y >= self.height()
            or x < area.min_x
            or x >= area.max_x
            or x >= self.width()
        ):
            return
        var count = n
        if x + count > area.max_x:
            count = area.max_x - x
        var i = area.max_x - 1
        while i >= x + count and i - count >= area.min_x:
            self.lines[y].cells[i] = self.lines[y].cells[i - count]
            i -= 1
        var j = x
        while j < x + count and j < area.max_x:
            self.set_cell(j, y, c)
            j += 1

    def delete_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]):
        self.delete_cell_area(x, y, n, c, self.bounds())

    def delete_cell_area(
        mut self, x: Int, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        """TERM-123: DCH behavior — shift left, blank the vacated tail."""
        if (
            n <= 0
            or y < area.min_y
            or y >= area.max_y
            or y >= self.height()
            or x < area.min_x
            or x >= area.max_x
            or x >= self.width()
        ):
            return
        var count = n
        var remaining = area.max_x - x
        if count > remaining:
            count = remaining
        var i = x
        while i < area.max_x - count:
            if i + count < area.max_x:
                var moved = self.cell_at(i + count, y)
                self.set_cell(i, y, moved)
            i += 1
        var j = area.max_x - count
        while j < area.max_x:
            self.set_cell(j, y, c)
            j += 1


# ---------------------------------------------------------------------------
# TrimSpace (TERM-127)
# ---------------------------------------------------------------------------


def _cr() -> Codepoint:
    return Codepoint(unsafe_unchecked_codepoint=UInt32(13))


def _sp() -> Codepoint:
    return Codepoint(unsafe_unchecked_codepoint=UInt32(32))


def trim_space(s: String) -> String:
    """TERM-127: trim trailing spaces per line, preserving trailing '\\r'."""
    var lines = List[String]()
    var current = String()
    for cp in s.codepoints():
        if cp == Codepoint(unsafe_unchecked_codepoint=UInt32(10)):
            lines.append(current^)
            current = String()
        else:
            current += String(cp)
    lines.append(current^)
    var out = List[String](capacity=len(lines))
    for line in lines:
        var cps = List[Codepoint]()
        for cp in line.codepoints():
            cps.append(cp)
        var has_cr = len(cps) > 0 and cps[len(cps) - 1] == _cr()
        var end = len(cps)
        if has_cr:
            end -= 1
        # Trim trailing spaces.
        while end > 0 and cps[end - 1] == _sp():
            end -= 1
        var body = String()
        var i = 0
        while i < end:
            body += String(cps[i])
            i += 1
        if has_cr:
            body += "\r"
        out.append(body)
    var joined = String()
    var i = 0
    while i < len(out):
        if i > 0:
            joined += "\n"
        joined += out[i]
        i += 1
    return joined


# ---------------------------------------------------------------------------
# RenderBuffer (TERM-125)
# ---------------------------------------------------------------------------


@fieldwise_init
struct LineData(Copyable, Movable, ImplicitlyCopyable):
    """A touched range of one line: [FirstCell, LastCell)."""

    var first_cell: Int
    var last_cell: Int

    def __eq__(self, other: LineData) -> Bool:
        return (
            self.first_cell == other.first_cell
            and self.last_cell == other.last_cell
        )


struct RenderBuffer(Copyable, Movable):
    """A buffer that records per-line touched ranges on every mutation."""

    var buf: ArcPointer[Buffer]
    var touched: List[Optional[LineData]]

    def __init__(out self, width: Int, height: Int):
        self.buf = ArcPointer[Buffer](Buffer(width, height))
        self.touched = List[Optional[LineData]](capacity=height)
        var i = 0
        while i < height:
            self.touched.append(Optional[LineData](None))
            i += 1

    def __init__(out self):
        self.buf = ArcPointer[Buffer](Buffer())
        self.touched = List[Optional[LineData]]()

    def width(self) -> Int:
        return self.buf[].width()

    def height(self) -> Int:
        return self.buf[].height()

    def bounds(self) -> Rect:
        return self.buf[].bounds()

    def _grow_touched(mut self):
        # The touch list grows to cover every row.
        while len(self.touched) < self.buf[].height():
            self.touched.append(Optional[LineData](None))

    def touch_line(mut self, x: Int, y: Int, n: Int):
        """TERM-125: mark [x, x+n) of line y as touched."""
        if y < 0 or y >= self.buf[].height():
            return
        self._grow_touched()
        var existing = self.touched[y]
        if existing == None:
            self.touched[y] = Optional[LineData](LineData(x, x + n))
        else:
            var data = existing.value()
            if x < data.first_cell:
                data.first_cell = x
            if x + n > data.last_cell:
                data.last_cell = x + n
            self.touched[y] = Optional[LineData](data)

    def touch(mut self, x: Int, y: Int):
        self.touch_line(x, y, 0)

    def touched_lines(self) -> Int:
        """TERM-125: count of touched lines."""
        var count = 0
        for t in self.touched:
            if t != None:
                count += 1
        return count

    def cell_at(self, x: Int, y: Int) -> Optional[Cell]:
        return self.buf[].cell_at(x, y)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]):
        var prev = self.buf[].cell_at(x, y)
        var changed = True
        if prev != None and c != None:
            changed = not (prev.value() == c.value())
        elif prev == None and c == None:
            changed = False
        if changed:
            var width = 1
            if c != None and c.value().width > 0:
                width = c.value().width
            if prev != None and prev.value().width > 0:
                if prev.value().width > width:
                    width = prev.value().width
            self.touch_line(x, y, width)
        self.buf[].set_cell(x, y, c)

    def insert_line(mut self, y: Int, n: Int, c: Optional[Cell]):
        self.insert_line_area(y, n, c, self.bounds())

    def insert_line_area(
        mut self, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        self.buf[].insert_line_area(y, n, c, area)
        var i = area.min_y
        while i < area.max_y:
            self.touch_line(area.min_x, i, area.max_x - area.min_x)
            self.touch_line(area.min_x, i - n, area.max_x - area.min_x)
            i += 1

    def delete_line(mut self, y: Int, n: Int, c: Optional[Cell]):
        self.delete_line_area(y, n, c, self.bounds())

    def delete_line_area(
        mut self, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        self.buf[].delete_line_area(y, n, c, area)
        var i = area.min_y
        while i < area.max_y:
            self.touch_line(area.min_x, i, area.max_x - area.min_x)
            self.touch_line(area.min_x, i + n, area.max_x - area.min_x)
            i += 1

    def insert_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]):
        self.insert_cell_area(x, y, n, c, self.bounds())

    def insert_cell_area(
        mut self, x: Int, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        self.buf[].insert_cell_area(x, y, n, c, area)
        var count = n
        if x + count > area.max_x:
            count = area.max_x - x
        self.touch_line(x, y, count)

    def delete_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]):
        self.delete_cell_area(x, y, n, c, self.bounds())

    def delete_cell_area(
        mut self, x: Int, y: Int, n: Int, c: Optional[Cell], area: Rect
    ):
        self.buf[].delete_cell_area(x, y, n, c, area)
        var count = n
        var remaining = area.max_x - x
        if count > remaining:
            count = remaining
        self.touch_line(x, y, count)

    def resize(mut self, width: Int, height: Int):
        """Resize and touch the revealed columns/rows (TERM-125)."""
        var cur_width = self.buf[].width()
        var cur_height = self.buf[].height()
        self.buf[].resize(width, height)
        if width > cur_width:
            var limit = cur_height
            if height < limit:
                limit = height
            var y = 0
            while y < limit:
                self.touch_line(cur_width, y, width - cur_width)
                y += 1
        var y = cur_height
        while y < height:
            self.touch_line(0, y, width)
            y += 1

    def clear(mut self):
        """Clear with space cells, touching every line (TERM-125)."""
        self.buf[].clear()
        var w = self.buf[].width()
        var y = 0
        while y < self.buf[].height():
            self.touch_line(0, y, w)
            y += 1

    def clear_area(mut self, area: Rect):
        self.buf[].clear_area(area)
        var w = area.max_x - area.min_x
        var y = area.min_y
        while y < area.max_y:
            self.touch_line(area.min_x, y, w)
            y += 1

    def fill(mut self, c: Optional[Cell]):
        self.fill_area(c, self.bounds())

    def fill_area(mut self, c: Optional[Cell], area: Rect):
        """FillArea and touch the affected lines (TERM-125)."""
        self.buf[].fill_area(c, area)
        var w = area.max_x - area.min_x
        var y = area.min_y
        while y < area.max_y:
            self.touch_line(area.min_x, y, w)
            y += 1

    def reset_touched(mut self):
        """Set Touched = nil (suspend/test hook; upstream field write)."""
        self.touched = List[Optional[LineData]]()


# ---------------------------------------------------------------------------
# Window (TERM-126)
# ---------------------------------------------------------------------------


struct Window(Copyable, Movable):
    """A rectangular screen area: a root window owns its buffer, a view
    shares its parent's buffer, and a sub-window owns a fresh one. The
    bounds rectangle carries the origin, so drawing at the window's bounds
    translates coordinates into the shared buffer."""

    var _buf: ArcPointer[Buffer]
    var _owns: Bool
    var _has_parent: Bool
    var _bounds: Rect

    def __init__(
        out self, width: Int, height: Int, method: WidthMethod
    ):
        self._buf = ArcPointer[Buffer](Buffer(width, height))
        self._owns = True
        self._has_parent = False
        self._bounds = rect(0, 0, width, height)

    def __init__(
        out self,
        parent: Window,
        x: Int,
        y: Int,
        width: Int,
        height: Int,
        view: Bool,
    ):
        if view:
            self._buf = parent._buf
            self._owns = False
        else:
            self._buf = ArcPointer[Buffer](Buffer(width, height))
            self._owns = True
        self._has_parent = True
        self._bounds = rect(x, y, width, height)

    def buffer(self) -> Buffer:
        return self._buf[].copy()

    def buffer_ref(self) -> ArcPointer[Buffer]:
        """The (possibly shared) buffer, for Draw targets."""
        return self._buf

    def owns_buffer(self) -> Bool:
        return self._owns

    def has_parent(self) -> Bool:
        return self._has_parent

    def bounds(self) -> Rect:
        return self._bounds

    def move_to(mut self, x: Int, y: Int):
        var w = self._bounds.dx()
        var h = self._bounds.dy()
        self._bounds = rect(x, y, w, h)

    def move_by(mut self, dx: Int, dy: Int):
        self._bounds = Rect(
            self._bounds.min_x + dx,
            self._bounds.min_y + dy,
            self._bounds.max_x + dx,
            self._bounds.max_y + dy,
        )

    def resize(mut self, width: Int, height: Int):
        if self._owns:
            self._buf[].resize(width, height)
        self._bounds = rect(
            self._bounds.min_x, self._bounds.min_y, width, height
        )

    def new_window(
        self, x: Int, y: Int, width: Int, height: Int
    ) -> Window:
        var p = self.copy()
        return Window(p^, x, y, width, height, False)

    def new_view(
        self, x: Int, y: Int, width: Int, height: Int
    ) -> Window:
        var p = self.copy()
        return Window(p^, x, y, width, height, True)
