"""tui.term.styled: ANSI strings to cells (task W1.8, 00 §4.13).

Port of charmbracelet/ultraviolet `styled.go` at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0: StyledString (Draw, Lines, Height,
WcWidth/UnicodeWidth, Bounds), printString, ReadStyle, ReadStyleColor and
ReadLink. Upstream is read for behaviour only.

Coverage of the requirement set:
- TERM-128: SGR parsing including 38/48/58 in ';' and ':' forms.
- TERM-129: OSC 8 URLs may contain ';' (only params precede the first two).
- TERM-130: terminated APC/DCS/SOS/PM strings ride in front of the next
  glyph; unterminated ones are dropped; 0x9c does not count as ST.
- TERM-131: combining marks fold into the previous cell, empty lines are
  preserved, content beyond the area is clipped, \\n advances the row and
  \\r resets the column.
"""

from std.collections import List

from tui.term.buffer import Rectangle, Screen, rect, pos
from tui.term.cell import (
    Cell,
    Style,
    Link,
    new_cell,
    empty_cell,
    ATTR_BOLD,
    ATTR_FAINT,
    ATTR_ITALIC,
    ATTR_BLINK,
    ATTR_RAPID_BLINK,
    ATTR_REVERSE,
    ATTR_CONCEAL,
    ATTR_STRIKETHROUGH,
    UNDERLINE_NONE,
    UNDERLINE_SINGLE,
    UNDERLINE_DOUBLE,
    UNDERLINE_CURLY,
    UNDERLINE_DOTTED,
    UNDERLINE_DASHED,
)
from tui.term.cellcolor import (
    Color,
    COLOR_BASIC,
    COLOR_NONE,
    COLOR_INDEXED,
    COLOR_RGB,
    COLOR_RGBA,
    COLOR_TRANSPARENT,
)
from tui.term.parser import (
    Seq,
    decode_seq,
    has_csi_prefix,
    has_osc_prefix,
    has_st_2byte_suffix,
    param_value,
    SEQ_TEXT,
    SEQ_CTRL,
    SEQ_CSI,
    SEQ_OSC,
    SEQ_STR,
    SEQ_ESC2,
)
from tui.term.width import (
    WidthMethod,
    WidthTables,
    WC_WIDTH,
    GRAPHEME_WIDTH,
    cluster_width,
    decode_rune,
    next_cluster_len,
    wc_rune_width,
)

comptime ESC = 0x1B
comptime CSI_8BIT = 0x9B
comptime DCS_8BIT = 0x90
comptime OSC_8BIT = 0x9D
comptime APC_8BIT = 0x9F
comptime SOS_8BIT = 0x98
comptime PM_8BIT = 0x9E


def bytes_of(s: String) -> List[UInt8]:
    var buf = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        buf.append(b)
    return buf^


def string_from_bytes(buf: List[UInt8], start: Int, length: Int) -> String:
    """Decode UTF-8 bytes [start, start+length) into a String.

    Invalid encodings become U+FFFD like Go's utf8 RuneError (upstream
    clusters are built from decoded runes).
    """
    var out = String()
    var i = start
    var end = start + length
    while i < end:
        var b = Int(buf[i])
        if b < 0x80:
            out += String(chr(b))
            i += 1
            continue
        var need = 0
        var cp = 0
        var valid = True
        if b >= 0xC2 and b <= 0xDF:
            need = 1
            cp = b & 0x1F
        elif b >= 0xE0 and b <= 0xEF:
            need = 2
            cp = b & 0x0F
        elif b >= 0xF0 and b <= 0xF4:
            need = 3
            cp = b & 0x07
        else:
            valid = False
        if not valid:
            out += String(chr(0xFFFD))
            i += 1
            continue
        if i + need >= end:
            out += String(chr(0xFFFD))
            i += 1
            continue
        var k = 1
        var ok = True
        while k <= need:
            var cb = Int(buf[i + k])
            if cb < 0x80 or cb >= 0xC0:
                ok = False
                break
            cp = (cp << 6) | (cb & 0x3F)
            k += 1
        if not ok:
            out += String(chr(0xFFFD))
            i += 1
            continue
        out += String(chr(cp))
        i += 1 + need
    return out


