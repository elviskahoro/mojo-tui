"""tui.style.render — SGR emission and the shared render-pipeline helpers.

Mojo port of the SGR machinery of `charmbracelet/x/ansi` `style.go` (the
`ansi.Style` ordered parameter list, `Styled`, the fg/bg/underline colour
parameter strings and the OSC 8 hyperlink sequences, pinned through lipgloss
`a79c946`'s go.mod) plus the pipeline helpers of `charm.land/lipgloss/v2`
(task W2.5, tui-landscape spec 01 §4.9-§4.10): `align.go`
`alignTextHorizontal`/`alignTextVertical`, `style.go` `pad`, `borders.go`
`renderHorizontalEdge`, `ansi.Wrap` (via lipgloss `wrap.go`) and
`ansi.Truncate`. Upstream is read for behaviour only (README rule): the
port reproduces the goldens committed under `tests/goldens/lipgloss` (D16)
and measures widths with this repo's own tables (W0.3, decision D5).

Design notes:
- `AnsiStyle` keeps upstream's exact emission model: an ordered list of SGR
  parameter strings appended in call order and joined with `;`. `Style` (in
  `tui.style.style`) builds `te`/`teSpace`/`teWhitespace` in upstream's call
  order, so the byte output matches the goldens (including upstream's
  deliberate `4;4` double emission for `Underline(true)` plus
  `UnderlineStyle(Single)`, and `4` then `4:3` for curly; STY-120).
- `wrap` is lipgloss `Wrap`: `ansi.Wrap` (word wrap with hard breaks of
  over-long words, ANSI-aware, grapheme-cluster based) followed by the
  `WrapWriter` pass, which resets the pen style and hyperlink at each
  newline and re-opens them on the next line. The pen state is the
  ultraviolet `Style` port (`PenState`): a semantic SGR accumulator read
  from `ESC[...m` parameters and re-emitted in ultraviolet's fixed order
  (bold, faint, italic, blink, rapid blink, reverse, conceal,
  strikethrough, underline style, fg, bg, underline colour). The parameter
  reader covers the SGR forms lipgloss emits (attributes, resets, basic /
  indexed / 24-bit colours in both `;` and `:` form, and `4:x` underline
  styles); exotic ITU T.416 colour-space forms are read as plain colours,
  which is byte-identical for every sequence lipgloss produces.
- `truncate` is `ansi.Truncate`: it keeps ANSI sequences verbatim, stops
  collecting graphemes once the cut width is reached and still collects
  escape sequences afterwards (so a trailing reset survives, STY-113/180).
- Layout helpers position-align with `Float64` positions (0.0 left/top,
  0.5 center, 1.0 right/bottom; arbitrary fractions fall back to left/top)
  so this module does not depend on `tui.style.style`'s `Position` type.
"""

from std.collections import List

from tui.style.color import BASIC_KIND, INDEXED_KIND, Color
from tui.term.width import (
    WidthTables,
    _bytes_of,
    cluster_width,
    decode_rune,
    next_cluster_len,
    skip_escape,
    string_width,
)


comptime ESC_BYTE: Int = 0x1B
comptime RESET_STYLE: String = "\x1b[m"


# ---------------------------------------------------------------------------
# Small string helpers (Go strings.Split / Repeat / ReplaceAll equivalents)


def split_on(s: String, sep: String) -> List[String]:
    """`strings.Split(s, sep)`: every part, empties kept, len >= 1."""
    var parts = List[String]()
    if sep == "":
        parts.append(s)
        return parts^
    var start = 0
    var idx = s.find(sep).or_else(-1)
    while idx >= 0:
        parts.append(_bslice(s, start, idx))
        start = idx + sep.byte_length()
        idx = s.find(sep, start).or_else(-1)
    parts.append(_bslice(s, start, s.byte_length()))
    return parts^


def split_lines(s: String) -> List[String]:
    """`strings.Split(s, "\\n")`: every line, empties kept, len >= 1."""
    return split_on(s, "\n")


def replace_all(s: String, old: String, new: String) -> String:
    """`strings.ReplaceAll(s, old, new)`; `old == ""` returns `s`."""
    if old == "":
        return s
    var out = String()
    var start = 0
    var idx = s.find(old).or_else(-1)
    while idx >= 0:
        out += _bslice(s, start, idx)
        out += new
        start = idx + old.byte_length()
        idx = s.find(old, start).or_else(-1)
    out += _bslice(s, start, s.byte_length())
    return out


def _repeat_str(s: String, n: Int) -> String:
    """`strings.Repeat(s, n)`; `n <= 0` is the empty string."""
    if n <= 0:
        return String("")
    return s * n


