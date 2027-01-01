"""tui.style.canvas: canvas, layers and compositing (task W2.8, spec 01 §4.16).

Mojo port of `charm.land/lipgloss/v2` `canvas.go` and `layer.go` at the
pinned commit a79c946156da0e2998027c6c208d0828e9661f8e: `Canvas` (a cell
buffer that composes and draws `Drawable`s, with `Render` trimming trailing
spaces), `Layer` (a pure content/id/x/y/z/children tree), `LayerHit`, and
the `Compositor` (flatten, z-ordered draw, hit testing, `Refresh`).
Upstream is read for behaviour only. The two upstream files are combined
into one module because `Canvas.Compose` needs `Compositor`/`Layer` and
`Compositor.Render` needs `Canvas`; Mojo has no circular imports.

Go `*Layer` aliasing — mutate a layer after `NewCompositor`, then
`Refresh` — is kept through a shared `ArcPointer[LayerData]` cell, the D15
handle pattern `tui.pflag` uses for `*Flag`. Copies of a `Layer` share the
same tree node. Go's `nil` child (the `AddLayers` panic) is an explicit
`nil_layer()` marker value; Mojo has no nil pointers, and wrapping every
child in `Optional` would break the plain-`Layer` variadic used by
`new_layer`/`new_compositor`.

Adaptation of Go's `CellAt(x, y).Content = s` pointer mutation (used by
the canvas goldens): `Canvas.set_cell_content(x, y, s)` writes the content
of the buffer cell in place, leaving width, style and link untouched —
exactly what the pointer write does upstream.

Spec corrections recorded in docs/spec-corrections.md:
- STY-191: upstream's z sort is unstable (`slices.SortFunc`); the spec MUST
  is a stable sort and the generator's own `hit.json` records
  `mixed_z_many_stable_expectation`, so this is a D6 deviation: the port
  sorts stably (z, then flatten order) and the two golden fields that
  pinned Go's unstable artifacts are replaced with the fixed expectations.
- STY-194, STY-195: layers draw at absolute coordinates onto a
  `bounds.Dx() x bounds.Dy()` canvas rooted at (0,0), so content outside
  that window is clipped, at negative offsets and at positive offsets
  past the bounds size alike. Spec error — follow golden: the spec's "keep
  parity" note already says this and the goldens pin it.
"""

from std.collections import Dict, List
from std.memory import ArcPointer

from tui.style.text import height as _content_height
from tui.style.text import width as _content_width
from tui.term.buffer import (
    Rectangle,
    Screen,
    ScreenBuffer,
    new_screen_buffer,
    pos,
    rect,
    trim_space,
)
from tui.term.cell import Cell
from tui.term.styled import new_styled_string
from tui.term.width import GRAPHEME_WIDTH, WidthMethod


# ---------------------------------------------------------------------------
# Rectangle union (image.Rectangle.Union)


def rect_union(a: Rectangle, b: Rectangle) -> Rectangle:
    """`image.Rectangle.Union`: the smallest rectangle covering both; an
    empty operand drops out of the union."""
    if a.empty():
        return b
    if b.empty():
        return a
    return Rectangle(
        pos(min(a.min.x, b.min.x), min(a.min.y, b.min.y)),
        pos(max(a.max.x, b.max.x), max(a.max.y, b.max.y)),
    )


# ---------------------------------------------------------------------------
# Layer (layer.go)


struct LayerData(Copyable, Movable):
    """The mutable payload behind a `Layer` handle (Go's `Layer` struct)."""

    var id: String
    var content: String
    var width: Int
    var height: Int
    var x: Int
    var y: Int
    var z: Int
    var is_nil: Bool
    var layers: List[ArcPointer[LayerData]]

    def __init__(out self):
        self.id = ""
        self.content = ""
        self.width = 0
        self.height = 0
        self.x = 0
        self.y = 0
        self.z = 0
        self.is_nil = False
        self.layers = List[ArcPointer[LayerData]]()


