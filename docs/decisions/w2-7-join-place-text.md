# W2.7 design notes: join, place, width, truncation, wrapping

Task W2.7 (spec 01 §4.14-§4.15; goldens `tests/goldens/lipgloss`, D16).
New modules `src/style/layout.mojo` (join/place/whitespace) and
`src/style/text.mojo` (size, `WrapWriter`, `StyleRunes`, `StyleRanges` and
the `x/ansi` `Strip`/`Cut`/`TruncateLeft` ports); the public `Wrap` word
wrapper itself already exists as `tui.style.render.wrap` (W2.5) and is
now pinned by `text/wrap.json` plus the two raw wrap goldens.

## Semantics decided by the goldens

- **Go `math.Round`, not Mojo `round`.** The middle split arms
  (`JoinHorizontal`/`JoinVertical`/`PlaceHorizontal`/`PlaceVertical`)
  round `n * pos` half away from zero. Mojo's `round` is half-to-even,
  which differs exactly on the `.5` cases the goldens pin:
  `Place(8, 4, 0.5, ., "ab\ncde")` needs `round(2.5) == 3` and the
  `gap == 1, pos == 0.5` rows need `round(0.5) == 1`. `_go_round`
  implements it (`Int(x + 0.5)` for `x >= 0`; positions are clamped to
  `[0, 1]` first, STY-170).
- **`JoinHorizontal`'s "top" is lines below.** Upstream computes
  `split = round(n*pos)`, `top = n - split`, `bottom = n - top`, then
  prepends `extraLines[top:]` (that is `split` lines) and appends
  `extraLines[bottom:]` (`top` lines). So empty lines *above* = `split`,
  *below* = `n - split`: pos 0.25 with 3 missing lines is 1 above, 2
  below, and clamped -0.5 degenerates to Top through the middle arm.
  The spec's STY-165 prose names the variables the same way; the pinned
  example is unambiguous, so no spec correction is needed.
- **Exact 0.0/1.0 take the named arms; everything else (including
  out-of-range values) takes the middle arm with the clamped fraction**
  (STY-170). `JoinVertical(1.5, ...)` therefore produces the same bytes
  as `Right` via `split = round(w * 1.0) = w`, not by hitting the
  `Right` case.
- **The whitespace renderer always renders through its style**, even the
  zero style: `Style.render` on a style with no properties is tab
  conversion only (STY-102), which is exactly how upstream turns
  `gap=5` of tab chars plus a 5-space short fill into 25 spaces
  (`place/chars_tab.golden`). Zero-width runes (tab, ZWJ) advance the
  cycle by `max(1, width)` so they cannot loop forever; a wide rune that
  overshoots the target width is kept whole; a short accumulated string
  is padded with plain spaces (`place/chars_zwj.golden`: 5 ZWJ + 5
  spaces; `place/chars_wide.golden`: 3 語 = 6 cells).
- **`PlaceHorizontal` writes `getLines`-converted lines** (tabs → 4
  spaces, `\r\n` folded, STY-177) while **`PlaceVertical` counts height
  on the raw string** (`count("\n") + 1`) and writes it unchanged; the
  vertical blank lines are `ws.render(widest)` of the (already
  horizontally placed) block. `Place` is
  `PlaceVertical(PlaceHorizontal(...))` sharing one `WidthTables` set.
- **`StyleRunes` groups by rune (codepoint) index, not grapheme
  cluster** (upstream walks `[]rune`): matching index 0 of decomposed
  `"e\u0301x"` styles only the `e` (`text/style_runes.json`).
- **`StyleRanges` indices are cell positions on the ANSI-stripped
  string**, and `Cut = Truncate(TruncateLeft(...))` semantics mean a
  wide cluster crossing a boundary survives whole: range `[1, 3)` of
  `"你好世界"` yields bold `你` only. The gap text is `Cut` of the
  original (ANSI-preserving) string and the tail is `TruncateLeft`,
  which keeps escape sequences while dropping leading cells
  (`text/style_ranges.json` cases with embedded SGR).
- **`Width` splits on `\n` only and measures raw lines**: tabs and other
  C0 controls are 0 cells (`"a\tb"` is 2 wide), unlike `getLines`
  (STY-175/176 vs STY-177). `Height("") == 1`.
- **`WrapWriter`** is the incremental form of W2.5's one-shot
  `_wrap_writer` pass: pen/link state accumulates across `write` calls,
  each `\n` closes then re-opens them (link first, then SGR), `close`
  closes any open state, and `write` after `close` is a no-op returning
  `len(p)` (STY-179, `text/wrap_writer.json`). Upstream wraps an
  `io.Writer`; the port accumulates into an internal buffer exposed via
  `output()`. An escape sequence split across two writes is held back
  and emitted once complete (upstream's parser holds the partial
  sequence in parser state), so byte order matches.

## Naming and API divergences from upstream (Mojo §3.2 style)

- `lipgloss.Range` is `tui.style.StyleRange` (`new_range`) to avoid
  clashing with Mojo's builtin range machinery.
- `WithWhitespaceChars`/`WithWhitespaceStyle` are one
  `WhitespaceOptions(chars = "", style = Style())` struct (spec §3.2
  replaces functional options with keyword-defaulted fields).
- `WrapWriter(w io.Writer)` becomes a buffer struct with
  `write`/`close`/`output` (above).
- `math.Round` is `_go_round` (above); positions are `Position` values.

## Performance note

`Style.render` now builds its `WidthTables` lazily — after the
no-properties short-circuit (STY-102). The zero-style whitespace render
(the hot path of every place/join fill) hits exactly that path, so
`Place` with default options no longer pays a table copy per fill. The
lazy move is behaviour-neutral: the tables are unused before the
short-circuit returns.

## Verification

- `pixi run mojo run -I build -I . tests/test_w27_join_place.mojo` — 9
  tests: every join/place JSON row, every join/place/max raw golden.
- `pixi run mojo run -I build -I . tests/test_w27_text.mojo` — 7 tests:
  every size/wrap/runes/ranges row, the two raw wrap goldens and the
  wrap-writer golden.
- `pixi run test` — the full suite (W2.5 regression included).
- No spec contradictions found: every §4.14/§4.15 MUST matched the
  goldens byte for byte, so `docs/spec-corrections.md` gains no W2.7
  entry.