def _repeat_cp(r: UInt32, n: Int) -> String:
    if n <= 0:
        return String("")
    return String(Codepoint(unsafe_unchecked_codepoint=r)) * n


def _bslice(s: String, a: Int, b: Int) -> String:
    """`s[byte=a:b]` as an owned `String` (slicing yields a StringSpan)."""
    return String(s[byte=a:b])


def _first_rune(s: String) -> String:
    """`borders.go getFirstRuneAsString`: the first rune of `s`, or ""."""
    if s.byte_length() == 0:
        return String("")
    var dec = decode_rune(_bytes_of(s), 0)
    return _bslice(s, 0, dec[1])


# ---------------------------------------------------------------------------
# Whitespace (Go unicode.IsSpace: ASCII, Latin-1 and White_Space property)


def is_space_ascii(b: Int) -> Bool:
    return b == 0x09 or b == 0x0A or b == 0x0B or b == 0x0C or b == 0x0D or b == 0x20


def is_space_codepoint(r: Int) -> Bool:
    """Go `unicode.IsSpace`: the ASCII/Latin-1 spaces plus White_Space."""
    if r < 0x1680:
        return is_space_ascii(r) or r == 0x85 or r == 0xA0
    if r == 0x1680:
        return True
    if r >= 0x2000 and r <= 0x200A:
        return True
    return r == 0x2028 or r == 0x2029 or r == 0x202F or r == 0x205F or r == 0x3000


def is_space_sequence(s: String) -> Bool:
    """`style.go isSpaceSequence`: non-empty and all runes whitespace."""
    if s.byte_length() == 0:
        return False
    for cp in s.codepoints():
        if not is_space_codepoint(Int(cp)):
            return False
    return True


# ---------------------------------------------------------------------------
# AnsiStyle (x/ansi style.go Style: ordered SGR parameter list)


struct AnsiStyle(Copyable, Movable):
    """`ansi.Style`: SGR parameters in call order; `styled` wraps a run."""

    var params: List[String]

    def __init__(out self):
        self.params = List[String]()

    def copy(self) -> Self:
        var out = Self()
        out.params = self.params.copy()
        return out^

    def is_empty(self) -> Bool:
        return len(self.params) == 0

    def to_string(self) -> String:
        if len(self.params) == 0:
            return RESET_STYLE
        return "\x1b[" + ";".join(self.params) + "m"

    def styled(self, str: String) -> String:
        """`Styled`: sequence + text + reset; empty style leaves text as-is."""
        if len(self.params) == 0:
            return str
        return self.to_string() + str + RESET_STYLE

    def bold(mut self):
        self.params.append("1")

    def faint(mut self):
        self.params.append("2")

    def italic(mut self, v: Bool):
        if v:
            self.params.append("3")
        else:
            self.params.append("23")

    def underline(mut self, v: Bool):
        if v:
            self.params.append("4")
        else:
            self.params.append("24")

    def underline_style(mut self, u: UInt8):
        """`UnderlineStyle`: raw underline value 0..5 (see style.Underline)."""
        if u == 0:
            self.underline(False)
        elif u == 1:
            self.underline(True)
        elif u == 2:
            self.params.append("4:2")
        elif u == 3:
            self.params.append("4:3")
        elif u == 4:
            self.params.append("4:4")
        elif u == 5:
            self.params.append("4:5")

    def blink(mut self, v: Bool):
        if v:
            self.params.append("5")
        else:
            self.params.append("25")

    def rapid_blink(mut self, v: Bool):
        if v:
            self.params.append("6")
        else:
            self.params.append("25")

    def reverse(mut self, v: Bool):
        if v:
            self.params.append("7")
        else:
            self.params.append("27")

    def conceal(mut self, v: Bool):
        if v:
            self.params.append("8")
        else:
            self.params.append("28")

    def strikethrough(mut self, v: Bool):
        if v:
            self.params.append("9")
        else:
            self.params.append("29")

    def foreground_color(mut self, c: Color):
        self.params.append(foreground_color_string(c))

    def background_color(mut self, c: Color):
        self.params.append(background_color_string(c))

    def underline_color(mut self, c: Color):
        self.params.append(underline_color_string(c))


def _dec_to_str(n: Int) -> String:
    return String(n)


def foreground_color_string(c: Color) -> String:
    """x/ansi `foregroundColorString`: 30+n / 90+(n-8) / 38;5;n / 38;2;r;g;b."""
    if c.kind == BASIC_KIND:
        var n = Int(c.index)
        if n < 8:
            return _dec_to_str(30 + n)
        return _dec_to_str(90 + n - 8)
    if c.kind == INDEXED_KIND:
        return "38;5;" + _dec_to_str(Int(c.index))
    var t16 = c.rgba16()
    return (
        "38;2;"
        + _dec_to_str(Int(t16[0]) >> 8)
        + ";"
        + _dec_to_str(Int(t16[1]) >> 8)
        + ";"
        + _dec_to_str(Int(t16[2]) >> 8)
    )