def is_string_introducer(buf: List[UInt8], start: Int) -> Bool:
    """passThrough's introducer check: APC, DCS, SOS or PM (7- or 8-bit)."""
    var b = Int(buf[start])
    if b == APC_8BIT or b == DCS_8BIT or b == SOS_8BIT or b == PM_8BIT:
        return True
    if b == ESC and start + 1 < len(buf):
        var nx = Int(buf[start + 1])
        if nx == 0x50 or nx == 0x58 or nx == 0x5E or nx == 0x5F:
            return True
    return False


def _param_more(params: List[Int], i: Int) -> Bool:
    if i < 0 or i >= len(params):
        return False
    return params[i] & -0x80000000 != 0


def read_style(params: List[Int], var pen: Style) -> Style:
    """ReadStyle: apply one SGR's parameters to the pen (TERM-128)."""
    if len(params) == 0:
        pen.attrs = 0
        pen.underline = UNDERLINE_NONE
        pen.fg = Color(COLOR_NONE)
        pen.bg = Color(COLOR_NONE)
        pen.ul_color = Color(COLOR_NONE)
        return pen^

    var i = 0
    while i < len(params):
        var param = param_value(params[i], 0)
        var has_more = _param_more(params, i)
        if param == 0:
            pen.attrs = 0
            pen.underline = UNDERLINE_NONE
            pen.fg = Color(COLOR_NONE)
            pen.bg = Color(COLOR_NONE)
            pen.ul_color = Color(COLOR_NONE)
        elif param == 1:
            pen.attrs |= ATTR_BOLD
        elif param == 2:
            pen.attrs |= ATTR_FAINT
        elif param == 3:
            pen.attrs |= ATTR_ITALIC
        elif param == 4:
            var ok = i + 1 < len(params)
            var next_param = 0
            if ok:
                next_param = param_value(params[i + 1], 0)
            if has_more and ok:
                if (
                    next_param == 0
                    or next_param == 1
                    or next_param == 2
                    or next_param == 3
                    or next_param == 4
                    or next_param == 5
                ):
                    i += 1
                    if next_param == 0:
                        pen.underline = UNDERLINE_NONE
                    elif next_param == 1:
                        pen.underline = UNDERLINE_SINGLE
                    elif next_param == 2:
                        pen.underline = UNDERLINE_DOUBLE
                    elif next_param == 3:
                        pen.underline = UNDERLINE_CURLY
                    elif next_param == 4:
                        pen.underline = UNDERLINE_DOTTED
                    else:
                        pen.underline = UNDERLINE_DASHED
            else:
                pen.underline = UNDERLINE_SINGLE
        elif param == 5:
            pen.attrs |= ATTR_BLINK
        elif param == 6:
            pen.attrs |= ATTR_RAPID_BLINK
        elif param == 7:
            pen.attrs |= ATTR_REVERSE
        elif param == 8:
            pen.attrs |= ATTR_CONCEAL
        elif param == 9:
            pen.attrs |= ATTR_STRIKETHROUGH
        elif param == 22:
            pen.attrs &= ~(ATTR_BOLD | ATTR_FAINT)
        elif param == 23:
            pen.attrs &= ~ATTR_ITALIC
        elif param == 24:
            pen.underline = UNDERLINE_NONE
        elif param == 25:
            pen.attrs &= ~(ATTR_BLINK | ATTR_RAPID_BLINK)
        elif param == 27:
            pen.attrs &= ~ATTR_REVERSE
        elif param == 28:
            pen.attrs &= ~ATTR_CONCEAL
        elif param == 29:
            pen.attrs &= ~ATTR_STRIKETHROUGH
        elif param >= 30 and param <= 37:
            pen.fg = Color(COLOR_BASIC, param - 30)
        elif param == 38:
            var res = read_style_color(params, i)
            if res[1] > 0:
                pen.fg = res[0]
                i += res[1] - 1
        elif param == 39:
            pen.fg = Color(COLOR_NONE)
        elif param >= 40 and param <= 47:
            pen.bg = Color(COLOR_BASIC, param - 40)
        elif param == 48:
            var res = read_style_color(params, i)
            if res[1] > 0:
                pen.bg = res[0]
                i += res[1] - 1
        elif param == 49:
            pen.bg = Color(COLOR_NONE)
        elif param == 58:
            var res = read_style_color(params, i)
            if res[1] > 0:
                pen.ul_color = res[0]
                i += res[1] - 1
        elif param == 59:
            pen.ul_color = Color(COLOR_NONE)
        elif param >= 90 and param <= 97:
            pen.fg = Color(COLOR_BASIC, param - 90 + 8)
        elif param >= 100 and param <= 107:
            pen.bg = Color(COLOR_BASIC, param - 100 + 8)
        i += 1
    return pen^


