"""tui.term.cell: cells, styles, links and SGR (task W1.8, 00 §4.11).

Port of charmbracelet/ultraviolet `cell.go` at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0: Cell, NewCell, Link, the attribute
bitmask, Style (String/Styled/Diff/StyleDiff), ConvertStyle and ConvertLink.
Upstream is read for behaviour only.

Spec corrections recorded in docs/spec-corrections.md:
- TERM-107: upstream NewCell keeps the *whole* input string as content (the
  spec prose and upstream doc comment claim "only the first grapheme"); the
  goldens pin the actual behaviour, which this port follows.
"""

from std.collections import List

from tui.term.cellcolor import (
    Color,
    color_equal,
    color_sgr,
    convert_color,
    COLOR_NONE,
    PROFILE_ASCII,
    PROFILE_ANSI,
    PROFILE_ANSI256,
    PROFILE_NO_TTY,
    PROFILE_TRUE_COLOR,
)
from tui.term.width import WidthMethod, WidthTables, string_width, string_width_wc

comptime RESET_STYLE = "\x1b[m"


# Text attributes (ultraviolet Attr* bits).
comptime ATTR_RESET = 0
comptime ATTR_BOLD = 1
comptime ATTR_FAINT = 2
comptime ATTR_ITALIC = 4
comptime ATTR_BLINK = 8
comptime ATTR_RAPID_BLINK = 16
comptime ATTR_REVERSE = 32
comptime ATTR_CONCEAL = 64
comptime ATTR_STRIKETHROUGH = 128
comptime ATTR_SLOW_BLINK = ATTR_BLINK

# Underline styles (x/ansi Underline constants).
comptime UNDERLINE_NONE = 0
comptime UNDERLINE_SINGLE = 1
comptime UNDERLINE_DOUBLE = 2
comptime UNDERLINE_CURLY = 3
comptime UNDERLINE_DOTTED = 4
comptime UNDERLINE_DASHED = 5


struct Link(Copyable, ImplicitlyCopyable, Movable):
    """A hyperlink (ultraviolet Link): OSC 8 URL plus params."""

    var url: String
    var params: String

    def __init__(out self, url: String = "", params: String = ""):
        self.url = url
        self.params = params

    def is_zero(self) -> Bool:
        return self.url == "" and self.params == ""

    def equal(self, other: Link) -> Bool:
        return self.url == other.url and self.params == other.params


def new_link(url: String, params: String = "") -> Link:
    """NewLink(url, params...): params are joined with ':' upstream; a single
    params string is passed through unchanged."""
    return Link(url, params)


struct Style(Copyable, ImplicitlyCopyable, Movable):
    """The style of a cell (ultraviolet Style).

    A colour of kind COLOR_NONE is Go's nil colour.
    """

    var fg: Color
    var bg: Color
    var ul_color: Color
    var underline: Int
    var attrs: Int

    def __init__(
        out self,
        fg: Color = Color(COLOR_NONE),
        bg: Color = Color(COLOR_NONE),
        ul_color: Color = Color(COLOR_NONE),
        underline: Int = UNDERLINE_NONE,
        attrs: Int = ATTR_RESET,
    ):
        self.fg = fg
        self.bg = bg
        self.ul_color = ul_color
        self.underline = underline
        self.attrs = attrs

    def is_zero(self) -> Bool:
        return (
            self.attrs == 0
            and self.underline == UNDERLINE_NONE
            and self.fg.is_none()
            and self.bg.is_none()
            and self.ul_color.is_none()
        )

    def equal(self, other: Style) -> Bool:
        return (
            self.attrs == other.attrs
            and self.underline == other.underline
            and color_equal(self.fg, other.fg)
            and color_equal(self.bg, other.bg)
            and color_equal(self.ul_color, other.ul_color)
        )

    def sgr(self) -> String:
        """The full SGR sequence for this style (Style.String)."""
        if self.is_zero():
            return RESET_STYLE
        var parts = List[String](capacity=12)
        if self.attrs != 0:
            if self.attrs & ATTR_BOLD != 0:
                parts.append("1")
            if self.attrs & ATTR_FAINT != 0:
                parts.append("2")
            if self.attrs & ATTR_ITALIC != 0:
                parts.append("3")
            if self.attrs & ATTR_BLINK != 0:
                parts.append("5")
            if self.attrs & ATTR_RAPID_BLINK != 0:
                parts.append("6")
            if self.attrs & ATTR_REVERSE != 0:
                parts.append("7")
            if self.attrs & ATTR_CONCEAL != 0:
                parts.append("8")
            if self.attrs & ATTR_STRIKETHROUGH != 0:
                parts.append("9")
        if self.underline != UNDERLINE_NONE:
            if self.underline == UNDERLINE_SINGLE:
                parts.append("4")
            elif self.underline == UNDERLINE_DOUBLE:
                parts.append("4:2")
            elif self.underline == UNDERLINE_CURLY:
                parts.append("4:3")
            elif self.underline == UNDERLINE_DOTTED:
                parts.append("4:4")
            elif self.underline == UNDERLINE_DASHED:
                parts.append("4:5")
        if not self.fg.is_none():
            parts.append(color_sgr(self.fg, 0))
        if not self.bg.is_none():
            parts.append(color_sgr(self.bg, 1))
        if not self.ul_color.is_none():
            parts.append(color_sgr(self.ul_color, 2))
        if len(parts) == 0:
            return RESET_STYLE
        return "\x1b[" + ";".join(parts) + "m"

    def styled(self, s: String) -> String:
        """Wrap `s` with this style's SGR and a reset (Style.Styled)."""
        if self.is_zero():
            return s
        return self.sgr() + s + RESET_STYLE

    def diff(self, from_style: Style) raises -> String:
        return style_diff(from_style, self)