def background_color_string(c: Color) -> String:
    """x/ansi `backgroundColorString`: 40+n / 100+(n-8) / 48;5;n / 48;2;r;g;b."""
    if c.kind == BASIC_KIND:
        var n = Int(c.index)
        if n < 8:
            return _dec_to_str(40 + n)
        return _dec_to_str(100 + n - 8)
    if c.kind == INDEXED_KIND:
        return "48;5;" + _dec_to_str(Int(c.index))
    var t16 = c.rgba16()
    return (
        "48;2;"
        + _dec_to_str(Int(t16[0]) >> 8)
        + ";"
        + _dec_to_str(Int(t16[1]) >> 8)
        + ";"
        + _dec_to_str(Int(t16[2]) >> 8)
    )


def underline_color_string(c: Color) -> String:
    """x/ansi `underlineColorString`: basic/indexed use `58;5;n`, rgb 58;2."""
    if c.kind == BASIC_KIND or c.kind == INDEXED_KIND:
        return "58;5;" + _dec_to_str(Int(c.index))
    var t16 = c.rgba16()
    return (
        "58;2;"
        + _dec_to_str(Int(t16[0]) >> 8)
        + ";"
        + _dec_to_str(Int(t16[1]) >> 8)
        + ";"
        + _dec_to_str(Int(t16[2]) >> 8)
    )


# ---------------------------------------------------------------------------
# Hyperlinks (x/ansi hyperlink.go)


def set_hyperlink(uri: String, params: String) -> String:
    """`ansi.SetHyperlink`: `OSC 8 ; params ; uri BEL`."""
    return "\x1b]8;" + params + ";" + uri + "\x07"


def reset_hyperlink() -> String:
    """`ansi.ResetHyperlink`: `OSC 8 ;; BEL`."""
    return "\x1b]8;;\x07"


# ---------------------------------------------------------------------------
# Pen state (ultraviolet styled.go ReadStyle / cell.go Style.String) for the
# wrap writer's per-line style re-opening


comptime PEN_BOLD: UInt16 = 1
comptime PEN_FAINT: UInt16 = 2
comptime PEN_ITALIC: UInt16 = 4
comptime PEN_BLINK: UInt16 = 8
comptime PEN_RAPID_BLINK: UInt16 = 16
comptime PEN_REVERSE: UInt16 = 32
comptime PEN_CONCEAL: UInt16 = 64
comptime PEN_STRIKETHROUGH: UInt16 = 128


def _parse_int_prefix(s: String) -> Int:
    """Value of leading decimal digits, 0 on empty/garbage (SGR params)."""
    var v: Int = 0
    for cp in s.codepoints():
        var d = Int(cp) - 0x30
        if d < 0 or d > 9:
            return v
        v = v * 10 + d
    return v


def _read_color_param(subs: List[String]) -> Tuple[Bool, Color]:
    """Read one 38/48/58 colour from `subs` (`2;5;n` / `2;r;g;b` heads).

    Returns `(found, colour)`; `found=False` leaves the slot untouched.
    """
    if len(subs) < 2:
        return (False, Color.none())
    var kind = _parse_int_prefix(subs[1])
    if kind == 5 and len(subs) >= 3:
        return (True, Color.indexed(UInt8(_parse_int_prefix(subs[2]))))
    if kind == 2:
        if len(subs) >= 6:
            # colorspace-id form: 2 : cs : r : g : b
            return (
                True,
                Color.rgba(
                    UInt8(_parse_int_prefix(subs[3])),
                    UInt8(_parse_int_prefix(subs[4])),
                    UInt8(_parse_int_prefix(subs[5])),
                ),
            )
        if len(subs) >= 5:
            return (
                True,
                Color.rgba(
                    UInt8(_parse_int_prefix(subs[2])),
                    UInt8(_parse_int_prefix(subs[3])),
                    UInt8(_parse_int_prefix(subs[4])),
                ),
            )
    return (False, Color.none())