def read_style_color(params: List[Int], base: Int) -> Tuple[Color, Int]:
    """ReadStyleColor(params[base:], &c): (colour, consumed parameter count).

    Ports every x/ansi form: ';' legacy and ':' subparameter colours, with
    and without a colourspace id, CMY/CMYK (unsupported kinds still consume
    the right count), indexed, and direct RGBA.
    """
    var plen = len(params) - base
    if plen < 2:
        return (Color(COLOR_NONE), 0)

    var s_more = _param_more(params, base)
    var p_more = _param_more(params, base + 1)
    var p_val = param_value(params[base + 1], 0)
    var n = 2

    # paramsfn(): where the colour channels start, and how many parameters
    # the whole spec consumes.
    var c0 = -1
    var c1 = -1
    var c2 = -1
    var c3 = -1
    var more2 = _param_more(params, base + 2) if plen > 2 else False
    var more3 = _param_more(params, base + 3) if plen > 3 else False
    var more4 = _param_more(params, base + 4) if plen > 4 else False
    var more5 = _param_more(params, base + 5) if plen > 5 else False
    var more6 = _param_more(params, base + 6) if plen > 6 else False
    var more7 = _param_more(params, base + 7) if plen > 7 else False

    if (
        s_more
        and p_more
        and plen > 8
        and more2
        and more3
        and more4
        and more5
        and more6
        and more7
    ):
        # colourspace id, a 6th parameter, a tolerance value and a tolerance
        # colourspace
        n += 7
        c0 = base + 3
        c1 = base + 4
        c2 = base + 5
        c3 = base + 6
    elif (
        s_more and p_more and plen > 7 and more2 and more3 and more4 and more5 and more6
    ):
        # colourspace id, a 6th parameter, and a tolerance value
        n += 6
        c0 = base + 3
        c1 = base + 4
        c2 = base + 5
        c3 = base + 6
    elif s_more and p_more and plen > 6 and more2 and more3 and more4 and more5:
        # colourspace id and a 6th parameter
        n += 5
        c0 = base + 3
        c1 = base + 4
        c2 = base + 5
        c3 = base + 6
    elif s_more and p_more and plen > 5 and more2 and more3 and more4 and not more5:
        # colourspace id
        n += 4
        c0 = base + 3
        c1 = base + 4
        c2 = base + 5
    elif (s_more and p_more and p_val == 2 and more2 and more3 and not more4) or (
        not s_more
        and not p_more
        and p_val == 2
        and not more2
        and not more3
        and not more4
    ):
        # colour values separated by ':' or legacy ';'
        n += 3
        c0 = base + 2
        c1 = base + 3
        c2 = base + 4

    var color_type = p_val
    if color_type == 0:
        # implementation defined
        return (Color(COLOR_NONE), 2)
    if color_type == 1:
        # transparent
        return (Color(COLOR_TRANSPARENT), 2)
    if color_type == 2:
        # RGB direct colour
        if plen < 5:
            return (Color(COLOR_NONE), 0)
        if c0 < 0:
            return (Color(COLOR_NONE), 0)
        var r = param_value(params[c0], 0)
        var g = param_value(params[c1], 0)
        var b = param_value(params[c2], 0)
        return (Color(COLOR_RGB, r, g, b), n)
    if color_type == 3:
        # CMY direct colour (unsupported downstream; consume the same count)
        if plen < 5:
            return (Color(COLOR_NONE), 0)
        if c0 < 0:
            return (Color(COLOR_NONE), 0)
        return (Color(COLOR_NONE), n)
    if color_type == 4:
        # CMYK direct colour
        if plen < 6:
            return (Color(COLOR_NONE), 0)
        if c0 < 0:
            return (Color(COLOR_NONE), 0)
        return (Color(COLOR_NONE), n)
    if color_type == 5:
        # indexed colour
        if plen < 3:
            return (Color(COLOR_NONE), 0)
        var indexed_ok = False
        if s_more and p_more and not more2:
            indexed_ok = True
        if not s_more and not p_more and not more2:
            indexed_ok = True
        if not indexed_ok:
            return (Color(COLOR_NONE), 0)
        return (Color(COLOR_INDEXED, param_value(params[base + 2], 0)), 3)
    if color_type == 6:
        # RGBA direct colour
        if plen < 6:
            return (Color(COLOR_NONE), 0)
        if c0 < 0:
            return (Color(COLOR_NONE), 0)
        var r6 = param_value(params[c0], 0)
        var g6 = param_value(params[c1], 0)
        var b6 = param_value(params[c2], 0)
        var a6 = param_value(params[c3], 0)
        return (Color(COLOR_RGBA, r6, g6, b6, a6), n)
    return (Color(COLOR_NONE), 0)


