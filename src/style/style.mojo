"""tui.style.style — the Style value type: setters, getters, inheritance.

Mojo port of the value-semantics half of `charm.land/lipgloss/v2`
`style.go` / `set.go` / `get.go` / `unset.go` (task W2.4, tui-landscape spec
01 §4.6-§4.8). Upstream is read for behaviour only (README rule): the
property bitset, the setter/getter/unsetter surface and `Inherit` are
reimplemented from scratch and pinned by the committed goldens
`tests/goldens/lipgloss/getters/getters.json` and
`tests/goldens/lipgloss/inherit/getters.json` (D16; generated from the
pinned upstream commit, see `tools/style/gen_goldens.py`).

The render pipeline (spec 01 §4.9-§4.10, task W2.5) lives in
`render(self, *strs)`: the full upstream `Render` port, with the SGR and
layout helpers in `tui.style.render` (`AnsiStyle`, `wrap`, `truncate`,
alignment, padding, border edges).

Design notes (spec 01 §2-§3.2, decisions D2/D16):
- `Style` is a value type: every builder copies `self` and returns the
  modified copy, so mutating a copy never affects the original (STY-055).
  Fields are underscore-prefixed because Mojo forbids a field and a method
  of the same name (Go relies on case for this).
- The property bitset is a `UInt64` with upstream's exact 50 key bits
  (STY-057; see docs/spec-corrections.md for the "54 keys" count).
  Boolean property values live in a second `UInt64` (`_attrs`) at the
  same bit index, exactly like upstream.
- Colour setters take `Optional[Color]` (W2.2's Optional-in convention):
  `None` is Go's nil colour, stored but reporting `NoColor` from getters
  (STY-010).
- Go's `func(string) string` transform cannot exist in Mojo 1.2 (D2:
  callable types are generic constraints, not storable first-class
  values), so `Transform` is a closed data type; see
  docs/decisions/w2-4-style.md and docs/spec-corrections.md.
- `Position`, `Underline` and `Transform` are trivially copyable structs
  with comptime constants (no `@enum`/`@register_passable` in this
  dialect; same pattern as W2.2's `Profile`).
"""

from std.collections import List

from tui.style.borders import (
    Border,
    border_bottom_size,
    border_left_size,
    border_right_size,
    border_top_size,
    max_rune_width,
)
from tui.style.color import Color, blend_1d
from tui.style.render import (
    AnsiStyle,
    BorderBlend,
    RESET_STYLE,
    _blend_side,
    _bslice,
    _first_rune,
    _repeat_str,
    _slice_colors,
    _reverse_range,
    align_text_horizontal,
    align_text_vertical,
    deref_color,
    get_lines,
    pad_left,
    pad_right,
    replace_all,
    render_horizontal_edge,
    reset_hyperlink,
    set_hyperlink,
    split_lines,
    style_line_space_runs,
    truncate,
    wrap,
)
from tui.term.width import WidthTables, _bytes_of, next_cluster_len

# ---------------------------------------------------------------------------
# Property keys (upstream `style.go` const block, exact bit order)


comptime BOLD_KEY: UInt64 = 1 << 0
comptime ITALIC_KEY: UInt64 = 1 << 1
comptime STRIKETHROUGH_KEY: UInt64 = 1 << 2
comptime REVERSE_KEY: UInt64 = 1 << 3
comptime BLINK_KEY: UInt64 = 1 << 4
comptime FAINT_KEY: UInt64 = 1 << 5
comptime UNDERLINE_SPACES_KEY: UInt64 = 1 << 6
comptime STRIKETHROUGH_SPACES_KEY: UInt64 = 1 << 7
comptime COLOR_WHITESPACE_KEY: UInt64 = 1 << 8
comptime UNDERLINE_KEY: UInt64 = 1 << 9
comptime FOREGROUND_KEY: UInt64 = 1 << 10
comptime BACKGROUND_KEY: UInt64 = 1 << 11
comptime UNDERLINE_COLOR_KEY: UInt64 = 1 << 12
comptime WIDTH_KEY: UInt64 = 1 << 13
comptime HEIGHT_KEY: UInt64 = 1 << 14
comptime ALIGN_HORIZONTAL_KEY: UInt64 = 1 << 15
comptime ALIGN_VERTICAL_KEY: UInt64 = 1 << 16
comptime PADDING_TOP_KEY: UInt64 = 1 << 17
comptime PADDING_RIGHT_KEY: UInt64 = 1 << 18
comptime PADDING_BOTTOM_KEY: UInt64 = 1 << 19
comptime PADDING_LEFT_KEY: UInt64 = 1 << 20
comptime PADDING_CHAR_KEY: UInt64 = 1 << 21
comptime MARGIN_TOP_KEY: UInt64 = 1 << 22
comptime MARGIN_RIGHT_KEY: UInt64 = 1 << 23
comptime MARGIN_BOTTOM_KEY: UInt64 = 1 << 24
comptime MARGIN_LEFT_KEY: UInt64 = 1 << 25
comptime MARGIN_BACKGROUND_KEY: UInt64 = 1 << 26
comptime MARGIN_CHAR_KEY: UInt64 = 1 << 27
comptime BORDER_STYLE_KEY: UInt64 = 1 << 28
comptime BORDER_TOP_KEY: UInt64 = 1 << 29
comptime BORDER_RIGHT_KEY: UInt64 = 1 << 30
comptime BORDER_BOTTOM_KEY: UInt64 = 1 << 31
comptime BORDER_LEFT_KEY: UInt64 = 1 << 32
comptime BORDER_TOP_FOREGROUND_KEY: UInt64 = 1 << 33
comptime BORDER_RIGHT_FOREGROUND_KEY: UInt64 = 1 << 34
comptime BORDER_BOTTOM_FOREGROUND_KEY: UInt64 = 1 << 35
comptime BORDER_LEFT_FOREGROUND_KEY: UInt64 = 1 << 36
comptime BORDER_FOREGROUND_BLEND_KEY: UInt64 = 1 << 37
comptime BORDER_FOREGROUND_BLEND_OFFSET_KEY: UInt64 = 1 << 38
comptime BORDER_TOP_BACKGROUND_KEY: UInt64 = 1 << 39
comptime BORDER_RIGHT_BACKGROUND_KEY: UInt64 = 1 << 40
comptime BORDER_BOTTOM_BACKGROUND_KEY: UInt64 = 1 << 41
comptime BORDER_LEFT_BACKGROUND_KEY: UInt64 = 1 << 42
comptime INLINE_KEY: UInt64 = 1 << 43
comptime MAX_WIDTH_KEY: UInt64 = 1 << 44
comptime MAX_HEIGHT_KEY: UInt64 = 1 << 45
comptime TAB_WIDTH_KEY: UInt64 = 1 << 46
comptime TRANSFORM_KEY: UInt64 = 1 << 47
comptime LINK_KEY: UInt64 = 1 << 48
comptime LINK_PARAMS_KEY: UInt64 = 1 << 49

comptime NO_TAB_CONVERSION: Int = -1


# ---------------------------------------------------------------------------
# Position (spec 01 §2: trivially copyable Float64 wrapper)


struct Position(Copyable, ImplicitlyCopyable, Movable):
    """Alignment position, 0.0 .. 1.0; arbitrary fractions allowed."""

    var value: Float64

    def __init__(out self, value: Float64):
        self.value = value

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value


comptime LEFT = Position(0.0)
comptime CENTER = Position(0.5)
comptime RIGHT = Position(1.0)
comptime TOP = Position(0.0)
comptime BOTTOM = Position(1.0)


# ---------------------------------------------------------------------------
# Underline (x/ansi v0.11.9: byte enum, None=0 .. Dashed=5)


struct Underline(Copyable, ImplicitlyCopyable, Movable):
    """ANSI SGR underline style (None/Single/Double/Curly/Dotted/Dashed)."""

    var value: UInt8

    def __init__(out self, value: UInt8):
        self.value = value

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value


comptime UNDERLINE_NONE = Underline(0)
comptime UNDERLINE_SINGLE = Underline(1)
comptime UNDERLINE_DOUBLE = Underline(2)
comptime UNDERLINE_CURLY = Underline(3)
comptime UNDERLINE_DOTTED = Underline(4)
comptime UNDERLINE_DASHED = Underline(5)


def _byte_slice(s: String, a: Int, b: Int) -> String:
    """`s[byte=a:b]` as an owned `String` (slicing yields a span)."""
    return String(s[byte=a:b])


# ---------------------------------------------------------------------------
# Transform (D2: closures are not storable; transforms are data)


comptime TRANSFORM_NONE: UInt8 = 0
comptime TRANSFORM_UPPER: UInt8 = 1
comptime TRANSFORM_LOWER: UInt8 = 2
comptime TRANSFORM_REPLACE_FIRST: UInt8 = 3
comptime TRANSFORM_WRAP_LOWER_STRIP_DOT: UInt8 = 4
comptime TRANSFORM_CONSTANT: UInt8 = 5
comptime TRANSFORM_TITLE_FIRST_WORD: UInt8 = 6


