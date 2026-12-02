# 07 - Tone (CharmTone palette)

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `charm.land/tone` at `cebf5ba72409dd71f8507d5808a92047e591e099`.
Citations use the form [file#Ln](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L1).
Companion spec: `01-style.md` (STY-) defines the `Color` type that tone plugs into.

## 1. Scope & upstream summary

`tone` is a tiny, dependency-free (stdlib only) Go package that names the
Charm brand palette ("CharmTone"). Everything lives in one file,
[charmtone.go#L1](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L1):

- `Key` is an `int` enum of 79 named colors (`Cumin` = 0 ... `Sakura` = 78),
  declared with `iota` [charmtone.go#L17](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L17).
- `Key` implements Go's `image/color.Color` (`RGBA()`), so it can be passed
  directly to any Lip Gloss API that takes `color.Color` ([charmtone.go#L14](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L14),
  [charmtone.go#L133](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L133)). That interface is the only integration point with
  Lip Gloss: tone does not import lipgloss.
- Name lookup (`String`), hex formatting (`Hex`), reverse lookup
  (`NameFromHex`), group listings (`Keys`, `Spectrum`, `Neutrals`, `Charples`,
  `Additions`, `Deletions`), and group predicates (`IsSpectrum`, `IsNeutral`,
  `IsCharple`, `IsAddition`, `IsDeletion`, `IsPrimary`, `IsSecondary`,
  deprecated `IsTertiary`).
- Deprecated aliases `Charcoal = Char`, `Ash = Sash` [charmtone.go#L501](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L501).
- A CLI (`cmd/charmtone`) renders a palette guide with lipgloss and prints
  CSS / SCSS / Vim variable files. It uses cobra + fang. The CLI is a consumer
  of lipgloss (Blend1D, LightDark, HasDarkBackground, borders), not part of the
  library API.

Layering: tone sits below lipgloss (no deps); lipgloss, fang, and apps depend
on it. Note that fang at its pinned SHA still imports the older
`github.com/charmbracelet/x/exp/charmtone` and uses the `Charcoal`/`Ash` names
([fang theme.go#L46](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L46)),
so the aliases matter for a port of fang.

## 2. Concepts & key types

| Go | Meaning | Proposed Mojo |
|---|---|---|
| `type Key int` + `iota` consts | palette index, stable numeric values | `@register_passable("trivial") struct Key` wrapping `UInt8`, with `comptime`/`alias` constants `Key.Cumin` ... |
| `names map[Key]string` | canonical names | `comptime` `StaticTuple[StringLiteral, 79]` indexed by key value |
| `colors map[Key]color.RGBA` | sRGB values, all A=0xFF | `comptime` `StaticTuple[UInt32, 79]` packed `0xRRGGBB` |
| `Key.RGBA()` (`color.Color`) | 16-bit premultiplied channels | `fn rgba(self) -> RGBA16` plus implicit conversion to `style.Color` |
| `Key.Hex()` | `"#RRGGBB"` uppercase | `fn hex(self) -> String` |
| `hexToName` + `sync.Once` | lazy reverse map | `comptime`-built table or linear scan over 79 entries (no lazy global needed) |
| `IsX()` predicates | group membership | methods on `Key` |
| deprecated consts | `Charcoal`, `Ash` | `alias Charcoal = Key.Char` with a doc-comment deprecation |

Ordering note: numeric order is "append-only" for stability. Keys added later
(Tahini, Tandoor, Bisque, Mojito, Dew, Guava, Sakura) have high numbers but are
listed first or inside groups by the listing functions
([charmtone.go#L115](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L115), [charmtone.go#L367](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L367)).

## 3. Mojo API sketch

```mojo
# tone/key.mojo
from style.color import Color, RGBColor   # 01-style.md STY-COL types

@register_passable("trivial")
struct Key(EqualityComparable, Stringable, Writable, Hashable):
    var value: UInt8

    # 79 constants; numeric values MUST equal upstream iota values.
    alias Cumin = Key(0)
    alias Tang = Key(1)
    # ... (full table in section 4 / generated from upstream)
    alias Sakura = Key(78)
    alias Charcoal = Key.Char   # deprecated
    alias Ash = Key.Sash        # deprecated

    fn __init__(out self, value: UInt8): self.value = value

    fn is_valid(self) -> Bool: return self.value <= 78
    fn rgb(self) raises -> RGBColor           # raises on invalid key (Go panics)
    fn rgba16(self) raises -> (UInt32, UInt32, UInt32, UInt32)  # Go color.Color semantics
    fn hex(self) raises -> String             # "#RRGGBB", uppercase
    fn __str__(self) -> String                # name, "" for invalid
    fn is_spectrum(self) -> Bool
    fn is_neutral(self) -> Bool
    fn is_charple(self) -> Bool
    fn is_addition(self) -> Bool
    fn is_deletion(self) -> Bool
    fn is_primary(self) -> Bool
    fn is_secondary(self) -> Bool
    fn is_tertiary(self) -> Bool              # deprecated == is_secondary

fn keys() -> List[Key]
fn spectrum() -> List[Key]
fn neutrals() -> List[Key]
fn charples() -> List[Key]
fn additions() -> List[Key]
fn deletions() -> List[Key]
fn name_from_hex(hex: StringSlice) -> String  # "" when no match

# Plugging into styles (see 01-style.md section 3, Color):
# style.Color gets an @implicit constructor from Key so that
#   Style().foreground(Key.Charple)
# compiles without an explicit conversion.
```

Go-idiom notes:

- Go uses the `color.Color` interface (`any`-like dynamic dispatch) so `Key`
  can be handed to lipgloss. Mojo has no interface values. Proposal: lipgloss's
  `Color` is a concrete value type (a `Variant` or tagged struct, see STY spec),
  and tone provides the conversion `Key -> Color` (an `@implicit` constructor on
  `Color`, or a `ColorLike` trait with `fn to_color(self) -> Color` that
  `Style` setters accept generically: `fn foreground[C: ColorLike](self, c: C) -> Style`).
  The converted value MUST be a 24-bit `RGBColor` (not an indexed color), so
  downsampling behaves exactly as it does for `lipgloss.Color("#RRGGBB")`.
- Go panics on invalid keys in `RGBA`/`Hex`. Mojo: `raises`, or `abort` in a
  non-raising variant. Decide one (open question Q1).
- `sync.Once` lazy map: unnecessary; build at compile time or scan 79 entries.

## 4. Requirements

### Palette data

- TONE-001 MUST define exactly 79 keys with numeric values 0..78 in the upstream order: Cumin, Tang, Yam, Paprika, Bengal, Uni, Sriracha, Coral, Salmon, Chili, Cherry, Tuna, Macaron, Pony, Cheeky, Flamingo, Dolly, Blush, Urchin, Mochi, Lilac, Prince, Violet, Mauve, Grape, Plum, Orchid, Jelly, Charple, Hazy, Ox, Sapphire, Guppy, Oceania, Thunder, Anchovy, Damson, Malibu, Sardine, Zinc, Turtle, Lichen, Guac, Julep, Bok, Mustard, Citron, Zest (0-47), Butter (48), Pepper, BBQ, Char, Iron, Oyster, Squid, Steam, Smoke, Steep, Sash, Salt, Soda (49-60), Darple, Larple (61-62), Pickle, Gator, Spinach (63-65), Pom, Steak, Toast (66-68), Ice, Pinxy, Minty (69-71), Tahini, Tandoor, Bisque (72-74), Mojito, Dew, Guava, Sakura (75-78). [charmtone.go#L20](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L20)
- TONE-002 MUST map each key to the exact sRGB value in upstream `colors` (e.g. Charple `#6B50FF`, Pepper `#201F26`, Sash `#ECEBF0`, Butter `#FFFAF1`, Sakura `#DFB3C6`), alpha 0xFF; the Mojo table SHOULD be generated mechanically from the upstream file, not hand-typed. [charmtone.go#L247](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L247)
- TONE-003 MUST give each key its canonical name, identical to the identifier (e.g. `Key.BBQ` -> `"BBQ"`). [charmtone.go#L141](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L141)
- TONE-004 MUST keep numeric values append-only: new colors get new numbers at the end; existing numbers never change. [charmtone.go#L115](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L115)
- TONE-005 MUST provide deprecated aliases `Charcoal` == `Char` and `Ash` == `Sash` (same numeric value, so `String()` returns "Char"/"Sash"). [charmtone.go#L501](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L501)

### Key methods

- TONE-010 `String()` MUST return the canonical name, and `""` for a value outside 0..78 (no panic). [charmtone.go#L239](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L239)
- TONE-011 `Hex()` MUST return `"#"` + six uppercase hex digits (`%02X` per channel); it MUST fail (Go: panic "invalid color key N") for invalid keys. [charmtone.go#L344](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L344)
- TONE-012 `RGBA()` MUST return Go `color.RGBA.RGBA()` semantics: each 8-bit channel `c` widened to `c * 0x101` (e.g. 0xFF -> 0xFFFF), alpha 0xFFFF; MUST fail for invalid keys. [charmtone.go#L133](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L133)
- TONE-013 Every key's hex MUST be 6 hex digits after `#` and parse as hex (port of `TestValidateHexes`). [charmtone_test.go#L9](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone_test.go#L9)

### Group listings

- TONE-020 `Keys()` MUST return all 79 keys in numeric order 0..78 (a new list each call). [charmtone.go#L356](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L356)
- TONE-021 `Spectrum()` MUST return Tahini, Tandoor, Bisque, then Cumin..Zest in numeric order (51 keys); MUST NOT include Butter, neutrals, Darple/Larple, diff-only colors, Ice/Pinxy/Minty. [charmtone.go#L367](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L367)
- TONE-022 `Neutrals()` MUST return Pepper, BBQ, Char, Iron, Oyster, Squid, Steam, Smoke, Steep, Sash, Salt, Soda in that order. [charmtone.go#L377](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L377)
- TONE-023 `Charples()` MUST return Jelly, Darple, Charple, Larple, Hazy (dark to light). [charmtone.go#L397](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L397)
- TONE-024 `Additions()` MUST return Spinach, Gator, Pickle, Julep, Mojito, Dew. [charmtone.go#L410](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L410)
- TONE-025 `Deletions()` MUST return Toast, Steak, Pom, Cherry, Guava, Sakura. [charmtone.go#L424](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L424)

### Predicates

- TONE-030 `IsSpectrum` MUST be true exactly for Cumin..Zest and Tahini..Bisque (Butter excluded). [charmtone.go#L438](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L438)
- TONE-031 `IsNeutral` MUST be true exactly for Pepper..Soda (numeric range 49..60). [charmtone.go#L443](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L443)
- TONE-032 `IsCharple`, `IsAddition`, `IsDeletion` MUST be membership tests on the respective listing (so Julep is both spectrum and addition; Cherry both spectrum and deletion). [charmtone.go#L448](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L448)
- TONE-033 `IsPrimary` MUST be true exactly for Charple, Dolly, Julep, Zest, Hazy, Blush, Bok, Butter. [charmtone.go#L463](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L463)
- TONE-034 `IsSecondary` MUST be true exactly for Uni, Coral, Tuna, Pinxy, Violet, Malibu, Turtle, Ice, Minty. [charmtone.go#L477](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L477)
- TONE-035 `IsTertiary` MUST equal `IsSecondary` (deprecated). [charmtone.go#L495](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L495)
- TONE-036 Predicates MUST return false (not fail) for invalid key values (inferred: upstream range/contains checks never panic).

### Reverse lookup

- TONE-040 `NameFromHex(s)` MUST return the canonical name for `"#rrggbb"` (any letter case) and `""` otherwise. [charmtone.go#L527](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L527)
- TONE-041 `NameFromHex` MUST require a leading `#` and exactly 6 bytes after it; `"#FFF"` (3-digit), `""`, `"not-a-hex"` return `""`. [charmtone_test.go#L49](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone_test.go#L49)
- TONE-042 `NameFromHex` MUST return `""` for valid hex not in the palette (`#000000`, `#FFFFFF`). [charmtone_test.go#L49](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone_test.go#L49)
- TONE-043 Round trip: for every key k, `NameFromHex(k.Hex()) == k.String()`; this requires all 79 hex values to be unique (they are at this SHA; the port's generator SHOULD assert uniqueness). [charmtone_test.go#L21](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone_test.go#L21)
- TONE-044 Case-insensitivity: `#6b50ff`, `#6B50FF`, `#6B50Ff` -> "Charple"; `#201f26` -> "Pepper"; `#ecebf0` -> "Sash". [charmtone_test.go#L30](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone_test.go#L30)
- TONE-045 For deprecated aliases, reverse lookup MUST return the new name ("Char", "Sash"), never "Charcoal"/"Ash". [charmtone.go#L514](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone.go#L514)

### Integration with styles

- TONE-050 A `Key` MUST be accepted anywhere the style layer accepts a color (foreground, background, underline color, border colors, margin background, blend stops) without explicit conversion at the call site. ([README](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/README.md))
- TONE-051 Converting a `Key` to a style color MUST produce the same SGR output as `Color("#RRGGBB")` of its hex, e.g. `Style().foreground(Key.Charple).render("x")` == `"\x1b[38;2;107;80;255mx\x1b[m"` (inferred from STY color rendering rules).
- TONE-052 Downsampling of a `Key` to 256/16 colors MUST be done by the style/output layer exactly as for any RGB color; tone itself MUST NOT carry per-profile fallbacks (none upstream).
- TONE-053 Keys MUST be usable as `Blend1D`/`Blend2D` stops (the CLI blends Hazy->Blush and Bok->Zest). [guide.go#L218](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/cmd/charmtone/guide.go#L218)


### CLI (optional deliverable)

- TONE-060 MAY ship a `charmtone` CLI. If shipped, `css` MUST print `--charmtone-<lowercase name>: <HEX>;` per key in `Keys()` order. [main.go#L81](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/cmd/charmtone/main.go#L81)
- TONE-061 If shipped, `scss` MUST print `$<lowercase name>: <HEX>;` and `vim` MUST print `let <lowercase name> = '<HEX>'` per key, in `Keys()` order (name lowercased, spaces to `-`). [main.go#L67](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/cmd/charmtone/main.go#L67)
- TONE-062 If shipped, the default command SHOULD render the palette guide (title with Charple-background logo, spectrum in rows of three, neutrals, blended bars, charples/additions/deletions, legend) using light/dark adaptive styles from background detection. [guide.go#L15](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/cmd/charmtone/guide.go#L15)

### Default palette (decision)

- TONE-063 The `monokai_spectrum` palette MUST provide the roles and hex values in README.md D8, and the default themes MUST use it (decided 2026-11-18). Charmtone keys stay available.

## 5. Test plan

Unit tests (pure, no terminal):

1. Port all 4 upstream tests verbatim: `TestValidateHexes`, `TestNameFromHex`,
   `TestNameFromHex_CaseInsensitive`, `TestNameFromHex_NoMatch`
   ([charmtone_test.go#L9](https://github.com/charmbracelet/tone/blob/cebf5ba72409dd71f8507d5808a92047e591e099/charmtone_test.go#L9)).
2. Table test: for each of the 79 keys assert numeric value, name, hex. The
   expected table is a golden file `testdata/palette.tsv` (`value\tname\thex`)
   generated from upstream by a throwaway Go program (process: on a machine with
   Go 1.26, `go run` a `main` that imports `charm.land/tone@cebf5ba` and prints
   `for _, k := range tone.Keys() { fmt.Printf("%d\t%s\t%s\n", k, k, k.Hex()) }`;
   commit the output; we cannot run Go in this sandbox).
3. Listing tests: exact sequences for Keys/Spectrum/Neutrals/Charples/Additions/Deletions (TONE-020..025).
4. Predicate matrix: 79 keys x 8 predicates golden (`testdata/predicates.tsv`), generated the same way.
5. Invalid key: `Key(79)`: `String() == ""`, `hex()` raises, predicates false.
6. Alias tests: `Key.Charcoal == Key.Char`, `String(Key.Ash) == "Sash"`.
7. Integration (depends on 01-style): render `Style().foreground(Key.Charple).background(Key.Sash)` and compare SGR bytes (TONE-051); blend test via `blend_1d(4, Key.Hazy, Key.Blush)` against an upstream-generated golden.
8. CLI (only if shipped): golden stdout for `css`, `scss`, `vim` generated from upstream binary.
9. Default palette (TONE-063): a table test asserting each `monokai_spectrum` role's hex equals README.md D8, plus a check that each default theme listed in README.md D8 resolves its colours from that palette.

## 6. Non-goals / deferred, open questions

Non-goals: the `.ase` swatch export and packaging (release artifacts); the
guide's exact visual layout (golden only if the CLI is built); fang integration.

Open questions:

- Q1. Invalid-key behavior: Go panics in `RGBA`/`Hex`. Mojo choice: `raises`
  (every color use becomes `try`) vs `abort()` vs making invalid keys
  unconstructible (private `__init__`, only aliases). Recommend the last.
- Q2. Should `Key -> Color` be an `@implicit` constructor on `Color` (tone
  depends on style) or a `ColorLike` trait in style that tone implements (style
  stays independent)? Either way avoid a dependency cycle; recommend style
  defines the trait, tone implements it.
- Q3. Should tone also expose the older `x/exp/charmtone` API shape that fang
  uses (`Charcoal`, `Ash`), or should the fang port migrate to new names? The
  aliases cover both; confirm fang port target.
- Q4. Do we need a `NameFromHex` that accepts `#RGB`? Upstream rejects it
  (TONE-041); keep parity unless a consumer needs it.