def read_link(buf: List[UInt8], data_start: Int, data_len: Int, var link: Link) -> Link:
    """ReadLink: parse `OSC 8 ; params ; URI` data into the link (TERM-129).

    Only the first two ';' are separators; any later ones belong to the URI.
    """
    var first = -1
    var second = -1
    var i = data_start
    var end = data_start + data_len
    while i < end:
        if Int(buf[i]) == 0x3B:
            if first < 0:
                first = i
            elif second < 0:
                second = i
                break
        i += 1
    if first < 0 or second < 0:
        return link^
    link.params = string_from_bytes(buf, first + 1, second - first - 1)
    link.url = string_from_bytes(buf, second + 1, end - second - 1)
    return link^


struct StyledString(Copyable, Movable):
    """A string that decomposes into styled lines and cells (StyledString)."""

    var text: String
    var wrap: Bool
    var tail: String

    def __init__(out self, text: String = "", wrap: Bool = False, tail: String = ""):
        self.text = text
        self.wrap = wrap
        self.tail = tail

    def height(self) -> Int:
        var count = 1
        var bytes = self.text.bytes()
        for b in bytes:
            if b == 0x0A:
                count += 1
        return count

    def _width_height(self, method: WidthMethod) -> Tuple[Int, Int]:
        var t = WidthTables()
        var lines = self.text.split("\n")
        var h = len(lines)
        var w = 0
        for line in lines:
            var lw = method.string_width_t(t, String(line))
            if lw > w:
                w = lw
        return (w, h)

    def wc_width(self) -> Int:
        """WcWidth: widest line under the wcwidth method (TERM-114)."""
        return self._width_height(WidthMethod(WC_WIDTH))[0]

    def unicode_width(self) -> Int:
        """UnicodeWidth: widest line under the grapheme method (TERM-114)."""
        return self._width_height(WidthMethod(GRAPHEME_WIDTH))[0]

    def bounds(self) -> Rectangle:
        var wh = self._width_height(WidthMethod(GRAPHEME_WIDTH))
        return rect(0, 0, wh[0], wh[1])

    def lines(self, method: WidthMethod) raises -> List[List[Cell]]:
        """Lines: the styled string as (unwrapped, unbounded) cell lines."""
        return build_lines(method, self.text)

    def draw[T: Screen](self, mut scr: T, area: Rectangle) raises:
        """Draw the styled string into a screen area (StyledString.Draw).

        Clears the area first, normalizes CRLF to LF, then prints with
        wrapping (or truncation with the tail when `wrap` is false).
        """
        # Clear the area before drawing.
        var y = area.min.y
        while y < area.max.y:
            var x = area.min.x
            while x < area.max.x:
                scr.set_cell(x, y, Optional[Cell](None))
                x += 1
            y += 1
        var str = self.text.replace("\r\n", "\n")
        var truncate = not self.wrap
        _ = print_string_draw(
            scr,
            scr.width_method(),
            area.min.x,
            area.min.y,
            area,
            str,
            truncate,
            self.tail,
        )


def new_styled_string(text: String) -> StyledString:
    return StyledString(text)


