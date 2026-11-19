"""tui.term.cell: cells, styles and hyperlinks (00 §4.11, task W1.8).

Port of ultraviolet/cell.go @ a45b7c8 over x/ansi's SGR builder @ faa4adf:
the cell model (Cell/EmptyCell/NewCell, wide-cell placeholders), the style
model (attributes, underline styles and colours, `String()` full SGR,
`Styled()`, `Diff()` minimal SGR), colour equality by RGBA, and profile
conversion (`ConvertStyle`/`ConvertLink`, TERM-112). Colours are
`tui.style.color.Color` values; `None` mirrors Go's nil colour.

Requirement IDs: TERM-106..TERM-112 (00 §4.11).
"""

from std.collections import List, Optional

from tui.style.color import (
    PROFILE_ANSI,
    PROFILE_ANSI_256,
    PROFILE_ASCII,
    PROFILE_NO_TTY,
    PROFILE_TRUE_COLOR,
    BasicColor,
    Color,
    ColorProfile,
    IndexedColor,
    convert_16,
    convert_256,
)
from tui.term.width import WidthTables, string_width, string_width_wc


# ---------------------------------------------------------------------------
# Attributes and underline styles (TERM-110)
# ---------------------------------------------------------------------------

comptime ATTR_BOLD = UInt8(1)
comptime ATTR_FAINT = UInt8(2)
comptime ATTR_ITALIC = UInt8(4)
comptime ATTR_BLINK = UInt8(8)
comptime ATTR_RAPID_BLINK = UInt8(16)
comptime ATTR_REVERSE = UInt8(32)
comptime ATTR_CONCEAL = UInt8(64)
comptime ATTR_STRIKETHROUGH = UInt8(128)
comptime ATTR_RESET = UInt8(0)
comptime ATTR_SLOW_BLINK = ATTR_BLINK  # deprecated alias

comptime UNDERLINE_NONE = UInt8(0)
comptime UNDERLINE_SINGLE = UInt8(1)
comptime UNDERLINE_DOUBLE = UInt8(2)
comptime UNDERLINE_CURLY = UInt8(3)
comptime UNDERLINE_DOTTED = UInt8(4)
comptime UNDERLINE_DASHED = UInt8(5)

comptime RESET_STYLE = "\x1b[m"


# ---------------------------------------------------------------------------
# Link (TERM-113 uses its rendering; defined here with the cell model)
# ---------------------------------------------------------------------------


struct Link(Copyable, Movable, ImplicitlyCopyable):
    """A hyperlink: OSC 8 URL plus optional parameters."""

    var url: String
    var params: String

    def __init__(out self):
        self.url = String()
        self.params = String()

    def __init__(out self, url: String, params: String):
        self.url = url
        self.params = params

    def __eq__(self, other: Link) -> Bool:
        return self.url == other.url and self.params == other.params

    def is_zero(self) -> Bool:
        return self.url.byte_length() == 0 and self.params.byte_length() == 0


def new_link(url: String, params: String) -> Link:
    """NewLink(url, params...) — params joined with ':' upstream."""
    return Link(url, params)


# ---------------------------------------------------------------------------
# Style (TERM-110, TERM-111)
# ---------------------------------------------------------------------------


