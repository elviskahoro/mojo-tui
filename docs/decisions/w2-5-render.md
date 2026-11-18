# W2.5 — Render pipeline and SGR emission (decision notes)

Task W2.5 of the tui work breakdown (SanhedrinTech/bristol-ventures#19,
issue elviskahoro/tui#27): the `Render` pipeline of spec 01 §4.9 and the
SGR emission of §4.10, ported from `charm.land/lipgloss/v2` a79c946
(`style.go` `Render` and friends) with the SGR/width primitives of
`charmbracelet/x/ansi` (pinned through lipgloss's go.mod) and the wrap
writer's pen state from `charmbracelet/ultraviolet`. Behaviour is pinned
byte-for-byte by 113 committed lipgloss goldens (D16); the width
measurements come from this repo's own tables (W0.3, D5).

## Layout

- `src/style/render.mojo` (new): `AnsiStyle` (x/ansi `Style`: ordered SGR
  parameter list, `styled`, colour parameter strings, OSC 8 hyperlinks),
  `wrap` (ansi `wrap` + the lipgloss `WrapWriter` pass with `PenState` /
  `LinkState`), `truncate`, `get_lines`, `align_text_horizontal` /
  `align_text_vertical`, `pad_left` / `pad_right`,
  `render_horizontal_edge`, `style_line_space_runs` (the per-grapheme
  space-styler walk), `BorderBlend`, and small string helpers.
- `src/style/style.mojo`: `render` is now the full upstream pipeline in
  upstream step order (value join → transform → no-props short-circuit →
  tabs → CRLF → inline → frame-adjusted size → wrap → SGR per line +
  hyperlink → padding → height → alignment → border → margins → MaxWidth
  → MaxHeight), plus `_maybe_convert_tabs`, `_apply_margins`,
  `_apply_border` and the border styling helpers.
- `tests/w25_render_data.mojo` + `tools/style/gen_w25_data.py`: the 113
  in-scope golden expectations, generated from
  `tests/goldens/lipgloss/**` (selection rule below).
- `tests/test_w25_render.mojo`: the case constructions and the family
  tests; `test_w25_all_goldens` re-runs everything as a safety net.

## Decisions

- **Golden selection.** In scope: every lipgloss golden whose MANIFEST row
  pins at least one of STY-100..STY-117 or STY-120..STY-129, which is how
  the spec assigns §4.9/§4.10 to W2.5 even when a golden also pins
  neighbouring requirements (layout/* and border/box/* files are included
  on exactly that basis). Excluded: `profile/writer/hyperlink.*` (pins
  STY-129 only in passing; its primary IDs STY-048/STY-050 are §4.4/§4.5,
  W2.3's colour-profile writer, not yet ported) and `text/wrap.json` (the
  public `Wrap` API surface, §4.15 = W2.7; the pipeline-internal wrap is
  still pinned here by `style/embedded/width_wrap_styled` and the
  `size/width_*` goldens).
- **Position / Underline as primitives in `render.mojo`.** The layout
  helpers take `Float64` positions and raw `UInt8` underline values so
  `render.mojo` does not import `style.mojo` (which imports it back for
  the pipeline). `Style.render` converts with `.value`.
- **The space-styler walk is parser-shaped, not cluster-shaped.** Upstream
  walks a line with `ansi.DecodeSequence`, so printable ASCII is consumed
  one byte at a time and multi-byte text enters grapheme clustering: `e` +
  U+0301 renders as a styled `e` followed by an unstyled combining mark
  (golden `underline/wide_and_emoji`), while a ZWJ emoji is one styled
  run. `style_line_space_runs` reproduces exactly that shape.
- **Pen state emission order.** `PenState.to_string` re-emits the
  accumulated SGR state in ultraviolet's fixed order (bold, faint, italic,
  blink, rapid blink, reverse, conceal, strikethrough, underline style,
  fg, bg, underline colour), which is what re-opens a style after a
  wrapped newline. The parameter reader covers every SGR form lipgloss
  emits; ITU T.416 colour-space forms are read as plain colours (byte
  identical for lipgloss-produced sequences).
- **Border blend.** The blend gradient machinery (`blend_1d` from W2.2,
  the offset rotation, the sliced per-edge gradients, per-grapheme styled
  runs) is ported for pipeline completeness, but no W2.5 golden pins it
  (STY-142/143 are §4.11, W2.6). `blend_1d` is `raises` in W2.2; the
  render chain is not, so `_border_blend` calls it under `try` and treats
  a failure as an empty gradient. That path is unreachable for colours
  that survived the W2.2 setters.
- **Mojo 1.2 compiler bug workaround.** Passing a `List[String]` element
  directly into a variadic parameter (`st.render(args[0])`) from inside a
  function that takes the style as a parameter crashes the compiler
  (KGEN). `_render` in the test copies the elements into locals first;
  the library code never hits the pattern (it always forwards concrete
  arguments). If the pattern is needed in `src/` later, copy to a local
  first.
- **Golden data embedding.** `tools/style/gen_w25_data.py` escapes ASCII
  control bytes and passes UTF-8 payload bytes through unchanged; an
  earlier draft re-encoded each byte with `chr()` and double-encoded every
  multi-byte golden (the test caught it immediately).

## Spec corrections

Recorded in `docs/spec-corrections.md`:

- STY-120 documents the underline-style parameter as one entry
  (`4` single, `4:2` double, ...), but upstream emits **both** the
  underline flag from `Underline(true)` and the style parameter from
  `UnderlineStyle`: single underlines are `ESC[4;4m` and curly is
  `ESC[4;4:3m` (goldens `underline/single`, `underline/curly`). The
  golden wins (this is a spec-precision error, not an upstream bug), so
  the port emits both.

## Deferred with rationale

- `style/transform/add_tab.golden` (STY-101, STY-103): the golden's
  transform is a custom `func(s string) string { return s + "\t!" }`.
  D2 (Mojo has no storable function values) makes `Transform` a closed
  set, so a tab-emitting transform is not expressible. The ordering claim
  it pins — the transform runs before tab conversion — is instead pinned
  by a unit port in `test_w25_sty_101_transform_runs_first`, and
  `transform/upper` + `transform/upper_bold_width` pin
  transform-before-wrap on the golden path. If W2.7 or a later task
  widens `Transform` (e.g. an append-suffix kind), the golden can be
  adopted unchanged.
