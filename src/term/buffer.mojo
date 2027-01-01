"""tui.term.buffer: lines, buffers, render buffers and screens (task W1.8).

Port of charmbracelet/ultraviolet `buffer.go` at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0: Line set/at/String/Render,
Buffer (resize, insert/delete line/cell [area], fill/clear/clone),
RenderBuffer touched-range tracking, ScreenBuffer, TrimSpace, and the
Screen/Drawable contracts (uv.go). Upstream is read for behaviour only.

Go's `nil *Cell` is `Optional[Cell]` here; the zero Cell (empty content,
width 0) is the wide-cell continuation placeholder (TERM-106).
"""

from std.collections import List

from tui.term.cell import Cell, Style, Link, empty_cell, style_diff, RESET_STYLE
from tui.term.width import WidthMethod, WC_WIDTH, _bytes_of


@fieldwise_init
struct Position(Copyable, ImplicitlyCopyable, Movable):
    """A coordinate (image.Point)."""

    var x: Int
    var y: Int

    def in_rect(self, r: Rectangle) -> Bool:
        return (
            self.x >= r.min.x
            and self.x < r.max.x
            and self.y >= r.min.y
            and self.y < r.max.y
        )


def pos(x: Int, y: Int) -> Position:
    return Position(x, y)


@fieldwise_init
struct Rectangle(Copyable, ImplicitlyCopyable, Movable):
    """A rectangle [min, max) (image.Rectangle)."""

    var min: Position
    var max: Position

    def dx(self) -> Int:
        return self.max.x - self.min.x

    def dy(self) -> Int:
        return self.max.y - self.min.y

    def empty(self) -> Bool:
        return self.min.x >= self.max.x or self.min.y >= self.max.y

    def overlaps(self, other: Rectangle) -> Bool:
        return (
            self.min.x < other.max.x
            and self.max.x > other.min.x
            and self.min.y < other.max.y
            and self.max.y > other.min.y
        )

    def in_rect(self, other: Rectangle) -> Bool:
        """Rectangle.In: every point of self lies in other."""
        return (
            self.min.x >= other.min.x
            and self.min.y >= other.min.y
            and self.max.x <= other.max.x
            and self.max.y <= other.max.y
        )


def rect(x: Int, y: Int, w: Int, h: Int) -> Rectangle:
    return Rectangle(Position(x, y), Position(x + w, y + h))


def reset_hyperlink() -> String:
    """ansi.ResetHyperlink: OSC 8 with an empty URL."""
    return "\x1b]8;;\x07"


def set_hyperlink(url: String, params: String = "") -> String:
    """ansi.SetHyperlink: OSC 8 with params and URL."""
    return "\x1b]8;" + params + ";" + url + "\x07"


def cell_equal(a: Optional[Cell], b: Optional[Cell]) raises -> Bool:
    """cellEqual: nil == nil; nil != cell; otherwise Cell.Equal."""
    if a == None and b == None:
        return True
    if a == None or b == None:
        return False
    return a.value().equal(b.value())


def line_at(line: List[Cell], x: Int) raises -> Optional[Cell]:
    """Line.At: the cell at x, or None out of range."""
    if x < 0 or x >= len(line):
        return Optional[Cell](None)
    return Optional[Cell](line[x])


def line_string(line: List[Cell]) raises -> String:
    """Line.String: content only, placeholders skipped, trailing spaces cut
    (TERM-121)."""
    var out = String()
    var pending = String()
    for c in line:
        if c.is_zero():
            continue
        if c.equal(empty_cell()):
            pending += " "
            continue
        if len(pending.bytes()) > 0:
            out += pending
            pending = String()
        out += c.content
    return out