def build_lines(method: WidthMethod, text: String) raises -> List[List[Cell]]:
    """printString with a nil screen: build unwrapped, unbounded lines.

    Empty lines are preserved and carriage returns reset the column
    (TERM-131); combining marks that follow an escape fold into the last
    written cell.
    """
    var t = WidthTables()
    var buf = bytes_of(text)
    var n = len(buf)
    var lines = List[List[Cell]]()

    var style = Style()
    var link = Link()
    var x = 0
    var y = 0
    var last_x = -1
    var last_y = -1
    var pending = List[UInt8]()
    var i = 0

    while i < n:
        var res = decode_seq(t, buf, i, method.kind)
        var seq = res[0].copy()
        var consumed = res[1]

        # ASCII fast path re-decode: a printable byte followed by a UTF-8
        # lead byte may start a multi-rune cluster.
        if (
            consumed == 1
            and seq.kind == SEQ_TEXT
            and Int(buf[i]) > 0x1F
            and Int(buf[i]) < 0x7F
            and i + 1 < n
            and Int(buf[i + 1]) >= 0xC0
        ):
            var clen = _cluster_len(t, buf, i)
            if clen > 1:
                var w = _cluster_width(t, buf, i, clen, method.kind)
                seq.len = clen
                seq.width = w
                consumed = clen

        if seq.width > 0:
            var cell = Cell()
            cell.width = seq.width
            if len(pending) > 0:
                # Pass-through sequences ride in front of the glyph.
                var content = String()
                for b in pending:
                    content += String(chr(Int(b)))
                content += string_from_bytes(buf, i, consumed)
                cell.content = content
                pending = List[UInt8]()
            else:
                cell.content = string_from_bytes(buf, i, consumed)
            cell.style = style.copy()
            cell.link = link.copy()
            while y >= len(lines):
                lines.append(List[Cell]())
            lines[y].append(cell^)
            last_x = len(lines[y]) - 1
            last_y = y
            x += seq.width
        else:
            if seq.kind == SEQ_CSI and seq.cmd == 0x6D:
                style = read_style(seq.params, style.copy())
            elif seq.kind == SEQ_OSC and seq.cmd == 8:
                link = read_link(buf, seq.data_start, len(seq.data), link.copy())
            elif seq.kind == SEQ_CTRL and consumed == 1 and Int(buf[i]) == 0x0A:
                while y >= len(lines):
                    lines.append(List[Cell]())
                y += 1
                x = 0
            elif seq.kind == SEQ_CTRL and consumed == 1 and Int(buf[i]) == 0x0D:
                x = 0
            elif consumed > 0 and Int(buf[i]) >= 0xC0:
                # A zero-width grapheme (combining mark after an escape):
                # fold into the last written cell.
                if last_y >= 0 and last_y < len(lines) and last_x < len(lines[last_y]):
                    var folded = lines[last_y][last_x].copy()
                    folded.content += string_from_bytes(buf, i, consumed)
                    lines[last_y][last_x] = folded
            elif (
                seq.kind == SEQ_STR
                and is_string_introducer(buf, i)
                and has_st_2byte_suffix(buf, i, seq.len)
            ):
                for k in range(seq.len):
                    pending.append(buf[i + k])
        i += consumed

    # Pass-through sequences at the very end fold into the last cell.
    if len(pending) > 0:
        if (
            last_y >= 0
            and last_y < len(lines)
            and last_x >= 0
            and last_x < len(lines[last_y])
        ):
            var folded = lines[last_y][last_x].copy()
            for b in pending:
                folded.content += String(chr(Int(b)))
            lines[last_y][last_x] = folded

    return lines^


def _cluster_len(t: WidthTables, buf: List[UInt8], i: Int) -> Int:
    return next_cluster_len(t, buf, i)


def _cluster_width(
    t: WidthTables, buf: List[UInt8], i: Int, clen: Int, method: Int
) -> Int:
    if method == WC_WIDTH:
        var w = 0
        var pos = i
        var end = i + clen
        while pos < end:
            var dec = decode_rune(buf, pos)
            w += wc_rune_width(t, dec[0])
            pos += dec[1]
        return w
    return cluster_width(t, buf, i, clen, False)


