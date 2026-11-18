"""tui.style.borders — border values and edge widths.

Mojo port of the `Border` value type, the border presets and the edge-size
helpers of `charm.land/lipgloss/v2` `borders.go` (task W2.4, tui-landscape
spec 01 §4.6-§4.8; the render-side border drawing of §4.11 is W2.5).
Upstream is read for behaviour only (README rule): the glyph tables below
are transcribed from the pinned upstream commit `a79c946` and the edge
widths are measured with this repo's own width tables (W0.3, decision D5).

`max_rune_width` mirrors upstream: 0 for the empty string, the display
width for a single-byte string, else the maximum grapheme-cluster width of
the string (a multi-rune edge like `"ab"` measures 1, not 2).
"""

from std.collections import List

from tui.term.width import WidthTables, _bytes_of, cluster_width, next_cluster_len


# ---------------------------------------------------------------------------
# Border value (spec 01 §2: `@value struct Border`, 13 string fields)


struct Border(Copyable, ImplicitlyCopyable, Movable):
    """The 13 glyph slots of a border, in upstream field order."""

    var top: String
    var bottom: String
    var left: String
    var right: String
    var top_left: String
    var top_right: String
    var bottom_left: String
    var bottom_right: String
    var middle_left: String
    var middle_right: String
    var middle: String
    var middle_top: String
    var middle_bottom: String

    def __init__(out self):
        """`Border{}` / `lipgloss.Border{}`: all glyphs empty (noBorder)."""
        self.top = ""
        self.bottom = ""
        self.left = ""
        self.right = ""
        self.top_left = ""
        self.top_right = ""
        self.bottom_left = ""
        self.bottom_right = ""
        self.middle_left = ""
        self.middle_right = ""
        self.middle = ""
        self.middle_top = ""
        self.middle_bottom = ""

    def __init__(
        out self,
        top: String,
        bottom: String,
        left: String,
        right: String,
        top_left: String,
        top_right: String,
        bottom_left: String,
        bottom_right: String,
        middle_left: String,
        middle_right: String,
        middle: String,
        middle_top: String,
        middle_bottom: String,
    ):
        self.top = top
        self.bottom = bottom
        self.left = left
        self.right = right
        self.top_left = top_left
        self.top_right = top_right
        self.bottom_left = bottom_left
        self.bottom_right = bottom_right
        self.middle_left = middle_left
        self.middle_right = middle_right
        self.middle = middle
        self.middle_top = middle_top
        self.middle_bottom = middle_bottom

    def __eq__(self, other: Self) -> Bool:
        return (
            self.top == other.top
            and self.bottom == other.bottom
            and self.left == other.left
            and self.right == other.right
            and self.top_left == other.top_left
            and self.top_right == other.top_right
            and self.bottom_left == other.bottom_left
            and self.bottom_right == other.bottom_right
            and self.middle_left == other.middle_left
            and self.middle_right == other.middle_right
            and self.middle == other.middle
            and self.middle_top == other.middle_top
            and self.middle_bottom == other.middle_bottom
        )

    def is_empty(self) -> Bool:
        """`border == noBorder` in Go: every glyph slot is empty."""
        return (
            self.top == ""
            and self.bottom == ""
            and self.left == ""
            and self.right == ""
            and self.top_left == ""
            and self.top_right == ""
            and self.bottom_left == ""
            and self.bottom_right == ""
            and self.middle_left == ""
            and self.middle_right == ""
            and self.middle == ""
            and self.middle_top == ""
            and self.middle_bottom == ""
        )


# ---------------------------------------------------------------------------
# Edge widths (STY-080)


def _max_cluster_width(t: WidthTables, s: String) -> Int:
    """Widest grapheme cluster in `s` over prebuilt tables."""
    if s.byte_length() == 0:
        return 0
    var buf = _bytes_of(s)
    var n = len(buf)
    var width = 0
    var i = 0
    while i < n:
        var clen = next_cluster_len(t, buf, i)
        if clen <= 0:
            clen = 1
        var w = cluster_width(t, buf, i, clen, False)
        if w > width:
            width = w
        i += clen
    return width