struct Layer(Copyable, Movable):
    """A visual layer: content, id, x/y/z and children (layer.go).

    A shared handle over one `LayerData` cell; Go's `*Layer` aliasing
    (`l2.X(5)` after `NewCompositor(l1, l2)` is visible to `Refresh`)
    survives because every copy points at the same payload.
    """

    var _cell: ArcPointer[LayerData]

    def __init__(out self, var cell: ArcPointer[LayerData]):
        self._cell = cell^

    def copy(self) -> Self:
        """A handle copy sharing the same payload (Go `*Layer` copy)."""
        var out = Layer(self._cell)
        return out^

    # -- getters ----------------------------------------------------------

    def get_content(self) -> String:
        return self._cell[].content.copy()

    def get_id(self) -> String:
        return self._cell[].id.copy()

    def get_x(self) -> Int:
        return self._cell[].x

    def get_y(self) -> Int:
        return self._cell[].y

    def get_z(self) -> Int:
        return self._cell[].z

    def width(self) -> Int:
        """The union width recomputed by the last `AddLayers` (STY-188)."""
        return self._cell[].width

    def height(self) -> Int:
        """The union height recomputed by the last `AddLayers` (STY-188)."""
        return self._cell[].height

    def is_nil(self) -> Bool:
        """True for the `nil_layer()` marker (Go's nil `*Layer`)."""
        return self._cell[].is_nil

    def children(self) -> List[Layer]:
        var out = List[Layer]()
        for child in self._cell[].layers:
            out.append(Layer(child))
        return out^

    # -- setters (builder style, mutating the shared payload) -------------

    def id(self, id: String) -> Self:
        var out = self.copy()
        out._cell[].id = id
        return out^

    def x(self, x: Int) -> Self:
        var out = self.copy()
        out._cell[].x = x
        return out^

    def y(self, y: Int) -> Self:
        var out = self.copy()
        out._cell[].y = y
        return out^

    def z(self, z: Int) -> Self:
        var out = self.copy()
        out._cell[].z = z
        return out^

    # -- tree operations ----------------------------------------------------

    def add_layers(self, *layers: Layer) raises -> Self:
        """`AddLayers`: append children, then recompute width/height as the
        union of own content bounds and all descendants (STY-188). A nil
        child fails with Go's exact panic text (STY-189)."""
        var out = self.copy()
        var i = 0
        while i < len(layers):
            var child = layers[i].copy()
            if child.is_nil():
                raise Error("layer at index " + String(i) + " is nil")
            out._cell[].layers.append(child._cell)
            i += 1
        out._recompute_size()
        return out^

    def _recompute_size(mut self):
        var area = self._bounds_with_offset(0, 0)
        self._cell[].width = area.dx()
        self._cell[].height = area.dy()

    def get_layer(self, id: String) -> Optional[Layer]:
        """`GetLayer`: depth-first over self then children; empty id finds
        nothing (STY-190)."""
        if len(id.bytes()) == 0:
            return Optional[Layer](None)
        if self.get_id() == id:
            return Optional[Layer](self.copy())
        for child in self._cell[].layers:
            var found = Layer(child).get_layer(id)
            if found != None:
                return found.copy()
        return Optional[Layer](None)

    def max_z(self) -> Int:
        """`MaxZ`: the max z over this layer and its subtree (STY-190)."""
        var max_z = self.get_z()
        for child in self._cell[].layers:
            var child_max = Layer(child).max_z()
            if child_max > max_z:
                max_z = child_max
        return max_z

    def _bounds_with_offset(self, parent_x: Int, parent_y: Int) -> Rectangle:
        """`boundsWithOffset`: own content bounds at the absolute offset,
        unioned with every descendant's."""
        var abs_x = self.get_x() + parent_x
        var abs_y = self.get_y() + parent_y
        var w = _content_width(self.get_content())
        var h = _content_height(self.get_content())
        var bounds = Rectangle(pos(abs_x, abs_y), pos(abs_x + w, abs_y + h))
        for child in self._cell[].layers:
            bounds = rect_union(bounds, Layer(child)._bounds_with_offset(abs_x, abs_y))
        return bounds

    # -- drawing -------------------------------------------------------------

    def draw[T: Screen](self, mut scr: T, area: Rectangle) raises:
        """`Draw`: the content as a `StyledString` into the area (STY-192)."""
        var content = self.get_content()
        var ss = new_styled_string(content)
        ss.draw(scr, area)


