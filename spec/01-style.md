# 01 - Style and layout (Lip Gloss)

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `charm.land/lipgloss/v2` at `a79c946156da0e2998027c6c208d0828e9661f8e`
(commit date 2026-11-15). Citations are commit-pinned links of the form
[style.go#L268](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L268).
Requirement prefixes: `STY-` (core), `STY-TBL-` (table), `STY-LST-` (list),
`STY-TREE-` (tree). Palette: see `07-tone.md` (TONE-).

> **Vendored snapshot (task W0.5, 2026-11-18).** Vendored into the port repo
> (`elviskahoro/tui`, `spec/`) from
> `SanhedrinTech/bristol-ventures@309e712a129401063d1f7bf742498f2386f1c5d6` with the
> W0.5 dependency pins and source confirmations applied: §1 dependency notes, the
> `colorprofile.Profile` concept row, STY-038, STY-050, STY-051, STY-176 and STY-180
> are confirmed from the pinned sources; Q1, Q3 and Q8 are resolved. bristol-ventures
> remains the source of truth (D14). Pinned clones: `upstream/x` (ansi/v0.11.9),
> `upstream/displaywidth` (v0.11.0), `upstream/colorprofile` (v0.4.3).

## 1. Scope & upstream summary

Lip Gloss is a pure string-transformation library: a `Style` is an immutable
value describing text attributes, colors, box model (padding, border, margin),
sizing, alignment and transforms; `Style.Render(strs...)` turns plain or
already-styled text into a string containing ANSI SGR / OSC 8 sequences and
newlines. Layout helpers (`JoinHorizontal`, `JoinVertical`, `Place*`) compose
rendered blocks. v2 removed the v1 `Renderer`: rendering always emits full
true-color SGR and **downsampling to the terminal's color profile happens at
output time** (`lipgloss.Println` etc. via `colorprofile.Writer`, or by Bubble
Tea's renderer) ([writer.go#L14](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/writer.go#L14)).

Package layout at this SHA:

| File(s) | Content |
|---|---|
| `style.go`, `set.go`, `get.go`, `unset.go` | `Style` struct, property bitset, setters/getters/unsetters, `Render` pipeline |
| `color.go` | `Color()` parser, `NoColor`, `RGBColor`, `ANSIColor`, 16 basic constants, `LightDark`, `Complete`, `Alpha/Complementary/Darken/Lighten`, `isDarkColor` |
| `query.go`, `terminal.go` | `BackgroundColor`, `HasDarkBackground` (OSC 11 + DA1 query in raw mode) |
| `compat/` | *Deferred past v0 (Q2).* v1-style `AdaptiveColor`, `CompleteColor`, `CompleteAdaptiveColor` driven by package globals detected at init |
| `writer.go` | `Print*`/`Fprint*`/`Sprint*` that downsample via `colorprofile` |
| `borders.go` | `Border` struct, 10 presets, border rendering incl. per-side colors and gradient blend |
| `align.go`, `position.go`, `join.go`, `whitespace.go`, `size.go` | alignment, `Place*`, joins, whitespace fill options, `Width/Height/Size` |
| `wrap.go` | `Wrap` (ANSI-aware word wrap that re-opens SGR/hyperlink state per line), `WrapWriter` |
| `runes.go`, `ranges.go` | `StyleRunes`, `StyleRanges` |
| `blending.go` | `Blend1D`, `Blend2D` (CIELAB gradients) |
| `canvas.go`, `layer.go` | `Canvas` (cell buffer, from ultraviolet), `Layer`, `Compositor` (z-ordered composition, hit testing) |
| `table/`, `list/`, `tree/` | subpackages; `list` is a thin wrapper over `tree` |

Dependencies (all must be re-implemented or specced elsewhere):

- `github.com/charmbracelet/x/ansi`: `ansi.Style` (SGR builder), `StringWidth`,
  `Truncate`, `TruncateLeft`, `Cut`, `Strip`, `Wrap`, `DecodeSequence`,
  `Parser`, `SetHyperlink/ResetHyperlink`, `XParseColor`, color types
  (`BasicColor`, `IndexedColor`). Cloned and pinned W0.5 (`upstream/x`,
  `ansi/v0.11.9` tag commit); the behaviour statements below are confirmed
  against that source where marked (confirmed W0.5).
- `github.com/charmbracelet/colorprofile`: profile detection and SGR color
  downsampling writer. Cloned and pinned W0.5 (`upstream/colorprofile`, v0.4.3);
  STY-050/STY-051 are confirmed against it and Q3 is resolved.
- `github.com/charmbracelet/ultraviolet` (`00-terminal.md` spec): `ScreenBuffer`, `Cell`, `StyledString`, `uv.Style` parsing for
  `WrapWriter`, `CancelReader` for terminal queries.
- `rivo/uniseg`, `clipperhouse/displaywidth`: grapheme segmentation and cell
  width. `go-colorful`: Lab/HSV conversions and `BlendLab`.

Consumers: bubbles, huh, log, fang, tone CLI, and Bubble Tea `View` strings.

## 2. Concepts & key types

| Go | Notes | Proposed Mojo |
|---|---|---|
| `color.Color` interface (`RGBA() (r,g,b,a uint32)`) | any type; lipgloss compares against `noColor` with `==` | `Color` concrete value type: `Variant[NoColor, BasicColor, IndexedColor, RGBColor]` wrapped in a struct with `fn rgba16()`; RGBColor carries alpha (needed by `Alpha`) |
| `NoColor{}` | "absent"; RGBA = opaque black | `Color.none()`; equality-based checks |
| `ansi.BasicColor` 0-15, `ANSIColor = ansi.IndexedColor` 0-255 | | `BasicColor(UInt8)`, `IndexedColor(UInt8)` |
| `Style` (value type, ~40 fields, `props int64` bitset, `attrs int64` bool bits) | copy = assignment | `@value struct Style` with `props: UInt64`, `attrs: UInt64`; all builder methods take `self` by value and return a new `Style` |
| `propKey` (`1 << iota`, 54 keys) | order matters for `Inherit` loop | `struct PropKey` constants with identical bit order |
| `Position float64` (0..1) | `Left=Top=0`, `Center=.5`, `Right=Bottom=1`, arbitrary fractions allowed | `@register_passable("trivial") struct Position(Float64)` |
| `Border` struct of 13 strings | | `@value struct Border` |
| `Underline = ansi.Underline` | None/Single/Double/Curly/Dotted/Dashed | `struct Underline(UInt8)` |
| `func(string) string` transform | closure | see 3.2 |
| `WhitespaceOption func(*whitespace)` | functional options | `struct WhitespaceOptions(chars: String, style: Style)` with defaults |
| `LightDarkFunc`, `CompleteFunc` | returned closures | plain structs with a `__call__` method |
| `colorprofile.Profile` | Unknown(0), NoTTY(1), Ascii(2), ANSI(3), ANSI256(4), TrueColor(5); ordered so `max`/comparison works, `Ascii` is an alias of `ASCII` (confirmed W0.5, colorprofile v0.4.3 `profile.go`) | `struct Profile(UInt8)` |
| `table.Data` interface, `table.StyleFunc` closure | | trait `TableData`; style callback see 3.2 |
| `tree.Node` interface, `tree.Children` interface, `any` children | dynamic | `Variant[Leaf, TreeRef]` nodes; `ArcPointer[Tree]` for sharing |

## 3. Mojo API sketch

### 3.1 Core

```mojo
# style/color.mojo
@value
struct RGBColor:
    var r: UInt8; var g: UInt8; var b: UInt8; var a: UInt8   # a defaults to 255

@value
struct Color(EqualityComparable):
    var kind: UInt8          # 0 none, 1 basic(0-15), 2 indexed(0-255), 3 rgb
    var index: UInt8
    var rgb: RGBColor
    @staticmethod fn none() -> Color
    @staticmethod fn basic(i: UInt8) -> Color
    @staticmethod fn indexed(i: UInt8) -> Color
    @staticmethod fn rgb(r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255) -> Color
    fn is_none(self) -> Bool
    fn rgba16(self) -> (UInt32, UInt32, UInt32, UInt32)   # Go color.Color semantics

fn color(s: StringSlice) -> Color                 # lipgloss.Color
fn light_dark(is_dark: Bool) -> LightDark         # struct with __call__(light, dark) -> Color
fn complete(p: Profile) -> Complete               # __call__(ansi, ansi256, truecolor)
fn alpha(c: Optional[Color], a: Float64) -> Optional[Color]
fn complementary(c: Optional[Color]) -> Optional[Color]
fn darken(c: Optional[Color], pct: Float64) -> Optional[Color]
fn lighten(c: Optional[Color], pct: Float64) -> Optional[Color]
fn blend_1d(steps: Int, stops: List[Color]) -> List[Color]
fn blend_2d(w: Int, h: Int, angle: Float64, stops: List[Color]) -> List[Color]
fn background_color(inp: FileDescriptor, out: FileDescriptor) raises -> Color
fn has_dark_background(inp: FileDescriptor, out: FileDescriptor) -> Bool

# style/style.mojo
@value
struct Style(Stringable, Writable):
    var _props: UInt64
    var _attrs: UInt64
    var _value: String
    # ... one field per property as upstream
    fn __init__(out self)                       # NewStyle()
    fn bold(self, v: Bool) -> Style             # and every other setter
    fn padding(self, *sides: Int) -> Style      # 1-4 args CSS shorthand; 0 or >4 = no-op
    fn border(self, b: Border, *sides: Bool) -> Style
    fn border_foreground(self, *c: Color) -> Style
    fn transform(self, f: Transform) -> Style
    fn get_bold(self) -> Bool                   # and every getter
    fn unset_bold(self) -> Style                # and every unsetter
    fn inherit(self, other: Style) -> Style
    fn render(self, *strs: String) -> String
    fn __str__(self) -> String                  # render() with stored value

fn join_horizontal(pos: Position, *strs: String) -> String
fn join_vertical(pos: Position, *strs: String) -> String
fn place(w: Int, h: Int, hp: Position, vp: Position, s: String, ws: WhitespaceOptions = WhitespaceOptions()) -> String
fn width(s: StringSlice) -> Int ; fn height(s: StringSlice) -> Int ; fn size(s) -> (Int, Int)
fn wrap(s: StringSlice, width: Int, breakpoints: StringSlice) -> String
fn style_runes(s: String, indices: List[Int], matched: Style, unmatched: Style) -> String
fn style_ranges(s: String, ranges: List[Range]) -> String
```

### 3.2 Go idioms needing a different design

- **Interfaces / `any` for colors.** Upstream accepts any `color.Color` and
  stores it; `compat.AdaptiveColor` exploits this by resolving lazily inside
  `RGBA()` from package globals. Mojo: `Color` is a closed value type. Lazy
  adaptive colors are replaced by eager resolution (`light_dark(is_dark)(a, b)`).
  If v1-style adaptive colors are wanted, add `kind = adaptive` holding two
  colors and resolve against an explicit `RenderContext(is_dark, profile)` at
  render time (open question Q2). Third-party color types (tone `Key`) convert
  via a `ColorLike` trait or `@implicit` constructor (TONE-050).
- **Closures (`Transform`, table `StyleFunc`, tree `StyleFunc`/`Enumerator`/
  `Indenter`, `Filter`).** Mojo function values cannot portably capture state as
  Go closures do. Proposal: store non-capturing `fn(String) -> String` pointers
  for the common case, and make container types generic over a callback trait
  for stateful cases, e.g. `struct Table[S: CellStyler = DefaultStyler]` where
  `trait CellStyler: fn style(self, row: Int, col: Int) -> Style`. Built-in
  enumerators (Bullet, Arabic, Roman, ...) become an enum `EnumeratorKind` plus a
  `Custom[E: Enumerator]` generic path.
- **Functional options (`WithWhitespaceChars`, `WithWhitespaceStyle`).** Replace
  with a `WhitespaceOptions` struct with keyword-defaulted fields.
- **Variadic CSS shorthands (`Padding(1, 2)`)** map to Mojo variadic `*sides`.
- **Pointer-receiver builders returning `*T` (`Table`, `Tree`, `Layer`,
  `Compositor`).** Mojo: owned structs with `fn x(mut self, ...) -> ref [self] Self`
  or value-returning builders; `Layer` children need `ArcPointer` or index
  arenas because the compositor holds references to them.
- **`sync.Once` / package-level globals** (`lipgloss.Writer`, `compat.Profile`,
  `compat.HasDarkBackground`): no implicit init in Mojo; expose explicit
  `detect()` functions and an optional process-wide context.
- **goroutine + timer for terminal query timeout**: use `poll(2)`/`select(2)`
  with a 2 s deadline on the input fd instead of a goroutine canceling a reader.
- **`fmt.Sprintf("%v")` on arbitrary values (tree/list children)**: require
  `Stringable`/`Writable`; accept `String`, `Int`, nested `Tree`/`List` via a
  `Variant` or trait-bounded variadic.

## 4. Requirements

Notation: `ESC` = `\x1b`. "SGR(x)" means `ESC[xm`. Reset is `ESC[m`.

### 4.1 Color values and parsing

- STY-001 `Color(s)` with `#` prefix MUST parse `#RRGGBB` or `#RGB` (case-insensitive; `#RGB` expands each nibble *17) to an opaque RGB color; any other `#...` MUST yield NoColor. [color.go#L68](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L68)
- STY-002 `parseHex` MUST reject: missing `#`, `""`, `"#"`, lengths other than 4 or 7 (e.g. `#F0`, `#FF000`, `#FF00000`, `#FF000000`), and any non-hex digit (`#FG0000`, `#fg0000`, `#FG0`). [color_test.go#L147](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L147)
- STY-003 `Color(s)` without `#` MUST parse a base-10 integer; non-numeric MUST yield NoColor; negatives MUST be made positive. [color.go#L77](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L77)
- STY-004 Numeric `Color`: 0-15 -> basic color, 16-255 -> 256-palette indexed color, >=256 -> 24-bit RGB taken as `0xRRGGBB` (`"16711680"` == `#FF0000`). [color.go#L87](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L87)
- STY-005 `RGBA()` of `Color("9")` MUST be `#FF0000` and `Color("21")` MUST be `#0000FF` (standard xterm palette values for basic/indexed colors). [color_test.go#L87](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L87)
- STY-006 `Color("invalid color")` MUST have RGB 0x000000 (NoColor reports opaque black). [color_test.go#L53](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L53)
- STY-007 `NoColor.RGBA()` MUST be (0,0,0,0xFFFF); renderers MUST treat NoColor as "no SGR emitted" (equality test, not RGBA test). [color.go#L59](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L59)
- STY-008 `RGBColor{R,G,B}.RGBA()` MUST equal Go `color.RGBA{R,G,B,255}.RGBA()` (8-bit -> `c*0x101`) for all values. [color_test.go#L121](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L121)
- STY-009 Basic color constants MUST be Black..White = 0..7, BrightBlack..BrightWhite = 8..15. [color.go#L23](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L23)
- STY-010 Passing a nil/absent color to a color setter MUST store "unset value" and render as NoColor (getter returns NoColor, not nil). [set.go#L187](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L187) [get.go#L524](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L524)

### 4.2 Color utilities

- STY-015 `LightDark(isDark)` MUST return a chooser that yields `dark` when isDark, else `light`. [color.go#L200](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L200)
- STY-016 `Complete(profile)` MUST return the ansi/ansi256/truecolor argument for profiles ANSI/ANSI256/TrueColor and NoColor for any other profile (Ascii, NoTTY). [color.go#L260](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L260)
- STY-017 `isDarkColor(c)` MUST be true iff CIELAB L < 0.5 (go-colorful scale 0..1); conversion failure MUST return true. Pinned: `#000000` dark, `#FFFFFF` light, `#0000FF` dark, `#00FF00` light, `#FF0000` light, `#808080` light, `#767676` dark, `#777777` light, `#002B36` dark, `#FDF6E3` light, `#282A36` dark. [color_test.go#L342](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L342)
- STY-018 `Alpha(c, a)` MUST keep RGB (from 16-bit >> 8) and set A = `uint8(clamp(a,0,1)*255)` (truncation: 0.5 -> 127, 0.25 -> 63, 0.75 -> 191); nil -> nil. [color.go#L287](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L287) [color_test.go#L204](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L204)
- STY-019 `Complementary(c)` MUST rotate HSV hue by 180 degrees (wrapping into [0,360)), keep S and V, clamp; zero-alpha input is treated as opaque; nil -> nil. Pinned: red<->cyan, green<->magenta, blue<->yellow, black/white/gray unchanged, `#FF8000`->`#007FFF`, `#8000FF`->`#7FFF00`. [color.go#L303](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L303) [color_test.go#L263](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L263)
- STY-020 `Darken(c, p)` MUST multiply each 8-bit channel by `1-clamp(p,0,1)` truncating (`#FFFFFF`,0.5 -> `#7F7F7F`; `#FF0000`,0.25 -> `#BF0000`); alpha preserved; nil -> nil. [color.go#L323](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L323) [color_test.go#L294](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L294)
- STY-021 `Lighten(c, p)` MUST add `255*clamp(p,0,1)` to each channel, min 255, truncating (`#800000`,0.25 -> `#BF3F3F`; `#000080`,0.75 -> `#BFBFFF`); nil -> nil. [color.go#L340](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color.go#L340) [color_test.go#L318](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/color_test.go#L318)

### 4.3 Blending

- STY-025 `Blend1D(steps, stops...)`: negative steps -> 0; if `steps <= len(stops)` MUST return `stops[:steps]` unchanged (before nil filtering). [blending.go#L18](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/blending.go#L18)
- STY-026 `Blend1D` MUST drop nil stops; zero remaining -> empty/nil result; one remaining -> that color repeated `steps` times. [blending.go#L28](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/blending.go#L28)
- STY-027 `Blend1D` MUST split steps into `len(stops)-1` segments, the first `steps % segments` segments getting one extra step; within a segment of size n, factor j/(n-1) (0 if n==1), interpolated with CIELAB `BlendLab` and clamped to sRGB; transparent stops (A==0) treated as opaque. [blending.go#L55](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/blending.go#L55)
- STY-028 `Blend1D` outputs MUST match upstream goldens to the 8-bit channel, e.g. red->blue in 10 steps = `FF0000, F6002D, EB0049, DF0063, D2007C, C10095, AD00AF, 9300C9, 6D00E4, 0000FF`; R,G,B in 4 steps = `R, G, G, B`. [blending_test.go#L8](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/blending_test.go#L8)
- STY-029 `Blend2D(w, h, angle, stops...)` MUST clamp w,h to >=1, normalize angle to [0,360), drop nil stops (none left -> nil; one -> repeated w*h), build `Blend1D(max(w,h))`, and for each cell compute `rotX = dx*cos - dy*sin` from the center, `pos = clamp((rotX + diag/2)/diag, 0, 1)`, index `int(pos*(len-1))`; output row-major. [blending.go#L114](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/blending.go#L114)
- STY-030 `Blend2D(2,2,0,nil,nil)` and `Blend2D(2,2,0)` MUST return nil; with a nil in the middle MUST return 4 non-nil colors. [blending_test.go#L296](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/blending_test.go#L296)

### 4.4 Background detection and profiles

- STY-035 `BackgroundColor(in, out)` on Unix MUST fail with an error if either `in` or `out` is not a terminal. [query.go#L57](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/query.go#L57)
- STY-036 `BackgroundColor` MUST try querying with `(in, in)` then `(out, out)`, returning the first success, else the last error. [query.go#L60](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/query.go#L60)
- STY-037 Each attempt MUST put the fd into raw mode and restore it on every exit path. [query.go#L13](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/query.go#L13)
- STY-038 The query MUST write `ESC]11;?ESC\`-style background request followed by a DA1 request (`ESC[c`) in one write, then read and parse replies until DA1 arrives; an OSC 11 reply `11;<color>` MUST be parsed with XParseColor (`rgb:RRRR/GGGG/BBBB` etc.); an OSC 11 reply with != 2 `;`-separated parts MUST be ignored. Exact request bytes confirmed W0.5 from x/ansi v0.11.9: `ansi.RequestBackgroundColor` = `ESC]11;?BEL` (`\x1b]11;?\x07`, BEL-terminated) immediately followed by `ansi.RequestPrimaryDeviceAttributes` = `ESC[c` (`\x1b[c`), concatenated and written as one string in a single write. [terminal.go#L25](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/terminal.go#L25)
- STY-039 Reading MUST time out after 2 s (`defaultQueryTimeout`) and return an error; partial sequences across reads MUST be accumulated. [terminal.go#L49](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/terminal.go#L49) [terminal.go#L100](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/terminal.go#L100)
- STY-040 If DA1 arrives without OSC 11, the result MUST be "no color" (nil) without error. [terminal.go#L25](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/terminal.go#L25)
- STY-041 `HasDarkBackground` MUST return true on error or nil color, else `isDarkColor(bg)`. [query.go#L86](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/query.go#L86)
- STY-042 On Windows, non-terminal in/out SHOULD be replaced by `CONIN$`/`CONOUT$`; MAY be deferred (non-goal for v0). [query.go#L35](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/query.go#L35)
- STY-043 *(deferred past v0, Q2)* `compat` MUST detect `Profile` from stdout + environment at init and MUST skip the background query when `NO_COLOR` is non-empty, leaving `HasDarkBackground=false`. [compat/color.go#L26](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/compat/color.go#L26)
- STY-044 *(deferred past v0, Q2)* `compat.AdaptiveColor` MUST resolve to Dark when `HasDarkBackground` else Light; `CompleteColor` MUST pick by Profile (TrueColor/ANSI256/ANSI) else NoColor; `CompleteAdaptiveColor` picks Light/Dark then profile. Resolution happens at use time, so changing the globals later changes the result. [compat/color.go#L57](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/compat/color.go#L57)

### 4.5 Output and downsampling

- STY-048 `Render` MUST always emit colors at full fidelity as specified (true color as `38;2;r;g;b`, indexed as `38;5;n`, basic as 30-37/90-97); it MUST NOT consult the terminal. [style_test.go#L113](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L113)
- STY-049 `Print/Println/Printf` MUST write to stdout through a profile-aware writer detected from stdout + environment; `Fprint*` MUST detect per call for the given writer; `Sprint*` MUST convert using the stdout writer's profile. [writer.go#L14](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/writer.go#L14) [writer.go#L110](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/writer.go#L110)
- STY-050 The profile writer MUST rewrite SGR color parameters: TrueColor passthrough; ANSI256 -> nearest 256-color; ANSI -> nearest 16-color; Ascii -> strip colors but keep other SGR; NoTTY -> strip all escape sequences (confirmed W0.5 against colorprofile v0.4.3 `writer.go`/`profile.go`: TrueColor writes bytes through unchanged; NoTTY and below strip all escape sequences with `ansi.Strip`; ASCII drops the SGR color parameters 30-39, 40-49, 58/59, 90-97 and 100-107 while keeping every other SGR parameter and all non-SGR sequences; ANSI256/ANSI rewrite colors via `Profile.Convert` — basic colors 0-15 pass through, indexed colors convert to the nearest 16 only when the target profile is ANSI, other colors convert to the nearest 256 (ANSI256) or nearest 16 (ANSI); conversions are cached per profile; underline color SGR 58/59 is handled like the other color slots).
- STY-051 Profile detection SHOULD honor `NO_COLOR`, `CLICOLOR_FORCE`, `COLORTERM`, `TERM` and tty-ness (confirmed W0.5 against colorprofile v0.4.3 `env.go`: `NO_COLOR` (parsed as a bool) caps the profile at ASCII — colours off, decoration kept — and takes precedence over CLICOLOR/CLICOLOR_FORCE; `CLICOLOR_FORCE` forces at least ANSI and lets a higher env profile win; `CLICOLOR=1` upgrades to ANSI on a TTY; `COLORTERM` in {truecolor, 24bit, yes, true} upgrades to TrueColor unless TERM starts with `screen`/`tmux`; unset or `dumb` TERM means NoTTY; `*256color` suffix means ANSI256; `*direct` suffix and known true-colour terminals (alacritty, contour, foot, ghostty, kitty, rio, st, wezterm) mean TrueColor; `Detect` additionally takes the max with the terminfo profile (Tc/RGB capabilities) and the `tmux info` profile on a TTY, and `TTY_FORCE` forces TTY-ness).

### 4.6 Style value semantics

- STY-055 `NewStyle()` MUST return a style with no properties set; `Style` MUST be a value type: assignment copies, builders return modified copies, and mutating a copy never affects the original. [style.go#L137](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L137) [style_test.go#L157](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L157)
- STY-056 `Copy()` MUST return an identical value (deprecated no-op copy). [style.go#L229](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L229) [style_test.go#L219](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L219)
- STY-057 The property bitset MUST hold at least 54 keys (64-bit); boolean props with bit index >= 32 (`borderLeftKey`, `inlineKey`) MUST round-trip true/false. [attrs_test.go#L9](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/attrs_test.go#L9)
- STY-058 Every setter MUST mark its property as set even when the value equals the default (e.g. `Bold(false)` is "set to false" and blocks inheritance). [set.go#L107](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L107) [style_test.go#L207](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L207)
- STY-059 Width, Height, Padding*, Margin*, MaxWidth, MaxHeight setters MUST clamp negatives to 0. [set.go#L24](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L24)
- STY-060 `TabWidth(n)` MUST clamp n <= -1 to -1 (`NoTabConversion`). [set.go#L777](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L777)
- STY-061 `Padding`, `Margin` MUST implement CSS shorthand: 1 arg all; 2 args (vertical, horizontal); 3 args (top, horizontal, bottom); 4 args (top, right, bottom, left); 0 or >4 args MUST be a no-op (nothing set). [set.go#L838](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L838)
- STY-062 `Border(b, sides...)` MUST set the border style and all four side flags; with 0 or >4 bools all sides are true; otherwise CSS shorthand as STY-061. [set.go#L490](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L490)
- STY-063 `BorderForeground(c...)` and `BorderBackground(c...)` MUST use the same 1-4 shorthand; 0 or >4 args no-op. [set.go#L567](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L567) [set.go#L675](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L675)
- STY-064 `BorderForegroundBlend(c...)`: 0 args no-op; 1 arg behaves as `BorderForeground(c)`; >=2 stores the list. [set.go#L628](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L628)
- STY-065 `Align(p...)`: first arg horizontal, second vertical, extras ignored, none no-op. [set.go#L305](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L305)
- STY-066 `Underline(true)` MUST equal `UnderlineStyle(UnderlineSingle)`; `Underline(false)` MUST equal `UnderlineStyle(UnderlineNone)` (still "set"). [set.go#L210](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L210)
- STY-067 `Hyperlink(url, params...)` MUST store the URL and, if params given, `strings.Join(params, ":")`. [set.go#L820](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L820)
- STY-068 `SetString(strs...)` MUST store the strings joined by a single space; `Value()` returns it; `String()` MUST equal `Render()`. [style.go#L208](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L208)
- STY-069 Each `Unset*` MUST clear the property bit so getters return defaults and `Inherit` can fill it; `UnsetUnderline` MUST also reset the underline style to None; `UnsetHyperlink` clears both link and params; `UnsetString` clears the value; `UnsetPadding`, `UnsetMargins`, `UnsetBorderForeground`, `UnsetBorderBackground`, `UnsetAlign` clear all their sub-keys. [unset.go#L21](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/unset.go#L21) [style_test.go#L259](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L259)
- STY-070 `UnsetBorderTopBackgroundColor` MUST be a deprecated alias of `UnsetBorderTopBackground`. [unset.go#L276](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/unset.go#L276)

### 4.7 Getters (defaults and quirks)

- STY-075 Bool getters MUST return false when unset; color getters MUST return NoColor when unset; int getters 0 when unset. [get.go#L504](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L504) [get.go#L524](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L524) [get.go#L564](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L564)
- STY-076 `GetAlign`/`GetAlignHorizontal` MUST return Left when unset or 0; `GetAlignVertical` MUST return Top. [get.go#L89](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L89)
- STY-077 `GetPaddingChar`/`GetMarginChar` MUST return ' ' when unset or 0. [get.go#L152](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L152)
- STY-078 Quirk parity: `GetColorWhitespace()` MUST return false when unset even though rendering defaults to true; `GetTabWidth()` MUST return 0 when unset even though rendering uses 4. [get.go#L174](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L174) [get.go#L430](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L430)
- STY-079 `GetUnderline()` MUST be `ul != UnderlineNone` regardless of the set bit; `GetUnderlineStyle()` returns the stored style. [get.go#L23](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L23)
- STY-080 `GetBorderTopSize` etc.: if a border style is set and no side flag is set, MUST return 1 (regardless of glyph width); if the side flag is off, 0; else the edge width = max grapheme width among the side's three glyphs (e.g. `TopLeft, Top, TopRight`). [get.go#L347](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L347) [borders.go#L35](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L35)
- STY-081 `GetHorizontalFrameSize` MUST be margins + padding + border sizes (left+right); vertical analogous; `GetFrameSize` returns both. [get.go#L450](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L450)
- STY-082 `GetHorizontalPadding`, `GetVerticalPadding`, `GetHorizontalMargins`, `GetVerticalMargins`, `GetHorizontalBorderSize`, `GetVerticalBorderSize` MUST be the obvious sums. [get.go#L162](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L162) [get.go#L399](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L399)
- STY-083 `GetHyperlink()` MUST return (link, params), each "" when unset. [get.go#L476](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L476)
- STY-084 `GetBorder()` MUST return (border-or-empty, top, right, bottom, left) using raw flags (not the "style set without sides" rule). [get.go#L237](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L237)

### 4.8 Inherit

- STY-088 `s.Inherit(i)` MUST copy every property set on `i` and not set on `s`, iterating keys bold..transform. [style.go#L238](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L238)
- STY-089 `Inherit` MUST NOT copy margins or paddings (all four sides each). [style.go#L245](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L245) [style_test.go#L169](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L169)
- STY-090 When `i` has background set and neither `s` nor `i` has margin background set, `Inherit` MUST set `s`'s margin background to `i`'s background (even if `s` already has its own background). [style.go#L251](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L251)
- STY-091 `Inherit` MUST NOT copy the hyperlink (link/linkParams keys are outside the iterated range) nor the `SetString` value (observed behavior; keep for parity).  [style.go#L239](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L239)
- STY-092 Bool attributes inherited MUST copy the bit value (true or false) from `i`. [set.go#L181](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/set.go#L181)
- STY-093 An explicitly set `Underline(false)` MUST block inheriting underline; `UnsetUnderline` MUST allow it. [style_test.go#L207](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L207)

### 4.9 Render pipeline (order is normative)

`Render(strs...)` MUST perform these steps in order ([style.go#L268](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L268)):

- STY-100 Prepend the stored value: input = `value` + args, joined by single spaces (`SetString("bar").Render("foo")` -> `"bar foo"`; with no value and no args -> `""`). [style.go#L269](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L269) [style_test.go#L389](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L389)
- STY-101 Apply the transform (if set) to the joined string before anything else, including before tab conversion and wrapping. [style.go#L325](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L325)
- STY-102 If no property is set, MUST return the string with only tab conversion applied (no `\r\n` normalization, no SGR). [style.go#L329](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L329)
- STY-103 Tab conversion: default width 4 spaces; `TabWidth(0)` deletes tabs; `TabWidth(-1)` keeps them; `"[\t]"` -> `"[    ]"`, `"[  ]"` (2), `"[]"` (0), `"[\t]"` (-1). [style.go#L556](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L556) [style_test.go#L463](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L463)
- STY-104 Replace every `\r\n` with `\n` (lone `\r` untouched). Rendering `"a\r\nb\r\n"` MUST equal rendering `"a\nb\n"`. [style.go#L400](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L400) [style_test.go#L570](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L570)
- STY-105 Inline: replace each `\n` with one space (`"a\n\nb"` -> `"a  b"`). [style.go#L405](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L405) [style_test.go#L545](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L545)
- STY-106 Compute content width = `Width - horizontal border size` and content height = `Height - vertical border size` (Width/Height include padding and border, exclude margins). [style.go#L410](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L410) [style_test.go#L583](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L583)
- STY-107 If not inline and content width > 0: word-wrap at `content width - padding left - padding right` using `Wrap(str, wrapAt, "")`. [style.go#L414](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L414)
- STY-108 Apply SGR per line (see 4.10); lines are re-joined with `\n`; then, if a hyperlink is set, wrap the whole block in `OSC 8 ;params;url BEL` ... `OSC 8 ;; BEL`. [style.go#L420](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L420) [style.go#L461](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L461)
- STY-109 If not inline: left/right padding with the padding char (default ' ') applied to every line, styled with the whitespace style when colorWhitespace or reverse; then top/bottom padding as bare `\n`s (unstyled; they get styled later via alignment). [style.go#L467](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L467)
- STY-110 If content height > 0: vertical alignment to that height (4.13). [style.go#L498](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L498)
- STY-111 If the string has >1 line or content width != 0: horizontal alignment of all lines to `max(widest line, content width)` (4.13), fill styled with the whitespace style when colorWhitespace or reverse. [style.go#L505](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L505)
- STY-112 If not inline: apply border (4.11) then margins (4.12). Inline styles MUST NOT render padding, border or margins. [style.go#L517](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L517)
- STY-113 If MaxWidth > 0: truncate every line to MaxWidth cells, ANSI-aware, no tail. [style.go#L523](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L523)
- STY-114 If MaxHeight > 0: keep the first `min(MaxHeight, lines)` lines. [style.go#L534](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L534)
- STY-115 Width parity: for each style in `TestWidth` (padding 0,2 with full / no / top-bottom-only / left-only borders), `Width(80 - frame).Render(longText)` MUST have visible width exactly `80 - frame`. [style_test.go#L583](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L583)
- STY-116 Height parity: analogous for `TestHeight` with Height(20 - vertical frame) yielding exactly that many lines. [style_test.go#L608](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L608)
- STY-117 Margins are outside Width: `MarginRight(1).Render("foo")` -> `"foo "`, `MarginLeft(1).Render("")` -> `" "`. [style_test.go#L389](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L389)

### 4.10 Text attributes and SGR emission

- STY-120 SGR parameter order inside one sequence MUST be: bold(1), italic(3), underline(4), reverse(7), blink(5), faint(2), foreground, background, underline color (58;...), underline style (`4` single, `4:2` double, `4:3` curly, `4:4` dotted, `4:5` dashed), strikethrough(9). Example: curly + red underline color -> `ESC[4;58;2;255;0;0;4:3m`. [style.go#L333](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L333) [style_test.go#L10](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L10)
- STY-121 Color parameters: RGB -> `38;2;r;g;b` / `48;2;r;g;b` / `58;2;r;g;b`; indexed 16-255 -> `38;5;n` / `48;5;n` (`Color("234")` -> `38;5;234`); basic 0-7 -> 30+n / 40+n, 8-15 -> 90+(n-8) / 100+(n-8) (`Color("9")` bg -> `101`). [style_test.go#L54](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L54) [style_test.go#L633](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L633)
- STY-122 Each styled run MUST be `ESC[<params>m` + text + `ESC[m`; an empty attribute set MUST emit the text unchanged. [style_test.go#L113](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L113)
- STY-123 Without the space styler, each line MUST be styled as one run (`Bold` + `"hello"` -> `ESC[1mhelloESC[m`). [style.go#L455](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L455)
- STY-124 The space styler is active iff underline or strikethrough is on, or underlineSpaces/strikethroughSpaces is effectively on. When active, each grapheme cluster MUST be emitted as its own styled run: whitespace-only clusters with the space style, others with the main style; zero-width sequences (embedded escape codes) MUST be copied verbatim. [style.go#L318](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L318) [style.go#L430](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L430)
- STY-125 UnderlineSpaces defaults to on when underline is on and to off otherwise; explicit `UnderlineSpaces(false)` leaves spaces unstyled; `UnderlineSpaces(true)` alone underlines only spaces (`"ab c"` -> `abESC[4m ESC[mc`). Same rules for strikethrough. [style.go#L310](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L310) [style_test.go#L10](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L10) [style_test.go#L77](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L77)
- STY-126 The space style carries fg, bg, underline color (when set) plus underline (plain `4`) and/or strikethrough; e.g. underline + curly + red: space run is `ESC[58;2;255;0;0;4m ESC[m`. [style.go#L358](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L358) [style_test.go#L10](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L10)
- STY-127 Rendering an already-styled string with underline/strikethrough MUST preserve inner sequences verbatim and keep visible width (`Underline(true).Render(Bold.Render("hi"))` has width 2 and contains `ESC[1m`). [embedded_ansi_test.go#L14](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/embedded_ansi_test.go#L14)
- STY-128 Whitespace style (padding/alignment fill): background if colorWhitespace (default true), underline color if colorWhitespace, and foreground + reverse only if Reverse is on. [style.go#L342](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L342) [style.go#L363](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L363)
- STY-129 Hyperlink output: `ESC]8;;https://example.comBEL` + text + `ESC]8;;BEL`; with params `id=123`: `ESC]8;id=123;URLBEL`; SGR sits inside the link. [style_test.go#L633](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L633)

### 4.11 Borders

- STY-135 Presets MUST have exactly these glyphs (Top, Bottom, Left, Right, TL, TR, BL, BR, ML, MR, M, MT, MB): Normal `─ ─ │ │ ┌ ┐ └ ┘ ├ ┤ ┼ ┬ ┴`; Rounded same with `╭ ╮ ╰ ╯`; Block all `█`; OuterHalfBlock `▀ ▄ ▌ ▐ ▛ ▜ ▙ ▟` (no middles); InnerHalfBlock `▄ ▀ ▐ ▌ ▗ ▖ ▝ ▘` (no middles); Thick `━ ━ ┃ ┃ ┏ ┓ ┗ ┛ ┣ ┫ ╋ ┳ ┻`; Double `═ ═ ║ ║ ╔ ╗ ╚ ╝ ╠ ╣ ╬ ╦ ╩`; Hidden all `" "`; Markdown `- - |` and all others `|`; ASCII `- - | |` and all others `+`. [borders.go#L67](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L67)
- STY-136 If a border style is set and no side flag has been set, all four sides MUST render. [borders.go#L338](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L338)
- STY-137 If the border is the zero `Border{}` or all sides are off, the string MUST be returned unchanged. [borders.go#L346](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L346)
- STY-138 Total inner width = widest line (ANSI-aware); if left/right is on, an empty Left/Right glyph MUST become `" "` and add its max grapheme width. [borders.go#L350](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L350)
- STY-139 For a rendered corner with an empty glyph, MUST use `" "`; corners MUST be dropped when the adjacent vertical side is off; corners MUST be truncated to their first rune. [borders.go#L366](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L366)
- STY-140 Horizontal edges MUST be `corner + middle glyph runes cycled until (width - corner widths) cells are filled + corner`; each rune advances at least 1 cell; empty middle -> `" "`. Wide glyphs MAY overshoot (no truncation). [borders.go#L498](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L498)
- STY-141 Vertical sides MUST cycle through the runes of Left/Right per line (multi-rune side strings alternate by line). [borders.go#L444](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L444)
- STY-142 Per-side fg/bg MUST be applied to each edge string or side glyph as one SGR run; no colors -> raw glyphs. [borders.go#L531](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L531)
- STY-143 Blend: with >=2 blend colors, generate `Blend1D((height + width + 2) * 2, colors)` where width includes side glyphs and height = content lines; rotate by `-offset` (mod n); slice top (width+2), right (height), bottom (width+2), left (height); bottom and left reversed; each top/bottom grapheme gets its own SGR run (`style.String()` + grapheme), then a single `ESC[m` at the end of the edge; side glyphs use `blend.left/right[i]`. Blend overrides per-side foreground colors. [borders.go#L288](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L288) [borders.go#L546](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L546)
- STY-144 Border output lines are joined by `\n`; top edge, then each content line framed, then bottom edge. [borders.go#L431](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L431)
- STY-145 `Border.GetTopSize/Right/Bottom/Left` MUST return the max grapheme width among the three glyphs of that edge (0 if all empty). [borders.go#L35](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L35)
- STY-146 `maxRuneWidth` MUST use display width of grapheme clusters (`displaywidth`); single-byte strings use direct width. [borders.go#L568](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/borders.go#L568)
- STY-147 Custom borders: any `Border` value MUST work, including multi-rune Top/Left strings (cycled) and wide/emoji glyphs (width-aware). (inferred from STY-140/141)

### 4.12 Padding, margin, whitespace chars

- STY-150 Padding char MUST default to ' '; `Padding(0,3).PaddingChar('x').Render("TEST")` -> `"xxxTESTxxx"`. [style_test.go#L458](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L458)
- STY-151 Left/right padding is added to every line, including lines created by wrapping. [style.go#L630](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L630)
- STY-152 Margin left/right MUST use marginChar (default ' ') styled with margin background only (no fg). [style.go#L581](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L581)
- STY-153 Top/bottom margin lines MUST be spaces (not marginChar) of the full block width, each styled separately with the margin background; each line's reset MUST precede its `\n`: `MarginBackground(Color("9")).Margin(1,0).Render("hi")` == `ESC[101m  ESC[m\nhi\nESC[101m  ESC[m`. [style.go#L595](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L595) [style_test.go#L54](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style_test.go#L54)
- STY-154 `ColorWhitespace(false)` MUST leave padding/alignment fill unstyled unless Reverse is on. [style.go#L474](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L474)

### 4.13 Alignment and height

- STY-160 Horizontal: each line padded to `max(widest, width)` using spaces; Left pads right; Right pads left; Center splits `short/2` left and the remainder right; any other Position value behaves as Left. [align.go#L12](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/align.go#L12)
- STY-161 Vertical (style Height): if lines >= height unchanged; Top appends `\n`s; Bottom prepends; Center puts floor half on top and the rest at the bottom; other values unchanged. Port all 16 cases of `TestAlignTextVertical` (e.g. `"Foo\nBar"`, Center, 5 -> `"\nFoo\nBar\n\n"`). [align.go#L61](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/align.go#L61) [align_test.go#L5](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/align_test.go#L5)

### 4.14 Join and place

- STY-165 `JoinHorizontal(pos, ...)`: 0 args -> `""`, 1 arg -> unchanged; shorter blocks padded with empty lines: Top appends, Bottom prepends, otherwise `split = round(n*pos)`, `top = n - split` lines... exactly as upstream (pos 0.25 with 3 missing lines -> 1 above, 2 below: `" B\nAB\n B\n B"`); every line padded right with spaces to its block's widest width. [join.go#L28](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/join.go#L28) [join_test.go#L26](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/join_test.go#L26)
- STY-166 `JoinVertical(pos, ...)`: 0 args `""`, 1 arg unchanged; each line padded to the overall widest: Left pads right, Right pads left, otherwise `split = round(w*pos)`, `right = w - split`, `left = w - right`; `JoinVertical(0.25, "A", "BBBB")` -> `" A  \nBBBB"`. [join.go#L116](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/join.go#L116) [join_test.go#L5](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/join_test.go#L5)
- STY-167 `PlaceHorizontal(w, pos, s, opts)`: if `w <= widest` return s unchanged; else each line gets `gap + short` whitespace using the same split formula, rendered by the whitespace renderer. [position.go#L43](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/position.go#L43)
- STY-168 `PlaceVertical(h, pos, s, opts)`: if `h <= lines` unchanged; else add `gap` whitespace lines of the block width (Top below, Bottom above, otherwise `split = round(gap*pos)`, `top = gap - split`). `Place` = `PlaceVertical(PlaceHorizontal(...))`. [position.go#L90](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/position.go#L90) [position.go#L36](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/position.go#L36)
- STY-169 Whitespace renderer: chars default `" "`; cycle runes, advancing by each rune's width but at least 1 (tabs and zero-width chars MUST NOT loop forever); pad with spaces if short; then render through the whitespace style. [whitespace.go#L25](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/whitespace.go#L25) [whitespace_test.go#L8](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/whitespace_test.go#L8)
- STY-170 Position values outside [0,1] MUST be clamped to [0,1] when used as fractions. [position.go#L21](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/position.go#L21)

### 4.15 Width, truncation, wrapping, graphemes

- STY-175 `Width(s)` MUST be the max ANSI-stripped cell width over `\n`-separated lines; `Height(s)` MUST be `count("\n") + 1` (so `""` has height 1); `Size` returns both. [size.go#L15](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/size.go#L15)
- STY-176 Cell width MUST be computed per grapheme cluster: East Asian wide/fullwidth = 2 (`こんにちは` = 10), combining marks 0, emoji presentation 2, escape sequences 0. (confirmed W0.5 from x/ansi v0.11.9 `width.go`: `StringWidth` runs the ANSI parser state machine (escape sequences contribute 0) and sums per-cluster widths from displaywidth v0.11.0 — East Asian Wide/Fullwidth 2, VS16 after a non-wide base upgrades the cluster to 2, VS15 does not reduce it, combining marks live inside clusters and add no width, ambiguous characters count 1 because `EastAsianWidth` is false by default with `RUNEWIDTH_EASTASIAN` as the env override; still pinned by the `TestTable` golden alignment of `こんにちは` and `Nǐn hǎo`.) [table/testdata/TestTable.golden#L1](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/testdata/TestTable.golden#L1)
- STY-177 Internal `getLines` MUST replace tabs with 4 spaces and `\r\n` with `\n` before measuring (affects joins, borders, alignment). [get.go#L630](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/get.go#L630)
- STY-178 `Wrap(s, width, breakpoints)` MUST word-wrap ANSI-aware (break at spaces/breakpoints, hard-break words longer than width), then for every `\n` close active SGR with `ESC[m` and active hyperlink with `ESC]8;;BEL` before the newline and re-open them (link first, then SGR) after it; at end of input close any open style/link. [wrap.go#L12](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/wrap.go#L12) [wrap.go#L68](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/wrap.go#L68)
- STY-179 `WrapWriter.Write` after `Close` MUST be a no-op returning `len(p)` and no error. [wrap_test.go#L13](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/wrap_test.go#L13)
- STY-180 MaxWidth truncation MUST cut at cell boundaries without splitting wide graphemes (confirmed W0.5 from x/ansi v0.11.9 `truncate.go`: whole clusters are appended while the running width fits; the first cluster that would exceed the limit is dropped entirely and the tail is written once; escape sequences keep being collected to the end of the string), preserving escape sequences and emitting no tail. [style.go#L527](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/style.go#L527)
- STY-181 `StyleRunes(s, idx, matched, unmatched)` MUST group consecutive runes by matched/unmatched (by rune index) and render each group with its style: `"hello"`,[1,3] -> `hESC[7meESC[mlESC[7mlESC[mo`; `"你好"`,[0,1] -> `ESC[7m你好ESC[m`. [runes.go#L10](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/runes.go#L10) [runes_test.go#L7](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/runes_test.go#L7)
- STY-182 `StyleRanges(s, ranges...)`: no ranges -> s; otherwise for sorted non-overlapping ranges, copy original (ANSI-preserving) text between ranges via `Cut`, render each range's stripped text with its style, and append the remainder via `TruncateLeft`; existing ANSI outside ranges preserved (`"hello ESC[32mworldESC[m"`, [0,5) bold -> `ESC[1mhelloESC[m ESC[32mworldESC[m`). Indices are cell positions. [ranges.go#L11](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/ranges.go#L11) [ranges_test.go#L7](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/ranges_test.go#L7)

### 4.16 Canvas, layers, compositing

- STY-185 `NewCanvas(w, h)` MUST create a cell buffer using grapheme width; `CellAt`, `SetCell`, `Resize`, `Clear`, `Bounds`, `Width`, `Height` delegate to the buffer. [canvas.go#L24](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/canvas.go#L24)
- STY-186 `Canvas.Render()` MUST serialize the buffer to a styled string and trim trailing spaces on each line (`"AAA  "` -> `"AAA"`), rows joined by `\n`. [canvas.go#L87](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/canvas.go#L87) [canvas_test.go#L38](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/canvas_test.go#L38)
- STY-187 `Canvas.Compose(d)` MUST draw `d` over the full bounds; later draws appear on top. [canvas.go#L72](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/canvas.go#L72)
- STY-188 `Layer` MUST hold content, id, x, y, z (relative to parent) and children; width/height MUST be recomputed on `AddLayers` as the union of own content bounds (`Width/Height` of content at x,y) and all descendants. [layer.go#L90](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L90) [layer.go#L133](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L133)
- STY-189 `AddLayers` with a nil child MUST fail (Go: panic "layer at index N is nil"). [layer.go#L92](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L92)
- STY-190 `Layer.GetLayer(id)` MUST depth-first search self then children; empty id -> none. `MaxZ` MUST be the max z over the subtree. [layer.go#L105](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L105)
- STY-191 `NewCompositor(layers...)` MUST wrap layers in an empty root, flatten to absolute positions (parent offsets summed; z is NOT summed), stably sort by z ascending, index layers by non-empty id, and compute overall bounds as the union. [layer.go#L206](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L206) [layer.go#L225](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L225)
- STY-192 `Compositor.Draw` MUST draw layers in z order, skipping layers whose bounds do not overlap the target area; each layer draws its content as a styled string into its bounds. [layer.go#L278](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L278) [layer.go#L153](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L153)
- STY-193 `Compositor.Hit(x, y)` MUST return the highest-z layer with non-empty id whose bounds contain the point (min inclusive, max exclusive), else an empty hit. [layer.go#L289](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L289)
- STY-194 `Compositor.Render` MUST draw onto a new canvas of size `bounds.Dx() x bounds.Dy()` and render it. `Refresh` re-flattens after mutation. [layer.go#L323](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/layer.go#L323)
- STY-195 Compositor bounds with negative offsets (inferred): canvas origin is (0,0), so content at negative coordinates is clipped; keep parity, see Q6.

### 4.17 Table (`table/`)

- STY-TBL-001 `New()` defaults: NormalBorder; top, bottom, left, right, header, column separators on; row separators off; wrap on; no headers; empty `StringData`; `DefaultStyles` (empty style). [table/table.go#L81](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L81)
- STY-TBL-002 `String()` MUST return `""` when there are no headers and no rows. [table/table.go#L332](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L332)
- STY-TBL-003 With headers, headers MUST be padded with `""` up to `data.Columns()`. [table/table.go#L338](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L338)
- STY-TBL-004 `StyleFunc(row, col)` receives `HeaderRow = -1` for headers and 0-based data indexes; result MUST be `Inherit(baseStyle)`; nil StyleFunc means base style only. [table/table.go#L117](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L117)
- STY-TBL-005 `BaseStyle(s)` MUST also make the border style inherit from it; `BorderStyle(s)` stores `s.Inherit(baseStyle)` (call order matters). [table/table.go#L104](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L104) [table/table.go#L215](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L215)
- STY-TBL-006 Border pieces: top = TL + (Top x colwidth) [+ MiddleTop between columns if column borders] + TR; header separator uses MiddleLeft, Top, Middle, MiddleRight; row separators use MiddleLeft, Bottom, Middle, MiddleRight and are drawn only between data rows; bottom uses BL, Bottom, MiddleBottom, BR. Each glyph run rendered with the border style. [table/table.go#L401](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L401) [table/table.go#L478](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L478) [table/table.go#L552](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L552)
- STY-TBL-007 Each cell MUST be rendered with `Height(rowHeight - vMargins)`, `MaxHeight(rowHeight)`, `Width(colWidth - hMargins)`, `MaxWidth(colWidth)` (headers: no Max*), then cells and vertical border columns joined with `JoinHorizontal(Top, ...)`. [table/table.go#L528](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L528) [table/table.go#L455](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L455)
- STY-TBL-008 Headers MUST always be truncated to one line: `ansi.Truncate(cell, colWidth - hPadding - hMargins, "…")`; data cells truncated only when wrap is off, to `colWidth*rowHeight - hPadding - hMargins`. [table/table.go#L571](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L571)
- STY-TBL-009 Final output MUST be `MaxHeight(min(height, computedHeight)).MaxWidth(width).Render(...)` of the joined rows with the trailing `\n` removed (height 0 / width 0 mean no limit). [table/table.go#L380](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L380)
- STY-TBL-010 Column measurement: per column min/max cell width (via `lipgloss.Width`) over all rows incl. header; median over rows excluding the first row of `allRows` (quirk: the header, or first data row when no headers, is excluded from the median); median of even count = floor of mean of middle two. [table/resizing.go#L151](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L151) [table/util.go#L33](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/util.go#L33)
- STY-TBL-011 Each column's xPadding = max horizontal frame size across its cells' styles; fixedWidth = max style `GetWidth()`; row heights start at max(style height, 1); per-cell yPadding = vertical frame size. [table/resizing.go#L78](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L78)
- STY-TBL-012 Table width: unset (<=0) -> content width (sum of max widths + paddings + border columns); `FitContent()` with width -> `min(width, content width)`. [table/resizing.go#L100](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L100) [table/table_test.go#L1600](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table_test.go#L1600)
- STY-TBL-013 Expand (content <= width): start from max widths (fixed widths honored), repeatedly add 1 to the narrowest non-fixed column (first on ties) until total + borders >= width. [table/resizing.go#L209](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L209)
- STY-TBL-014 Shrink (content > width): phase 1 with floor `xPadding + max(min,1)`: (a) decrement the widest non-fixed column that is >= width/2 while too wide, (b) decrement the column with the largest positive `width - median` (note: index 0 can never be chosen by this step, upstream `<= 0` check - parity quirk), (c) decrement the widest; phase 2 repeats a-c without floor if still too wide. Fixed-width columns never change. [table/resizing.go#L247](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L247)
- STY-TBL-015 Row heights with wrap on: header rows = 1 + yPadding; data rows = max over cells of wrapped line count at `colWidth - xPadding` (width 0 -> 1) + yPadding; with wrap off, heights stay at defaults. [table/resizing.go#L340](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L340) [table/resizing.go#L445](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L445)
- STY-TBL-016 `Height(h)` enables manual height: visible rows computed from `YOffset` by adding rows downward while they fit, reserving 1 + rowBorder + padding for an overflow row if more remain; if the last row is reached, add rows upward; `lastVisibleRowIndex = -2` means "all remaining visible". [table/resizing.go#L463](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L463)
- STY-TBL-017 When rows are cut off, an overflow row of `…` in every column MUST be rendered with the computed overflow height; no final empty row. [table/table.go#L373](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L373) [table/table_test.go#L1382](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table_test.go#L1382)
- STY-TBL-018 `YOffset(o)` MUST clamp negative to 0; `FirstVisibleRowIndex`, `LastVisibleRowIndex`, `VisibleRows` reflect the last render. [table/table.go#L288](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L288) [table/table.go#L312](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L312)
- STY-TBL-019 `Row`/`Rows` MUST append only when data is a `StringData`; for other Data implementations they are no-ops. `ClearRows` resets to empty `StringData`. [table/table.go#L136](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L136) [table/table.go#L97](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table.go#L97)
- STY-TBL-020 `StringData.At` out of range MUST return `""`; `Columns` is the max row length seen. [table/rows.go#L40](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/rows.go#L40)
- STY-TBL-021 `Filter` MUST present only rows where the predicate is true, re-indexed from 0. [table/rows.go#L66](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/rows.go#L66)
- STY-TBL-022 `\r\n` in cells MUST be treated as `\n` for height detection and rendering. [table/resizing.go#L449](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/resizing.go#L449) [table/table_test.go#L1197](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table_test.go#L1197)
- STY-TBL-023 Rendering MUST match all upstream goldens in `table/testdata/` (about 110 files), including `TestTableWidthSmartCropTiny` (Width(1)), pre-styled ANSI content wrapping, margins/padding in cells, and background via BaseStyle. [table/table_test.go#L24](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table_test.go#L24)

### 4.18 List (`list/`)

- STY-LST-001 `New(items...)` MUST be a tree with no root, `Bullet` enumerator, indenter returning `" "`, and the tree's default enumerator/indenter styles (PaddingRight(1)). [list/list.go#L50](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/list/list.go#L50)
- STY-LST-002 `Item(x)` MUST add a nested list as a subtree; other values as leaves via tree rules. `Items` adds each. [list/list.go#L246](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/list/list.go#L246)
- STY-LST-003 Enumerators: `Bullet` `•`, `Asterisk` `*`, `Dash` `-`, `Arabic` `N.` (1-based), `Alphabet` bijective base-26 + `.` (0 -> `A.`, 25 `Z.`, 26 `AA.`, 701 `ZZ.`, 702 `AAA.`, 18278 `AAAA.`), `Roman` of i+1 + `.` (0 `I.`, 25 `XXVI.`, 701 `DCCII.`, 1000 `MI.`). [list/enumerator.go#L51](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/list/enumerator.go#L51) [list/list_test.go#L292](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/list/list_test.go#L292)
- STY-LST-004 Enumerators MUST be right-aligned to the widest rendered enumerator in the same list (see `TestEnumeratorsAlign` with Roman up to C). [list/list_test.go#L332](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/list/list_test.go#L332)
- STY-LST-005 All style setters (`EnumeratorStyle(Func)`, `IndenterStyle(Func)`, `ItemStyle(Func)`, `Indenter`, `Enumerator`, `Hide`, `Offset`) MUST forward to the underlying tree; `Value()` and `String()` likewise. [list/list.go#L84](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/list/list.go#L84)
- STY-LST-006 Rendering MUST match the 11 top-level + per-enumerator goldens in `list/testdata/`. [list/list_test.go#L18](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/list/list_test.go#L18)

### 4.19 Tree (`tree/`)

- STY-TREE-001 `Child(...)` MUST accept: Tree (with the "unnamed subtree" rule STY-TREE-002), a Children collection (each item appended), Node, Stringer -> Leaf, string -> Leaf, list of any / list of strings (flattened), nil (skipped), anything else -> its `%v` string. [tree/tree.go#L176](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree.go#L176)
- STY-TREE-002 Adding a Tree with empty value after an existing sibling: if the previous sibling is a Tree, the new tree's children MUST be appended to it; if it is a Leaf, the leaf MUST be replaced by the new tree, taking the leaf's value as root. [tree/tree.go#L214](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree.go#L214)
- STY-TREE-003 `Root(x)` MUST set the value (Tree -> its value + its children appended; Stringer; string; nil -> ""; other -> `%v`). `SetValue` = `Root`. [tree/tree.go#L393](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree.go#L393)
- STY-TREE-004 `Offset(start, end)` MUST clamp both to [0, len(children)] and expose children `[start, len - end)`; `Offset(2,1)` on 5 children shows index 2..3. [tree/tree.go#L127](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree.go#L127) [tree/tree_test.go#L537](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree_test.go#L537)
- STY-TREE-005 Hidden nodes MUST not render; a hidden tree renders `""`. [tree/renderer.go#L47](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L47)
- STY-TREE-006 Defaults: `DefaultEnumerator` (`├──`, last `└──`), `DefaultIndenter` (`│  `, last `   `), enumerator and indenter styles `PaddingRight(1)`, item style empty. `RoundedEnumerator` uses `╰──` for last. [tree/renderer.go#L21](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L21) [tree/enumerator.go#L23](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/enumerator.go#L23)
- STY-TREE-007 Root line: if value non-empty and this is the top-level render, MUST emit `rootStyle.Render(value)` (with Width padding applied, see STY-TREE-011). [tree/renderer.go#L60](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L60)
- STY-TREE-008 Before rendering, hidden children immediately following each index are removed so "last" detection ignores them (enumerator/indenter see the filtered list). [tree/renderer.go#L69](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L69)
- STY-TREE-009 Enumerator prefixes MUST be left-padded (with the enumerator's background only) to the widest styled prefix among siblings. [tree/renderer.go#L81](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L81) [tree/renderer.go#L101](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L101)
- STY-TREE-010 Multiline items: the node prefix MUST be extended with indent lines (JoinVertical Left) until as tall as the item; the inherited prefix similarly repeated; then `JoinHorizontal(Top, prefix, nodePrefix, item)`. [tree/renderer.go#L111](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L111)
- STY-TREE-011 `Width(w)`: lines shorter than w MUST be padded on the right with item-styled spaces. [tree/renderer.go#L134](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L134)
- STY-TREE-012 Child subtrees MUST render with their own renderer if they configured any style/enumerator, else inherit the parent's renderer; prefix passed down = prefix + indent. [tree/renderer.go#L148](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/renderer.go#L148)
- STY-TREE-013 `StyleFunc` setters given nil MUST fall back to an empty style. [tree/tree.go#L258](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree.go#L258)
- STY-TREE-014 `NodeChildren.Remove(i)` out of range MUST be a no-op; `At(i)` out of range returns none. [tree/children.go#L24](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/children.go#L24) [tree/tree_test.go#L379](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree_test.go#L379)
- STY-TREE-015 `Leaf` / `Tree` with nil values MUST have value `""`. [tree/tree_test.go#L164](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree_test.go#L164)
- STY-TREE-016 Rendering MUST match the 23+ goldens in `tree/testdata/`, including tables and lists embedded as children (`TestTreeTable`, `TestEmbedListWithinTree`). [tree/tree_test.go#L15](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/tree/tree_test.go#L15)

## 5. Test plan

### 5.1 Golden data

1. **Copy upstream goldens.** `table/testdata`, `list/testdata`, `tree/testdata`
   are plain files produced by `charmbracelet/x/exp/golden` (one file per test
   or subtest, `Test/Sub.golden`). Copy them verbatim into
   `tests/golden/lipgloss/` with an MIT attribution file; tests port the Go
   test bodies 1:1 and compare bytes.
2. **Generate new goldens from upstream Go** (process; cannot run Go here): in
   a scratch module `go mod init goldengen` with
   `require charm.land/lipgloss/v2 v2.x` and
   `replace charm.land/lipgloss/v2 => <clone at a79c946>`, write a `main` that
   iterates a case table (`name`, style builder, input) and writes
   `fmt.Sprintf("%q", out)` into `cases.jsonl`. Run on a machine with Go 1.26.
   Commit the jsonl; the Mojo test reads it. Use this for: every border
   preset x side combination, blend borders, padding/margin/whitespace
   combos, alignment at fractional positions, wide-char and emoji content,
   MaxWidth through wide chars, Wrap with hyperlinks, colorprofile
   downsampling for each profile (Q3), Blend1D/2D (store hex lists).
3. Color goldens: store expected hex strings, compare per 8-bit channel (as
   upstream `expectColorMatches`).

### 5.2 Upstream tests to port (unit)

- `style_test.go`: TestUnderline, TestMarginBackground, TestGetUnderlineColor,
  TestStrikethrough, TestStyleRender, TestValueCopy, TestStyleInherit,
  TestUnsetUnderlineAllowsInheritance, TestStyleCopy, TestStyleUnset,
  TestStyleValue, TestCustomPaddingChar, TestTabConversion,
  TestStringTransform, TestInlinePreservesWordBoundaries,
  TestCarriageReturnInRender, TestWidth, TestHeight, TestHyperlink,
  TestUnsetHyperlink.
- `color_test.go`: TestHexToColor, TestRGBA, TestRGBColorRGBA,
  TestRGBColorNormalizedWhite, TestParseHex, TestAlpha, TestComplementary,
  TestDarken, TestLighten, TestIsDarkColor.
- `blending_test.go`: TestBlend1D, TestBlend2D, TestBlend2DEdgeCases.
- `align_test.go` TestAlignTextVertical; `join_test.go` TestJoinVertical,
  TestJoinHorizontal; `whitespace_test.go` (3, with a timeout guard);
  `runes_test.go`, `ranges_test.go`; `canvas_test.go` (2);
  `embedded_ansi_test.go`; `attrs_test.go`; `wrap_test.go`;
  `borders_test.go` TestGetFirstRuneAsString.
- `table_test.go`: all 50 tests (list in upstream file, starting TestTable at
  [table/table_test.go#L24](https://github.com/charmbracelet/lipgloss/blob/a79c946156da0e2998027c6c208d0828e9661f8e/table/table_test.go#L24)); `list_test.go` 12; `tree_test.go` 30.

### 5.3 Additional unit tests (gaps upstream does not cover)

- Zero sizes: `Width(0)`, `Height(0)`, `MaxWidth(0)` = no limit; `Render("")`
  with border -> 2-line box of width 2; `Place(0,0,...)` unchanged.
- Width smaller than frame (e.g. `Width(2)` with border + padding 2): no crash;
  wrapAt <= 0 behavior pinned by golden from upstream.
- Wide chars: border around `"こんにちは"`, alignment Center of `"你"` in
  width 3, MaxWidth(3) on `"你好"` (must not split a wide cell).
- Emoji ZWJ sequences and combining marks (`"é"`) in width, wrap,
  truncate, StyleRunes (rune indices, not graphemes).
- Inherit with links (not inherited), with background -> margin background.
- Property bit order test: `Inherit` iteration order matches upstream keys.

### 5.4 Headless / pty tests

- `BackgroundColor`: run against a pty pair; the test side answers
  `ESC]11;rgb:0000/0000/0000ESC\` then `ESC[?62;c` -> expects black, dark.
  Variants: DA1 only (nil color, HasDarkBackground true), no reply (2 s
  timeout -> error, true), split reply across reads, non-tty fds (error).
  Verify termios restored after each case.
- Writer/profile: run `println` with `TERM=dumb`, `NO_COLOR=1`,
  `COLORTERM=truecolor` under a pty and a pipe; compare bytes to goldens from
  upstream (Q3).

### 5.5 Benchmarks

Port `BenchmarkStyleRender`, `BenchmarkBorderRendering`,
`BenchmarkBorderBlend`, `BenchmarkBlend1D/2D`, `BenchmarkPad` to establish
budgets for the Bubble Tea frame loop.

## 6. Non-goals / deferred, open questions

Non-goals for v0: Windows console paths (`EnableLegacyWindowsANSI`,
`CONIN$/CONOUT$`); the SSH example (per-session renderer); exact parity of
`compat` globals initialized at import time (replaced by explicit detection);
`Style.Copy` deprecation shims beyond a trivial alias.

Deferred: `Canvas`/`Compositor` depend on the ultraviolet cell buffer spec;
implement after `00-terminal.md` lands.

Open questions:

- Q1. **Width algorithm.** x/ansi `StringWidth` (grapheme-based, used for
  layout), `displaywidth` (borders), and `ansi.GraphemeWidth` (canvas) are
  three code paths upstream. Do we implement one grapheme-width function
  (recommended) and accept rare divergence, or replicate all three? Need the
  x/ansi and displaywidth sources pinned to decide emoji/VS16/ambiguous-width
  handling.
  *Resolved W0.5:* both sources are pinned (`upstream/x` at `ansi/v0.11.9`,
  `upstream/displaywidth` at v0.11.0). x/ansi's grapheme path delegates cluster
  width to displaywidth (`dwOptions.String`), so layout and borders already
  agree upstream; emoji presentation via VS16 upgrades a non-wide base cluster
  to 2 (VS15 does not reduce); ambiguous width is 1 cell by default
  (`EastAsianWidth` false, `RUNEWIDTH_EASTASIAN` env override). The `WcWidth`
  per-codepoint path (unicode Mn/Me/Cf zero-width tables + runewidth with
  `StrictEmojiNeutral`) is a separate mode used for terminals without Unicode
  core mode; implement one grapheme-width function for layout and keep the
  per-codepoint mode only where the renderer needs it (00 §4.11 mode 2027).
- Q2. **Adaptive colors.** *Decided 2026-11-18:* dark-first. Default themes are dark and use
  the Monokai Pro (Filter Spectrum) palette (README.md D8). Ship only the eager v2 helpers
  (`light_dark`); a lazy `compat`-style kind is deferred.
- Q3. **Downsampling.** colorprofile is not among the cloned repos. We need its
  pinned source (v0.4.3) for: nearest-color algorithm for 256/16 (likely
  CIE distance via go-colorful), detection env rules, Ascii vs NoTTY stripping.
  Should it get its own spec file?
  *Resolved W0.5:* colorprofile v0.4.3 is pinned (`upstream/colorprofile`).
  Downsampling and detection rules are confirmed in STY-050/STY-051 and the
  `colorprofile.Profile` concept row; the nearest-color conversion itself
  delegates to `ansi.Convert256`/`ansi.Convert16` in x/ansi, so the algorithm
  belongs to the x/ansi slice this spec already ports (W2.3 implements it from
  `upstream/x`). No separate spec file is needed.
- Q4. **Transform/StyleFunc callbacks.** Function pointers (no capture) vs
  generic callback traits vs a `Variant` of built-ins. Affects table/tree API
  ergonomics substantially.
- Q5. **Quirk parity.** Keep known oddities (GetTabWidth/GetColorWhitespace
  defaults, median excluding first row, `<= 0` index check in shrinkToMedian,
  links not inherited, top/bottom margin ignoring marginChar, tree root Width
  padding using the unstyled name)? Recommendation: keep for golden parity,
  document each with a `# PARITY:` comment.
- Q6. **Compositor with negative offsets**: canvas starts at (0,0) while bounds
  may start negative; upstream behavior needs a golden before we decide.
- Q7. **String vs buffer view** (PLAN.md): Lip Gloss output is a string; if the
  Mojo Bubble Tea uses a cell buffer, should `Style.render` also offer a
  direct-to-buffer path to avoid re-parsing SGR?
- Q8. **Unicode data source**: which grapheme break and East Asian Width tables
  (Unicode version) to embed; upstream uses uniseg v0.4.7 (Unicode 15) and
  displaywidth v0.11.0.
  *Resolved W0.5:* displaywidth v0.11.0 segments with clipperhouse/uax29 v2.7.0
  and its test suite exercises Unicode 16.0 properties, while rivo/uniseg
  v0.4.7 (still a lipgloss dependency) is Unicode 15. Since x/ansi's layout-
  critical grapheme width path is displaywidth-backed, generate the Mojo tables
  (D5) from Unicode 16.0 data to match it; the W0.3 corpus comparison against
  x/ansi output is the acceptance check.