struct Transform(Copyable, ImplicitlyCopyable, Movable):
    """Render-time text transform.

    Upstream stores an arbitrary `func(string) string`; Mojo 1.2 has no
    storable function values (D2), so the transform is a closed set of
    named transforms. `apply` maps ASCII case only for now; full Unicode
    casing lands with the W2.5 render pipeline if a golden needs it.

    W2.9 adds the data-driven kinds the upstream list tests pin
    (`TestEnumeratorsTransform`): replace the first occurrence of a
    substring, `prefix + lower(s) minus one "." + suffix`, and a
    constant string.
    """

    var kind: UInt8
    var from_str: String
    var to_str: String
    var prefix: String
    var suffix: String
    var text: String

    def __init__(out self, kind: UInt8):
        self.kind = kind
        self.from_str = ""
        self.to_str = ""
        self.prefix = ""
        self.suffix = ""
        self.text = ""

    def __init__(out self, kind: UInt8, from_str: String, to_str: String):
        self.kind = kind
        self.from_str = from_str
        self.to_str = to_str
        self.prefix = ""
        self.suffix = ""
        self.text = ""

    def __init__(
        out self,
        kind: UInt8,
        prefix: String,
        suffix: String,
        text: String,
    ):
        self.kind = kind
        self.from_str = ""
        self.to_str = ""
        self.prefix = prefix
        self.suffix = suffix
        self.text = text

    def __eq__(self, other: Self) -> Bool:
        return self.kind == other.kind

    def is_none(self) -> Bool:
        return self.kind == TRANSFORM_NONE

    def apply(self, s: String) -> String:
        if self.kind == TRANSFORM_UPPER:
            var out = String()
            for cp in s.codepoints():
                var c = Int(cp)
                if c >= 97 and c <= 122:
                    out += String(Codepoint(UInt8(c - 32)))
                else:
                    out += String(cp)
            return out
        if self.kind == TRANSFORM_LOWER:
            var out = String()
            for cp in s.codepoints():
                var c = Int(cp)
                if c >= 65 and c <= 90:
                    out += String(Codepoint(UInt8(c + 32)))
                else:
                    out += String(cp)
            return out
        if self.kind == TRANSFORM_REPLACE_FIRST:
            var idx = s.find(self.from_str).or_else(-1)
            if idx < 0:
                return s
            var out = _byte_slice(s, 0, idx) + self.to_str
            out += _byte_slice(s, idx + self.from_str.byte_length(), s.byte_length())
            return out
        if self.kind == TRANSFORM_WRAP_LOWER_STRIP_DOT:
            var lowered = Transform(TRANSFORM_LOWER).apply(s)
            var idx2 = lowered.find(".").or_else(-1)
            var stripped = lowered
            if idx2 >= 0:
                stripped = _byte_slice(lowered, 0, idx2) + _byte_slice(
                    lowered, idx2 + 1, lowered.byte_length()
                )
            return self.prefix + stripped + self.suffix
        if self.kind == TRANSFORM_CONSTANT:
            return self.text
        if self.kind == TRANSFORM_TITLE_FIRST_WORD:
            # fang's titleFirstWord: split on whitespace, title-case the first
            # word (ASCII: first letter up, rest down), rejoin with one space.
            var parts = List[String]()
            for w in s.split():
                parts.append(String(w))
            if len(parts) == 0:
                return s
            var first = Transform(TRANSFORM_LOWER).apply(parts[0])
            var head = String()
            var n = 0
            for cp in first.codepoint_slices():
                if n == 0:
                    head += Transform(TRANSFORM_UPPER).apply(String(cp))
                else:
                    head += String(cp)
                n += 1
            parts[0] = head
            return String(" ").join(parts)
        return s


# ---------------------------------------------------------------------------
# CSS side shorthands (upstream `set.go` whichSides*)


def which_sides_int(
    sides: List[Int],
) -> Tuple[Int, Int, Int, Int, Bool]:
    """(top, right, bottom, left, ok); ok=False for 0 or >4 args."""
    var n = len(sides)
    if n == 1:
        return (sides[0], sides[0], sides[0], sides[0], True)
    if n == 2:
        return (sides[0], sides[1], sides[0], sides[1], True)
    if n == 3:
        return (sides[0], sides[1], sides[2], sides[1], True)
    if n == 4:
        return (sides[0], sides[1], sides[2], sides[3], True)
    return (0, 0, 0, 0, False)


def which_sides_bool(
    sides: List[Bool],
) -> Tuple[Bool, Bool, Bool, Bool, Bool]:
    var n = len(sides)
    if n == 1:
        return (sides[0], sides[0], sides[0], sides[0], True)
    if n == 2:
        return (sides[0], sides[1], sides[0], sides[1], True)
    if n == 3:
        return (sides[0], sides[1], sides[2], sides[1], True)
    if n == 4:
        return (sides[0], sides[1], sides[2], sides[3], True)
    return (False, False, False, False, False)


def which_sides_color(
    sides: List[Optional[Color]],
) -> Tuple[Optional[Color], Optional[Color], Optional[Color], Optional[Color], Bool]:
    var n = len(sides)
    if n == 1:
        return (sides[0], sides[0], sides[0], sides[0], True)
    if n == 2:
        return (sides[0], sides[1], sides[0], sides[1], True)
    if n == 3:
        return (sides[0], sides[1], sides[2], sides[1], True)
    if n == 4:
        return (sides[0], sides[1], sides[2], sides[3], True)
    return (
        Optional[Color](None),
        Optional[Color](None),
        Optional[Color](None),
        Optional[Color](None),
        False,
    )


# ---------------------------------------------------------------------------
# Style