struct PenState(Copyable, ImplicitlyCopyable, Movable):
    """Semantic SGR pen accumulated from `ESC[...m` (uv `Style`)."""

    var attrs: UInt16
    var underline: UInt8
    var fg: Color
    var bg: Color
    var ul: Color

    def __init__(out self):
        self.attrs = 0
        self.underline = 0
        self.fg = Color.none()
        self.bg = Color.none()
        self.ul = Color.none()

    def _reset(mut self):
        self.attrs = 0
        self.underline = 0
        self.fg = Color.none()
        self.bg = Color.none()
        self.ul = Color.none()

    def is_zero(self) -> Bool:
        return (
            self.attrs == 0
            and self.underline == 0
            and self.fg.is_none()
            and self.bg.is_none()
            and self.ul.is_none()
        )

    def _set_color_slot(mut self, slot: Int, c: Color):
        """slot 8 = fg, 18 = bg, 28 = underline colour (param - 30)."""
        if slot == 8:
            self.fg = c
        elif slot == 18:
            self.bg = c
        elif slot == 28:
            self.ul = c

    def read_sgr(mut self, body: String):
        """uv `ReadStyle` (subset, see module docstring) over an SGR body."""
        if body == "":
            self._reset()
            return
        var groups = split_on(body, ";")
        var i = 0
        var n = len(groups)
        while i < n:
            var g = groups[i]
            var subs = split_on(g, ":")
            var param = _parse_int_prefix(subs[0])
            var has_more = len(subs) > 1
            if param == 0:
                self._reset()
            elif param == 1:
                self.attrs |= PEN_BOLD
            elif param == 2:
                self.attrs |= PEN_FAINT
            elif param == 3:
                self.attrs |= PEN_ITALIC
            elif param == 4:
                if has_more:
                    var u = _parse_int_prefix(subs[1])
                    if u <= 5:
                        self.underline = UInt8(u)
                else:
                    self.underline = 1
            elif param == 5:
                self.attrs |= PEN_BLINK
            elif param == 6:
                self.attrs |= PEN_RAPID_BLINK
            elif param == 7:
                self.attrs |= PEN_REVERSE
            elif param == 8:
                self.attrs |= PEN_CONCEAL
            elif param == 9:
                self.attrs |= PEN_STRIKETHROUGH
            elif param == 22:
                self.attrs &= ~PEN_BOLD
                self.attrs &= ~PEN_FAINT
            elif param == 23:
                self.attrs &= ~PEN_ITALIC
            elif param == 24:
                self.underline = 0
            elif param == 25:
                self.attrs &= ~PEN_BLINK
                self.attrs &= ~PEN_RAPID_BLINK
            elif param == 27:
                self.attrs &= ~PEN_REVERSE
            elif param == 28:
                self.attrs &= ~PEN_CONCEAL
            elif param == 29:
                self.attrs &= ~PEN_STRIKETHROUGH
            elif param >= 30 and param <= 37:
                self.fg = Color.basic(UInt8(param - 30))
            elif param == 39:
                self.fg = Color.none()
            elif param >= 40 and param <= 47:
                self.bg = Color.basic(UInt8(param - 40))
            elif param == 49:
                self.bg = Color.none()
            elif param >= 90 and param <= 97:
                self.fg = Color.basic(UInt8(param - 90 + 8))
            elif param >= 100 and param <= 107:
                self.bg = Color.basic(UInt8(param - 100 + 8))
            elif param == 38 or param == 48 or param == 58:
                var slot = param - 30
                if has_more:
                    var csub = _read_color_param(subs)
                    if csub[0]:
                        self._set_color_slot(slot, csub[1])
                else:
                    # semicolon form: the colour parameters are the
                    # following groups (ansi.ReadStyleColor consumes them).
                    var rest = List[String]()
                    rest.append(subs[0])
                    var j = i + 1
                    while j < n and len(rest) < 6:
                        rest.append(groups[j])
                        j += 1
                    var csemi = _read_color_param(rest)
                    if csemi[0]:
                        self._set_color_slot(slot, csemi[1])
                    var kind = _parse_int_prefix(rest[1])
                    var used: Int = 1
                    if kind == 5:
                        used = 3
                    elif kind == 2:
                        used = 5
                    i += used - 1
            elif param == 59:
                self.ul = Color.none()
            i += 1

    def to_string(self) -> String:
        """uv `Style.String`: fixed attribute order, then colours."""
        if self.is_zero():
            return RESET_STYLE
        var b = AnsiStyle()
        if self.attrs & PEN_BOLD != 0:
            b.bold()
        if self.attrs & PEN_FAINT != 0:
            b.faint()
        if self.attrs & PEN_ITALIC != 0:
            b.italic(True)
        if self.attrs & PEN_BLINK != 0:
            b.blink(True)
        if self.attrs & PEN_RAPID_BLINK != 0:
            b.rapid_blink(True)
        if self.attrs & PEN_REVERSE != 0:
            b.reverse(True)
        if self.attrs & PEN_CONCEAL != 0:
            b.conceal(True)
        if self.attrs & PEN_STRIKETHROUGH != 0:
            b.strikethrough(True)
        if self.underline != 0:
            b.underline_style(self.underline)
        if not self.fg.is_none():
            b.foreground_color(self.fg)
        if not self.bg.is_none():
            b.background_color(self.bg)
        if not self.ul.is_none():
            b.underline_color(self.ul)
        return b.to_string()


