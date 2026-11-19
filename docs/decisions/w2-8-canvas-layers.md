# W2.8 design notes: canvas, layers, compositing

Task W2.8 (spec 01 §4.16; goldens `tests/goldens/lipgloss`, D16). New
module `src/style/canvas.mojo` ports lipgloss `canvas.go` (`Canvas`) and
`layer.go` (`Layer`, `LayerHit`, `Compositor`). Tests:
`tests/test_w28_canvas.mojo`, `tests/test_w28_layer.mojo`, with the
golden expectations generated into `tests/w28_canvas_data.mojo` /
`tests/w28_layer_data.mojo` by `tools/style/gen_w28_data.py`.

## Semantics decided by the goldens

- **Bounds union drops empty operands (Go `image.Rectangle.Union`).**
  `flatten` seeds the overall bounds with the *first* flattened layer —
  the empty root — and unions each next layer. Upstream `Union` returns
  the other operand unchanged when one is empty, so the empty root's
  zero-width bounds never reach the union; the compositor bounds are
  exactly the layers' union (`layer/hit.json` bounds `[0,0,5,4]`,
  `layer/children_offsets.golden`: min `(2,1)` — the root's `(0,0)-(0,1)`
  vanishes). `rect_union` ports the empty-operand special case; a plain
  min/max union would be 1 wider/taller and clip differently.
- **`Compositor.Render` draws at absolute coordinates on an
  origin-rooted canvas (STY-194/195, spec error — follow golden).** The
  canvas is `bounds.Dx() x bounds.Dy()` rooted at `(0,0)` while every
  layer draws at its *absolute* bounds. Content at negative coordinates
  is clipped (`layer/negative_offset`, `layer/only_negative`), and — the
  part issue #20 flags — so is content at positive offsets past the
  bounds size: the only layer of `layer/positive_offset_only` at
  `X(3).Y(2)` does not even overlap the canvas and renders blank, and
  the GC layer at absolute `(7,7)` is lost in
  `layer/children_offsets`. The spec's STY-195 "keep parity" note
  already says this; recorded in `docs/spec-corrections.md`.
- **STY-191's z sort is stable in the port (D6 deviation — fixed).**
  Upstream uses `slices.SortFunc`, which is *unstable*; for the 40-layer
  `mixed_z_many` scene Go's pdqsort happens to draw `R` (M17) where the
  STY-191 MUST ("stably sort by z ascending") gives `M` (M38, the last
  z=2 layer in flatten order) — and the golden's own companion field
  `mixed_z_many_stable_expectation` records `M38` as the intended
  result. Reproducing `R`/`M17` byte for byte would mean porting Go's
  pdqsort artifacts, which are unspecified behaviour for equal keys, so
  the port treats the unstable order as the upstream bug: `_flatten`
  runs an insertion sort that only moves elements past *strictly
  greater* z values (equal z keeps flatten order), the golden
  `layer/mixed_z_many.golden` is replaced with the fixed expectation
  `M`, and `layer/hit.json`'s `mixed_z_many_hit_0_0` with `M38`
  (`equal_z_many` is unaffected: insertion order already puts L29 last).
  Recorded in `docs/spec-corrections.md`.
- **`Layer.width/height` are union bounds, not content size (STY-188).**
  `AddLayers` recomputes them as `boundsWithOffset(0,0).Dx/Dy()` — the
  union of own content bounds at `(x,y)` and all descendants. The
  hit.json `layerInfo` rows pin it: root reports 5x4 (subtree union),
  `a` 4x2 (content only, no children), `b` 2x2 (child inside own
  bounds). `NewLayer(content)` itself calls `AddLayers` with no
  children, so a fresh layer's size is its content size.
- **Hit skips empty ids, bounds are half-open (STY-193).** `Hit` scans
  the flattened list from highest index (highest z, ties by flatten
  order) down, skips layers with empty ids (the anonymous z=10 layer is
  never hit), and tests `min <= p < max`. An empty hit reports id `""`,
  `Empty() == true` and the zero rectangle `[0,0,0,0]`.
- **Spaces overwrite; half-covered wide cells blank (STY-192).** A
  layer's `Draw` clears its whole area first (`StyledString.Draw`), so
  plain spaces in an upper layer *replace* lower cells
  (`layer/transparent_spaces`), and when a narrow layer writes over a
  wide cell's placeholder half, `Line.Set` blanks the wide cell's lead
  half too (`layer/wide_overlap` row `" |好世界"`). Both come from the
  W1.8 buffer primitives; W2.8 only wires layers to them.