def new_layer(content: String, *children: Layer) raises -> Layer:
    """`NewLayer(content, layers...)`: children are added (nil-checked like
    `AddLayers`) and width/height are the union bounds (layer.go)."""
    var data = LayerData()
    data.content = content
    var l = Layer(ArcPointer[LayerData](data^))
    var i = 0
    while i < len(children):
        var child = children[i].copy()
        if child.is_nil():
            raise Error("layer at index " + String(i) + " is nil")
        l._cell[].layers.append(child._cell)
        i += 1
    l._recompute_size()
    return l^


def nil_layer() -> Layer:
    """The nil `*Layer` marker for `add_layers` (STY-189's panic case)."""
    var data = LayerData()
    data.is_nil = True
    return Layer(ArcPointer[LayerData](data^))


# ---------------------------------------------------------------------------
# LayerHit (layer.go)


@fieldwise_init
struct LayerHit(Copyable, Movable):
    """The result of a compositor hit test (layer.go `LayerHit`)."""

    var id: String
    var layer: Optional[Layer]
    var bounds: Rectangle

    def empty(self) -> Bool:
        """`Empty`: true when no layer was hit."""
        return self.layer == None

    def get_id(self) -> String:
        """`ID`: the hit layer's id ("" for an empty hit)."""
        return self.id

    def get_layer(self) -> Optional[Layer]:
        """`Layer`: the hit layer, or None."""
        return self.layer.copy()

    def get_bounds(self) -> Rectangle:
        """`Bounds`: the hit layer's bounds (zero rectangle when empty)."""
        return self.bounds


def empty_hit() -> LayerHit:
    """The zero `LayerHit` (empty, zero bounds)."""
    return LayerHit("", Optional[Layer](None), rect(0, 0, 0, 0))


# ---------------------------------------------------------------------------
# Compositor (layer.go)


@fieldwise_init
struct CompositeLayer(Copyable, Movable):
    """A flattened layer with absolute position and bounds."""

    var layer: Layer
    var abs_x: Int
    var abs_y: Int
    var bounds: Rectangle