@fieldwise_init
struct Style(Copyable, Movable, ImplicitlyCopyable):
    """A cell style: colours, underline style/colour and attributes.

    `None` colours mirror Go's nil (unset) colours.
    """

    var fg: Optional[Color]
    var bg: Optional[Color]
    var ul_color: Optional[Color]
    var underline: UInt8
    var attrs: UInt8

    def __init__(out self):
        self.fg = Optional[Color](None)
        self.bg = Optional[Color](None)
        self.ul_color = Optional[Color](None)
        self.underline = UNDERLINE_NONE
        self.attrs = ATTR_RESET

    def __eq__(self, other: Style) -> Bool:
        # TERM-108: colours compared by RGBA.
        return (
            self.attrs == other.attrs
            and self.underline == other.underline
            and _color_equal(self.fg, other.fg)
            and _color_equal(self.bg, other.bg)
            and _color_equal(self.ul_color, other.ul_color)
        )

    def is_zero(self) -> Bool:
        return (
            self.fg == None
            and self.bg == None
            and self.ul_color == None
            and self.underline == UNDERLINE_NONE
            and self.attrs == ATTR_RESET
        )

    def styled(self, s: String) -> String:
        """TERM-110: full SGR, text, reset."""
        if self.is_zero():
            return s
        return self.string() + s + RESET_STYLE

    def string(self) -> String:
        """TERM-110: the full SGR sequence for the style."""
        if self.is_zero():
            return RESET_STYLE
        var b = _Sgr()
        if self.attrs != 0:
            if self.attrs & ATTR_BOLD != 0:
                b.add("1")
            if self.attrs & ATTR_FAINT != 0:
                b.add("2")
            if self.attrs & ATTR_ITALIC != 0:
                b.add("3")
            if self.attrs & ATTR_BLINK != 0:
                b.add("5")
            if self.attrs & ATTR_RAPID_BLINK != 0:
                b.add("6")
            if self.attrs & ATTR_REVERSE != 0:
                b.add("7")
            if self.attrs & ATTR_CONCEAL != 0:
                b.add("8")
            if self.attrs & ATTR_STRIKETHROUGH != 0:
                b.add("9")
        if self.underline != UNDERLINE_NONE:
            if self.underline == UNDERLINE_SINGLE:
                b.add("4")
            elif self.underline == UNDERLINE_DOUBLE:
                b.add("4:2")
            elif self.underline == UNDERLINE_CURLY:
                b.add("4:3")
            elif self.underline == UNDERLINE_DOTTED:
                b.add("4:4")
            elif self.underline == UNDERLINE_DASHED:
                b.add("4:5")
        if self.fg != None:
            b.add(_fg_color_string(self.fg.value()))
        if self.bg != None:
            b.add(_bg_color_string(self.bg.value()))
        if self.ul_color != None:
            b.add(_ul_color_string(self.ul_color.value()))
        return b.string()

    def diff(self, from_: Optional[Style]) -> String:
        """TERM-111: minimal SGR moving from `from_` to self."""
        return style_diff(from_, Optional[Style](self))


def style_diff(from_: Optional[Style], to: Optional[Style]) -> String:
    """StyleDiff(from, to): the SGR sequence transitioning between styles."""
    if from_ == None and to == None:
        return ""
    if from_ != None and to != None and from_.value() == to.value():
        return ""
    if from_ == None:
        return to.value().string()
    if to == None or to.value().is_zero():
        # Resetting all styles is cheaper than calculating diffs.
        return RESET_STYLE
    var f = from_.value()
    var t = to.value()
    var b = _Sgr()

    if not _color_equal(f.fg, t.fg):
        b.add(_fg_color_string_opt(t.fg))
    if not _color_equal(f.bg, t.bg):
        b.add(_bg_color_string_opt(t.bg))
    if not _color_equal(f.ul_color, t.ul_color):
        b.add(_ul_color_string_opt(t.ul_color))

    var from_bold = f.attrs & ATTR_BOLD != 0
    var from_faint = f.attrs & ATTR_FAINT != 0
    var from_italic = f.attrs & ATTR_ITALIC != 0
    var from_underline = f.underline != UNDERLINE_NONE
    var from_blink = f.attrs & ATTR_BLINK != 0
    var from_rapid_blink = f.attrs & ATTR_RAPID_BLINK != 0
    var from_reverse = f.attrs & ATTR_REVERSE != 0
    var from_conceal = f.attrs & ATTR_CONCEAL != 0
    var from_strikethrough = f.attrs & ATTR_STRIKETHROUGH != 0
    var to_bold = t.attrs & ATTR_BOLD != 0
    var to_faint = t.attrs & ATTR_FAINT != 0
    var to_italic = t.attrs & ATTR_ITALIC != 0
    var to_underline = t.underline != UNDERLINE_NONE
    var to_blink = t.attrs & ATTR_BLINK != 0
    var to_rapid_blink = t.attrs & ATTR_RAPID_BLINK != 0
    var to_reverse = t.attrs & ATTR_REVERSE != 0
    var to_conceal = t.attrs & ATTR_CONCEAL != 0
    var to_strikethrough = t.attrs & ATTR_STRIKETHROUGH != 0

    # Resets first: single attributes that don't interfere with others.
    var bold_changed = from_bold != to_bold
    var faint_changed = from_faint != to_faint
    if bold_changed or faint_changed:
        if (from_bold and not to_bold) or (from_faint and not to_faint):
            b.add("22")
            bold_changed = True
            faint_changed = True

    var italic_changed = from_italic != to_italic
    if italic_changed and not to_italic:
        b.add("23")

    var underline_changed = (
        from_underline != to_underline or f.underline != t.underline
    )
    if underline_changed and not to_underline:
        b.add("24")

    var blink_changed = from_blink != to_blink
    var rapid_blink_changed = from_rapid_blink != to_rapid_blink
    if blink_changed or rapid_blink_changed:
        if (from_blink and not to_blink) or (
            from_rapid_blink and not to_rapid_blink
        ):
            b.add("25")
            blink_changed = True
            rapid_blink_changed = True

    var reverse_changed = from_reverse != to_reverse
    if reverse_changed and not to_reverse:
        b.add("27")

    var conceal_changed = from_conceal != to_conceal
    if conceal_changed and not to_conceal:
        b.add("28")

    var strikethrough_changed = from_strikethrough != to_strikethrough
    if strikethrough_changed and not to_strikethrough:
        b.add("29")

    if bold_changed and to_bold:
        b.add("1")
    if faint_changed and to_faint:
        b.add("2")
    if italic_changed and to_italic:
        b.add("3")
    if underline_changed and to_underline and t.underline == UNDERLINE_SINGLE:
        b.add("4")
    if blink_changed and to_blink:
        b.add("5")
    if rapid_blink_changed and to_rapid_blink:
        b.add("6")
    if reverse_changed and to_reverse:
        b.add("7")
    if conceal_changed and to_conceal:
        b.add("8")
    if strikethrough_changed and to_strikethrough:
        b.add("9")

    # Special underline styles.
    if underline_changed and to_underline and t.underline > UNDERLINE_SINGLE:
        b.add(_underline_style_string(t.underline))
    return b.string()