def print_string_draw[
    T: Screen
](
    mut scr: T,
    method: WidthMethod,
    x0: Int,
    y0: Int,
    bounds: Rectangle,
    text: String,
    truncate: Bool,
    tail: String,
) raises -> List[List[Cell]]:
    """printString drawing into a screen: wrapping, truncation, clipping.

    TERM-128..TERM-131 behaviours; see `build_lines` for the line-building
    twin.
    """
    var t = WidthTables()
    var buf = bytes_of(text)
    var n = len(buf)

    var tailc = Cell()
    if truncate and len(tail.bytes()) > 0:
        tailc = new_cell(method, tail)

    var style = Style()
    var link = Link()
    var x = x0
    var y = y0
    var last_x = -1
    var last_y = -1
    var pending = List[UInt8]()
    var i = 0

    while i < n:
        var res = decode_seq(t, buf, i, method.kind)
        var seq = res[0].copy()
        var consumed = res[1]

        if (
            consumed == 1
            and seq.kind == SEQ_TEXT
            and Int(buf[i]) > 0x1F
            and Int(buf[i]) < 0x7F
            and i + 1 < n
            and Int(buf[i + 1]) >= 0xC0
        ):
            var clen = _cluster_len(t, buf, i)
            if clen > 1:
                var w = _cluster_width(t, buf, i, clen, method.kind)
                seq.len = clen
                seq.width = w
                consumed = clen

        if seq.width > 0:
            var cell = Cell()
            cell.width = seq.width
            if len(pending) > 0:
                # Pass-through sequences ride in front of the glyph.
                var content = String()
                for b in pending:
                    content += String(chr(Int(b)))
                content += string_from_bytes(buf, i, consumed)
                cell.content = content
                pending = List[UInt8]()
            else:
                cell.content = string_from_bytes(buf, i, consumed)
            cell.style = style.copy()
            cell.link = link.copy()

            if not truncate and x + cell.width > bounds.max.x and y + 1 < bounds.max.y:
                # Wrap the string to the width of the window.
                x = bounds.min.x
                y += 1

            if pos(x, y).in_rect(bounds):
                if (
                    truncate
                    and tailc.width > 0
                    and x + cell.width > bounds.max.x - tailc.width
                ):
                    var tcell = tailc.copy()
                    tcell.style = style.copy()
                    tcell.link = link.copy()
                    scr.set_cell(x, y, Optional[Cell](tcell^))
                    last_x = x
                    last_y = y
                    x += tailc.width
                else:
                    scr.set_cell(x, y, Optional[Cell](cell^))
                    last_x = x
                    last_y = y
                    x += seq.width
        else:
            if seq.kind == SEQ_CSI and seq.cmd == 0x6D:
                style = read_style(seq.params, style.copy())
            elif seq.kind == SEQ_OSC and seq.cmd == 8:
                link = read_link(buf, seq.data_start, len(seq.data), link.copy())
            elif seq.kind == SEQ_CTRL and consumed == 1 and Int(buf[i]) == 0x0A:
                y += 1
                # Always treat NL as CR-LF (Termios ONLCR).
                x = bounds.min.x
            elif seq.kind == SEQ_CTRL and consumed == 1 and Int(buf[i]) == 0x0D:
                x = bounds.min.x
            elif consumed > 0 and Int(buf[i]) >= 0xC0:
                if last_x >= 0:
                    var prev = scr.cell_at(last_x, last_y)
                    if prev != None:
                        var folded = prev.value().copy()
                        folded.content += string_from_bytes(buf, i, consumed)
                        scr.set_cell(last_x, last_y, Optional[Cell](folded^))
            elif (
                seq.kind == SEQ_STR
                and is_string_introducer(buf, i)
                and has_st_2byte_suffix(buf, i, seq.len)
            ):
                for k in range(seq.len):
                    pending.append(buf[i + k])

        i += consumed

        if y >= bounds.max.y:
            # Reached the bottom of the bounds: stop processing.
            break

    if len(pending) > 0:
        if last_x >= 0:
            var prev = scr.cell_at(last_x, last_y)
            if prev != None:
                var folded = prev[].copy()
                for b in pending:
                    folded.content += String(chr(Int(b)))
                scr.set_cell(last_x, last_y, Optional[Cell](folded^))

    return List[List[Cell]]()


