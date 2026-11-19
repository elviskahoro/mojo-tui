# W2.6 — Borders, padding, margin, alignment, height (decision notes)

Task W2.6 of the tui work breakdown (SanhedrinTech/bristol-ventures#19,
issue elviskahoro/tui#28): spec 01 §4.11 (borders), §4.12 (padding,
margin, whitespace chars) and §4.13 (alignment and height), ported from
`charm.land/lipgloss/v2` `borders.go` and the padding/margin/alignment
parts of `style.go`/`align.go` already landed by W2.4/W2.5. Behaviour is
pinned byte-for-byte by the committed lipgloss goldens (D16).

## Layout

- `src/style/borders.mojo` (landed W2.4): the `Border` struct, the ten
  presets, `GetTopSize`/`Right`/`Bottom`/`Left`, `max_rune_width`.
  W2.6 consumes them from the render pipeline; no changes needed.
- `src/style/render.mojo` (landed W2.5, extended here):
  `align_text_vertical` now matches upstream's switch exactly — Top
  appends, Bottom prepends, and any position other than
  Top/Center/Bottom returns the string unchanged (upstream `align.go`
  has no default case, so quarter positions are no-ops, STY-161).
- `src/style/style.mojo`: `_set_int` keeps the border blend offset
  unclamped like upstream `set.go` (a negative offset rotates the
  gradient the other way; `borderBlend` normalises with `r %= n` and
  `r += n`, STY-143). All other int props still clamp negatives to 0.
- `src/style/color.mojo`: **the XYZ matrices are now go-colorful v1.2.0's
  exact double-precision coefficients** (see below); this was the one
  real W2.6 code change outside the test surface.
- `tests/w26_border_layout_data.mojo` + `tools/style/gen_w26_data.py`:
  the in-scope golden expectations, generated from
  `tests/goldens/lipgloss/**` (selection rule below).
- `tests/test_w26_border_layout.mojo`: the case constructions and 16
  family tests covering every requirement ID in their names, plus
  `test_w26_all_goldens` as a safety net.

## Decisions

- **Golden selection.** In scope: every lipgloss golden whose MANIFEST
  row pins at least one of STY-135..STY-147, STY-150..STY-154,
  STY-160..STY-161 — `border/**` (sides, default_sides, wide_content,
  presets, color, blend, size, custom, box), `layout/padding`,
  `layout/margin`, `layout/align`. Excluded: `border/blend/one_is_fg`
  (pins only STY-064, W2.4) and `text/wrap.json` (§4.15, W2.7); STY-155
  .. STY-159 do not exist in the spec (the numbering jumps from 154 to
  160), so the MANIFEST grep drives the selection.
- **Off-by-one blend bytes — go-colorful matrix precision (the real
  fix).** `blend/width_padding` failed by exactly one in one channel
  (bottom-left corner R 161 expected, 160 produced) while every other
  blend golden passed. The cause was the CIELAB round-trip matrices:
  the port had used the 4-decimal textbook constants
  (`0.4124564…`, `3.2404542…`), but go-colorful v1.2.0 `colors.go`
  `LinearRgbToXyz`/`XyzToLinearRgb` use full double-precision constants
  (`0.41239079926595948…`, `3.2409699419045214…`, …). Reproducing the
  golden gradient in Python with the exact constants matches all 38
  perimeter colours byte-for-byte; with the rounded constants index 34
  lands on the 160/161 rounding boundary. `src/style/color.mojo` now
  carries the exact constants (this also touches every other Lab
  consumer — `is_dark_color`, `blend_1d`, `blend_2d` — so the full
  suite was re-run: W2.2/W2.4/W2.5 goldens stay green; no golden pins a
  value where the two constant sets disagree).
- **Unused gradient slots.** Upstream `borderBlend` slices the perimeter
  gradient into top `width+2`, right `height`, bottom `width+2`, left
  `height`, but `renderHorizontalEdge` only ever draws `width` cells for
  an edge (corner widths subtracted), so with side glyphs on, two top
  and two bottom gradient slots are never drawn. The port slices
  identically and the unused slots simply stay unconsumed — verified
  against `blend/width_padding`, which is the golden that exposes the
  index mapping (bottom-left corner = gradient[34], bottom edge drawn
  right-to-left in the gradient, left side reversed).
- **STY-143 negative offsets.** Spec says rotate by `-offset` (mod n);
  upstream `set.go` stores the offset unclamped, so `-3` reaches
  `borderBlend` as `+3` after negation and normalisation. `_set_int`
  therefore exempts the blend offset key from the negative clamp
  (tab width was already exempt, STY-059). `blend/offset_neg3` pins it.
- **No spec corrections this wave.** Issue #20 §2 lists no golden/spec
  contradiction for STY-135..STY-161, and all in-scope goldens pass
  byte-exact with no D6 deviations; `docs/spec-corrections.md` is
  unchanged by W2.6.
- **Pre-existing worktree artifact (not from this task, left
  uncommitted):** on case-insensitive filesystems
  `tests/goldens/cobra/exec/suggest/typo_timeS.json` and
  `typo_TIMES.json` collide and one always shows modified (see W0.4's
  d7ac679 and tests/goldens/README.md); the git index holds both blobs
  correctly.