def style_diff(from_style: Optional[Style], to_style: Optional[Style]) raises -> String:
    """The minimal SGR moving from `from_style` to `to_style` (StyleDiff).

    None plays Go's nil *Style.
    """
    if from_style == None and to_style == None:
        return ""
    if from_style != None and to_style != None:
        if from_style[].equal(to_style[]):
            return ""
    if from_style == None:
        return to_style[].sgr()
    if to_style == None or to_style[].is_zero():
        # Resetting all styles is cheaper than calculating diffs.
        return RESET_STYLE

    var src = from_style[]
    var dst = to_style[]

    var parts = List[String](capacity=8)

    if not color_equal(src.fg, dst.fg):
        parts.append(color_sgr(dst.fg, 0))
    if not color_equal(src.bg, dst.bg):
        parts.append(color_sgr(dst.bg, 1))
    if not color_equal(src.ul_color, dst.ul_color):
        parts.append(color_sgr(dst.ul_color, 2))

    var from_bold = src.attrs & ATTR_BOLD != 0
    var from_faint = src.attrs & ATTR_FAINT != 0
    var from_italic = src.attrs & ATTR_ITALIC != 0
    var from_underline = src.underline != UNDERLINE_NONE
    var from_blink = src.attrs & ATTR_BLINK != 0
    var from_rapid_blink = src.attrs & ATTR_RAPID_BLINK != 0
    var from_reverse = src.attrs & ATTR_REVERSE != 0
    var from_conceal = src.attrs & ATTR_CONCEAL != 0
    var from_strikethrough = src.attrs & ATTR_STRIKETHROUGH != 0
    var to_bold = dst.attrs & ATTR_BOLD != 0
    var to_faint = dst.attrs & ATTR_FAINT != 0
    var to_italic = dst.attrs & ATTR_ITALIC != 0
    var to_underline = dst.underline != UNDERLINE_NONE
    var to_blink = dst.attrs & ATTR_BLINK != 0
    var to_rapid_blink = dst.attrs & ATTR_RAPID_BLINK != 0
    var to_reverse = dst.attrs & ATTR_REVERSE != 0
    var to_conceal = dst.attrs & ATTR_CONCEAL != 0
    var to_strikethrough = dst.attrs & ATTR_STRIKETHROUGH != 0

    # Resets first (single attributes, don't interfere with others).
    var bold_changed = from_bold != to_bold
    var faint_changed = from_faint != to_faint
    if bold_changed or faint_changed:
        if (from_bold and not to_bold) or (from_faint and not to_faint):
            parts.append("22")
            bold_changed = True
            faint_changed = True

    var italic_changed = from_italic != to_italic
    if italic_changed and not to_italic:
        parts.append("23")

    var underline_changed = (
        from_underline != to_underline or src.underline != dst.underline
    )
    if underline_changed and not to_underline:
        parts.append("24")

    var blink_changed = from_blink != to_blink
    var rapid_blink_changed = from_rapid_blink != to_rapid_blink
    if blink_changed or rapid_blink_changed:
        if (from_blink and not to_blink) or (from_rapid_blink and not to_rapid_blink):
            parts.append("25")
            blink_changed = True
            rapid_blink_changed = True

    var reverse_changed = from_reverse != to_reverse
    if reverse_changed and not to_reverse:
        parts.append("27")

    var conceal_changed = from_conceal != to_conceal
    if conceal_changed and not to_conceal:
        parts.append("28")

    var strikethrough_changed = from_strikethrough != to_strikethrough
    if strikethrough_changed and not to_strikethrough:
        parts.append("29")

    if bold_changed and to_bold:
        parts.append("1")
    if faint_changed and to_faint:
        parts.append("2")
    if italic_changed and to_italic:
        parts.append("3")
    if underline_changed and to_underline and dst.underline == UNDERLINE_SINGLE:
        parts.append("4")
    if blink_changed and to_blink:
        parts.append("5")
    if rapid_blink_changed and to_rapid_blink:
        parts.append("6")
    if reverse_changed and to_reverse:
        parts.append("7")
    if conceal_changed and to_conceal:
        parts.append("8")
    if strikethrough_changed and to_strikethrough:
        parts.append("9")

    # Special underline styles at the end.
    if underline_changed and to_underline and dst.underline > UNDERLINE_SINGLE:
        if dst.underline == UNDERLINE_DOUBLE:
            parts.append("4:2")
        elif dst.underline == UNDERLINE_CURLY:
            parts.append("4:3")
        elif dst.underline == UNDERLINE_DOTTED:
            parts.append("4:4")
        elif dst.underline == UNDERLINE_DASHED:
            parts.append("4:5")

    if len(parts) == 0:
        return ""
    return "\x1b[" + ";".join(parts) + "m"