struct Compositor(Copyable, Movable):
    """`Compositor`: a layer hierarchy flattened once, sorted by z, with
    bounds as the union (STY-191)."""

    var root: Layer
    var layers: List[CompositeLayer]
    var index: Dict[String, Layer]
    var _bounds: Rectangle

    def __init__(out self):
        # `NewLayer("")` inlined (LayerData default) to keep this
        # constructor non-raising.
        self.root = Layer(ArcPointer[LayerData](LayerData()))
        self.layers = List[CompositeLayer]()
        self.index = Dict[String, Layer]()
        self._bounds = rect(0, 0, 0, 0)

    def _clone(self) raises -> Self:
        """A field copy (root handle shared, flattened list and index
        deep-copied); named `_clone` because a user `copy` here would
        overload the synthesized one."""
        var out = Compositor()
        out.root = self.root.copy()
        out.layers = List[CompositeLayer]()
        for cl in self.layers:
            out.layers.append(cl.copy())
        out.index = Dict[String, Layer]()
        for key in self.index.keys():
            out.index[key.copy()] = self.index[key].copy()
        out._bounds = self._bounds
        return out^

    def add_layers(self, *layers: Layer) raises -> Self:
        """`AddLayers`: add to the root (nil children fail with Go's panic
        text, indexed within these arguments) and re-flatten."""
        var out = self._clone()
        var i = 0
        while i < len(layers):
            var child = layers[i].copy()
            if child.is_nil():
                raise Error("layer at index " + String(i) + " is nil")
            out.root._cell[].layers.append(child._cell)
            i += 1
        out.root._recompute_size()
        out._flatten()
        return out^

    def _flatten(mut self):
        """`flatten`: collect layers with absolute positions, stably sort
        by z (equal z keeps flatten order), index non-empty ids, and
        union the bounds (STY-191)."""
        self.layers = List[CompositeLayer]()
        self.index = Dict[String, Layer]()
        self._flatten_recursive(self.root.copy(), 0, 0)

        # Stable insertion sort by z: elements move only past strictly
        # greater z values, so equal-z layers keep flatten order (the
        # STY-191 MUST; upstream's unstable sort is the D6 deviation).
        var n = len(self.layers)
        var i = 1
        while i < n:
            var j = i - 1
            var key_z = self.layers[i].layer.get_z()
            while j >= 0 and self.layers[j].layer.get_z() > key_z:
                j -= 1
            if j + 1 != i:
                var item = self.layers.pop(i)
                self.layers.insert(j + 1, item^)
            i += 1

        if n > 0:
            var b = self.layers[0].bounds
            var k = 1
            while k < n:
                b = rect_union(b, self.layers[k].bounds)
                k += 1
            self._bounds = b

    def _flatten_recursive(mut self, layer: Layer, parent_x: Int, parent_y: Int):
        """`flattenRecursive`: own bounds at the absolute offset, index by
        non-empty id, then recurse into children (offsets summed, z is
        NOT summed — STY-191)."""
        var abs_x = layer.get_x() + parent_x
        var abs_y = layer.get_y() + parent_y
        var w = _content_width(layer.get_content())
        var h = _content_height(layer.get_content())
        var bounds = Rectangle(pos(abs_x, abs_y), pos(abs_x + w, abs_y + h))
        self.layers.append(CompositeLayer(layer.copy(), abs_x, abs_y, bounds))
        var lid = layer.get_id()
        if len(lid.bytes()) > 0:
            self.index[lid] = layer.copy()
        for child in layer.children():
            self._flatten_recursive(child, abs_x, abs_y)

    def bounds(self) -> Rectangle:
        """`Bounds`: the overall union bounds of all layers (STY-191)."""
        return self._bounds

    def draw[T: Screen](self, mut scr: T, area: Rectangle) raises:
        """`Draw`: layers in z order, skipping bounds that do not overlap
        the target area; each layer draws into its own bounds (STY-192)."""
        var i = 0
        while i < len(self.layers):
            var cl = self.layers[i].copy()
            if cl.bounds.overlaps(area):
                cl.layer.draw(scr, cl.bounds)
            i += 1

    def hit(self, x: Int, y: Int) -> LayerHit:
        """`Hit`: the highest-z layer with a non-empty id whose bounds
        (min inclusive, max exclusive) contain the point, else an empty
        hit (STY-193)."""
        var pt = pos(x, y)
        var i = len(self.layers) - 1
        while i >= 0:
            var cl = self.layers[i].copy()
            if len(cl.layer.get_id().bytes()) > 0 and pt.in_rect(cl.bounds):
                return LayerHit(cl.layer.get_id(), cl.layer.copy(), cl.bounds)
            i -= 1
        return empty_hit()

    def get_layer(self, id: String) raises -> Optional[Layer]:
        """`GetLayer`: by id through the flatten index; empty ids and
        unknown ids return None (STY-191)."""
        if len(id.bytes()) == 0:
            return Optional[Layer](None)
        if id in self.index:
            return Optional[Layer](self.index[id].copy())
        return Optional[Layer](None)

    def refresh(mut self):
        """`Refresh`: re-flatten after mutating the layer tree (STY-194)."""
        self._flatten()

    def render(self) raises -> String:
        """`Render`: draw onto a fresh `bounds.Dx() x bounds.Dy()` canvas
        rooted at (0,0) and render it (STY-194)."""
        var w = self._bounds.dx()
        var h = self._bounds.dy()
        var canvas = new_canvas(w, h)
        var out = canvas.compose(self)
        return out.render()


def new_compositor(*layers: Layer) raises -> Compositor:
    """`NewCompositor(layers...)`: an empty root wrapping the layers,
    flattened once (STY-191)."""
    var c = Compositor()
    var i = 0
    while i < len(layers):
        var child = layers[i].copy()
        if child.is_nil():
            raise Error("layer at index " + String(i) + " is nil")
        c.root._cell[].layers.append(child._cell)
        i += 1
    c.root._recompute_size()
    c._flatten()
    return c^