def print_string_draw_bytes[
    T: Screen
](
    mut scr: T,
    method: WidthMethod,
    x0: Int,
    y0: Int,
    bounds: Rectangle,
    buf: List[UInt8],
    truncate: Bool,
    tail: String,
) raises:
    """printString over raw bytes (Go's []byte instantiation).

    Only needed where the input is not valid UTF-8 (Mojo Strings cannot hold
    raw 0x9c); behaviour is otherwise identical to `print_string_draw`.
    """
    var t = WidthTables()
    var n = len(buf)

    var tailc = Cell()
    if truncate and len(tail.bytes()) > 0:
        tailc = new_cell(method, tail)

    var style = Style()
    var link = Link()
    var x = x0
    var y = y0
    var last_x = -1
    var last_y = -1
    var pending = List[UInt8]()
    var i = 0

    while i < n:
        var res = decode_seq(t, buf, i, method.kind)
        var seq = res[0].copy()
        var consumed = res[1]

        if (
            consumed == 1
            and seq.kind == SEQ_TEXT
            and Int(buf[i]) > 0x1F
            and Int(buf[i]) < 0x7F
            and i + 1 < n
            and Int(buf[i + 1]) >= 0xC0
        ):
            var clen = _cluster_len(t, buf, i)
            if clen > 1:
                var w = _cluster_width(t, buf, i, clen, method.kind)
                seq.len = clen
                seq.width = w
                consumed = clen

        if seq.width > 0:
            var cell = Cell()
            cell.width = seq.width
            if len(pending) > 0:
                # Pass-through sequences ride in front of the glyph.
                var content = String()
                for b in pending:
                    content += String(chr(Int(b)))
                content += string_from_bytes(buf, i, consumed)
                cell.content = content
                pending = List[UInt8]()
            else:
                cell.content = string_from_bytes(buf, i, consumed)
            cell.style = style.copy()
            cell.link = link.copy()

            if not truncate and x + cell.width > bounds.max.x and y + 1 < bounds.max.y:
                x = bounds.min.x
                y += 1

            if pos(x, y).in_rect(bounds):
                if (
                    truncate
                    and tailc.width > 0
                    and x + cell.width > bounds.max.x - tailc.width
                ):
                    var tcell = tailc.copy()
                    tcell.style = style.copy()
                    tcell.link = link.copy()
                    scr.set_cell(x, y, Optional[Cell](tcell^))
                    last_x = x
                    last_y = y
                    x += tailc.width
                else:
                    scr.set_cell(x, y, Optional[Cell](cell^))
                    last_x = x
                    last_y = y
                    x += seq.width
        else:
            if seq.kind == SEQ_CSI and seq.cmd == 0x6D:
                style = read_style(seq.params, style.copy())
            elif seq.kind == SEQ_OSC and seq.cmd == 8:
                link = read_link(buf, seq.data_start, len(seq.data), link.copy())
            elif seq.kind == SEQ_CTRL and consumed == 1 and Int(buf[i]) == 0x0A:
                y += 1
                x = bounds.min.x
            elif seq.kind == SEQ_CTRL and consumed == 1 and Int(buf[i]) == 0x0D:
                x = bounds.min.x
            elif consumed > 0 and Int(buf[i]) >= 0xC0:
                if last_x >= 0:
                    var prev = scr.cell_at(last_x, last_y)
                    if prev != None:
                        var folded = prev.value().copy()
                        folded.content += string_from_bytes(buf, i, consumed)
                        scr.set_cell(last_x, last_y, Optional[Cell](folded^))
            elif (
                seq.kind == SEQ_STR
                and is_string_introducer(buf, i)
                and has_st_2byte_suffix(buf, i, seq.len)
            ):
                for k in range(seq.len):
                    pending.append(buf[i + k])

        i += consumed

        if y >= bounds.max.y:
            break

    if len(pending) > 0:
        if last_x >= 0:
            var prev = scr.cell_at(last_x, last_y)
            if prev != None:
                var folded = prev[].copy()
                for b in pending:
                    folded.content += String(chr(Int(b)))
                scr.set_cell(last_x, last_y, Optional[Cell](folded^))