def line_render(line: List[Cell]) raises -> String:
    """Line.Render: emit the line with SGR/OSC 8 and resets, preserving
    trailing (including styled) spaces as written (TERM-121)."""
    var out = String()
    var pen = Style()
    var link = Link()
    var pending = String()

    for c in line:
        if c.is_zero():
            continue
        if c.equal(empty_cell()):
            if not pen.is_zero():
                out += RESET_STYLE
                pen = Style()
            if not link.is_zero():
                out += reset_hyperlink()
                link = Link()
            pending += " "
            continue

        if len(pending.bytes()) > 0:
            out += pending
            pending = String()

        if c.style.is_zero() and not pen.is_zero():
            out += RESET_STYLE
            pen = Style()
        if not c.style.equal(pen):
            out += style_diff(Optional[Style](pen), Optional[Style](c.style))
            pen = c.style.copy()

        if not c.link.equal(link) and len(link.url.bytes()) > 0:
            out += reset_hyperlink()
            link = Link()
        if not c.link.equal(link):
            out += set_hyperlink(c.link.url, c.link.params)
            link = c.link.copy()

        out += c.content

    if len(pending.bytes()) > 0:
        out += pending
    if len(link.url.bytes()) > 0:
        out += reset_hyperlink()
    if not pen.is_zero():
        out += RESET_STYLE
    return out


def lines_string(lines: List[List[Cell]]) raises -> String:
    var out = String()
    for i in range(len(lines)):
        if i > 0:
            out += "\n"
        out += line_string(lines[i])
    return out


def lines_render(lines: List[List[Cell]]) raises -> String:
    var out = String()
    for i in range(len(lines)):
        if i > 0:
            out += "\n"
        out += line_render(lines[i])
    return out


@fieldwise_init
struct LineData(Copyable, ImplicitlyCopyable, Movable):
    """Per-line touched range [first_cell, last_cell] (TERM-125)."""

    var first_cell: Int
    var last_cell: Int


trait Screen:
    """The Screen contract (uv.go): what a StyledString draws into."""

    def bounds(self) raises -> Rectangle:
        return rect(0, 0, 0, 0)

    def cell_at(self, x: Int, y: Int) raises -> Optional[Cell]:
        return Optional[Cell](None)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]) raises:
        pass

    def width_method(self) raises -> WidthMethod:
        return WidthMethod(WC_WIDTH)