struct LinkState(Copyable, ImplicitlyCopyable, Movable):
    """uv `Link`: the current OSC 8 hyperlink (empty URL = no link)."""

    var url: String
    var params: String

    def __init__(out self):
        self.url = String("")
        self.params = String("")

    def is_active(self) -> Bool:
        return self.url != ""

    def _clear(mut self):
        self.url = String("")
        self.params = String("")

    def read_osc8(mut self, data: String):
        """uv `ReadLink` over the OSC 8 data (`params;uri`)."""
        var idx = data.find(";").or_else(-1)
        if idx < 0:
            self._clear()
            return
        var url = _bslice(data, idx + 1, data.byte_length())
        if url == "":
            self._clear()
            return
        self.params = _bslice(data, 0, idx)
        self.url = url


# ---------------------------------------------------------------------------
# getLines (get.go): lines and widest line, tabs as 4 spaces, CRLF folded


struct LinesInfo(Copyable, Movable):
    """`getLines` result: the split lines and the widest visible width."""

    var lines: List[String]
    var widest: Int

    def __init__(out self):
        self.lines = List[String]()
        self.widest = 0

    def __init__(out self, lines: List[String], widest: Int):
        self.lines = lines.copy()
        self.widest = widest

    def copy(self) -> Self:
        var out = Self()
        out.lines = self.lines.copy()
        out.widest = self.widest
        return out^


def get_lines(t: WidthTables, s: String) -> LinesInfo:
    """`get.go getLines`: tabs -> 4 spaces, `\\r\\n` -> `\\n`, widest width."""
    var norm = replace_all(replace_all(s, "\t", "    "), "\r\n", "\n")
    var lines = split_lines(norm)
    var widest = 0
    for l in lines:
        var w = string_width(t, l)
        if w > widest:
            widest = w
    return LinesInfo(lines, widest)


# ---------------------------------------------------------------------------
# Alignment (align.go)


def align_text_horizontal(
    t: WidthTables,
    s: String,
    pos: Float64,
    width: Int,
    ws_on: Bool,
    ws: AnsiStyle,
) -> String:
    """`alignTextHorizontal`: pad every line to max(widest, width) (STY-111).

    Right pads on the left, Center splits with the remainder right, Left
    (and any other position) pads on the right; the fill is styled with
    `ws` when `ws_on`.
    """
    var info = get_lines(t, s)
    var widest = info.widest
    var out = String()
    var count = len(info.lines)
    for idx in range(count):
        var l = info.lines[idx]
        var line_width = string_width(t, l)
        var short = widest - line_width
        var extra = width - (short + line_width)
        if extra > 0:
            short += extra
        if short > 0:
            if pos == 1.0:
                var sp = _repeat_str(" ", short)
                if ws_on:
                    sp = ws.styled(sp)
                l = sp + l.copy()
            elif pos == 0.5:
                var left = short // 2
                var right = left + short % 2
                var ls = _repeat_str(" ", left)
                var rs = _repeat_str(" ", right)
                if ws_on:
                    ls = ws.styled(ls)
                    rs = ws.styled(rs)
                l = ls + l + rs
            else:
                var sp = _repeat_str(" ", short)
                if ws_on:
                    sp = ws.styled(sp)
                l = l + sp
        out += l
        if idx < count - 1:
            out += "\n"
    return out


def align_text_vertical(s: String, pos: Float64, height: Int) -> String:
    """`alignTextVertical` (STY-110, STY-161): Top / Center / Bottom blank
    lines; any other position value leaves the string unchanged (the
    upstream switch has no default case).
    """
    var str_height = s.count("\n") + 1
    if height < str_height:
        return s
    if pos == 0.5:
        var top = (height - str_height) // 2
        var bottom = (height - str_height) // 2
        if str_height + top + bottom > height:
            top -= 1
        elif str_height + top + bottom < height:
            bottom += 1
        return _repeat_str("\n", top) + s + _repeat_str("\n", bottom)
    if pos == 1.0:
        return _repeat_str("\n", height - str_height) + s
    if pos == 0.0:
        return s + _repeat_str("\n", height - str_height)
    return s


# ---------------------------------------------------------------------------
# Padding (style.go pad/padLeft/padRight)


