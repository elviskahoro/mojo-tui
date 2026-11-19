"""tui.term.window: windows and views over buffers (task W1.8, 00 §4.12).

Port of charmbracelet/ultraviolet `window.go` at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0. Upstream is read for behaviour
only.

Mojo has no shared pointers, so the buffer a window's cells live in is
heap-allocated behind one `Optional[Buffer]` cell that the root (or owning)
window frees; views alias that cell and never free it. As upstream, a view's
SetCell writes at *parent* coordinates (windows do not translate writes,
only Bounds carries the origin), and drawing a sub-window whose own buffer
is smaller than its bounds writes out of range and is dropped — the pinned
goldens pin both behaviours.
"""

from std.memory import Pointer, alloc, dealloc, Layout, Allocation
from std.sys import size_of
from std.collections import List

from tui.term.buffer import (
    Buffer,
    Rectangle,
    Screen,
    new_buffer,
    cell_equal,
    line_string,
    line_render,
)
from tui.term.cell import Cell
from tui.term.width import WidthMethod, WC_WIDTH

comptime _BufferCell = Optional[Buffer]
comptime _CellPtr = Pointer[mut=True, _BufferCell, MutUntrackedOrigin]
comptime _WordAlloc = Allocation[Scalar[DType.int64]]


def _zero_cell(cell: _CellPtr):
    """Zero one freshly allocated Optional[Buffer] cell.

    Zeroing via an Int8 view avoids running a destructor over uninitialized
    memory; the result is a valid `None` that the caller can assign through.
    """
    var raw = cell.unsafe_bitcast[Int8]()
    var i = 0
    while i < size_of[_BufferCell]():
        raw[unsafe_offset=i] = 0
        i += 1
    cell[] = _BufferCell(None)


