# W2.2: colour values, parsing, utilities, blending (spec 01 §4.1-§4.3)

Task W2.2 (elviskahoro/tui#24, tracked in SanhedrinTech/bristol-ventures#19).
`src/style/color.mojo` is the Mojo port of the colour half of lipgloss
`color.go`/`blending.go`; behaviour is pinned byte for byte by
`tests/goldens/lipgloss/color/*.json` and `blend/*.json` (upstream pins in
`tests/goldens/README.md`). This note records the semantics that were
reverse-engineered from those goldens (the spec prose pins the WHAT; the
goldens pin the exact numbers), plus the Mojo-dialect findings, so W2.3-W2.5
can build on `Color` without re-deriving them.

## The closed `Color` value

- `kind` 0 none (`NoColor{}`, present but "absent", opaque black) / 1 basic
  0-15 / 2 indexed 0-255 / 3 straight RGBA (`color.RGBA`, `RGBColor`).
  Go's `color.Color` interface and nil-colour distinction map to
  `Optional[Color]` (nil) vs `Color.none()` (NoColor): utilities return
  `None` only for a `None` argument; a NoColor input is processed as black.
- `rgba16()` is the observation channel the goldens record: every 8-bit
  field widens to `c * 0x101` (= 257), **alpha included, straight**
  (non-premultiplied). Basic/indexed colours resolve through the xterm
  palette; `RGBColor{R,G,B}.RGBA()` is exactly `c * 0x101` (STY-008).
- The xterm 256 palette is formulaic: the pinned basic 16
  (`0:#000000 .. 7:#c0c0c0, 8:#808080 .. 15:#ffffff`), the 6x6x6 cube with
  levels `0,95,135,175,215,255` for 16-231, and the gray ramp
  `8+10*(i-232)` for 232-255. No table is stored.

## Conversion rules pinned by the goldens

- **Parsing** (STY-001..006): `#RGB` (nibble * 17) and `#RRGGBB`
  case-insensitively; other `#...` -> NoColor. Non-`#` input follows Go
  `strconv.Atoi` (optional `+`/`-`, digits only, no spaces/`0x`/`1e3`),
  range error -> NoColor; negatives made positive; `<=15` basic, `<=255`
  indexed, otherwise `0xRRGGBB` with the channels **truncated to uint8**
  (`"16777216"` -> `#000000`, `"4294967295"` -> `#ffffff`).
- **`toColorful` step** (used by Complementary/Blending/isDarkColor):
  un-premultiply the 16-bit components by the 16-bit alpha; **alpha == 0 is
  treated as opaque** (raw values, STY-019/STY-027). The golden witness:
  Go `color.RGBA{128,0,0,128}` (premultiplied semantics) blends and
  complements as pure red.
- **Alpha/Darken/Lighten** (STY-018/020/021) do NOT go through floats:
  they read the 8-bit channels as `rgba16 >> 8` and truncate
  (`uint8(clamp(a,0,1)*255)`, `ch*(1-clamp(p))`, `min(255, ch+255*clamp(p))`),
  preserving alpha. Result fields are straight `[r,g,b,a]`.
- **Complementary** (STY-019): HSV hue +180 (wrapped into `[0,360)`), S and
  V kept, result clamped and quantized as `floor(v*65535+0.5) >> 8`
  (go-colorful `Color.RGBA()`), **alpha dropped**.
- **isDarkColor** (STY-017): CIELAB L < 0.5 on the go-colorful 0..1 scale
  (`1.16*f(y) - 0.16`), with the sRGB **linearization applied** before the
  XYZ matrix (constants: the sRGB<->XYZ matrices and D65 white
  `0.95047, 1.0, 1.08883`). The boundary pins `#767676` dark / `#777777`
  light only works with linearization.
- **Blending** (STY-025..028): `steps <= len(stops)` slices the ORIGINAL
  stops (nil entries kept, before filtering); nils are dropped otherwise
  (none left -> nil; one -> repeated); `steps` split into `len-1` segments
  (first `steps % segments` get one extra), factor `j/(n-1)` (`0` when
  `n == 1`), lerped in **linearized CIELAB** and clamped to sRGB. (A
  non-linearized Lab pipeline fails 3 of the 100 golden rows; linearized
  matches all 100, including red->blue 10-step `FF0000..0000FF`.)
- **Blend2D** (STY-029/030): w,h clamped >= 1; angle normalized to
  `[0,360)`; gradient = Blend1D(max(w,h)); per cell `dx = x-(w-1)/2`,
  `dy = y-(h-1)/2` (NOT `w/2`), `rotX = dx*cos - dy*sin`,
  `pos = clamp((rotX + diag/2)/diag, 0, 1)` with `diag = hypot(w,h)`,
  index `int(pos*(len-1))`, row-major. The `(w-1)/2` centering is pinned
  by the multi-column goldens (`w/2` centering fails 44 of 252 rows).

## Coverage call: STY-010

STY-010 ("nil colour passed to a setter stores the unset value; the getter
returns NoColor, not nil") is about `Style` setters/getters, which land with
W2.4 (01 §4.6-§4.8). W2.2 delivers the colour type it needs
(`Optional[Color]` in, stored as `Color.none()`), and the requirement is
deferred to W2.4 with its render golden (`style/color/fg_nil.golden`,
STY-010) landing with the W2.5 render pipeline.

## Spec contradictions

None found in scope: issue #20 §2 lists no §4.1-§4.3 requirement IDs, and
every golden row here matches the spec prose. No `docs/spec-corrections.md`
entry needed.

## Mojo dialect notes (1.2.0, 2016d0cd)

Additions to the W0.2 spike findings (`src/tea/messages.mojo`):

- `fn` is gone; everything is `def` (with explicit `raises` where needed).
- `alias` is gone; `comptime` also accepts struct-value constants, but the
  struct must be `ImplicitlyCopyable` or the comptime value cannot
  materialize at runtime.
- There is no `@enum`; enums are trivially-copyable structs with `comptime`
  constants (`Profile`, spec sketch `struct Profile(UInt8)`).
- A struct field and a method cannot share a name: `Color.rgb(...)`
  (spec sketch) is impossible next to `var rgb: RGBColor`, so the
  constructor is `Color.rgba(r, g, b, a = 255)`.
- Equality is a `def __eq__(self, other: Self) -> Bool` method (no
  `EqualityComparable` trait to declare).
- Tuples have no dynamic indexing; unroll instead of `t[i]` in loops.
- `Optional.take()` moves the payload out but needs an lvalue (`mut`);
  `opt[]` is an immutable reference, and a `List` is neither implicitly
  copyable nor transferable out of it.
- List literals construct `List[T]` via `List[T]([a, b, c])`.
- `where` is a keyword for the `mojo format` parser even though the
  compiler accepts it as a parameter name; avoid it.