def _pad(s: String, n: Int, ws_on: Bool, ws: AnsiStyle, r: UInt32) -> String:
    """`pad`: n > 0 pads right, n < 0 pads left, every line, with `r`."""
    if n == 0:
        return s
    var count = n
    if count < 0:
        count = -count
    var sp = _repeat_cp(r, count)
    if ws_on:
        sp = ws.styled(sp)
    var out = String()
    var lines = split_lines(s)
    var total = len(lines)
    for idx in range(total):
        if idx > 0:
            out += "\n"
        if n > 0:
            out += lines[idx]
            out += sp
        else:
            out += sp
            out += lines[idx]
    return out


def pad_left(s: String, n: Int, ws_on: Bool, ws: AnsiStyle, r: UInt32) -> String:
    """`padLeft`: pad every line on the left with `n` copies of `r`."""
    return _pad(s, 0 - n, ws_on, ws, r)


def pad_right(s: String, n: Int, ws_on: Bool, ws: AnsiStyle, r: UInt32) -> String:
    """`padRight`: pad every line on the right with `n` copies of `r`."""
    return _pad(s, n, ws_on, ws, r)


# ---------------------------------------------------------------------------
# Border horizontal edge (borders.go renderHorizontalEdge)


def render_horizontal_edge(
    t: WidthTables, left: String, middle: String, right: String, width: Int
) -> String:
    """`renderHorizontalEdge`: left + cycled middle fill + right."""
    var mid = middle
    if mid == "":
        mid = " "
    var lw = string_width(t, left)
    var rw = string_width(t, right)
    var runes = List[Codepoint]()
    for cp in mid.codepoints():
        runes.append(cp)
    var j = 0
    var out = left
    var i = 0
    var target = width - lw - rw
    while i < target:
        var rs = String(runes[j])
        out += rs
        var w = string_width(t, rs)
        if w < 1:
            w = 1
        i += w
        j += 1
        if j >= len(runes):
            j = 0
    out += right
    return out


# ---------------------------------------------------------------------------
# Wrap (x/ansi wrap.go wrap + lipgloss wrap.go WrapWriter)


struct _WrapState(Copyable, Movable):
    """Mutable state of the `ansi.wrap` loop (buf/word/space + widths)."""

    var buf: String
    var word: String
    var space: String
    var space_width: Int
    var cur_width: Int
    var word_len: Int
    var limit: Int

    def __init__(out self, limit: Int):
        self.buf = String()
        self.word = String()
        self.space = String()
        self.space_width = 0
        self.cur_width = 0
        self.word_len = 0
        self.limit = limit

    def add_space(mut self):
        if self.space_width == 0 and self.space.byte_length() == 0:
            return
        self.cur_width += self.space_width
        self.buf += self.space
        self.space = String("")
        self.space_width = 0

    def add_word(mut self):
        if self.word.byte_length() == 0:
            return
        self.add_space()
        self.cur_width += self.word_len
        self.buf += self.word
        self.word = String("")
        self.word_len = 0

    def add_newline(mut self):
        self.buf += "\n"
        self.cur_width = 0
        self.space = String("")
        self.space_width = 0

    def flush_trailing_space(mut self):
        """The `wordLen == 0` branch at a newline and at end of input."""
        if self.cur_width + self.space_width > self.limit:
            self.cur_width = 0
        else:
            self.buf += self.space
        self.space = String("")
        self.space_width = 0


def _cluster_has_breakpoint(cluster: String, breakpoints: String) -> Bool:
    """`strings.ContainsAny(cluster, breakpoints)` over codepoints."""
    for bcp in breakpoints.codepoints():
        for cp in cluster.codepoints():
            if cp == bcp:
                return True
    return False


def _ascii_has_breakpoint(c: Int, breakpoints: String) -> Bool:
    var b = _bytes_of(breakpoints)
    for k in range(len(b)):
        if Int(b[k]) == c:
            return True
    return False