struct Window(Movable, Screen):
    """A rectangular area on a screen (upstream Window).

    A root window owns its buffer; a view shares its parent's; a sub-window
    owns its own but remembers the parent (HasParent); a clone owns a copy
    of the cloned area and keeps the parent flag, exactly like upstream.
    """

    var _alloc: _WordAlloc  # zero-size when this window does not own the cell
    var _cell: _CellPtr
    var _owns: Bool
    var _has_parent: Bool
    var _is_view: Bool  # shares the parent's buffer (Resize skips it)
    var _method: WidthMethod
    var _bounds: Rectangle

    def __init__(
        out self, width: Int, height: Int, method: WidthMethod = WidthMethod(WC_WIDTH)
    ) raises:
        var words = (size_of[_BufferCell]() + 7) // 8
        self._alloc = alloc(Layout[Scalar[DType.int64]](count=words))
        self._cell = (
            self._alloc.unsafe_ptr()
            .unsafe_origin_cast[MutUntrackedOrigin]()
            .unsafe_bitcast[_BufferCell]()
        )
        _zero_cell(self._cell)
        self._cell[] = _BufferCell(new_buffer(width, height))
        self._owns = True
        self._has_parent = False
        self._is_view = False
        self._method = method
        self._bounds = _rect_wh(0, 0, width, height)

    def __init__(
        out self,
        cell: _CellPtr,
        has_parent: Bool,
        is_view: Bool,
        method: WidthMethod,
        bounds: Rectangle,
    ) raises:
        self._alloc = alloc(Layout[Scalar[DType.int64]](count=0))
        self._cell = cell
        self._owns = False
        self._has_parent = has_parent
        self._is_view = is_view
        self._method = method
        self._bounds = bounds

    def __deinit__(deinit self):
        if self._owns:
            # take() moves the buffer out of the shared cell; going out of
            # scope deinits it. Views never touch it.
            _ = self._cell[].take()
        dealloc(self._alloc^)

    def has_parent(self) -> Bool:
        return self._has_parent

    def bounds(self) raises -> Rectangle:
        return self._bounds

    def width_method(self) raises -> WidthMethod:
        return self._method

    def set_width_method(mut self, method: WidthMethod):
        self._method = method

    def clear(mut self) raises:
        """Clear: every cell of the window's buffer becomes EmptyCell
        (upstream Window.Clear through the embedded Buffer)."""
        if self._cell[] != None:
            var b = self._cell[].take()
            b.clear()
            self._cell[] = _BufferCell(b^)

    def buffer(self) raises -> Buffer:
        """The (shared) buffer this window draws into."""
        return self._cell[][].copy()

    def cell_at(self, x: Int, y: Int) raises -> Optional[Cell]:
        if self._cell[] == None:
            return Optional[Cell](None)
        return self._cell[][].cell_at(x, y)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]) raises:
        if self._cell[] != None:
            # In-place mutation of the shared buffer: read the cell out,
            # write through a fresh value. (List fields are copied below via
            # Buffer.set_cell on a value re-installed into the cell.)
            var b = self._cell[].take()
            b.set_cell(x, y, c)
            self._cell[] = _BufferCell(b^)

    def move_to(mut self, x: Int, y: Int):
        var w = self._bounds.max.x - self._bounds.min.x
        var h = self._bounds.max.y - self._bounds.min.y
        self._bounds = _rect_wh(x, y, w, h)

    def move_by(mut self, dx: Int, dy: Int):
        self._bounds = _rect_wh(
            self._bounds.min.x + dx,
            self._bounds.min.y + dy,
            self._bounds.max.x - self._bounds.min.x,
            self._bounds.max.y - self._bounds.min.y,
        )

    def resize(mut self, width: Int, height: Int) raises:
        # Only resize the buffer if this window owns it (not a view).
        if not self._is_view:
            if self._cell[] != None:
                var b = self._cell[].take()
                b.resize(width, height)
                self._cell[] = _BufferCell(b^)
        self._bounds = _rect_wh(self._bounds.min.x, self._bounds.min.y, width, height)

    def clear(mut self) raises:
        """Clear: every cell in the window's buffer becomes an empty cell
        (upstream Window embeds *Buffer; Display clears before drawing)."""
        if self._cell[] != None:
            var b = self._cell[].take()
            b.clear()
            self._cell[] = _BufferCell(b^)

    def new_view(mut self, x: Int, y: Int, width: Int, height: Int) raises -> Window:
        """NewView: a window sharing this window's buffer."""
        return Window(
            self._cell,
            True,
            True,
            self._method,
            _rect_wh(x, y, width, height),
        )

    def new_window(mut self, x: Int, y: Int, width: Int, height: Int) raises -> Window:
        """NewWindow: a child window owning its own buffer."""
        var w = Window(width, height, self._method)
        w._has_parent = True
        w._is_view = False
        w._bounds = _rect_wh(x, y, width, height)
        return w^

    def clone_area(mut self, area: Rectangle) raises -> Optional[Window]:
        """CloneArea: a copy of the area, keeping the parent flag."""
        if self._cell[] == None:
            return Optional[Window](None)
        var cloned = self._cell[][].clone_area(area)
        if cloned == None:
            return Optional[Window](None)
        var w = Window(area.dx(), area.dy(), self._method)
        # Replace the freshly allocated buffer with the cloned one.
        _ = w._cell[].take()
        w._cell[] = _BufferCell(cloned.take())
        w._has_parent = self._has_parent
        w._is_view = False
        w._bounds = area
        return Optional[Window](w^)

    def clone(mut self) raises -> Window:
        if self._cell[] == None:
            return Window(0, 0, self._method)
        var area = self._cell[][].bounds()
        var cloned = self.clone_area(area)
        if cloned == None:
            return Window(0, 0, self._method)
        return cloned.take()

    def width(self) raises -> Int:
        if self._cell[] == None:
            return 0
        return self._cell[][].width()

    def height(self) raises -> Int:
        if self._cell[] == None:
            return 0
        return self._cell[][].height()

    def line_string(self, y: Int) raises -> String:
        if self._cell[] == None:
            return ""
        var l = self._cell[][].line(y)
        if l == None:
            return ""
        return line_string(l[])

    def line_render(self, y: Int) raises -> String:
        if self._cell[] == None:
            return ""
        var l = self._cell[][].line(y)
        if l == None:
            return ""
        return line_render(l[])


def _rect_wh(x: Int, y: Int, w: Int, h: Int) -> Rectangle:
    from tui.term.buffer import rect

    return rect(x, y, w, h)


def new_window(
    width: Int, height: Int, method: Optional[WidthMethod] = Optional[WidthMethod](None)
) raises -> Window:
    """NewWindow(width, height, method): a root window; nil method means
    wcwidth (upstream default)."""
    if method == None:
        return Window(width, height, WidthMethod(WC_WIDTH))
    return Window(width, height, method[])