def convert_style(s: Style, profile: Int) raises -> Style:
    """ConvertStyle: downsample a style to the colour profile."""
    var out = s.copy()
    if profile == PROFILE_TRUE_COLOR:
        return out
    if profile == PROFILE_ASCII:
        out.fg = Color(COLOR_NONE)
        out.bg = Color(COLOR_NONE)
        out.ul_color = Color(COLOR_NONE)
        return out
    if profile == PROFILE_NO_TTY:
        return Style()
    # ANSI / ANSI256
    if not out.fg.is_none():
        out.fg = convert_color(out.fg, profile)
    if not out.bg.is_none():
        out.bg = convert_color(out.bg, profile)
    if not out.ul_color.is_none():
        out.ul_color = convert_color(out.ul_color, profile)
    return out


def convert_link(h: Link, profile: Int) -> Link:
    """ConvertLink: links are dropped under NoTTY."""
    if profile == PROFILE_NO_TTY:
        return Link("", "")
    return h.copy()


struct Cell(Copyable, ImplicitlyCopyable, Movable):
    """One screen cell: a grapheme cluster, its style, link and width."""

    var content: String
    var style: Style
    var link: Link
    var width: Int

    def __init__(
        out self,
        content: String = "",
        style: Style = Style(),
        link: Link = Link(),
        width: Int = 0,
    ):
        self.content = content
        self.style = style
        self.link = link
        self.width = width

    def string(self) -> String:
        return self.content

    def equal(self, other: Cell) -> Bool:
        return (
            self.width == other.width
            and self.content == other.content
            and self.style.equal(other.style)
            and self.link.equal(other.link)
        )

    def is_zero(self) -> Bool:
        """The zero Cell ("", width 0) is the wide-cell continuation
        placeholder. Field-wise comparison (no recursion), so it terminates
        for any colour value (TERM-109)."""
        return (
            self.content == ""
            and self.width == 0
            and self.style.is_zero()
            and self.link.is_zero()
        )

    def is_wide_placeholder(self) -> Bool:
        return self.width == 0

    def empty(mut self):
        """Make this cell an empty cell (space, width 1), keeping style."""
        self.content = " "
        self.width = 1


def empty_cell() -> Cell:
    """EmptyCell: {" ", width 1}, no style or link."""
    return Cell(" ", Style(), Link(), 1)


def new_cell(method: WidthMethod, gr: String) -> Cell:
    """NewCell(method, gr).

    Upstream keeps the whole input as content and measures it with the
    method (see module docstring for the TERM-107 spec correction); "" is the
    zero cell and " " is the empty cell.
    """
    if len(gr.bytes()) == 0:
        return Cell("", Style(), Link(), 0)
    if gr == " ":
        return empty_cell()
    return Cell(gr, Style(), Link(), method.string_width(gr))