def max_rune_width(s: String) -> Int:
    """`borders.go maxRuneWidth`: widest grapheme cluster in the string.

    0 for "", the cluster width for a single-byte string, else the maximum
    cluster width. Measured with the W0.3 tables (D5), which mirror the
    displaywidth build the goldens were generated with.
    """
    if s.byte_length() == 0:
        return 0
    var t = WidthTables()
    return _max_cluster_width(t, s)


def _border_edge_width(a: String, b: String, c: String) -> Int:
    """`borders.go getBorderEdgeWidth` over one set of tables."""
    var t = WidthTables()
    var width = _max_cluster_width(t, a)
    var w = _max_cluster_width(t, b)
    if w > width:
        width = w
    w = _max_cluster_width(t, c)
    if w > width:
        width = w
    return width


def border_top_size(b: Border) -> Int:
    """`Border.GetTopSize`: widest of TopLeft, Top, TopRight."""
    return _border_edge_width(b.top_left, b.top, b.top_right)


def border_right_size(b: Border) -> Int:
    """`Border.GetRightSize`: widest of TopRight, Right, BottomRight."""
    return _border_edge_width(b.top_right, b.right, b.bottom_right)


def border_bottom_size(b: Border) -> Int:
    """`Border.GetBottomSize`: widest of BottomLeft, Bottom, BottomRight."""
    return _border_edge_width(b.bottom_left, b.bottom, b.bottom_right)


def border_left_size(b: Border) -> Int:
    """`Border.GetLeftSize`: widest of TopLeft, Left, BottomLeft."""
    return _border_edge_width(b.top_left, b.left, b.bottom_left)


# ---------------------------------------------------------------------------
# Presets (upstream `borders.go` package vars, transcribed)


def no_border() -> Border:
    """`lipgloss.Border{}`."""
    return Border()


def normal_border() -> Border:
    """`lipgloss.NormalBorder()`."""
    return Border("─", "─", "│", "│", "┌", "┐", "└", "┘", "├", "┤", "┼", "┬", "┴")


def rounded_border() -> Border:
    """`lipgloss.RoundedBorder()`."""
    return Border("─", "─", "│", "│", "╭", "╮", "╰", "╯", "├", "┤", "┼", "┬", "┴")


def block_border() -> Border:
    """`lipgloss.BlockBorder()`."""
    return Border("█", "█", "█", "█", "█", "█", "█", "█", "█", "█", "█", "█", "█")


def outer_half_block_border() -> Border:
    """`lipgloss.OuterHalfBlockBorder()`."""
    return Border("▀", "▄", "▌", "▐", "▛", "▜", "▙", "▟", "", "", "", "", "")


def inner_half_block_border() -> Border:
    """`lipgloss.InnerHalfBlockBorder()`."""
    return Border("▄", "▀", "▐", "▌", "▗", "▖", "▝", "▘", "", "", "", "", "")


def thick_border() -> Border:
    """`lipgloss.ThickBorder()`."""
    return Border("━", "━", "┃", "┃", "┏", "┓", "┗", "┛", "┣", "┫", "╋", "┳", "┻")


def double_border() -> Border:
    """`lipgloss.DoubleBorder()`."""
    return Border("═", "═", "║", "║", "╔", "╗", "╚", "╝", "╠", "╣", "╬", "╦", "╩")


def hidden_border() -> Border:
    """`lipgloss.HiddenBorder()`: all spaces."""
    return Border(" ", " ", " ", " ", " ", " ", " ", " ", " ", " ", " ", " ", " ")


def markdown_border() -> Border:
    """`lipgloss.MarkdownBorder()`."""
    return Border("-", "-", "|", "|", "|", "|", "|", "|", "|", "|", "|", "|", "|")


def ascii_border() -> Border:
    """`lipgloss.AsciiBorder()`."""
    return Border("-", "-", "|", "|", "+", "+", "+", "+", "+", "+", "+", "+", "+")