def _color_equal(c: Optional[Color], o: Optional[Color]) -> Bool:
    if c == None and o == None:
        return True
    if c == None or o == None:
        return False
    var cr = c.value().rgba16()
    var orr = o.value().rgba16()
    return (
        cr[0] == orr[0]
        and cr[1] == orr[1]
        and cr[2] == orr[2]
        and cr[3] == orr[3]
    )


struct _Sgr:
    """x/ansi Style builder: SGR parameters joined by ';'."""

    var params: List[String]

    def __init__(out self):
        self.params = List[String]()

    def add(mut self, param: String):
        self.params.append(param)

    def string(self) -> String:
        if len(self.params) == 0:
            return RESET_STYLE
        var out = String("\x1b[")
        var i = 0
        while i < len(self.params):
            if i > 0:
                out += ";"
            out += self.params[i]
            i += 1
        return out + "m"


def _shift(v: UInt32) -> Int:
    return Int(v >> 8)


def _fg_color_string_opt(c: Optional[Color]) -> String:
    if c == None:
        return "39"
    return _fg_color_string(c.value())


def _bg_color_string_opt(c: Optional[Color]) -> String:
    if c == None:
        return "49"
    return _bg_color_string(c.value())


def _ul_color_string_opt(c: Optional[Color]) -> String:
    if c == None:
        return "59"
    return _ul_color_string(c.value())


def _fg_color_string(c: Color) -> String:
    var basic = c.as_basic()
    if basic != None:
        var n = Int(basic.value().index)
        if n < 8:
            return String(30 + n)
        return String(90 + n - 8)
    var indexed = c.as_indexed()
    if indexed != None:
        return "38;5;" + String(Int(indexed.value().index))
    var rgba = c.rgba16()
    return (
        "38;2;"
        + String(_shift(rgba[0]))
        + ";"
        + String(_shift(rgba[1]))
        + ";"
        + String(_shift(rgba[2]))
    )


def _bg_color_string(c: Color) -> String:
    var basic = c.as_basic()
    if basic != None:
        var n = Int(basic.value().index)
        if n < 8:
            return String(40 + n)
        return String(100 + n - 8)
    var indexed = c.as_indexed()
    if indexed != None:
        return "48;5;" + String(Int(indexed.value().index))
    var rgba = c.rgba16()
    return (
        "48;2;"
        + String(_shift(rgba[0]))
        + ";"
        + String(_shift(rgba[1]))
        + ";"
        + String(_shift(rgba[2]))
    )


def _ul_color_string(c: Color) -> String:
    var basic = c.as_basic()
    if basic != None:
        # 3/4-bit codes can't be used for underline colour; use 256.
        return "58;5;" + String(Int(basic.value().index))
    var indexed = c.as_indexed()
    if indexed != None:
        return "58;5;" + String(Int(indexed.value().index))
    var rgba = c.rgba16()
    return (
        "58;2;"
        + String(_shift(rgba[0]))
        + ";"
        + String(_shift(rgba[1]))
        + ";"
        + String(_shift(rgba[2]))
    )


def _underline_style_string(u: UInt8) -> String:
    if u == UNDERLINE_DOUBLE:
        return "4:2"
    if u == UNDERLINE_CURLY:
        return "4:3"
    if u == UNDERLINE_DOTTED:
        return "4:4"
    if u == UNDERLINE_DASHED:
        return "4:5"
    return "4"