- **Canvas.Render = TrimSpace(buffer render) (STY-186).** Rows are the
  styled `Line.Render` output joined by `\n` (no trailing newline), then
  trailing spaces are cut per line — an all-space row becomes empty but
  stays (`canvas/empty` is `"\n"`, `layer/negative_offset` keeps its
  trailing blank row as a final `\n`).

## Dialect and API notes

- **One module for `canvas.go` + `layer.go`.** `Canvas.Compose` needs
  `Layer`/`Compositor` and `Compositor.Render` needs `Canvas`; Mojo has
  no circular imports, so both upstream files live in
  `src/style/canvas.mojo`.
- **`Layer` is a shared handle (D15 pattern).** Go's `*Layer` aliasing —
  mutate `l2.X(5).Z(-1)` after `NewCompositor(l1, l2)`; `Refresh` sees
  it, `Render` without `Refresh` stays stale (`layer/refresh.golden`) —
  is kept by making `Layer` a thin `ArcPointer[LayerData]` handle like
  `tui.pflag`'s `FlagRef`: every copy shares the payload, the fluent
  setters (`x/y/z/id`) mutate through the cell, and children are stored
  as `ArcPointer[LayerData]` in the payload. Compositor copies share the
  root handle, so `comp = comp.add_layers(...)` and post-hoc layer
  mutation both behave like Go's pointer graph.
- **`nil_layer()` instead of Go `nil`.** STY-189 pins
  `AddLayers(NewLayer("y"), nil)` panicking `"layer at index 1 is nil"`.
  Mojo has no nil pointers; wrapping every child in `Optional[Layer]`
  would break the plain-`Layer` variadic used by `new_layer` /
  `new_compositor` (packs cannot be forwarded element-wise through a
  type change), so a nil child is the explicit `nil_layer()` marker and
  `add_layers` raises `Error` with the exact panic text (the repo's
  convention for Go panics, e.g. tone `Hex()`).
- **`Canvas.set_cell_content` is the pointer-mutation port.** The
  generator writes cells through `c.CellAt(x, y).Content = "."`; the
  port cannot hand out mutable cell references, so
  `set_cell_content(x, y, s)` writes the buffer cell's content in place,
  leaving width/style/link untouched — exactly the pointer write.
  `cell_at` still returns copies for reads.
- **`Canvas` implements `tui.term.buffer.Screen`** (bounds/cell_at/
  set_cell/width_method) so `StyledString.draw[Canvas]` and the
  compositor's generic draws land directly in the canvas buffer, the
  same `mut scr: T` forwarding W1.8 established. The `Drawable` side of
  upstream (`Canvas.Draw` onto another screen) is ported as the generic
  `Canvas.draw[T: Screen]` with `Buffer.Draw`'s skip-empty/skip-overlap/
  advance-by-max(width,1) semantics.
- **Variadic forwarding is limited.** `f(pack...)` cannot forward a
  received pack into another variadic with different construction, so
  `new_compositor`/`Compositor.add_layers` loop over their pack and
  append children directly (with the same nil check and index). Tests
  build the 30/40-layer scenes by reassigning
  `comp = comp.add_layers(l)` — value semantics; the shared root makes
  it equivalent to Go's in-place mutation.
- **W1.8 `trim_space` bug fixed.** The port sliced strings at the byte
  level with `l[byte = n-1 : n]`, which asserts a codepoint boundary at
  the slice start and crashes on any multi-byte last grapheme
  (`Assert Error: String span starts on 8 which is not a codepoint
  boundary` — first exposed by `canvas/compose_wide_clip`). The
  trailing-`\r` and trailing-space checks now read the byte list
  directly; ASCII behaviour is unchanged (W1.8 goldens still pass).

## Coverage

Every golden whose MANIFEST row pins STY-185..STY-195 is transcribed:
9 canvas goldens, 14 layer scenes, the 56-point `hit.json` grid, the 5
`layerInfo` rows and the scalar hit extras (bounds, GetLayer results,
panic text, many-layer hits). Requirement IDs appear in the test names;
`test_w28_all_canvas_goldens` / `test_w28_all_layer_goldens` re-run every
generated case as a safety net.