struct Style(Copyable, Movable):
    """A set of styling rules; a value type (assignment copies)."""

    var _props: UInt64
    var _attrs: UInt64
    var _value: String
    var _link: String
    var _link_params: String
    var _fg_color: Optional[Color]
    var _bg_color: Optional[Color]
    var _ul_color: Optional[Color]
    var _ul: Underline
    var _width: Int
    var _height: Int
    var _align_horizontal: Position
    var _align_vertical: Position
    var _padding_top: Int
    var _padding_right: Int
    var _padding_bottom: Int
    var _padding_left: Int
    var _padding_char: UInt32
    var _margin_top: Int
    var _margin_right: Int
    var _margin_bottom: Int
    var _margin_left: Int
    var _margin_bg_color: Optional[Color]
    var _margin_char: UInt32
    var _border_style: Border
    var _border_top_fg: Optional[Color]
    var _border_right_fg: Optional[Color]
    var _border_bottom_fg: Optional[Color]
    var _border_left_fg: Optional[Color]
    var _border_blend_fg: List[Optional[Color]]
    var _border_blend_offset: Int
    var _border_top_bg: Optional[Color]
    var _border_right_bg: Optional[Color]
    var _border_bottom_bg: Optional[Color]
    var _border_left_bg: Optional[Color]
    var _max_width: Int
    var _max_height: Int
    var _tab_width: Int
    var _transform: Transform

    @no_inline
    def __init__(out self):
        """`lipgloss.NewStyle()`: a style with no properties set."""
        self._props = 0
        self._attrs = 0
        self._value = ""
        self._link = ""
        self._link_params = ""
        self._fg_color = Optional[Color](None)
        self._bg_color = Optional[Color](None)
        self._ul_color = Optional[Color](None)
        self._ul = UNDERLINE_NONE
        self._width = 0
        self._height = 0
        self._align_horizontal = LEFT
        self._align_vertical = TOP
        self._padding_top = 0
        self._padding_right = 0
        self._padding_bottom = 0
        self._padding_left = 0
        self._padding_char = 0
        self._margin_top = 0
        self._margin_right = 0
        self._margin_bottom = 0
        self._margin_left = 0
        self._margin_bg_color = Optional[Color](None)
        self._margin_char = 0
        self._border_style = Border()
        self._border_top_fg = Optional[Color](None)
        self._border_right_fg = Optional[Color](None)
        self._border_bottom_fg = Optional[Color](None)
        self._border_left_fg = Optional[Color](None)
        self._border_blend_fg = List[Optional[Color]]()
        self._border_blend_offset = 0
        self._border_top_bg = Optional[Color](None)
        self._border_right_bg = Optional[Color](None)
        self._border_bottom_bg = Optional[Color](None)
        self._border_left_bg = Optional[Color](None)
        self._max_width = 0
        self._max_height = 0
        self._tab_width = 0
        self._transform = Transform(TRANSFORM_NONE)

    @no_inline
    def __deinit__(deinit self):
        pass

    # -- internal set/get plumbing (upstream `set()` / `get.go` helpers) ---

    def _is_set(self, k: UInt64) -> Bool:
        return self._props & k != 0

    def _mark(mut self, k: UInt64):
        self._props |= k

    def _set_bool(mut self, k: UInt64, v: Bool):
        """Bool props store their value at the key's bit in `_attrs`."""
        if v:
            self._attrs |= k
        else:
            self._attrs &= ~k
        self._mark(k)

    def _set_int(mut self, k: UInt64, v: Int):
        """Int props clamp negatives to 0, except tab width (STY-059) and
        the border blend offset (upstream set.go stores it unclamped so a
        negative offset rotates the gradient the other way, STY-143)."""
        var clamped = v
        if (
            k != TAB_WIDTH_KEY
            and k != BORDER_FOREGROUND_BLEND_OFFSET_KEY
            and clamped < 0
        ):
            clamped = 0
        if k == WIDTH_KEY:
            self._width = clamped
        elif k == HEIGHT_KEY:
            self._height = clamped
        elif k == PADDING_TOP_KEY:
            self._padding_top = clamped
        elif k == PADDING_RIGHT_KEY:
            self._padding_right = clamped
        elif k == PADDING_BOTTOM_KEY:
            self._padding_bottom = clamped
        elif k == PADDING_LEFT_KEY:
            self._padding_left = clamped
        elif k == MARGIN_TOP_KEY:
            self._margin_top = clamped
        elif k == MARGIN_RIGHT_KEY:
            self._margin_right = clamped
        elif k == MARGIN_BOTTOM_KEY:
            self._margin_bottom = clamped
        elif k == MARGIN_LEFT_KEY:
            self._margin_left = clamped
        elif k == BORDER_FOREGROUND_BLEND_OFFSET_KEY:
            self._border_blend_offset = clamped
        elif k == MAX_WIDTH_KEY:
            self._max_width = clamped
        elif k == MAX_HEIGHT_KEY:
            self._max_height = clamped
        elif k == TAB_WIDTH_KEY:
            self._tab_width = v
        self._mark(k)

    def _set_rune(mut self, k: UInt64, r: UInt32):
        if k == PADDING_CHAR_KEY:
            self._padding_char = r
        elif k == MARGIN_CHAR_KEY:
            self._margin_char = r
        self._mark(k)

    def _set_color(mut self, k: UInt64, c: Optional[Color]):
        if k == FOREGROUND_KEY:
            self._fg_color = c
        elif k == BACKGROUND_KEY:
            self._bg_color = c
        elif k == UNDERLINE_COLOR_KEY:
            self._ul_color = c
        elif k == MARGIN_BACKGROUND_KEY:
            self._margin_bg_color = c
        elif k == BORDER_TOP_FOREGROUND_KEY:
            self._border_top_fg = c
        elif k == BORDER_RIGHT_FOREGROUND_KEY:
            self._border_right_fg = c
        elif k == BORDER_BOTTOM_FOREGROUND_KEY:
            self._border_bottom_fg = c
        elif k == BORDER_LEFT_FOREGROUND_KEY:
            self._border_left_fg = c
        elif k == BORDER_TOP_BACKGROUND_KEY:
            self._border_top_bg = c
        elif k == BORDER_RIGHT_BACKGROUND_KEY:
            self._border_right_bg = c
        elif k == BORDER_BOTTOM_BACKGROUND_KEY:
            self._border_bottom_bg = c
        elif k == BORDER_LEFT_BACKGROUND_KEY:
            self._border_left_bg = c
        self._mark(k)

    def _set_underline(mut self, u: Underline):
        self._ul = u
        self._mark(UNDERLINE_KEY)

    def _set_position(mut self, k: UInt64, p: Position):
        if k == ALIGN_HORIZONTAL_KEY:
            self._align_horizontal = p
        elif k == ALIGN_VERTICAL_KEY:
            self._align_vertical = p
        self._mark(k)

    def _set_border(mut self, b: Border):
        self._border_style = b
        self._mark(BORDER_STYLE_KEY)

    def _set_blend(mut self, cs: List[Optional[Color]]):
        self._border_blend_fg = cs.copy()
        self._mark(BORDER_FOREGROUND_BLEND_KEY)

    def _set_transform(mut self, f: Transform):
        self._transform = f
        self._mark(TRANSFORM_KEY)

    def _set_link(mut self, s: String):
        self._link = s
        self._mark(LINK_KEY)

    def _set_link_params(mut self, s: String):
        self._link_params = s
        self._mark(LINK_PARAMS_KEY)

    def _set_from(mut self, k: UInt64, i: Style):
        """`set.go setFrom`: copy property `k`'s value from `i`."""
        if k == FOREGROUND_KEY:
            self._set_color(k, i._fg_color)
        elif k == BACKGROUND_KEY:
            self._set_color(k, i._bg_color)
        elif k == UNDERLINE_COLOR_KEY:
            self._set_color(k, i._ul_color)
        elif k == UNDERLINE_KEY:
            self._set_underline(i._ul)
        elif k == WIDTH_KEY:
            self._set_int(k, i._width)
        elif k == HEIGHT_KEY:
            self._set_int(k, i._height)
        elif k == ALIGN_HORIZONTAL_KEY:
            self._set_position(k, i._align_horizontal)
        elif k == ALIGN_VERTICAL_KEY:
            self._set_position(k, i._align_vertical)
        elif k == PADDING_TOP_KEY:
            self._set_int(k, i._padding_top)
        elif k == PADDING_RIGHT_KEY:
            self._set_int(k, i._padding_right)
        elif k == PADDING_BOTTOM_KEY:
            self._set_int(k, i._padding_bottom)
        elif k == PADDING_LEFT_KEY:
            self._set_int(k, i._padding_left)
        elif k == PADDING_CHAR_KEY:
            self._set_rune(k, i._padding_char)
        elif k == MARGIN_TOP_KEY:
            self._set_int(k, i._margin_top)
        elif k == MARGIN_RIGHT_KEY:
            self._set_int(k, i._margin_right)
        elif k == MARGIN_BOTTOM_KEY:
            self._set_int(k, i._margin_bottom)
        elif k == MARGIN_LEFT_KEY:
            self._set_int(k, i._margin_left)
        elif k == MARGIN_BACKGROUND_KEY:
            self._set_color(k, i._margin_bg_color)
        elif k == MARGIN_CHAR_KEY:
            self._set_rune(k, i._margin_char)
        elif k == BORDER_STYLE_KEY:
            self._set_border(i._border_style)
        elif k == BORDER_TOP_FOREGROUND_KEY:
            self._set_color(k, i._border_top_fg)
        elif k == BORDER_RIGHT_FOREGROUND_KEY:
            self._set_color(k, i._border_right_fg)
        elif k == BORDER_BOTTOM_FOREGROUND_KEY:
            self._set_color(k, i._border_bottom_fg)
        elif k == BORDER_LEFT_FOREGROUND_KEY:
            self._set_color(k, i._border_left_fg)
        elif k == BORDER_FOREGROUND_BLEND_KEY:
            self._set_blend(List[Optional[Color]](copy=i._border_blend_fg))
        elif k == BORDER_FOREGROUND_BLEND_OFFSET_KEY:
            self._set_int(k, i._border_blend_offset)
        elif k == BORDER_TOP_BACKGROUND_KEY:
            self._set_color(k, i._border_top_bg)
        elif k == BORDER_RIGHT_BACKGROUND_KEY:
            self._set_color(k, i._border_right_bg)
        elif k == BORDER_BOTTOM_BACKGROUND_KEY:
            self._set_color(k, i._border_bottom_bg)
        elif k == BORDER_LEFT_BACKGROUND_KEY:
            self._set_color(k, i._border_left_bg)
        elif k == MAX_WIDTH_KEY:
            self._set_int(k, i._max_width)
        elif k == MAX_HEIGHT_KEY:
            self._set_int(k, i._max_height)
        elif k == TAB_WIDTH_KEY:
            self._set_int(k, i._tab_width)
        elif k == TRANSFORM_KEY:
            self._set_transform(i._transform)
        else:
            # Bool props copy the bit value, true or false (STY-092).
            self._set_bool(k, i._attrs & k != 0)

    def _get_bool(self, k: UInt64, default: Bool) -> Bool:
        if not self._is_set(k):
            return default
        return self._attrs & k != 0

    def _get_int(self, k: UInt64) -> Int:
        if not self._is_set(k):
            return 0
        if k == WIDTH_KEY:
            return self._width
        if k == HEIGHT_KEY:
            return self._height
        if k == PADDING_TOP_KEY:
            return self._padding_top
        if k == PADDING_RIGHT_KEY:
            return self._padding_right
        if k == PADDING_BOTTOM_KEY:
            return self._padding_bottom
        if k == PADDING_LEFT_KEY:
            return self._padding_left
        if k == MARGIN_TOP_KEY:
            return self._margin_top
        if k == MARGIN_RIGHT_KEY:
            return self._margin_right
        if k == MARGIN_BOTTOM_KEY:
            return self._margin_bottom
        if k == MARGIN_LEFT_KEY:
            return self._margin_left
        if k == BORDER_FOREGROUND_BLEND_OFFSET_KEY:
            return self._border_blend_offset
        if k == MAX_WIDTH_KEY:
            return self._max_width
        if k == MAX_HEIGHT_KEY:
            return self._max_height
        if k == TAB_WIDTH_KEY:
            return self._tab_width
        return 0

    def _get_rune(self, k: UInt64) -> UInt32:
        if not self._is_set(k):
            return 0
        if k == PADDING_CHAR_KEY:
            return self._padding_char
        if k == MARGIN_CHAR_KEY:
            return self._margin_char
        return 0

    def _get_color_opt(self, k: UInt64) -> Optional[Color]:
        if not self._is_set(k):
            return Optional[Color](Color.none())
        var c = Optional[Color](None)
        if k == FOREGROUND_KEY:
            c = self._fg_color
        elif k == BACKGROUND_KEY:
            c = self._bg_color
        elif k == UNDERLINE_COLOR_KEY:
            c = self._ul_color
        elif k == MARGIN_BACKGROUND_KEY:
            c = self._margin_bg_color
        elif k == BORDER_TOP_FOREGROUND_KEY:
            c = self._border_top_fg
        elif k == BORDER_RIGHT_FOREGROUND_KEY:
            c = self._border_right_fg
        elif k == BORDER_BOTTOM_FOREGROUND_KEY:
            c = self._border_bottom_fg
        elif k == BORDER_LEFT_FOREGROUND_KEY:
            c = self._border_left_fg
        elif k == BORDER_TOP_BACKGROUND_KEY:
            c = self._border_top_bg
        elif k == BORDER_RIGHT_BACKGROUND_KEY:
            c = self._border_right_bg
        elif k == BORDER_BOTTOM_BACKGROUND_KEY:
            c = self._border_bottom_bg
        elif k == BORDER_LEFT_BACKGROUND_KEY:
            c = self._border_left_bg
        if c is not None:
            return c
        return Optional[Color](Color.none())

    def _get_border_style(self) -> Border:
        if not self._is_set(BORDER_STYLE_KEY):
            return Border()
        return self._border_style

    def _get_transform(self) -> Transform:
        if not self._is_set(TRANSFORM_KEY):
            return Transform(TRANSFORM_NONE)
        return self._transform

    def _is_border_style_set_without_sides(self) -> Bool:
        var border = self._get_border_style()
        return not border.is_empty() and not (
            self._is_set(BORDER_TOP_KEY)
            or self._is_set(BORDER_RIGHT_KEY)
            or self._is_set(BORDER_BOTTOM_KEY)
            or self._is_set(BORDER_LEFT_KEY)
        )

    # -- setters (STY-058 .. STY-068) ---------------------------------------

    def bold(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(BOLD_KEY, v)
        return out^

    def italic(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(ITALIC_KEY, v)
        return out^

    def underline(self, v: Bool) -> Self:
        """`Underline(true)` == `UnderlineStyle(Single)` (STY-066)."""
        if v:
            return self.underline_style(UNDERLINE_SINGLE)
        return self.underline_style(UNDERLINE_NONE)

    def underline_style(self, u: Underline) -> Self:
        var out = self.copy()
        out._set_underline(u)
        return out^

    def underline_color(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(UNDERLINE_COLOR_KEY, c)
        return out^

    def strikethrough(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(STRIKETHROUGH_KEY, v)
        return out^

    def reverse(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(REVERSE_KEY, v)
        return out^

    def blink(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(BLINK_KEY, v)
        return out^

    def faint(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(FAINT_KEY, v)
        return out^

    def foreground(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(FOREGROUND_KEY, c)
        return out^

    def background(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BACKGROUND_KEY, c)
        return out^

    def width(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(WIDTH_KEY, i)
        return out^

    def height(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(HEIGHT_KEY, i)
        return out^

    def align(self, *ps: Position) -> Self:
        """First arg horizontal, second vertical, extras ignored."""
        var out = self.copy()
        var n = 0
        for p in ps:
            if n == 0:
                out._set_position(ALIGN_HORIZONTAL_KEY, p)
            elif n == 1:
                out._set_position(ALIGN_VERTICAL_KEY, p)
            n += 1
        return out^

    def align_horizontal(self, p: Position) -> Self:
        var out = self.copy()
        out._set_position(ALIGN_HORIZONTAL_KEY, p)
        return out^

    def align_vertical(self, p: Position) -> Self:
        var out = self.copy()
        out._set_position(ALIGN_VERTICAL_KEY, p)
        return out^

    def padding(self, *sides: Int) -> Self:
        """CSS shorthand; 0 or >4 args is a no-op (STY-061)."""
        var values = List[Int]()
        for s in sides:
            values.append(s)
        var picked = which_sides_int(values)
        if not picked[4]:
            return self.copy()
        var out = self.copy()
        out._set_int(PADDING_TOP_KEY, picked[0])
        out._set_int(PADDING_RIGHT_KEY, picked[1])
        out._set_int(PADDING_BOTTOM_KEY, picked[2])
        out._set_int(PADDING_LEFT_KEY, picked[3])
        return out^

    def padding_left(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(PADDING_LEFT_KEY, i)
        return out^

    def padding_right(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(PADDING_RIGHT_KEY, i)
        return out^

    def padding_top(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(PADDING_TOP_KEY, i)
        return out^

    def padding_bottom(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(PADDING_BOTTOM_KEY, i)
        return out^

    def padding_char(self, r: UInt32) -> Self:
        var out = self.copy()
        out._set_rune(PADDING_CHAR_KEY, r)
        return out^

    def color_whitespace(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(COLOR_WHITESPACE_KEY, v)
        return out^

    def margin(self, *sides: Int) -> Self:
        """CSS shorthand; 0 or >4 args is a no-op (STY-061)."""
        var values = List[Int]()
        for s in sides:
            values.append(s)
        var picked = which_sides_int(values)
        if not picked[4]:
            return self.copy()
        var out = self.copy()
        out._set_int(MARGIN_TOP_KEY, picked[0])
        out._set_int(MARGIN_RIGHT_KEY, picked[1])
        out._set_int(MARGIN_BOTTOM_KEY, picked[2])
        out._set_int(MARGIN_LEFT_KEY, picked[3])
        return out^

    def margin_left(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(MARGIN_LEFT_KEY, i)
        return out^

    def margin_right(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(MARGIN_RIGHT_KEY, i)
        return out^

    def margin_top(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(MARGIN_TOP_KEY, i)
        return out^

    def margin_bottom(self, i: Int) -> Self:
        var out = self.copy()
        out._set_int(MARGIN_BOTTOM_KEY, i)
        return out^

    def margin_background(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(MARGIN_BACKGROUND_KEY, c)
        return out^

    def margin_char(self, r: UInt32) -> Self:
        var out = self.copy()
        out._set_rune(MARGIN_CHAR_KEY, r)
        return out^

    def border(self, b: Border, *sides: Bool) -> Self:
        """Set border style + four side flags (STY-062).

        0 or >4 bools: all sides true; otherwise CSS shorthand.
        """
        var flags = List[Bool]()
        for s in sides:
            flags.append(s)
        var picked = which_sides_bool(flags)
        var top = True
        var right = True
        var bottom = True
        var left = True
        if picked[4]:
            top = picked[0]
            right = picked[1]
            bottom = picked[2]
            left = picked[3]
        var out = self.copy()
        out._set_border(b)
        out._set_bool(BORDER_TOP_KEY, top)
        out._set_bool(BORDER_RIGHT_KEY, right)
        out._set_bool(BORDER_BOTTOM_KEY, bottom)
        out._set_bool(BORDER_LEFT_KEY, left)
        return out^

    def border_style(self, b: Border) -> Self:
        var out = self.copy()
        out._set_border(b)
        return out^

    def border_top(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(BORDER_TOP_KEY, v)
        return out^

    def border_right(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(BORDER_RIGHT_KEY, v)
        return out^

    def border_bottom(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(BORDER_BOTTOM_KEY, v)
        return out^

    def border_left(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(BORDER_LEFT_KEY, v)
        return out^

    def border_foreground(self, *cs: Optional[Color]) -> Self:
        """CSS shorthand over colours; 0 or >4 args no-op (STY-063)."""
        var values = List[Optional[Color]]()
        for c in cs:
            values.append(c)
        if len(values) == 0:
            return self.copy()
        var picked = which_sides_color(values)
        if not picked[4]:
            return self.copy()
        var out = self.copy()
        out._set_color(BORDER_TOP_FOREGROUND_KEY, picked[0])
        out._set_color(BORDER_RIGHT_FOREGROUND_KEY, picked[1])
        out._set_color(BORDER_BOTTOM_FOREGROUND_KEY, picked[2])
        out._set_color(BORDER_LEFT_FOREGROUND_KEY, picked[3])
        return out^

    def border_top_foreground(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_TOP_FOREGROUND_KEY, c)
        return out^

    def border_right_foreground(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_RIGHT_FOREGROUND_KEY, c)
        return out^

    def border_bottom_foreground(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_BOTTOM_FOREGROUND_KEY, c)
        return out^

    def border_left_foreground(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_LEFT_FOREGROUND_KEY, c)
        return out^

    def border_foreground_blend(self, *cs: Optional[Color]) -> Self:
        """0 args no-op; 1 arg as `border_foreground`; >=2 stores (STY-064)."""
        var values = List[Optional[Color]]()
        for c in cs:
            values.append(c)
        if len(values) == 0:
            return self.copy()
        if len(values) == 1:
            return self.border_foreground(values[0])
        var out = self.copy()
        out._set_blend(values)
        return out^

    def border_foreground_blend_offset(self, v: Int) -> Self:
        var out = self.copy()
        out._set_int(BORDER_FOREGROUND_BLEND_OFFSET_KEY, v)
        return out^

    def border_background(self, *cs: Optional[Color]) -> Self:
        """CSS shorthand over colours; 0 or >4 args no-op (STY-063)."""
        var values = List[Optional[Color]]()
        for c in cs:
            values.append(c)
        if len(values) == 0:
            return self.copy()
        var picked = which_sides_color(values)
        if not picked[4]:
            return self.copy()
        var out = self.copy()
        out._set_color(BORDER_TOP_BACKGROUND_KEY, picked[0])
        out._set_color(BORDER_RIGHT_BACKGROUND_KEY, picked[1])
        out._set_color(BORDER_BOTTOM_BACKGROUND_KEY, picked[2])
        out._set_color(BORDER_LEFT_BACKGROUND_KEY, picked[3])
        return out^

    def border_top_background(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_TOP_BACKGROUND_KEY, c)
        return out^

    def border_right_background(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_RIGHT_BACKGROUND_KEY, c)
        return out^

    def border_bottom_background(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_BOTTOM_BACKGROUND_KEY, c)
        return out^

    def border_left_background(self, c: Optional[Color]) -> Self:
        var out = self.copy()
        out._set_color(BORDER_LEFT_BACKGROUND_KEY, c)
        return out^

    def inline(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(INLINE_KEY, v)
        return out^

    def max_width(self, n: Int) -> Self:
        var out = self.copy()
        out._set_int(MAX_WIDTH_KEY, n)
        return out^

    def max_height(self, n: Int) -> Self:
        var out = self.copy()
        out._set_int(MAX_HEIGHT_KEY, n)
        return out^

    def tab_width(self, n: Int) -> Self:
        """`n <= -1` clamps to -1 (`NO_TAB_CONVERSION`) (STY-060)."""
        var v = n
        if v <= -1:
            v = -1
        var out = self.copy()
        out._set_int(TAB_WIDTH_KEY, v)
        return out^

    def underline_spaces(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(UNDERLINE_SPACES_KEY, v)
        return out^

    def strikethrough_spaces(self, v: Bool) -> Self:
        var out = self.copy()
        out._set_bool(STRIKETHROUGH_SPACES_KEY, v)
        return out^

    def transform(self, f: Transform) -> Self:
        var out = self.copy()
        out._set_transform(f)
        return out^

    def hyperlink(self, link: String, *params: String) -> Self:
        """Store URL and `":".join(params)` when params given (STY-067)."""
        var out = self.copy()
        out._set_link(link)
        var ps = List[String]()
        for p in params:
            ps.append(p)
        if len(ps) > 0:
            out._set_link_params(":".join(ps))
        return out^

    def set_string(self, *strs: String) -> Self:
        """Store the arguments joined by a single space (STY-068)."""
        var parts = List[String]()
        for s in strs:
            parts.append(s)
        var out = self.copy()
        out._value = " ".join(parts)
        return out^

    def unset_string(self) -> Self:
        var out = self.copy()
        out._value = ""
        return out^

    # -- getters (STY-075 .. STY-084) ---------------------------------------

    def get_bold(self) -> Bool:
        return self._get_bool(BOLD_KEY, False)

    def get_italic(self) -> Bool:
        return self._get_bool(ITALIC_KEY, False)

    def get_underline(self) -> Bool:
        """`ul != UnderlineNone` regardless of the set bit (STY-079)."""
        return self._ul.value != UNDERLINE_NONE.value

    def get_underline_style(self) -> Underline:
        return self._ul

    def get_underline_color(self) raises -> Color:
        return self._get_color_opt(UNDERLINE_COLOR_KEY)[]

    def get_strikethrough(self) -> Bool:
        return self._get_bool(STRIKETHROUGH_KEY, False)

    def get_reverse(self) -> Bool:
        return self._get_bool(REVERSE_KEY, False)

    def get_blink(self) -> Bool:
        return self._get_bool(BLINK_KEY, False)

    def get_faint(self) -> Bool:
        return self._get_bool(FAINT_KEY, False)

    def get_foreground(self) raises -> Color:
        return self._get_color_opt(FOREGROUND_KEY)[]

    def get_background(self) raises -> Color:
        return self._get_color_opt(BACKGROUND_KEY)[]

    def get_width(self) -> Int:
        return self._get_int(WIDTH_KEY)

    def get_height(self) -> Int:
        return self._get_int(HEIGHT_KEY)

    def get_align(self) -> Position:
        var v = self._align_horizontal
        if not self._is_set(ALIGN_HORIZONTAL_KEY) or v.value == 0.0:
            return LEFT
        return v

    def get_align_horizontal(self) -> Position:
        var v = self._align_horizontal
        if not self._is_set(ALIGN_HORIZONTAL_KEY) or v.value == 0.0:
            return LEFT
        return v

    def get_align_vertical(self) -> Position:
        var v = self._align_vertical
        if not self._is_set(ALIGN_VERTICAL_KEY) or v.value == 0.0:
            return TOP
        return v

    def get_padding(self) -> Tuple[Int, Int, Int, Int]:
        return (
            self._get_int(PADDING_TOP_KEY),
            self._get_int(PADDING_RIGHT_KEY),
            self._get_int(PADDING_BOTTOM_KEY),
            self._get_int(PADDING_LEFT_KEY),
        )

    def get_padding_top(self) -> Int:
        return self._get_int(PADDING_TOP_KEY)

    def get_padding_right(self) -> Int:
        return self._get_int(PADDING_RIGHT_KEY)

    def get_padding_bottom(self) -> Int:
        return self._get_int(PADDING_BOTTOM_KEY)

    def get_padding_left(self) -> Int:
        return self._get_int(PADDING_LEFT_KEY)

    def get_padding_char(self) -> UInt32:
        """' ' when unset or set to rune 0 (STY-077)."""
        var char = self._get_rune(PADDING_CHAR_KEY)
        if char == 0:
            return 0x20
        return char

    def get_horizontal_padding(self) -> Int:
        return self._get_int(PADDING_LEFT_KEY) + self._get_int(PADDING_RIGHT_KEY)

    def get_vertical_padding(self) -> Int:
        return self._get_int(PADDING_TOP_KEY) + self._get_int(PADDING_BOTTOM_KEY)

    def get_color_whitespace(self) -> Bool:
        """False when unset, though rendering defaults true (STY-078)."""
        return self._get_bool(COLOR_WHITESPACE_KEY, False)

    def get_margin(self) -> Tuple[Int, Int, Int, Int]:
        return (
            self._get_int(MARGIN_TOP_KEY),
            self._get_int(MARGIN_RIGHT_KEY),
            self._get_int(MARGIN_BOTTOM_KEY),
            self._get_int(MARGIN_LEFT_KEY),
        )

    def get_margin_top(self) -> Int:
        return self._get_int(MARGIN_TOP_KEY)

    def get_margin_right(self) -> Int:
        return self._get_int(MARGIN_RIGHT_KEY)

    def get_margin_bottom(self) -> Int:
        return self._get_int(MARGIN_BOTTOM_KEY)

    def get_margin_left(self) -> Int:
        return self._get_int(MARGIN_LEFT_KEY)

    def get_margin_char(self) -> UInt32:
        """' ' when unset or set to rune 0 (STY-077)."""
        var char = self._get_rune(MARGIN_CHAR_KEY)
        if char == 0:
            return 0x20
        return char

    def get_margin_background(self) raises -> Color:
        return self._get_color_opt(MARGIN_BACKGROUND_KEY)[]

    def get_horizontal_margins(self) -> Int:
        return self._get_int(MARGIN_LEFT_KEY) + self._get_int(MARGIN_RIGHT_KEY)

    def get_vertical_margins(self) -> Int:
        return self._get_int(MARGIN_TOP_KEY) + self._get_int(MARGIN_BOTTOM_KEY)

    def get_border(self) -> Tuple[Border, Bool, Bool, Bool, Bool]:
        """(border-or-empty, top, right, bottom, left) raw flags (STY-084)."""
        return (
            self._get_border_style(),
            self._get_bool(BORDER_TOP_KEY, False),
            self._get_bool(BORDER_RIGHT_KEY, False),
            self._get_bool(BORDER_BOTTOM_KEY, False),
            self._get_bool(BORDER_LEFT_KEY, False),
        )

    def get_border_style(self) -> Border:
        return self._get_border_style()

    def get_border_top(self) -> Bool:
        return self._get_bool(BORDER_TOP_KEY, False)

    def get_border_right(self) -> Bool:
        return self._get_bool(BORDER_RIGHT_KEY, False)

    def get_border_bottom(self) -> Bool:
        return self._get_bool(BORDER_BOTTOM_KEY, False)

    def get_border_left(self) -> Bool:
        return self._get_bool(BORDER_LEFT_KEY, False)

    def get_border_top_foreground(self) raises -> Color:
        return self._get_color_opt(BORDER_TOP_FOREGROUND_KEY)[]

    def get_border_right_foreground(self) raises -> Color:
        return self._get_color_opt(BORDER_RIGHT_FOREGROUND_KEY)[]

    def get_border_bottom_foreground(self) raises -> Color:
        return self._get_color_opt(BORDER_BOTTOM_FOREGROUND_KEY)[]

    def get_border_left_foreground(self) raises -> Color:
        return self._get_color_opt(BORDER_LEFT_FOREGROUND_KEY)[]

    def get_border_foreground_blend(self) -> List[Optional[Color]]:
        """Empty when unset (Go returns nil) (STY-064)."""
        if not self._is_set(BORDER_FOREGROUND_BLEND_KEY):
            return List[Optional[Color]]()
        return List[Optional[Color]](copy=self._border_blend_fg)

    def get_border_foreground_blend_offset(self) -> Int:
        return self._get_int(BORDER_FOREGROUND_BLEND_OFFSET_KEY)

    def get_border_top_background(self) raises -> Color:
        return self._get_color_opt(BORDER_TOP_BACKGROUND_KEY)[]

    def get_border_right_background(self) raises -> Color:
        return self._get_color_opt(BORDER_RIGHT_BACKGROUND_KEY)[]

    def get_border_bottom_background(self) raises -> Color:
        return self._get_color_opt(BORDER_BOTTOM_BACKGROUND_KEY)[]

    def get_border_left_background(self) raises -> Color:
        return self._get_color_opt(BORDER_LEFT_BACKGROUND_KEY)[]

    # STY-080: style set without sides -> 1; side flag off -> 0; else the
    # widest glyph among the side's three border slots.

    def get_border_top_size(self) -> Int:
        if self._is_border_style_set_without_sides():
            return 1
        if not self._get_bool(BORDER_TOP_KEY, False):
            return 0
        return border_top_size(self._get_border_style())

    def get_border_top_width(self) -> Int:
        """Deprecated alias of `get_border_top_size`."""
        return self.get_border_top_size()

    def get_border_right_size(self) -> Int:
        if self._is_border_style_set_without_sides():
            return 1
        if not self._get_bool(BORDER_RIGHT_KEY, False):
            return 0
        return border_right_size(self._get_border_style())

    def get_border_bottom_size(self) -> Int:
        if self._is_border_style_set_without_sides():
            return 1
        if not self._get_bool(BORDER_BOTTOM_KEY, False):
            return 0
        return border_bottom_size(self._get_border_style())

    def get_border_left_size(self) -> Int:
        if self._is_border_style_set_without_sides():
            return 1
        if not self._get_bool(BORDER_LEFT_KEY, False):
            return 0
        return border_left_size(self._get_border_style())

    def get_horizontal_border_size(self) -> Int:
        return self.get_border_left_size() + self.get_border_right_size()

    def get_vertical_border_size(self) -> Int:
        return self.get_border_top_size() + self.get_border_bottom_size()

    def get_inline(self) -> Bool:
        return self._get_bool(INLINE_KEY, False)

    def get_max_width(self) -> Int:
        return self._get_int(MAX_WIDTH_KEY)

    def get_max_height(self) -> Int:
        return self._get_int(MAX_HEIGHT_KEY)

    def get_tab_width(self) -> Int:
        """0 when unset, though rendering uses 4 (STY-078)."""
        return self._get_int(TAB_WIDTH_KEY)

    def get_underline_spaces(self) -> Bool:
        return self._get_bool(UNDERLINE_SPACES_KEY, False)

    def get_strikethrough_spaces(self) -> Bool:
        return self._get_bool(STRIKETHROUGH_SPACES_KEY, False)

    def get_horizontal_frame_size(self) -> Int:
        return (
            self.get_horizontal_margins()
            + self.get_horizontal_padding()
            + self.get_horizontal_border_size()
        )

    def get_vertical_frame_size(self) -> Int:
        return (
            self.get_vertical_margins()
            + self.get_vertical_padding()
            + self.get_vertical_border_size()
        )

    def get_frame_size(self) -> Tuple[Int, Int]:
        return (self.get_horizontal_frame_size(), self.get_vertical_frame_size())

    def get_transform(self) -> Transform:
        return self._get_transform()

    def has_transform(self) -> Bool:
        return not self._get_transform().is_none()

    def get_hyperlink(self) -> Tuple[String, String]:
        var link = ""
        var params = ""
        if self._is_set(LINK_KEY):
            link = self._link
        if self._is_set(LINK_PARAMS_KEY):
            params = self._link_params
        return (link, params)

    def value(self) -> String:
        return self._value

    # -- unsetters (STY-069, STY-070) ---------------------------------------

    def _unset(mut self, k: UInt64):
        self._props &= ~k

    def unset_bold(self) -> Self:
        var out = self.copy()
        out._unset(BOLD_KEY)
        return out^

    def unset_italic(self) -> Self:
        var out = self.copy()
        out._unset(ITALIC_KEY)
        return out^

    def unset_underline(self) -> Self:
        """Also resets the underline style to None (STY-069)."""
        var out = self.copy()
        out._unset(UNDERLINE_KEY)
        out._ul = UNDERLINE_NONE
        return out^

    def unset_strikethrough(self) -> Self:
        var out = self.copy()
        out._unset(STRIKETHROUGH_KEY)
        return out^

    def unset_reverse(self) -> Self:
        var out = self.copy()
        out._unset(REVERSE_KEY)
        return out^

    def unset_blink(self) -> Self:
        var out = self.copy()
        out._unset(BLINK_KEY)
        return out^

    def unset_faint(self) -> Self:
        var out = self.copy()
        out._unset(FAINT_KEY)
        return out^

    def unset_foreground(self) -> Self:
        var out = self.copy()
        out._unset(FOREGROUND_KEY)
        return out^

    def unset_background(self) -> Self:
        var out = self.copy()
        out._unset(BACKGROUND_KEY)
        return out^

    def unset_width(self) -> Self:
        var out = self.copy()
        out._unset(WIDTH_KEY)
        return out^

    def unset_height(self) -> Self:
        var out = self.copy()
        out._unset(HEIGHT_KEY)
        return out^

    def unset_align(self) -> Self:
        var out = self.copy()
        out._unset(ALIGN_HORIZONTAL_KEY)
        out._unset(ALIGN_VERTICAL_KEY)
        return out^

    def unset_align_horizontal(self) -> Self:
        var out = self.copy()
        out._unset(ALIGN_HORIZONTAL_KEY)
        return out^

    def unset_align_vertical(self) -> Self:
        var out = self.copy()
        out._unset(ALIGN_VERTICAL_KEY)
        return out^

    def unset_padding(self) -> Self:
        """Clears all four sides and the padding char (STY-069)."""
        var out = self.copy()
        out._unset(PADDING_TOP_KEY)
        out._unset(PADDING_RIGHT_KEY)
        out._unset(PADDING_BOTTOM_KEY)
        out._unset(PADDING_LEFT_KEY)
        out._unset(PADDING_CHAR_KEY)
        return out^

    def unset_padding_char(self) -> Self:
        var out = self.copy()
        out._unset(PADDING_CHAR_KEY)
        return out^

    def unset_padding_left(self) -> Self:
        var out = self.copy()
        out._unset(PADDING_LEFT_KEY)
        return out^

    def unset_padding_right(self) -> Self:
        var out = self.copy()
        out._unset(PADDING_RIGHT_KEY)
        return out^

    def unset_padding_top(self) -> Self:
        var out = self.copy()
        out._unset(PADDING_TOP_KEY)
        return out^

    def unset_padding_bottom(self) -> Self:
        var out = self.copy()
        out._unset(PADDING_BOTTOM_KEY)
        return out^

    def unset_color_whitespace(self) -> Self:
        var out = self.copy()
        out._unset(COLOR_WHITESPACE_KEY)
        return out^

    def unset_margins(self) -> Self:
        """Clears the four margin sides (not the margin char)."""
        var out = self.copy()
        out._unset(MARGIN_TOP_KEY)
        out._unset(MARGIN_RIGHT_KEY)
        out._unset(MARGIN_BOTTOM_KEY)
        out._unset(MARGIN_LEFT_KEY)
        return out^

    def unset_margin_left(self) -> Self:
        var out = self.copy()
        out._unset(MARGIN_LEFT_KEY)
        return out^

    def unset_margin_right(self) -> Self:
        var out = self.copy()
        out._unset(MARGIN_RIGHT_KEY)
        return out^

    def unset_margin_top(self) -> Self:
        var out = self.copy()
        out._unset(MARGIN_TOP_KEY)
        return out^

    def unset_margin_bottom(self) -> Self:
        var out = self.copy()
        out._unset(MARGIN_BOTTOM_KEY)
        return out^

    def unset_margin_background(self) -> Self:
        var out = self.copy()
        out._unset(MARGIN_BACKGROUND_KEY)
        return out^

    def unset_margin_char(self) -> Self:
        var out = self.copy()
        out._unset(MARGIN_CHAR_KEY)
        return out^

    def unset_border_style(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_STYLE_KEY)
        return out^

    def unset_border_top(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_TOP_KEY)
        return out^

    def unset_border_right(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_RIGHT_KEY)
        return out^

    def unset_border_bottom(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_BOTTOM_KEY)
        return out^

    def unset_border_left(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_LEFT_KEY)
        return out^

    def unset_border_foreground(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_TOP_FOREGROUND_KEY)
        out._unset(BORDER_RIGHT_FOREGROUND_KEY)
        out._unset(BORDER_BOTTOM_FOREGROUND_KEY)
        out._unset(BORDER_LEFT_FOREGROUND_KEY)
        return out^

    def unset_border_top_foreground(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_TOP_FOREGROUND_KEY)
        return out^

    def unset_border_right_foreground(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_RIGHT_FOREGROUND_KEY)
        return out^

    def unset_border_bottom_foreground(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_BOTTOM_FOREGROUND_KEY)
        return out^

    def unset_border_left_foreground(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_LEFT_FOREGROUND_KEY)
        return out^

    def unset_border_foreground_blend(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_FOREGROUND_BLEND_KEY)
        return out^

    def unset_border_foreground_blend_offset(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_FOREGROUND_BLEND_OFFSET_KEY)
        return out^

    def unset_border_background(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_TOP_BACKGROUND_KEY)
        out._unset(BORDER_RIGHT_BACKGROUND_KEY)
        out._unset(BORDER_BOTTOM_BACKGROUND_KEY)
        out._unset(BORDER_LEFT_BACKGROUND_KEY)
        return out^

    def unset_border_top_background_color(self) -> Self:
        """Deprecated alias of `unset_border_top_background` (STY-070)."""
        return self.unset_border_top_background()

    def unset_border_top_background(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_TOP_BACKGROUND_KEY)
        return out^

    def unset_border_right_background(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_RIGHT_BACKGROUND_KEY)
        return out^

    def unset_border_bottom_background(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_BOTTOM_BACKGROUND_KEY)
        return out^

    def unset_border_left_background(self) -> Self:
        var out = self.copy()
        out._unset(BORDER_LEFT_BACKGROUND_KEY)
        return out^

    def unset_inline(self) -> Self:
        var out = self.copy()
        out._unset(INLINE_KEY)
        return out^

    def unset_max_width(self) -> Self:
        var out = self.copy()
        out._unset(MAX_WIDTH_KEY)
        return out^

    def unset_max_height(self) -> Self:
        var out = self.copy()
        out._unset(MAX_HEIGHT_KEY)
        return out^

    def unset_tab_width(self) -> Self:
        var out = self.copy()
        out._unset(TAB_WIDTH_KEY)
        return out^

    def unset_underline_spaces(self) -> Self:
        var out = self.copy()
        out._unset(UNDERLINE_SPACES_KEY)
        return out^

    def unset_strikethrough_spaces(self) -> Self:
        var out = self.copy()
        out._unset(STRIKETHROUGH_SPACES_KEY)
        return out^

    def unset_transform(self) -> Self:
        var out = self.copy()
        out._unset(TRANSFORM_KEY)
        return out^

    def unset_hyperlink(self) -> Self:
        """Clears both link and params keys and strings (STY-069)."""
        var out = self.copy()
        out._unset(LINK_KEY)
        out._unset(LINK_PARAMS_KEY)
        out._link = ""
        out._link_params = ""
        return out^

    # -- value semantics, inherit, render (STY-055, STY-056, STY-088..093,
    #    STY-068) ------------------------------------------------------------

    def copy(self) -> Self:
        """Deprecated no-op copy of upstream `Copy()` (STY-056).

        Hand-written (a user-defined `copy` replaces the synthesized one,
        so this is also the copy all builders and assignments go through):
        `Style` cannot be implicitly copied in this dialect because the
        border blend owns a heap list, so `x.copy()` is also how
        assignment copies — `var i = s.copy()`.
        """
        var out = Self()
        out._props = self._props
        out._attrs = self._attrs
        out._value = self._value
        out._link = self._link
        out._link_params = self._link_params
        out._fg_color = self._fg_color
        out._bg_color = self._bg_color
        out._ul_color = self._ul_color
        out._ul = self._ul
        out._width = self._width
        out._height = self._height
        out._align_horizontal = self._align_horizontal
        out._align_vertical = self._align_vertical
        out._padding_top = self._padding_top
        out._padding_right = self._padding_right
        out._padding_bottom = self._padding_bottom
        out._padding_left = self._padding_left
        out._padding_char = self._padding_char
        out._margin_top = self._margin_top
        out._margin_right = self._margin_right
        out._margin_bottom = self._margin_bottom
        out._margin_left = self._margin_left
        out._margin_bg_color = self._margin_bg_color
        out._margin_char = self._margin_char
        out._border_style = self._border_style
        out._border_top_fg = self._border_top_fg
        out._border_right_fg = self._border_right_fg
        out._border_bottom_fg = self._border_bottom_fg
        out._border_left_fg = self._border_left_fg
        out._border_blend_fg = self._border_blend_fg.copy()
        out._border_blend_offset = self._border_blend_offset
        out._border_top_bg = self._border_top_bg
        out._border_right_bg = self._border_right_bg
        out._border_bottom_bg = self._border_bottom_bg
        out._border_left_bg = self._border_left_bg
        out._max_width = self._max_width
        out._max_height = self._max_height
        out._tab_width = self._tab_width
        out._transform = self._transform
        return out^

    def inherit(self, i: Style) -> Self:
        """Copy every property set on `i` and not set on `self`, iterating
        keys bold..transform (STY-088).

        Margins and paddings are never inherited (STY-089). When `i` has a
        background set and neither style has a margin background set, the
        margin background is taken from `i`'s background, even if `self`
        already has its own background (STY-090). Hyperlink and the string
        value are outside the iterated range and never inherited (STY-091).
        Bool attributes copy their bit value, true or false (STY-092).
        """
        var out = self.copy()
        var k: UInt64 = BOLD_KEY
        while k <= TRANSFORM_KEY:
            if i._is_set(k):
                if (
                    k == MARGIN_TOP_KEY
                    or k == MARGIN_RIGHT_KEY
                    or k == MARGIN_BOTTOM_KEY
                    or k == MARGIN_LEFT_KEY
                    or k == PADDING_TOP_KEY
                    or k == PADDING_RIGHT_KEY
                    or k == PADDING_BOTTOM_KEY
                    or k == PADDING_LEFT_KEY
                ):
                    pass
                elif k == BACKGROUND_KEY:
                    # The margins also inherit the background colour.
                    if not out._is_set(MARGIN_BACKGROUND_KEY) and not i._is_set(
                        MARGIN_BACKGROUND_KEY
                    ):
                        out._set_color(MARGIN_BACKGROUND_KEY, i._bg_color)
                    if not out._is_set(BACKGROUND_KEY):
                        out._set_from(BACKGROUND_KEY, i)
                else:
                    if not out._is_set(k):
                        out._set_from(k, i)
            k = k << 1
        return out^

    def render(self, *strs: String) -> String:
        """`Render(strs...)`: the full pipeline (STY-100 .. STY-117).

        W2.5 port of upstream `style.go Render` in upstream's exact step
        order: prepend the stored value and join with single spaces
        (STY-100), apply the transform before anything else (STY-101),
        short-circuit to tab conversion only when no property is set
        (STY-102), tab conversion (STY-103), `\r\n` -> `\n` (STY-104),
        inline newline folding (STY-105), content width/height net of the
        border frame (STY-106), word wrap (STY-107), SGR per line plus the
        hyperlink wrapper (STY-108, STY-120 .. STY-129), padding with the
        whitespace style (STY-109, STY-128), vertical alignment (STY-110),
        horizontal alignment to max(widest, width) (STY-111), border then
        margins (STY-112), MaxWidth truncation (STY-113) and MaxHeight
        (STY-114). See `tui.style.render` for the helper ports.
        """
        var parts = List[String]()
        if self._value != "":
            parts.append(self._value)
        for s in strs:
            parts.append(s)
        var str = " ".join(parts)

        var bold = self._get_bool(BOLD_KEY, False)
        var italic = self._get_bool(ITALIC_KEY, False)
        var strikethrough = self._get_bool(STRIKETHROUGH_KEY, False)
        var reverse = self._get_bool(REVERSE_KEY, False)
        var blink = self._get_bool(BLINK_KEY, False)
        var faint = self._get_bool(FAINT_KEY, False)

        var fg = self._render_color(FOREGROUND_KEY)
        var bg = self._render_color(BACKGROUND_KEY)
        var ul_color = self._render_color(UNDERLINE_COLOR_KEY)

        var underline = self._ul.value != 0

        var width = self._get_int(WIDTH_KEY)
        var height = self._get_int(HEIGHT_KEY)
        var horizontal_align = self._align_horizontal
        var vertical_align = self._align_vertical

        var top_padding = self._get_int(PADDING_TOP_KEY)
        var right_padding = self._get_int(PADDING_RIGHT_KEY)
        var bottom_padding = self._get_int(PADDING_BOTTOM_KEY)
        var left_padding = self._get_int(PADDING_LEFT_KEY)

        var horizontal_border_size = self.get_horizontal_border_size()
        var vertical_border_size = self.get_vertical_border_size()

        var color_whitespace = self._get_bool(COLOR_WHITESPACE_KEY, True)
        var inline = self._get_bool(INLINE_KEY, False)
        var max_width = self._get_int(MAX_WIDTH_KEY)
        var max_height = self._get_int(MAX_HEIGHT_KEY)

        var underline_spaces = self._get_bool(UNDERLINE_SPACES_KEY, False) or (
            underline and self._get_bool(UNDERLINE_SPACES_KEY, True)
        )
        var strikethrough_spaces = self._get_bool(STRIKETHROUGH_SPACES_KEY, False) or (
            strikethrough and self._get_bool(STRIKETHROUGH_SPACES_KEY, True)
        )

        # Do we need to style whitespace (padding and alignment fill)?
        var style_whitespace = reverse

        # Do we need to style spaces separately from the text?
        var use_space_styler = (
            (underline and not underline_spaces)
            or (strikethrough and not strikethrough_spaces)
            or underline_spaces
            or strikethrough_spaces
        )

        var f = self._get_transform()
        if not f.is_none():
            str = f.apply(str)

        if self._props == 0:
            return self._maybe_convert_tabs(str)

        # Width tables are only needed past the no-properties short
        # circuit (W2.7: the zero-style whitespace renderer hits this path
        # for every place/join fill, so the construction must stay lazy).
        var t = WidthTables()

        var te = AnsiStyle()
        var te_space = AnsiStyle()
        var te_whitespace = AnsiStyle()

        if bold:
            te.bold()
        if italic:
            te.italic(True)
        if underline:
            te.underline(True)
        if reverse:
            te_whitespace.reverse(True)
            te.reverse(True)
        if blink:
            te.blink(True)
        if faint:
            te.faint()

        if not fg.is_none():
            te.foreground_color(fg)
            if style_whitespace:
                te_whitespace.foreground_color(fg)
            if use_space_styler:
                te_space.foreground_color(fg)

        if not bg.is_none():
            te.background_color(bg)
            if color_whitespace:
                te_whitespace.background_color(bg)
            if use_space_styler:
                te_space.background_color(bg)

        if not ul_color.is_none():
            te.underline_color(ul_color)
            if color_whitespace:
                te_whitespace.underline_color(ul_color)
            if use_space_styler:
                te_space.underline_color(ul_color)

        if underline:
            te.underline_style(self._ul.value)
        if strikethrough:
            te.strikethrough(True)

        if underline_spaces:
            te_space.underline(True)
        if strikethrough_spaces:
            te_space.strikethrough(True)

        # Tab conversion then carriage-return folding (STY-103, STY-104).
        str = self._maybe_convert_tabs(str)
        str = replace_all(str, "\r\n", "\n")

        # Inline: newlines become spaces (STY-105).
        if inline:
            str = replace_all(str, "\n", " ")

        # Borders count against the block size (STY-106).
        width -= horizontal_border_size
        height -= vertical_border_size

        # Word wrap (STY-107).
        if not inline and width > 0:
            var wrap_at = width - left_padding - right_padding
            str = wrap(str, wrap_at, "")

        # Core text: SGR per line (STY-108, STY-122 .. STY-127), with the
        # space styler emitting each grapheme cluster as its own run.
        var styled = String()
        var lines = split_lines(str)
        var first = True
        for line in lines:
            if first:
                first = False
            else:
                styled += "\n"
            if use_space_styler:
                styled += style_line_space_runs(t, line, te, te_space)
            else:
                styled += te.styled(line)
        str = styled

        # The hyperlink wraps the whole block (STY-108, STY-129).
        if self._link != "":
            str = set_hyperlink(self._link, self._link_params) + str + reset_hyperlink()

        # Padding (STY-109, STY-128).
        if not inline:
            var pad_char = self._padding_char
            if pad_char == 0:
                pad_char = 0x20
            var ws_on = color_whitespace or style_whitespace
            if left_padding > 0:
                str = pad_left(str, left_padding, ws_on, te_whitespace, pad_char)
            if right_padding > 0:
                str = pad_right(str, right_padding, ws_on, te_whitespace, pad_char)
            if top_padding > 0:
                str = _repeat_str("\n", top_padding) + str.copy()
            if bottom_padding > 0:
                str = str + _repeat_str("\n", bottom_padding)

        # Height (STY-110).
        if height > 0:
            str = align_text_vertical(str, vertical_align.value, height)

        # Alignment; also pads short lines to one width (STY-111).
        var num_lines = str.count("\n")
        if num_lines != 0 or width != 0:
            var ws_on = color_whitespace or style_whitespace
            str = align_text_horizontal(
                t, str, horizontal_align.value, width, ws_on, te_whitespace
            )

        if not inline:
            str = self._apply_border(t, str)
            str = self._apply_margins(t, str)

        # MaxWidth (STY-113).
        if max_width > 0:
            var cut = split_lines(str)
            for k in range(len(cut)):
                cut[k] = truncate(cut[k], max_width, "")
            str = "\n".join(cut)

        # MaxHeight (STY-114).
        if max_height > 0:
            var all_lines = split_lines(str)
            var keep = max_height
            if len(all_lines) < keep:
                keep = len(all_lines)
            var kept = List[String]()
            for k in range(keep):
                kept.append(all_lines[k])
            str = "\n".join(kept)

        return str

    def __str__(self) -> String:
        """`String()`: `render()` of the stored value (STY-068)."""
        return self.render()

    # -- render pipeline internals (upstream style.go helpers) ------------

    def _render_color(self, k: UInt64) -> Color:
        """`getAsColor` for the render path: unset/nil -> NoColor."""
        return deref_color(self._get_color_opt(k))

    def _maybe_convert_tabs(self, str: String) -> String:
        """`maybeConvertTabs` (STY-103): default 4, 0 deletes, -1 keeps."""
        var tw = 4
        if self._is_set(TAB_WIDTH_KEY):
            tw = self._get_int(TAB_WIDTH_KEY)
        if tw == -1:
            return str
        if tw == 0:
            return replace_all(str, "\t", "")
        return replace_all(str, "\t", " " * tw)

    def _apply_margins(self, t: WidthTables, src: String) -> String:
        """`applyMargins` (STY-112, STY-117): pad + styled margin lines."""
        var str = src
        var top_margin = self._get_int(MARGIN_TOP_KEY)
        var right_margin = self._get_int(MARGIN_RIGHT_KEY)
        var bottom_margin = self._get_int(MARGIN_BOTTOM_KEY)
        var left_margin = self._get_int(MARGIN_LEFT_KEY)

        var style = AnsiStyle()
        var bgc = self._render_color(MARGIN_BACKGROUND_KEY)
        if not bgc.is_none():
            style.background_color(bgc)

        var margin_char = self._margin_char
        if margin_char == 0:
            margin_char = 0x20

        # Margins always carry the (possibly empty) margin style.
        str = pad_left(str, left_margin, True, style, margin_char)
        str = pad_right(str, right_margin, True, style, margin_char)

        var info = get_lines(t, str)
        var spaces = _repeat_str(" ", info.widest)
        if top_margin > 0:
            var line = style.styled(spaces)
            str = _repeat_str(line + "\n", top_margin) + str.copy()
        if bottom_margin > 0:
            var line = style.styled(spaces)
            str = str + _repeat_str("\n" + line, bottom_margin)
        return str

    def _apply_border(self, t: WidthTables, str: String) -> String:
        """`applyBorder` (STY-112): frame the block with the border glyphs.

        Corners are limited to their first rune, empty edges/corners become
        spaces, left/right edges cycle their runes across the lines, and
        the whole edge rows and side runes are styled with the per-side
        border colours (or the blend gradient when a blend is set).
        """
        var border = self._get_border_style()
        var has_top = self._get_bool(BORDER_TOP_KEY, False)
        var has_right = self._get_bool(BORDER_RIGHT_KEY, False)
        var has_bottom = self._get_bool(BORDER_BOTTOM_KEY, False)
        var has_left = self._get_bool(BORDER_LEFT_KEY, False)

        if self._is_border_style_set_without_sides():
            has_top = True
            has_right = True
            has_bottom = True
            has_left = True

        if border.is_empty() or (
            not has_top and not has_right and not has_bottom and not has_left
        ):
            return str

        var info = get_lines(t, str)
        var lines = info.lines.copy()
        var width = info.widest

        if has_left:
            if border.left == "":
                border.left = " "
            width += max_rune_width(border.left)
        if has_right:
            if border.right == "":
                border.right = " "
            width += max_rune_width(border.right)

        # Empty corners become a space when their sides are drawn.
        if has_top and has_left and border.top_left == "":
            border.top_left = " "
        if has_top and has_right and border.top_right == "":
            border.top_right = " "
        if has_bottom and has_left and border.bottom_left == "":
            border.bottom_left = " "
        if has_bottom and has_right and border.bottom_right == "":
            border.bottom_right = " "

        # Corners are dropped when their side is not drawn.
        if has_top:
            if not has_left and not has_right:
                border.top_left = ""
                border.top_right = ""
            elif not has_left:
                border.top_left = ""
            elif not has_right:
                border.top_right = ""
        if has_bottom:
            if not has_left and not has_right:
                border.bottom_left = ""
                border.bottom_right = ""
            elif not has_left:
                border.bottom_left = ""
            elif not has_right:
                border.bottom_right = ""

        border.top_left = _first_rune(border.top_left)
        border.top_right = _first_rune(border.top_right)
        border.bottom_right = _first_rune(border.bottom_right)
        border.bottom_left = _first_rune(border.bottom_left)

        var blend_fg = self._border_blend_fg.copy()
        var top_bg = self._render_color(BORDER_TOP_BACKGROUND_KEY)
        var right_bg = self._render_color(BORDER_RIGHT_BACKGROUND_KEY)
        var bottom_bg = self._render_color(BORDER_BOTTOM_BACKGROUND_KEY)
        var left_bg = self._render_color(BORDER_LEFT_BACKGROUND_KEY)

        var top_fg = Color.none()
        var right_fg = Color.none()
        var bottom_fg = Color.none()
        var left_fg = Color.none()
        var blend = BorderBlend()
        var has_blend = len(blend_fg) > 0
        if has_blend:
            blend = self._border_blend(width, len(lines), blend_fg)
        else:
            top_fg = self._render_color(BORDER_TOP_FOREGROUND_KEY)
            right_fg = self._render_color(BORDER_RIGHT_FOREGROUND_KEY)
            bottom_fg = self._render_color(BORDER_BOTTOM_FOREGROUND_KEY)
            left_fg = self._render_color(BORDER_LEFT_FOREGROUND_KEY)

        var out = String()

        if has_top:
            var top = render_horizontal_edge(
                t, border.top_left, border.top, border.top_right, width
            )
            if has_blend:
                out += self._style_border_blend(top, blend.top_gradient.copy(), top_bg)
            else:
                out += self._style_border(top, top_fg, top_bg)
            out += "\n"

        var left_runes = List[Codepoint]()
        for cp in border.left.codepoints():
            left_runes.append(cp)
        var left_index = 0
        var right_runes = List[Codepoint]()
        for cp in border.right.codepoints():
            right_runes.append(cp)
        var right_index = 0

        var total = len(lines)
        for i in range(total):
            var l = lines[i]
            if has_left:
                var r = String(left_runes[left_index])
                left_index += 1
                if left_index >= len(left_runes):
                    left_index = 0
                if has_blend:
                    out += self._style_border_opt(
                        r, _blend_side(blend, True, i), left_bg
                    )
                else:
                    out += self._style_border(r, left_fg, left_bg)
                out += l
            else:
                out += l
            if has_right:
                var r = String(right_runes[right_index])
                right_index += 1
                if right_index >= len(right_runes):
                    right_index = 0
                if has_blend:
                    out += self._style_border_opt(
                        r, _blend_side(blend, False, i), right_bg
                    )
                else:
                    out += self._style_border(r, right_fg, right_bg)
            if i < total - 1:
                out += "\n"

        if has_bottom:
            var bottom = render_horizontal_edge(
                t, border.bottom_left, border.bottom, border.bottom_right, width
            )
            out += "\n"
            if has_blend:
                out += self._style_border_blend(
                    bottom, blend.bottom_gradient.copy(), bottom_bg
                )
            else:
                out += self._style_border(bottom, bottom_fg, bottom_bg)

        return out

    def _border_blend(
        self, width: Int, height: Int, colors: List[Optional[Color]]
    ) -> BorderBlend:
        """`borders.go borderBlend`: the rotated 1-D gradient, sliced."""
        var gradient: List[Optional[Color]] = List[Optional[Color]]()
        try:
            var blended = blend_1d((height + width + 2) * 2, colors.copy())
            if blended is not None:
                gradient = blended[].copy()
        except:
            # blend_1d only raises on invalid colour math, which cannot
            # happen for values that survived the W2.2 setters; treat a
            # failure as an empty gradient (blend falls back to no style).
            gradient = List[Optional[Color]]()
        var n = len(gradient)
        var rot = 0 - self._get_int(BORDER_FOREGROUND_BLEND_OFFSET_KEY)
        if rot != 0 and n > 0:
            rot = rot % n
            if rot < 0:
                rot += n
            _reverse_range(gradient, 0, rot)
            _reverse_range(gradient, rot, n)
            _reverse_range(gradient, 0, n)
        var out = BorderBlend()
        var offset = 0
        out.top_gradient = _slice_colors(gradient, offset, offset + width + 2)
        offset += width + 2
        out.right_gradient = _slice_colors(gradient, offset, offset + height)
        offset += height
        out.bottom_gradient = _slice_colors(gradient, offset, offset + width + 2)
        offset += width + 2
        out.left_gradient = _slice_colors(gradient, offset, offset + height)
        # bottom and left are drawn in reverse order.
        _reverse_range(out.bottom_gradient, 0, len(out.bottom_gradient))
        _reverse_range(out.left_gradient, 0, len(out.left_gradient))
        return out^

    def _style_border(self, border: String, fg: Color, bg: Color) -> String:
        """`styleBorder`: fg/bg SGR around the whole edge or side rune."""
        if fg.is_none() and bg.is_none():
            return border
        var style = AnsiStyle()
        if not fg.is_none():
            style.foreground_color(fg)
        if not bg.is_none():
            style.background_color(bg)
        return style.styled(border)

    def _style_border_opt(
        self, border: String, fg: Optional[Color], bg: Color
    ) -> String:
        """`styleBorder` on a blend gradient entry (Go nil -> `39`)."""
        if fg is not None:
            var c = deref_color(fg)
            if c.is_none() and bg.is_none():
                return border
            var style = AnsiStyle()
            if not c.is_none():
                style.foreground_color(c)
            if not bg.is_none():
                style.background_color(bg)
            return style.styled(border)
        # Go's nil colour: ForegroundColor(nil) -> the default colour.
        var nil_style = AnsiStyle()
        nil_style.params.append("39")
        if not bg.is_none():
            nil_style.background_color(bg)
        return nil_style.styled(border)

    def _style_border_blend(
        self, border: String, fg: List[Optional[Color]], bg: Color
    ) -> String:
        """`styleBorderBlend`: one styled run per grapheme, reset at end."""
        var out = String()
        var t = WidthTables()
        var b = _bytes_of(border)
        var n = len(b)
        var i = 0
        var k = 0
        while i < n:
            var clen = next_cluster_len(t, b, i)
            var cluster = _bslice(border, i, i + clen)
            i += clen
            var style = AnsiStyle()
            if k < len(fg):
                var c = fg[k]
                if c is None:
                    # A nil stop is Go's nil colour: the default colour.
                    style.params.append("39")
                else:
                    var cc = deref_color(c)
                    if not cc.is_none():
                        style.foreground_color(cc)
            if not bg.is_none():
                style.background_color(bg)
            out += style.to_string()
            out += cluster
            k += 1
        out += RESET_STYLE
        return out