def _ansi_wrap(t: WidthTables, s: String, limit: Int, breakpoints: String) -> String:
    """`ansi.wrap`: word wrap, hard-breaking words wider than the limit."""
    if limit < 1:
        return s
    var st = _WrapState(limit)
    var b = _bytes_of(s)
    var n = len(b)
    var i = 0
    while i < n:
        var c = Int(b[i])
        if c == ESC_BYTE:
            # Escape sequences ride along with the current word (upstream
            # default action); a newline inside a string never ends a line.
            var end = skip_escape(b, i)
            st.word += _bslice(s, i, end)
            i = end
            continue
        if c >= 0x80:
            var clen = next_cluster_len(t, b, i)
            var width = cluster_width(t, b, i, clen, False)
            var cluster = _bslice(s, i, i + clen)
            var dec = decode_rune(b, i)
            var r = dec[0]
            i += clen
            if is_space_codepoint(r) and r != 0xA0:
                st.add_word()
                st.space += cluster
                st.space_width += width
            elif _cluster_has_breakpoint(cluster, breakpoints):
                st.add_space()
                if st.cur_width + st.word_len + width > st.limit:
                    st.word += cluster
                    st.word_len += width
                else:
                    st.add_word()
                    st.buf += cluster
                    st.cur_width += width
            else:
                if st.word_len + width > st.limit:
                    # Hard break: the word alone is wider than the limit.
                    st.add_word()
                st.word += cluster
                st.word_len += width
                if st.cur_width + st.word_len + st.space_width > st.limit:
                    st.add_newline()
                if st.word_len == st.limit:
                    st.add_word()
            continue
        var one = String(Codepoint(UInt8(c)))
        if c == 0x0A:
            if st.word_len == 0:
                st.flush_trailing_space()
            st.add_word()
            st.add_newline()
        elif is_space_ascii(c):
            st.add_word()
            st.space += one
            st.space_width += 1
        elif c == 0x2D or _ascii_has_breakpoint(c, breakpoints):
            st.add_space()
            if st.cur_width + st.word_len >= st.limit:
                st.word += one
                st.word_len += 1
            else:
                st.add_word()
                st.buf += one
                st.cur_width += 1
        else:
            if st.cur_width == st.limit:
                st.add_newline()
            st.word += one
            st.word_len += 1
            if st.word_len == st.limit:
                st.add_word()
            if st.cur_width + st.word_len + st.space_width > st.limit:
                st.add_newline()
        i += 1

    if st.word_len == 0:
        st.flush_trailing_space()
    st.add_word()
    return st.buf


def _wrap_writer(s: String) -> String:
    """lipgloss `WrapWriter` + `Close`: reset and re-open pen/link per line.

    SGR and hyperlink state accumulate across the whole string; at each
    newline the style and link are closed before it and re-opened after
    it, and at the end of the string both are closed.
    """
    var pen = PenState()
    var link = LinkState()
    var out = String()
    var b = _bytes_of(s)
    var n = len(b)
    var start = 0
    var i = 0
    while i < n:
        var c = Int(b[i])
        if c == ESC_BYTE:
            var end = skip_escape(b, i)
            if end - i >= 3 and Int(b[i + 1]) == 0x5B and Int(b[end - 1]) == 0x6D:
                pen.read_sgr(_bslice(s, i + 2, end - 1))
            elif (
                end - i >= 5
                and Int(b[i + 1]) == 0x5D
                and Int(b[i + 2]) == 0x38
                and Int(b[i + 3]) == 0x3B
            ):
                var term = 1
                if Int(b[end - 1]) == 0x1B:
                    term = 2
                link.read_osc8(_bslice(s, i + 4, end - term))
            i = end
            continue
        if c == 0x0A:
            if i > start:
                out += _bslice(s, start, i)
            if not pen.is_zero():
                out += RESET_STYLE
            if link.is_active():
                out += reset_hyperlink()
            out += "\n"
            start = i + 1
            if link.is_active():
                out += set_hyperlink(link.url, link.params)
            if not pen.is_zero():
                out += pen.to_string()
        i += 1
    if start < n:
        out += _bslice(s, start, n)
    if not pen.is_zero():
        out += RESET_STYLE
    if link.is_active():
        out += reset_hyperlink()
    return out


def wrap(s: String, width: Int, breakpoints: String = "") -> String:
    """`lipgloss.Wrap` (STY-107): ANSI-aware wrap + per-line style re-open."""
    var t = WidthTables()
    return _wrap_writer(_ansi_wrap(t, s, width, breakpoints))


# ---------------------------------------------------------------------------
# Truncate (x/ansi truncate.go Truncate)


def _truncate(t: WidthTables, s: String, length: Int, tail: String) -> String:
    """`ansi.Truncate` (STY-113): cut at `length` cells, ANSI-aware."""
    if string_width(t, s) <= length:
        return s
    var limit = length - string_width(t, tail)
    if limit < 0:
        return String("")
    var b = _bytes_of(s)
    var n = len(b)
    var out = String()
    var cur = 0
    var ignoring = False
    var i = 0
    while i < n:
        var c = Int(b[i])
        if c == ESC_BYTE:
            # Escape sequences are always kept, even past the cut.
            var end = skip_escape(b, i)
            out += _bslice(s, i, end)
            i = end
            continue
        if c >= 0x80:
            var clen = next_cluster_len(t, b, i)
            var width = cluster_width(t, b, i, clen, False)
            i += clen
            cur += width
            if ignoring:
                continue
            if cur > limit:
                ignoring = True
                out += tail
                continue
            out += _bslice(s, i - clen, i)
            continue
        if c >= 0x20 and c <= 0x7E:
            if cur >= limit and not ignoring:
                ignoring = True
                out += tail
            if ignoring:
                i += 1
                continue
            cur += 1
            out += String(Codepoint(UInt8(c)))
            i += 1
            continue
        # Control bytes (\n, \r, ...): kept before the cut, dropped after.
        if ignoring:
            i += 1
            continue
        out += String(Codepoint(UInt8(c)))
        i += 1
    return out