# ---------------------------------------------------------------------------
# Canvas (canvas.go)


struct Canvas(Copyable, Movable, Screen):
    """`Canvas`: a cell buffer that composes and draws layers/compositors,
    readable and renderable as a styled string (canvas.go; STY-185)."""

    var scr: ScreenBuffer

    def __init__(out self, width: Int, height: Int):
        self.scr = new_screen_buffer(width, height)
        # `c.scr.Method = ansi.GraphemeWidth`.
        self.scr.method = WidthMethod(GRAPHEME_WIDTH)

    def __init__(out self, var scr: ScreenBuffer):
        self.scr = scr^

    def copy(self) -> Self:
        var out = Canvas(self.scr.copy())
        return out^

    # -- Screen contract (uv.Screen) ---------------------------------------

    def bounds(self) raises -> Rectangle:
        return self.scr.bounds()

    def cell_at(self, x: Int, y: Int) raises -> Optional[Cell]:
        return self.scr.cell_at(x, y)

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]) raises:
        self.scr.set_cell(x, y, c)

    def width_method(self) raises -> WidthMethod:
        return self.scr.method

    # -- buffer delegation (STY-185) ----------------------------------------

    def width(self) -> Int:
        return self.scr.width()

    def height(self) -> Int:
        return self.scr.height()

    def resize(mut self, width: Int, height: Int) raises:
        # `c.scr.Resize`: promoted from the embedded RenderBuffer upstream.
        self.scr.render.resize(width, height)

    def clear(mut self):
        # `c.scr.Clear`: promoted from the embedded RenderBuffer upstream.
        self.scr.render.clear()

    def set_cell_content(mut self, x: Int, y: Int, content: String):
        """Adaptation of Go's `CellAt(x, y).Content = s`: write the content
        of the cell in place, leaving width/style/link untouched. Out of
        range is a no-op (Go would panic on the nil pointer)."""
        if x < 0 or x >= self.width() or y < 0 or y >= self.height():
            return
        self.scr.render.buffer.lines[y][x].content = content

    # -- composition (STY-187) ------------------------------------------------

    def compose(mut self, layer: Layer) raises -> Self:
        """`Compose(d)`: draw the layer over the full bounds; later draws
        appear on top (the layer's own X/Y are ignored by Compose)."""
        var area = self.bounds()
        layer.draw(self, area)
        var out = self.copy()
        return out^

    def compose(mut self, comp: Compositor) raises -> Self:
        """`Compose(d)` for a compositor: its z-ordered draw over the full
        bounds."""
        var area = self.bounds()
        comp.draw(self, area)
        var out = self.copy()
        return out^

    # -- drawing (uv.Drawable via Buffer.Draw) -------------------------------

    def draw[T: Screen](self, mut scr: T, area: Rectangle) raises:
        """`Draw`: the canvas onto a screen within the area — the port of
        `Buffer.Draw`: empty areas and non-overlapping areas are skipped,
        zero/placeholder cells are skipped, and cells advance by
        `max(width, 1)`."""
        if area.empty():
            return
        var target = scr.bounds()
        if not area.overlaps(target):
            return
        var y = area.min.y
        while y < area.max.y:
            var x = area.min.x
            while x < area.max.x:
                var c = self.scr.cell_at(x - area.min.x, y - area.min.y)
                if c == None or c.value().is_zero():
                    x += 1
                    continue
                scr.set_cell(x, y, c)
                var w = c.value().width
                if w <= 0:
                    w = 1
                x += w
            y += 1

    # -- rendering (STY-186) ---------------------------------------------------

    def render(self) raises -> String:
        """`Render`: serialize the buffer to a styled string with trailing
        spaces trimmed per line, rows joined by `\\n`."""
        return trim_space(self.scr.render.render())


def new_canvas(width: Int, height: Int) -> Canvas:
    """`NewCanvas(w, h)`: a grapheme-width cell buffer (STY-185)."""
    return Canvas(width, height)