struct Buffer(Copyable, Movable):
    """A cell buffer: lines of cells covering the screen."""

    var lines: List[List[Cell]]

    def __init__(out self):
        self.lines = List[List[Cell]]()

    def width(self) -> Int:
        if len(self.lines) == 0:
            return 0
        return len(self.lines[0])

    def height(self) -> Int:
        return len(self.lines)

    def bounds(self) -> Rectangle:
        return rect(0, 0, self.width(), self.height())

    def line(self, y: Int) -> Optional[List[Cell]]:
        if y < 0 or y >= len(self.lines):
            return Optional[List[Cell]](None)
        return Optional[List[Cell]](self.lines[y].copy())

    def cell_at(self, x: Int, y: Int) raises -> Optional[Cell]:
        if y < 0 or y >= len(self.lines):
            return Optional[Cell](None)
        return line_at(self.lines[y], x)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]):
        if y < 0 or y >= len(self.lines):
            return
        self._line_set(y, x, c)

    def _line_set(mut self, y: Int, x: Int, c: Optional[Cell]):
        """Line.Set: write a cell, blanking partially-overwritten wide cells.

        Out-of-range writes are no-ops (TERM-116); nil writes EmptyCell
        (TERM-118); wide cells write zero placeholders after them (TERM-120)
        and are clipped at the right edge (TERM-119).
        """
        var line_width = len(self.lines[y])
        if x < 0 or x >= line_width:
            return

        var prev = self.lines[y][x]
        var pw = prev.width
        if pw > 1:
            # Writing to the first cell of a wide cell: blank all of it,
            # keeping its style.
            var j = 0
            while j < pw and x + j < line_width:
                var blanked = prev.copy()
                blanked.empty()
                self.lines[y][x + j] = blanked
                j += 1
        elif pw == 0:
            # Writing to a wide-cell placeholder: blank the owning wide cell.
            var j = 1
            while x - j >= 0:
                var wide = self.lines[y][x - j]
                var ww = wide.width
                if ww > 1 and j < ww:
                    var k = 0
                    while k < ww:
                        var at = x - j + k
                        if at >= 0 and at < line_width:
                            var blanked = wide.copy()
                            blanked.empty()
                            self.lines[y][at] = blanked
                        k += 1
                    break
                j += 1

        if c == None:
            self.lines[y][x] = empty_cell()
            return

        var cell = c.value()
        self.lines[y][x] = cell.copy()
        var cw = cell.width
        if x + cw > line_width:
            # The cell is too wide to fit: write styled blanks up to the edge.
            var i = 0
            while i < cw and x + i < line_width:
                var blanked = cell.copy()
                blanked.empty()
                self.lines[y][x + i] = blanked
                i += 1
            return

        if cw > 1:
            # Mark wide cells with zero-width placeholders.
            var j = 1
            while j < cw and x + j < line_width:
                self.lines[y][x + j] = Cell()
                j += 1

    def string(self) raises -> String:
        return lines_string(self.lines)

    def render(self) raises -> String:
        return lines_render(self.lines)

    def resize(mut self, width: Int, height: Int) raises:
        """Resize preserving overlapping content; new cells are EmptyCell
        (TERM-122)."""
        var cur_width = self.width()
        var cur_height = self.height()
        if cur_width == width and cur_height == height:
            return

        if width > cur_width:
            for i in range(len(self.lines)):
                var j = cur_width
                while j < width:
                    self.lines[i].append(empty_cell())
                    j += 1
        elif width < cur_width:
            for i in range(len(self.lines)):
                while len(self.lines[i]) > width:
                    _ = self.lines[i].pop()

        if height > len(self.lines):
            var i = len(self.lines)
            while i < height:
                var line = List[Cell](capacity=width)
                var j = 0
                while j < width:
                    line.append(empty_cell())
                    j += 1
                self.lines.append(line^)
                i += 1
        elif height < len(self.lines):
            while len(self.lines) > height:
                _ = self.lines.pop()

    def fill(mut self, c: Optional[Cell]) raises:
        self.fill_area(c, self.bounds())

    def fill_area(mut self, c: Optional[Cell], area: Rectangle) raises:
        """FillArea on the intersection with bounds; zero-size is a no-op
        (TERM-124)."""
        var cell_width = 1
        if c != None and c.value().width > 1:
            cell_width = c.value().width
        var y = area.min.y
        while y < area.max.y:
            var x = area.min.x
            while x < area.max.x:
                if c != None:
                    self.set_cell(x, y, Optional[Cell](c.value().copy()))
                else:
                    self.set_cell(x, y, Optional[Cell](None))
                x += cell_width
            y += 1

    def clear(mut self):
        var area = self.bounds()
        var y = area.min.y
        while y < area.max.y:
            var x = area.min.x
            while x < area.max.x:
                self.lines[y][x] = empty_cell()
                x += 1
            y += 1

    def clear_area(mut self, area: Rectangle) raises:
        self.fill_area(Optional[Cell](None), area)

    def clone_area(mut self, area: Rectangle) raises -> Optional[Buffer]:
        """CloneArea: None when the area is not fully in bounds (TERM-124)."""
        var bounds = self.bounds()
        if not area.in_rect(bounds):
            return Optional[Buffer](None)
        var n = new_buffer(area.dx(), area.dy())
        var y = area.min.y
        while y < area.max.y:
            var x = area.min.x
            while x < area.max.x:
                var c = self.cell_at(x, y)
                if c == None or c.value().is_zero():
                    x += 1
                    continue
                n.set_cell(
                    x - area.min.x, y - area.min.y, Optional[Cell](c.value().copy())
                )
                x += max(c.value().width, 1)
            y += 1
        return Optional[Buffer](n^)

    def clone(mut self) raises -> Buffer:
        var area = self.bounds()
        var cloned = self.clone_area(area)
        if cloned == None:
            return Buffer()
        return cloned.take()

    def insert_line(mut self, y: Int, n: Int, c: Optional[Cell]) raises:
        self.insert_line_area(y, n, c, self.bounds())

    def insert_line_area(
        mut self, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        """InsertLineArea: ansi.IL inside the area; clamped (TERM-123)."""
        if n <= 0 or y < area.min.y or y >= area.max.y or y >= self.height():
            return
        if y + n > area.max.y:
            n = area.max.y - y

        # Move existing lines down within the bounds.
        var i = area.max.y - 1
        while i >= y + n:
            var x = area.min.x
            while x < area.max.x:
                self.lines[i][x] = self.lines[i - n][x].copy()
                x += 1
            i -= 1

        # Clear the newly inserted lines within bounds.
        i = y
        while i < y + n:
            var x = area.min.x
            while x < area.max.x:
                if c != None:
                    self.set_cell(x, i, Optional[Cell](c.value().copy()))
                else:
                    self.set_cell(x, i, Optional[Cell](None))
                x += 1
            i += 1

    def delete_line(mut self, y: Int, n: Int, c: Optional[Cell]) raises:
        self.delete_line_area(y, n, c, self.bounds())

    def delete_line_area(
        mut self, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        """DeleteLineArea: ansi.DL inside the area; clamped (TERM-123)."""
        if n <= 0 or y < area.min.y or y >= area.max.y or y >= self.height():
            return
        if n > area.max.y - y:
            n = area.max.y - y

        # Shift cells up within the bounds.
        var dst = y
        while dst < area.max.y - n:
            var src = dst + n
            var x = area.min.x
            while x < area.max.x:
                self.lines[dst][x] = self.lines[src][x].copy()
                x += 1
            dst += 1

        # Fill the bottom n lines with blank cells.
        var i = area.max.y - n
        while i < area.max.y:
            var x = area.min.x
            while x < area.max.x:
                if c != None:
                    self.set_cell(x, i, Optional[Cell](c.value().copy()))
                else:
                    self.set_cell(x, i, Optional[Cell](None))
                x += 1
            i += 1

    def insert_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]) raises:
        self.insert_cell_area(x, y, n, c, self.bounds())

    def insert_cell_area(
        mut self, x: Int, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        """InsertCellArea: ansi.ICH inside the area; clamped (TERM-123)."""
        if (
            n <= 0
            or y < area.min.y
            or y >= area.max.y
            or y >= self.height()
            or x < area.min.x
            or x >= area.max.x
            or x >= self.width()
        ):
            return
        if x + n > area.max.x:
            n = area.max.x - x

        # Move existing cells right within the rectangle bounds.
        var i = area.max.x - 1
        while i >= x + n and i - n >= area.min.x:
            self.lines[y][i] = self.lines[y][i - n].copy()
            i -= 1

        # Clear the newly inserted cells within rectangle bounds.
        i = x
        while i < x + n and i < area.max.x:
            if c != None:
                self.set_cell(i, y, Optional[Cell](c.value().copy()))
            else:
                self.set_cell(i, y, Optional[Cell](None))
            i += 1

    def delete_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]) raises:
        self.delete_cell_area(x, y, n, c, self.bounds())

    def delete_cell_area(
        mut self, x: Int, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        """DeleteCellArea: ansi.DCH inside the area; clamped (TERM-123)."""
        if (
            n <= 0
            or y < area.min.y
            or y >= area.max.y
            or y >= self.height()
            or x < area.min.x
            or x >= area.max.x
            or x >= self.width()
        ):
            return
        var remaining = area.max.x - x
        if n > remaining:
            n = remaining

        # Shift the remaining cells left.
        var i = x
        while i < area.max.x - n:
            if i + n < area.max.x:
                # SetCell so wide cells encountered get blanked out.
                var moved = self.cell_at(i + n, y)
                if moved != None:
                    self.set_cell(i, y, Optional[Cell](moved.value().copy()))
                else:
                    self.set_cell(i, y, Optional[Cell](None))
            i += 1

        # Fill the vacated positions with the given cell.
        i = area.max.x - n
        while i < area.max.x:
            if c != None:
                self.set_cell(i, y, Optional[Cell](c.value().copy()))
            else:
                self.set_cell(i, y, Optional[Cell](None))
            i += 1


def new_buffer(width: Int, height: Int) -> Buffer:
    """NewBuffer: width x height filled with EmptyCell."""
    var b = Buffer()
    var i = 0
    while i < height:
        var line = List[Cell](capacity=width)
        var j = 0
        while j < width:
            line.append(empty_cell())
            j += 1
        b.lines.append(line^)
        i += 1
    return b^


struct RenderBuffer(Copyable, Movable):
    """A buffer that tracks touched per-line cell ranges for the renderer
    (TERM-125)."""

    var buffer: Buffer
    var touched: List[Optional[LineData]]

    def __init__(out self):
        self.buffer = Buffer()
        self.touched = List[Optional[LineData]]()

    def width(self) -> Int:
        return self.buffer.width()

    def height(self) -> Int:
        return self.buffer.height()

    def bounds(self) -> Rectangle:
        return self.buffer.bounds()

    def line(self, y: Int) raises -> Optional[List[Cell]]:
        return self.buffer.line(y)

    def cell_at(self, x: Int, y: Int) raises -> Optional[Cell]:
        return self.buffer.cell_at(x, y)

    def string(self) raises -> String:
        return self.buffer.string()

    def render(self) raises -> String:
        return self.buffer.render()

    def clear_touched(mut self):
        """`Touched = nil`: drop all touch records."""
        self.touched = List[Optional[LineData]]()

    def grow_touched(mut self):
        """Restore the one-entry-per-row invariant (only ever grows)."""
        if len(self.touched) >= len(self.buffer.lines):
            return
        var touched = List[Optional[LineData]](capacity=len(self.buffer.lines))
        for t in self.touched:
            if t != None:
                touched.append(Optional[LineData](t.value().copy()))
            else:
                touched.append(Optional[LineData](None))
        var i = len(self.touched)
        while i < len(self.buffer.lines):
            touched.append(Optional[LineData](None))
            i += 1
        self.touched = touched^

    def touch_line(mut self, x: Int, y: Int, n: Int):
        """Mark [x, x+n) on row y touched."""
        if y < 0 or y >= len(self.buffer.lines):
            return
        self.grow_touched()
        var ch = self.touched[y]
        if ch == None:
            self.touched[y] = Optional[LineData](LineData(x, x + n))
        else:
            var first = min(ch.value().first_cell, x)
            var last = max(ch.value().last_cell, x + n)
            self.touched[y] = Optional[LineData](LineData(first, last))

    def touch(mut self, x: Int, y: Int):
        self.touch_line(x, y, 0)

    def touched_lines(self) -> Int:
        var count = 0
        for t in self.touched:
            if t != None:
                count += 1
        return count

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]) raises:
        var p = self.buffer.cell_at(x, y)
        if not cell_equal(p, c):
            var width = 1
            if c != None and c.value().width > 0:
                width = c.value().width
            if p != None and p.value().width > 0:
                width = max(width, p.value().width)
            self.touch_line(x, y, width)
        if c != None:
            self.buffer.set_cell(x, y, Optional[Cell](c.value().copy()))
        else:
            self.buffer.set_cell(x, y, Optional[Cell](None))

    def insert_line(mut self, y: Int, n: Int, c: Optional[Cell]) raises:
        self.insert_line_area(y, n, c, self.bounds())

    def insert_line_area(
        mut self, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        self.buffer.insert_line_area(y, n, c, area)
        var w = area.max.x - area.min.x
        var i = area.min.y
        while i < area.max.y:
            self.touch_line(area.min.x, i, w)
            self.touch_line(area.min.x, i - n, w)
            i += 1

    def delete_line(mut self, y: Int, n: Int, c: Optional[Cell]) raises:
        self.delete_line_area(y, n, c, self.bounds())

    def delete_line_area(
        mut self, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        self.buffer.delete_line_area(y, n, c, area)
        var w = area.max.x - area.min.x
        var i = area.min.y
        while i < area.max.y:
            self.touch_line(area.min.x, i, w)
            self.touch_line(area.min.x, i + n, w)
            i += 1

    def insert_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]) raises:
        self.insert_cell_area(x, y, n, c, self.bounds())

    def insert_cell_area(
        mut self, x: Int, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        self.buffer.insert_cell_area(x, y, n, c, area)
        if x + n > area.max.x:
            n = area.max.x - x
        self.touch_line(x, y, n)

    def delete_cell(mut self, x: Int, y: Int, n: Int, c: Optional[Cell]) raises:
        self.delete_cell_area(x, y, n, c, self.bounds())

    def delete_cell_area(
        mut self, x: Int, y: Int, var n: Int, c: Optional[Cell], area: Rectangle
    ) raises:
        self.buffer.delete_cell_area(x, y, n, c, area)
        var remaining = area.max.x - x
        if n > remaining:
            n = remaining
        self.touch_line(x, y, n)

    def resize(mut self, width: Int, height: Int) raises:
        var cur_width = self.width()
        var cur_height = self.height()
        self.buffer.resize(width, height)
        if width > cur_width:
            var y = 0
            var top = min(cur_height, height)
            while y < top:
                self.touch_line(cur_width, y, width - cur_width)
                y += 1
        var y = cur_height
        while y < height:
            self.touch_line(0, y, width)
            y += 1

    def clear(mut self):
        self.buffer.clear()
        var w = self.width()
        var y = 0
        while y < len(self.buffer.lines):
            self.touch_line(0, y, w)
            y += 1

    def clear_area(mut self, area: Rectangle) raises:
        self.buffer.clear_area(area)
        var w = area.max.x - area.min.x
        var y = area.min.y
        while y < area.max.y:
            self.touch_line(area.min.x, y, w)
            y += 1

    def fill(mut self, c: Optional[Cell]) raises:
        self.fill_area(c, self.bounds())

    def fill_area(mut self, c: Optional[Cell], area: Rectangle) raises:
        self.buffer.fill_area(c, area)
        var w = area.max.x - area.min.x
        var y = area.min.y
        while y < area.max.y:
            self.touch_line(area.min.x, y, w)
            y += 1


def new_render_buffer(width: Int, height: Int) -> RenderBuffer:
    var rb = RenderBuffer()
    rb.buffer = new_buffer(width, height)
    var i = 0
    while i < height:
        rb.touched.append(Optional[LineData](None))
        i += 1
    return rb^


struct ScreenBuffer(Copyable, Movable, Screen):
    """A RenderBuffer usable as a Screen; defaults to the wcwidth method."""

    var render: RenderBuffer
    var method: WidthMethod

    def __init__(out self, width: Int, height: Int):
        self.render = new_render_buffer(width, height)
        self.method = WidthMethod(WC_WIDTH)

    def bounds(self) raises -> Rectangle:
        return self.render.bounds()

    def cell_at(self, x: Int, y: Int) raises -> Optional[Cell]:
        return self.render.cell_at(x, y)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]) raises:
        self.render.set_cell(x, y, c)

    def width_method(self) raises -> WidthMethod:
        return self.method

    def resize(mut self, width: Int, height: Int) raises:
        """Resize the frame buffer (upstream ScreenBuffer embeds
        RenderBuffer, so its Resize is RenderBuffer.Resize)."""
        self.render.resize(width, height)

    def width(self) -> Int:
        return self.render.width()

    def height(self) -> Int:
        return self.render.height()

    def line(self, y: Int) raises -> Optional[List[Cell]]:
        return self.render.line(y)

    def line_string(self, y: Int) raises -> String:
        var l = self.line(y)
        if l == None:
            return ""
        return line_string(l.value())

    def line_render(self, y: Int) raises -> String:
        var l = self.line(y)
        if l == None:
            return ""
        return line_render(l.value())


def new_screen_buffer(width: Int, height: Int) -> ScreenBuffer:
    return ScreenBuffer(width, height)


def trim_space(s: String) -> String:
    """TrimSpace: cut trailing spaces from each line, preserving a trailing
    carriage return (TERM-127)."""
    var lines = s.split("\n")
    var out = List[String](capacity=len(lines))
    for line in lines:
        var l = String(line)
        # Byte-level checks: `l[byte = n-1 : n]` slices assert a
        # codepoint boundary at the slice start, which the middle of a
        # multi-byte last grapheme (e.g. `你好世`) is not; the raw byte
        # list has no such constraint. Found by W2.8's canvas renders.
        var b = _bytes_of(l)
        var has_cr = False
        var n = len(b)
        var body_end = n
        if n > 0 and b[n - 1] == 0x0D:
            has_cr = True
            body_end = n - 1
        # trim right spaces
        var end = body_end
        while end > 0 and b[end - 1] == 0x20:
            end -= 1
        var piece = l[byte=0:end]
        if has_cr:
            out.append(String(piece) + "\r")
        else:
            out.append(String(piece))
    var result = String()
    for i in range(len(out)):
        if i > 0:
            result += "\n"
        result += out[i]
    return result