def truncate(s: String, length: Int, tail: String = "") -> String:
    """`ansi.Truncate` (STY-113): grapheme-aware truncate with a tail."""
    var t = WidthTables()
    return _truncate(t, s, length, tail)


# ---------------------------------------------------------------------------
# Per-grapheme styled runs for the space styler (style.go Render core loop)


def style_line_space_runs(
    t: WidthTables, line: String, te: AnsiStyle, te_space: AnsiStyle
) -> String:
    """One styled run per grapheme cluster (STY-124 .. STY-127).

    Mirrors upstream's `ansi.DecodeSequence` walk: printable ASCII is one
    single-byte sequence per byte, multi-byte starts enter grapheme
    clustering (so a ZWJ emoji is one run), escape sequences and control
    bytes are emitted verbatim and unstyled, zero-width clusters (a lone
    combining mark after an ASCII byte) pass through unstyled, and
    whitespace-only clusters take the space style while everything else
    takes the main style.
    """
    var b = _bytes_of(line)
    var n = len(b)
    var out = String()
    var i = 0
    while i < n:
        var c = Int(b[i])
        if c == ESC_BYTE:
            var end = skip_escape(b, i)
            out += _bslice(line, i, end)
            i = end
            continue
        if c < 0x20 or c == 0x7F:
            out += String(Codepoint(UInt8(c)))
            i += 1
            continue
        if c < 0x80:
            var one = String(Codepoint(UInt8(c)))
            if is_space_ascii(c):
                out += te_space.styled(one)
            else:
                out += te.styled(one)
            i += 1
            continue
        var clen = next_cluster_len(t, b, i)
        var width = cluster_width(t, b, i, clen, False)
        var cluster = _bslice(line, i, i + clen)
        i += clen
        if width == 0:
            out += cluster
        elif is_space_sequence(cluster):
            out += te_space.styled(cluster)
        else:
            out += te.styled(cluster)
    return out


# ---------------------------------------------------------------------------
# Border blend gradient container (borders.go borderBlend)


struct BorderBlend(Copyable, Movable):
    """`borderBlend`: the sliced per-edge colour gradients (may hold nils)."""

    var top_gradient: List[Optional[Color]]
    var right_gradient: List[Optional[Color]]
    var bottom_gradient: List[Optional[Color]]
    var left_gradient: List[Optional[Color]]

    def __init__(out self):
        self.top_gradient = List[Optional[Color]]()
        self.right_gradient = List[Optional[Color]]()
        self.bottom_gradient = List[Optional[Color]]()
        self.left_gradient = List[Optional[Color]]()

    def copy(self) -> Self:
        var out = Self()
        out.top_gradient = self.top_gradient.copy()
        out.right_gradient = self.right_gradient.copy()
        out.bottom_gradient = self.bottom_gradient.copy()
        out.left_gradient = self.left_gradient.copy()
        return out^


def _slice_colors(src: List[Optional[Color]], a: Int, b: Int) -> List[Optional[Color]]:
    var out = List[Optional[Color]]()
    var hi = b
    if hi > len(src):
        hi = len(src)
    var i = a
    while i < hi:
        out.append(src[i])
        i += 1
    return out^


def _reverse_colors(mut lst: List[Optional[Color]]):
    """In-place reverse of `[a:b]`-style ranges (full range here)."""
    var n = len(lst)
    var i = 0
    while i < n // 2:
        var tmp = lst[i]
        lst[i] = lst[n - 1 - i]
        lst[n - 1 - i] = tmp
        i += 1


def _reverse_range(mut lst: List[Optional[Color]], a: Int, b: Int):
    var lo = a
    var hi = b - 1
    while lo < hi:
        var tmp = lst[lo]
        lst[lo] = lst[hi]
        lst[hi] = tmp
        lo += 1
        hi -= 1


def deref_color(c: Optional[Color]) -> Color:
    """Non-raising `Optional[Color]` deref; `None` reads as NoColor."""
    try:
        return c[]
    except:
        return Color.none()


def _blend_side(blend: BorderBlend, is_left: Bool, i: Int) -> Optional[Color]:
    """The gradient colour for one side rune (out of range reads nil)."""
    if is_left:
        if i < len(blend.left_gradient):
            return blend.left_gradient[i]
    else:
        if i < len(blend.right_gradient):
            return blend.right_gradient[i]
    return Optional[Color](None)
