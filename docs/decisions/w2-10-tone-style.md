# W2.10 — tone keys wired into `style.Color`; `monokai_spectrum` (TONE-050..TONE-063)

Task W2.10 (spec 07-tone.md §4 "Integration with styles" + TONE-063,
README decision D8; elviskahoro/tui#32). Records the design calls that
the spec left open or that the Mojo 1.2 dialect forced.

## Q2 resolved: overloads in the style layer, not a `ColorLike` trait

Spec 07 §6 Q2 offered two shapes for `Key -> style.Color` — an implicit
constructor, or a `ColorLike` trait defined in style and implemented by
tone (the recommendation) — requiring only "no dependency cycle".

The trait shape is not viable in Mojo 1.2: cross-module trait dispatch
through a generic function crashes at runtime (W0.2 spike finding,
recorded in `src/tea/program.mojo`). A generic
`blend_1d[S: ColorLike]` called with `tui.tone.Key` from another module
is exactly that pattern. There is also no user-defined implicit
conversion between structs in this dialect, so an "implicit constructor"
does not exist either.

Resolution: the wiring is **concrete `Key` overloads in
`tui.style.color`** (`to_color` plus `Key` overloads of `blend_1d`,
`blend_2d`, `alpha`, `darken`, `lighten`, `complementary`,
`is_dark_color`). This inverts the import direction the spec sketched
(`tui.style.color` imports `tui.tone.key` for the `Key` type), which is
the layering upstream *effectively* has — lipgloss accepts `Key` only
through Go's `color.Color` interface, and tone's own CLI is the side
that imports lipgloss. Q2's actual constraint still holds: no cycle.
`tui.tone.key` imports nothing from `tui.style`; the only tone → style
edge is `tui.tone.monokai` (the palette needs the `Color` type) and the
future tone CLI guide (elviskahoro/tui#74). The module graph stays a
DAG.

When trait dispatch is fixed upstream, the overloads can collapse into
the recommended `ColorLike` trait without changing any call site; the
W2.4/W2.5 Style setters should copy the overload pattern until then.

## TONE-050 (acceptance without call-site conversion)

Delivered for every colour position that exists in the style layer
today: blend stops and the W2.2 utilities. The setter slots TONE-050
enumerates (foreground, background, underline colour, border colours,
margin background) plus the `LightDark`/`Complete` choosers land with
W2.4/W2.6 and take the same overload pattern; mixed key/colour argument
combinations (e.g. `LightDark(light_key, dark_color)`) are answered
there too.

## TONE-051 (same SGR as `Color("#RRGGBB")`)

`to_color(key)` is exactly `color(key.hex())` — same closed RGB value,
pinned for all 79 keys in `test_w02_10_tone_051_...` including the
spec's Charple example (107, 80, 255). Because there is only one
`Color` value involved (no separate key rendering path), SGR byte
equality follows once the W2.5 render pipeline exists; the byte-level
goldens are committed and manifest-mapped
(`tests/goldens/tone/style/fg_charple.*`, `all_keys.*`,
`fg_charple_bg_sash.*`) and their comparison runs with W2.5
(`all_slots.*` additionally needs W2.6 borders/margins).

## TONE-052 (downsampling stays in the style layer)

Tone carries no per-profile fallback data: `Key` exposes only
`name/hex/rgb/rgba16` and `tui.tone` defines nothing profile-shaped.
A key converts to exactly one straight RGB colour, so the W2.3
downsampling and W2.5 profile-aware rendering treat it identically to
any hex-parsed colour. The `blend/bars.ansi256|truecolor.golden` files
(requiring profile-aware rendering) run with W2.3/W2.5.

## TONE-053 (keys as blend stops)

`blend_1d`/`blend_2d` accept `List[Optional[Key]]` directly (nil
passthrough and slice semantics unchanged — the overloads convert stops
and delegate). Byte-exact against all 7 rows of
`tests/goldens/tone/blend/blend1d.json`, including spec §5 item 7
(4 steps Hazy→Blush) and the CLI's Bok→Zest blend, compared as the
colour each expected hex parses to (the runner has no golden-file
reader; embedding precedent `tests/tone_golden_data.mojo`).

## TONE-063 (`monokai_spectrum`)

`tui.tone.monokai` provides the ten D8 roles as `tui.style.Color` RGB
values (`MonokaiSpectrum` struct, `monokai_spectrum()`, field order =
D8 table order), pinned to the README D8 hexes in
`test_w02_10_tone_063_...` via `color("#rrggbb")`. Per D8 the default
themes (W5.7/W5.9/W5.1) resolve their colours from this palette; that
wiring lands with those waves — the themes do not exist yet, so the
"each default theme resolves from the palette" check of spec §5 item 9
is assigned there. CharmTone keys stay available untouched
(`keys()` still 79, aliases intact).

## Invalid keys (spec 07 Q1, unchanged)

`to_color` and every overload route through `Key.rgb()`, which raises
`Error("invalid color key N")` — the exact Go panic text recorded in
`tests/goldens/tone/invalid.json`.
