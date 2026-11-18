# W2.4: style value semantics, getters, inherit (spec 01 §4.6-§4.8)

Task W2.4 (elviskahoro/tui#26, tracked in SanhedrinTech/bristol-ventures#19).
`src/style/style.mojo` + `src/style/borders.mojo` are the Mojo port of the
value half of lipgloss `style.go`/`set.go`/`get.go`/`unset.go`/`borders.go`;
behaviour is pinned by `tests/goldens/lipgloss/getters/getters.json` and
`inherit/getters.json` (61 getters per case; see `tools/style/gen_goldens.py`).
This note records the semantics the goldens pin, the coverage calls, and the
Mojo-dialect findings, so W2.5 (render pipeline) can build on `Style`
without re-deriving them.

## What the getter goldens pin

- **Empty style** (`empty`): every bool false, every int 0, every colour
  NoColor (reporting opaque black), padding/margin chars `' '`,
  `Border`/`BorderStyle` all-empty, blend empty, align Left/Top, frame 0.
- **Set-even-when-default** (STY-058): `bold_false`/`underline_false` show
  defaults at getter level; the observable is inheritance blocking
  (`inherit/bold_false_blocks`, STY-092) and `Underline(false)` storing
  `UnderlineStyle(None)` while staying "set" (STY-066/069/093).
- **Clamps** (STY-059/060): `width_neg`/`padding_neg` -> 0;
  `tab_neg` (`TabWidth(-5)`) -> -1 (`NO_TAB_CONVERSION`), `tab_zero` -> 0.
- **CSS shorthands** (STY-061-063): 1 arg all sides; 2 vertical+horizontal;
  3 top+horizontal+bottom; 4 clockwise; 0 or >4 a no-op for
  Padding/Margin/BorderForeground/BorderBackground, while `Border` with 0
  or >4 bools sets ALL side flags true (`border_5sides`).
- **Border sizes** (STY-080): border style set without any side flag -> 1
  per side regardless of glyph width (`border_style_custom_wide` pins this
  against a 2-cell CJK top edge); side flag off -> 0; otherwise the widest
  grapheme cluster among the side's three glyph slots
  (`border_custom_wide_all`: top "語" -> 2, bottom "ab" -> 1 because the
  two runes are each 1 cell, right "|" -> 1, left "" -> 0).
- **Getter quirks** (STY-076-078): Align/AlignHorizontal default Left
  (0.0), AlignVertical Top; `align_fraction` pins arbitrary fractions
  (0.25/0.75); ColorWhitespace false when unset even though rendering
  defaults true; TabWidth 0 when unset even though rendering uses 4;
  PaddingChar/MarginChar `' '` when unset or set to rune 0.
- **Underline** (STY-066/079): `GetUnderline` is `ul != UnderlineNone`
  regardless of the set bit; `Underline(true)` == `UnderlineStyle(Single)`;
  `UnsetUnderline` also resets the style to None
  (`underline_curly_then_unset`).
- **Hyperlink** (STY-067/083): params joined by `":"`
  (`"a=1:b=2"`); `UnsetHyperlink` clears both strings and bits.
- **SetString** (STY-068): joined by single spaces; `Value()` returns it;
  `String()` == `Render()`.
- **Inherit** (STY-088-093): everything set on the parent copies when the
  child has it unset, iterating keys bold..transform; margins and paddings
  never inherit (`no_padding_margin`); a set background promotes to the
  child's margin background when neither style set one
  (`bg_to_margin_bg*`); hyperlink and the string value never inherit
  (`no_link`, `no_value`); bools copy their bit value so an explicit false
  blocks (`bold_false_blocks`, STY-092/093).

## Coverage calls

- **STY-010** (deferred from W2.2): the value-level behaviour — nil colour
  to a setter stores an unset value, getter returns NoColor — is covered
  here via the `fg_nil` golden case and a unit round trip. Its render
  golden (`style/color/fg_nil.golden`) still lands with W2.5.
- **STY-090**: the 61 golden getters do not record MarginBackground, so
  the background -> margin-background rule (including the own-background
  and explicit-margin-background cases) is pinned by unit assertions in
  `test_w24_sty_090_margin_background_inheritance_unit`; the render
  goldens (`inherit/bg_to_margin_bg*.golden`,
  `layout/margin/bg_from_background.golden`) land with W2.5.
- Render goldens that mention §4.6-§4.8 IDs (`style/*`, `inherit/*`,
  `layout/*`, `border/blend/*`, `border/color/*`) exercise the W2.5 render
  pipeline and stay out of scope here; the getter goldens pin the same IDs
  at value level.
- `render` in `style.mojo` is deliberately the value-level slice upstream
  `String()` shares: stored value + arguments joined by single spaces, then
  the transform. SGR emission, layout, borders, margins and tab
  conversion are §4.9-§4.10 (W2.5).

## Spec contradictions

- **STY-057** asks for a bitset that "MUST hold at least 54 keys". The
  pinned upstream defines 50 prop keys (bold..linkParams, bits 0-49); what
  `attrs_test.go` actually pins is that the bitset is 64-bit so boolean
  props at bit index >= 32 (`borderLeftKey` = 32, `inlineKey` = 43)
  round-trip. Recorded in `docs/spec-corrections.md` as a spec error (the
  count is stale); the port uses a `UInt64` bitset with upstream's exact
  50 key bits and passes the golden `inline_border_left` case.
- Issue #20 §2 lists no §4.6-§4.8 requirement IDs, so no other golden
  contradictions were pending in scope.

## Mojo dialect notes (1.2.0, 2016d0cd) — additions to W2.2's list

- **`Style` cannot be `ImplicitlyCopyable`:** the border blend field owns a
  `List[Optional[Color]]`, and no `std` container is implicitly copyable
  (there is no implicitly-copyable container at all in this stdlib — no
  `Dictionary`, no `InlineArray` either). Value semantics therefore go
  through a hand-written `copy()` (which also serves as upstream's
  deprecated `Copy()`, STY-056): builders copy `self` and return the
  modified copy, and an assignment copy is spelled `var i = s.copy()`.
  Spec 01 §2's "copy = assignment" is unreachable in this dialect for
  list-owning types; noted for the spec upstreaming pass.
- A user-defined `copy` method **replaces** the synthesized `.copy()` the
  `Copyable` trait provides — accidentally, `def copy(self): return
  self.copy()` recurses infinitely (the compiler warns). The hand-written
  body must copy field-by-field and deep-copy the list.
- `owned self` / `inout self` / `owned` parameters do not parse; methods
  are `self` (borrowed) or `mut self`. `return out` from a local needs the
  explicit transfer `out^` once the type is not implicitly copyable.
- Callable types (`(String) raises -> Style`) are not valid parameter
  annotations (D2 confirmation from the consumer side); test helpers cannot
  take builder callbacks — `_run_cases` calls `_build` directly.
- `assert_equal` requires `Equatable & Writable`; `Color`/`Border`/
  `Style` are not `Writable`, so colour comparisons in tests go through
  `assert_true(a == b)` or fieldwise `check_color` (W2.2's convention).
- `assert_equal(lhs, rhs, msg)` does accept a message string (3-arg form).
- `String.__iadd__` takes `StringSpan` only; append a single codepoint via
  `out += String(cp)` (and `Codepoint` constructs from a `UInt8` literal,
  not `Int`).
- Border presets are factory functions, not `comptime` values: a struct
  holding 13 `String`s cannot materialize as a comptime constant.

## Follow-ups

- `WidthTables` construction dominates the border-size getters (each
  `get_border_*_size` call measures its three glyph slots against freshly
  built tables; the full suite spends ~2 min there). If W2.5's render
  pipeline makes this hot, give `tui.term.width` a cheap shared table
  (W0.3 follow-up).
- `Transform.apply` maps ASCII case only; if a W2.5 render golden needs
  Unicode casing (Go `strings.ToUpper`), extend it then.