# ---------------------------------------------------------------------------
# Cell (TERM-106..TERM-109)
# ---------------------------------------------------------------------------


struct Cell(Copyable, Movable, ImplicitlyCopyable):
    """One screen cell: a grapheme cluster, its style, link and width.

    The zero Cell (empty content, width 0) marks a wide-cell continuation
    column (TERM-106); `EmptyCell` is `{" ", width 1}`.
    """

    var content: String
    var style: Style
    var link: Link
    var width: Int

    def __init__(out self):
        self.content = String()
        self.style = Style()
        self.link = Link()
        self.width = 0

    def __init__(out self, content: String, style: Style, link: Link, width: Int):
        self.content = content
        self.style = style
        self.link = link
        self.width = width

    def __eq__(self, other: Cell) -> Bool:
        # TERM-108: width, content, style (colours by RGBA), link.
        return (
            self.width == other.width
            and self.content == other.content
            and self.style == other.style
            and self.link == other.link
        )

    def equal(self, other: Cell) -> Bool:
        return self == other

    def is_zero(self) -> Bool:
        # TERM-109: terminates for every colour value (the colour sum is a
        # plain value type; there is no recursion to hang on).
        return (
            self.content.byte_length() == 0
            and self.width == 0
            and self.style.is_zero()
            and self.link.is_zero()
        )

    def is_wide_placeholder(self) -> Bool:
        return self.width == 0

    def clone(self) -> Cell:
        return Cell(self.content, self.style, self.link, self.width)

    def empty_cell(mut self):
        self.content = " "
        self.width = 1


def empty_cell() -> Cell:
    """EmptyCell: a single space, width 1, no style or link."""
    return Cell(" ", Style(), Link(), 1)


@fieldwise_init
struct WidthMethod(Copyable, Movable, ImplicitlyCopyable):
    """TERM-114: which width method cells use (wcwidth vs grapheme)."""

    var grapheme: Bool

    def __eq__(self, other: WidthMethod) -> Bool:
        return self.grapheme == other.grapheme


comptime WIDTH_WCWIDTH = WidthMethod(False)
comptime WIDTH_GRAPHEME = WidthMethod(True)


def new_cell(method: WidthMethod, tables: WidthTables, gr: String) -> Cell:
    """TERM-107: keep only the first grapheme; "" -> zero cell; " " ->
    EmptyCell; width from the method."""
    if gr.byte_length() == 0:
        return Cell()
    if gr == " ":
        return empty_cell()
    var width = 0
    if method.grapheme:
        width = string_width(tables, gr)
    else:
        width = string_width_wc(tables, gr)
    return Cell(gr, Style(), Link(), width)


# ---------------------------------------------------------------------------
# Profile conversion (TERM-112)
# ---------------------------------------------------------------------------


def convert_style(s: Style, p: ColorProfile) raises -> Style:
    """TERM-112: TrueColor unchanged; ANSI/ANSI256 downsample colours;
    Ascii drops colours keeping attrs; NoTTY drops all style."""
    var out = Style()
    out.fg = s.fg
    out.bg = s.bg
    out.ul_color = s.ul_color
    out.underline = s.underline
    out.attrs = s.attrs
    if p == PROFILE_TRUE_COLOR:
        return out
    if p == PROFILE_ASCII:
        out.fg = Optional[Color](None)
        out.bg = Optional[Color](None)
        out.ul_color = Optional[Color](None)
        return out
    if p == PROFILE_NO_TTY:
        return Style()
    if out.fg != None:
        out.fg = Optional[Color](_profile_convert(out.fg.value(), p))
    if out.bg != None:
        out.bg = Optional[Color](_profile_convert(out.bg.value(), p))
    if out.ul_color != None:
        out.ul_color = Optional[Color](_profile_convert(out.ul_color.value(), p))
    return out


def _profile_convert(c: Color, p: ColorProfile) raises -> Color:
    # colorprofile.Profile.Convert over x/ansi: ANSI256 keeps basic and
    # indexed colours and downsamples everything else with Convert256;
    # ANSI maps through Convert16 (basic kept, indexed via ansi256To16).
    if p == PROFILE_ANSI_256:
        if c.as_basic() != None or c.as_indexed() != None:
            return c
        return Color(convert_256(c))
    return Color(convert_16(c))


def convert_link(h: Link, p: ColorProfile) -> Link:
    """TERM-112: links are dropped under NoTTY."""
    if p == PROFILE_NO_TTY:
        return Link()
    return h
