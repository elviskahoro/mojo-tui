"""tui.term.styled: ANSI string to cells (00 §4.13, task W1.8).

Port of ultraviolet/styled.go @ a45b7c8: `StyledString` carries an ANSI
styled string and `Draw` parses it into a screen buffer — SGR (including
38/48/58 in both `;` and `:` forms) reads into the cell style, OSC 8 reads
into the cell link, terminated APC/DCS/SOS/PM sequences pass through in
front of the next glyph (unterminated ones are dropped, and 0x9c never
counts as ST), combining marks fold into the previous cell, `\\n` advances a
row (ONLCR: also resets the column), `\\r` resets the column, wide cells
wrap when `Wrap` is set and truncate with `Tail` otherwise.

The sequence scanner here is the minimal headless slice the golden tests
pin (single-buffer scanning); the full streaming decoder with escape
timeouts is wave-1 input-decoder work (00 §4.4-§4.9).

Requirement IDs: TERM-128..TERM-131 (00 §4.13); TERM-114 exposes
WcWidth/UnicodeWidth on the styled string.
"""

from std.collections import List, Optional
from std.memory import ArcPointer

from tui.style.color import BasicColor, Color, IndexedColor, RGBAColor
from tui.term.cell import (
    ATTR_BLINK,
    ATTR_BOLD,
    ATTR_CONCEAL,
    ATTR_FAINT,
    ATTR_ITALIC,
    ATTR_RAPID_BLINK,
    ATTR_REVERSE,
    ATTR_STRIKETHROUGH,
    Cell,
    Link,
    Style,
    UNDERLINE_CURLY,
    UNDERLINE_DASHED,
    UNDERLINE_DOUBLE,
    UNDERLINE_DOTTED,
    UNDERLINE_NONE,
    UNDERLINE_SINGLE,
    WIDTH_GRAPHEME,
    WIDTH_WCWIDTH,
    WidthMethod,
    empty_cell,
    new_cell,
)
from tui.term.buffer import Buffer, Rect, RenderBuffer
from tui.term.utf8 import bytes_to_string, string_to_bytes
from tui.term.width import WidthTables, next_cluster_len, string_width, string_width_wc


comptime _ESC = UInt8(0x1B)


# ---------------------------------------------------------------------------
# SGR parameter parsing and style reading (TERM-128)
# ---------------------------------------------------------------------------


@fieldwise_init
struct _Param(Copyable, Movable, ImplicitlyCopyable):
    """One SGR parameter: value plus whether ':' sub-parameters follow."""

    var value: Int
    var has_more: Bool


def _parse_params(text: String) -> List[_Param]:
    var params = List[_Param]()
    var current = 0
    var has_more = False
    var any_digit = False
    var b = List[UInt8]()
    for x in text.bytes():
        b.append(x)
    var i = 0
    while i < len(b):
        var c = b[i]
        if c >= UInt8(ord("0")) and c <= UInt8(ord("9")):
            current = current * 10 + Int(c - UInt8(ord("0")))
            any_digit = True
        elif c == UInt8(ord(":")):
            params.append(_Param(current, True))
            current = 0
            any_digit = False
        elif c == UInt8(ord(";")):
            params.append(_Param(current, has_more))
            current = 0
            any_digit = False
        i += 1
    params.append(_Param(current, has_more))
    # An empty parameter slot ("38::252") reads as value 0.
    var out = List[_Param](capacity=len(params))
    for p in params:
        out.append(_Param(p.value, p.has_more))
    return out^


def read_style(params: List[_Param], mut pen: Style):
    """ReadStyle: SGR parameters into the pen style (TERM-128)."""
    if len(params) == 0:
        pen.fg = Optional[Color](None)
        pen.bg = Optional[Color](None)
        pen.ul_color = Optional[Color](None)
        pen.underline = UNDERLINE_NONE
        pen.attrs = 0
        return
    var i = 0
    while i < len(params):
        var param = params[i].value
        var has_more = params[i].has_more
        if param == 0:
            pen.fg = Optional[Color](None)
            pen.bg = Optional[Color](None)
            pen.ul_color = Optional[Color](None)
            pen.underline = UNDERLINE_NONE
            pen.attrs = 0
        elif param == 1:
            pen.attrs |= ATTR_BOLD
        elif param == 2:
            pen.attrs |= ATTR_FAINT
        elif param == 3:
            pen.attrs |= ATTR_ITALIC
        elif param == 4:
            if has_more and i + 1 < len(params):
                var next_param = params[i + 1].value
                if next_param >= 0 and next_param <= 5:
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
            pen.fg = Optional[Color](Color(BasicColor(UInt8(param - 30))))
        elif param == 38:
            var result = _read_style_color(params, i)
            if result[0] > 0:
                pen.fg = result[1]
                i += result[0] - 1
        elif param == 39:
            pen.fg = Optional[Color](None)
        elif param >= 40 and param <= 47:
            pen.bg = Optional[Color](Color(BasicColor(UInt8(param - 40))))
        elif param == 48:
            var result = _read_style_color(params, i)
            if result[0] > 0:
                pen.bg = result[1]
                i += result[0] - 1
        elif param == 49:
            pen.bg = Optional[Color](None)
        elif param == 58:
            var result = _read_style_color(params, i)
            if result[0] > 0:
                pen.ul_color = result[1]
                i += result[0] - 1
        elif param == 59:
            pen.ul_color = Optional[Color](None)
        elif param >= 90 and param <= 97:
            pen.fg = Optional[Color](Color(BasicColor(UInt8(param - 90 + 8))))
        elif param >= 100 and param <= 107:
            pen.bg = Optional[Color](Color(BasicColor(UInt8(param - 100 + 8))))
        i += 1


def _read_style_color(
    params: List[_Param], start: Int
) -> Tuple[Int, Optional[Color]]:
    """x/ansi ReadStyleColor subset: forms 0, 1, 2 and 5 in ';' and ':'
    variants. Returns (params consumed, colour) — 0 consumed means no
    colour was read (CMY/CMYK/RGBA forms are not produced by our goldens
    and stay unsupported until the input decoder wave)."""
    if len(params) - start < 2:
        return (0, Optional[Color](None))
    var s = params[start]
    var p = params[start + 1]
    var color_type = p.value
    var n = 2

    # Locate the color values following the introducer, mirroring the
    # upstream paramsfn switch (first matching case wins).
    var r = -1
    var g = -1
    var b = -1
    var more = len(params) - start
    if (
        s.has_more
        and p.has_more
        and more > 8
        and params[start + 2].has_more
        and params[start + 3].has_more
        and params[start + 4].has_more
        and params[start + 5].has_more
        and params[start + 6].has_more
        and params[start + 7].has_more
    ):
        n += 7
        r = params[start + 3].value
        g = params[start + 4].value
        b = params[start + 5].value
    elif (
        s.has_more
        and p.has_more
        and more > 7
        and params[start + 2].has_more
        and params[start + 3].has_more
        and params[start + 4].has_more
        and params[start + 5].has_more
        and params[start + 6].has_more
    ):
        n += 6
        r = params[start + 3].value
        g = params[start + 4].value
        b = params[start + 5].value
    elif (
        s.has_more
        and p.has_more
        and more > 6
        and params[start + 2].has_more
        and params[start + 3].has_more
        and params[start + 4].has_more
        and params[start + 5].has_more
    ):
        n += 5
        r = params[start + 3].value
        g = params[start + 4].value
        b = params[start + 5].value
    elif (
        s.has_more
        and p.has_more
        and more > 5
        and params[start + 2].has_more
        and params[start + 3].has_more
        and params[start + 4].has_more
        and not params[start + 5].has_more
    ):
        # 38:2::r:g:b — colorspace id then the values.
        n += 4
        r = params[start + 3].value
        g = params[start + 4].value
        b = params[start + 5].value
    elif (
        s.has_more
        and p.has_more
        and p.value == 2
        and params[start + 2].has_more
        and params[start + 3].has_more
        and not params[start + 4].has_more
    ):
        # 38:2:r:g:b
        n += 3
        r = params[start + 2].value
        g = params[start + 3].value
        b = params[start + 4].value
    elif (
        not s.has_more
        and not p.has_more
        and p.value == 2
        and more > 4
        and not params[start + 2].has_more
        and not params[start + 3].has_more
        and not params[start + 4].has_more
    ):
        # 38;2;r;g;b
        n += 3
        r = params[start + 2].value
        g = params[start + 3].value
        b = params[start + 4].value

    if color_type == 0:
        return (2, Optional[Color](None))
    if color_type == 1:
        # Transparent.
        return (2, Optional[Color](Color(RGBAColor(0, 0, 0, 0))))
    if color_type == 2:
        if more < 5:
            return (0, Optional[Color](None))
        if r == -1 or g == -1 or b == -1:
            return (0, Optional[Color](None))
        return (
            n,
            Optional[Color](
                Color(RGBAColor(UInt8(r), UInt8(g), UInt8(b), 0xFF))
            ),
        )
    if color_type == 5:
        if more < 3:
            return (0, Optional[Color](None))
        if s.has_more and p.has_more and not params[start + 2].has_more:
            pass
        elif not s.has_more and not p.has_more and not params[start + 2].has_more:
            pass
        else:
            return (0, Optional[Color](None))
        return (
            3,
            Optional[Color](
                Color(IndexedColor(UInt8(params[start + 2].value)))
            ),
        )
    return (0, Optional[Color](None))


def read_link(data: String, mut link: Link):
    """ReadLink: OSC 8 ; params ; url (TERM-129: the URL may contain ';')."""
    var parts = List[String]()
    var current = String()
    var count = 0
    for cp in data.codepoints():
        if cp == Codepoint(unsafe_unchecked_codepoint=UInt32(59)) and count < 2:
            parts.append(current^)
            current = String()
            count += 1
        else:
            current += String(cp)
    parts.append(current^)
    if len(parts) != 3:
        return
    link.params = parts[1]
    link.url = parts[2]


# ---------------------------------------------------------------------------
# Sequence scanner
# ---------------------------------------------------------------------------


@fieldwise_init
struct _Seq(Copyable, Movable):
    """One decoded sequence: its bytes, kind and width.

    Kind: 0 printable (width > 0), 1 SGR (CSI m), 2 OSC 8, 3 newline,
    4 carriage return, 5 zero-width text (combining mark), 6 pass-through
    (terminated string sequence), 7 other/ignored.
    """

    var text: String
    var kind: Int
    var width: Int
    var params: List[_Param]
    var data: String


def _scan(buf: List[UInt8], pos: Int, method: WidthMethod, tables: WidthTables) raises -> _Seq:
    """Decode one sequence at pos (the minimal headless scanner)."""
    var n = len(buf)
    if pos >= n:
        return _Seq(String(), 7, 0, List[_Param](), String())
    var c = buf[pos]
    if c == _ESC:
        if pos + 1 >= n:
            return _Seq("\x1b", 7, 0, List[_Param](), String())
        var n1 = buf[pos + 1]
        if n1 == UInt8(ord("[")):
            # CSI: params until a final byte in 0x40..0x7E.
            var i = pos + 2
            var param_start = i
            while i < n:
                var f = buf[i]
                if f >= 0x40 and f <= 0x7E:
                    var param_text = _slice(buf, param_start, i)
                    var final = String(Codepoint(unsafe_unchecked_codepoint=UInt32(f)))
                    if f == UInt8(ord("m")):
                        return _Seq(
                            _slice(buf, pos, i + 1),
                            1,
                            0,
                            _parse_params(param_text),
                            String(),
                        )
                    return _Seq(
                        _slice(buf, pos, i + 1), 7, 0, List[_Param](), String()
                    )
                i += 1
            # Unterminated CSI: ignored, covers the rest.
            return _Seq(_slice(buf, pos, n), 7, 0, List[_Param](), String())
        if n1 == UInt8(ord("]")):
            # OSC: until BEL or ESC \ (ST). The payload (including the
            # leading "8;") is handed to ReadLink whole.
            var i = pos + 2
            while i < n:
                var terminator = 1
                if buf[i] == 0x07:
                    terminator = 1
                elif buf[i] == _ESC and i + 1 < n and buf[i + 1] == UInt8(ord("\\")):
                    terminator = 2
                else:
                    i += 1
                    continue
                var data = _slice(buf, pos + 2, i)
                var is_link = (
                    data.byte_length() > 1
                    and data[byte=0] == "8"
                    and data[byte=1] == ";"
                )
                if is_link:
                    return _Seq(
                        _slice(buf, pos, i + terminator),
                        2,
                        0,
                        List[_Param](),
                        data,
                    )
                return _Seq(
                    _slice(buf, pos, i + terminator),
                    7,
                    0,
                    List[_Param](),
                    String(),
                )
            return _Seq(_slice(buf, pos, n), 7, 0, List[_Param](), String())
        if (
            n1 == UInt8(ord("P"))
            or n1 == UInt8(ord("X"))
            or n1 == UInt8(ord("^"))
            or n1 == UInt8(ord("_"))
        ):
            # DCS/SOS/PM/APC: the parser terminates at ST (ESC \ or the C1
            # 0x9c) and at end of input; only the two-byte ST passes through
            # (TERM-130), 0x9c and unterminated strings are dropped.
            var i = pos + 2
            while i < n:
                if buf[i] == _ESC and i + 1 < n and buf[i + 1] == UInt8(ord("\\")):
                    return _Seq(
                        _slice(buf, pos, i + 2), 6, 0, List[_Param](), String()
                    )
                if buf[i] == 0x9C:
                    # Parser stops at the C1 ST; passThrough rejects it.
                    return _Seq(
                        _slice(buf, pos, i + 1),
                        7,
                        0,
                        List[_Param](),
                        String(),
                    )
                i += 1
            # Unterminated: dropped (TERM-130).
            return _Seq(_slice(buf, pos, n), 7, 0, List[_Param](), String())
        # Two-character escape: ignored.
        return _Seq(
            _slice(buf, pos, pos + 2), 7, 0, List[_Param](), String()
        )
    if c == 0x0A:
        return _Seq("\n", 3, 0, List[_Param](), String())
    if c == 0x0D:
        return _Seq("\r", 4, 0, List[_Param](), String())
    if c < 0x20 or c == 0x7F:
        # Other C0/DEL: ignored.
        return _Seq(
            String(Codepoint(unsafe_unchecked_codepoint=UInt32(c))),
            7,
            0,
            List[_Param](),
            String(),
        )
    if c >= 0x80 and c < 0xC0:
        # Stray continuation byte: ignore one byte.
        return _Seq(
            String(Codepoint(unsafe_unchecked_codepoint=UInt32(c))),
            7,
            0,
            List[_Param](),
            String(),
        )
    # Printable: one grapheme cluster (ASCII fast path included).
    var cluster_len = next_cluster_len(tables, buf, pos)
    var cluster = _slice(buf, pos, pos + cluster_len)
    var width = 0
    if method.grapheme:
        width = string_width(tables, cluster)
    else:
        width = string_width_wc(tables, cluster)
    if width > 0:
        return _Seq(cluster, 0, width, List[_Param](), String())
    # Zero-width cluster: combining-mark text (folded into the last cell).
    return _Seq(cluster, 5, 0, List[_Param](), String())


def _slice(buf: List[UInt8], start: Int, end: Int) raises -> String:
    """Raw byte range as a String (byte-exact, UTF-8 passthrough)."""
    var out = List[UInt8](capacity=end - start)
    var i = start
    while i < end:
        out.append(buf[i])
        i += 1
    return bytes_to_string(out)


# ---------------------------------------------------------------------------
# StyledString (TERM-128..TERM-131)
# ---------------------------------------------------------------------------


struct StyledString(Copyable, Movable):
    """An ANSI styled string drawn into screens and measured."""

    var text: String
    var wrap: Bool
    var tail: String

    def __init__(out self, text: String):
        self.text = text
        self.wrap = False
        self.tail = String()

    def __init__(out self, text: String, wrap: Bool, tail: String):
        self.text = text
        self.wrap = wrap
        self.tail = tail

    def height(self) -> Int:
        var count = 1
        for cp in self.text.codepoints():
            if cp == Codepoint(unsafe_unchecked_codepoint=UInt32(10)):
                count += 1
        return count

    def _width_height(
        self, tables: WidthTables, method: WidthMethod
    ) raises -> Tuple[Int, Int]:
        var lines = List[String]()
        var current = String()
        for cp in self.text.codepoints():
            if cp == Codepoint(unsafe_unchecked_codepoint=UInt32(10)):
                lines.append(current^)
                current = String()
            else:
                current += String(cp)
        lines.append(current^)
        var w = 0
        for line in lines:
            var lw = 0
            if method.grapheme:
                lw = string_width(tables, line)
            else:
                lw = string_width_wc(tables, line)
            if lw > w:
                w = lw
        return (w, len(lines))

    def unicode_width(self, tables: WidthTables) raises -> Int:
        """TERM-114: widest line under the grapheme method."""
        return self._width_height(tables, WIDTH_GRAPHEME)[0]

    def wc_width(self, tables: WidthTables) raises -> Int:
        """TERM-114: widest line under the wcwidth method."""
        return self._width_height(tables, WIDTH_WCWIDTH)[0]

    def bounds_(self, tables: WidthTables) raises -> Rect:
        var wh = self._width_height(tables, WIDTH_GRAPHEME)
        return Rect(0, 0, wh[0], wh[1])

    def lines_(self, tables: WidthTables, method: WidthMethod) raises -> List[Cell]:
        """Decompose into cells, unwrapped and ignoring bounds."""
        var cells = List[Cell]()
        var buf = _bytes_of(self.text)
        var pen = Style()
        var link = Link()
        var pending = String()
        var pos = 0
        var last = -1
        while pos < len(buf):
            var seq = _scan(buf, pos, method, tables)
            pos += seq.text.byte_length()
            if seq.kind == 0:
                var cell = Cell(seq.text, pen, link, seq.width)
                if pending.byte_length() > 0:
                    cell.content = pending + cell.content
                    pending = String()
                cells.append(cell)
                last = len(cells) - 1
            elif seq.kind == 1:
                read_style(seq.params, pen)
            elif seq.kind == 2:
                read_link(seq.data, link)
            elif seq.kind == 3:
                # A newline ends the current line in the flat list; callers
                # split on it (Draw handles rows below).
                cells.append(Cell("\n", Style(), Link(), 0))
            elif seq.kind == 4:
                pass
            elif seq.kind == 5:
                if last >= 0:
                    var folded = cells[last]
                    folded.content += seq.text
                    cells[last] = folded
            elif seq.kind == 6:
                pending += seq.text
        if pending.byte_length() > 0 and last >= 0:
            var folded = cells[last]
            folded.content += pending
            cells[last] = folded
        return cells^

    def draw(
        mut self,
        mut scr: RenderBufferLike,
        area: Rect,
        tables: WidthTables,
        method: WidthMethod,
    ) raises:
        """TERM-128/TERM-131: parse into the screen inside `area`.

        The area is cleared first; newlines advance a row and reset the
        column (ONLCR), a carriage return only resets the column; content
        outside the area is clipped; wide cells wrap when `wrap` is set,
        otherwise the text truncates and `tail` is appended.

        Note: unlike upstream, this path does not feed the RenderBuffer's
        touch tracking; that wiring lands with the renderer (W1.9/W1.11).
        """
        var y = area.min_y
        while y < area.max_y:
            var x = area.min_x
            while x < area.max_x:
                scr.buf.buf[].set_cell(x, y, Optional[Cell](None))
                x += 1
            y += 1
        self._print_string(scr.buf.buf, area, tables, method)

    def draw_into(
        mut self,
        buf: ArcPointer[Buffer],
        area: Rect,
        tables: WidthTables,
        method: WidthMethod,
    ) raises:
        """Draw into a plain Buffer (e.g. a Window's buffer)."""
        var y = area.min_y
        while y < area.max_y:
            var x = area.min_x
            while x < area.max_x:
                buf[].set_cell(x, y, Optional[Cell](None))
                x += 1
            y += 1
        self._print_string(buf, area, tables, method)

    def _print_string(
        mut self,
        buf: ArcPointer[Buffer],
        area: Rect,
        tables: WidthTables,
        method: WidthMethod,
    ) raises:
        # Normalize CRLF to LF.
        var raw = _bytes_of(self.text)
        var data = List[UInt8](capacity=len(raw))
        var i = 0
        while i < len(raw):
            if raw[i] == 0x0D and i + 1 < len(raw) and raw[i + 1] == 0x0A:
                i += 2
                data.append(UInt8(10))
            else:
                data.append(raw[i])
                i += 1
        var truncate = not self.wrap
        var tailc = Cell()
        if truncate and self.tail.byte_length() > 0:
            tailc = new_cell(method, tables, self.tail)

        var pen = Style()
        var link = Link()
        var pending = String()
        var x = area.min_x
        var yy = area.min_y
        var last_x = -1
        var last_y = -1
        var pos = 0
        while pos < len(data):
            var seq = _scan(data, pos, method, tables)
            pos += seq.text.byte_length()
            if seq.kind == 0:
                var cell = Cell(seq.text, pen, link, seq.width)
                if pending.byte_length() > 0:
                    cell.content = pending + cell.content
                    pending = String()
                if (
                    not truncate
                    and x + cell.width > area.max_x
                    and yy + 1 < area.max_y
                ):
                    # Wrap to the next line.
                    x = area.min_x
                    yy += 1
                if (
                    x >= area.min_x
                    and x < area.max_x
                    and yy >= area.min_y
                    and yy < area.max_y
                ):
                    if (
                        truncate
                        and tailc.width > 0
                        and x + cell.width > area.max_x - tailc.width
                    ):
                        # Truncate the string and append the tail.
                        var t = tailc
                        t.style = pen
                        t.link = link
                        buf[].set_cell(x, yy, Optional[Cell](t))
                        last_x = x
                        last_y = yy
                        x += tailc.width
                    else:
                        buf[].set_cell(x, yy, Optional[Cell](cell))
                        last_x = x
                        last_y = yy
                        x += cell.width
            elif seq.kind == 1:
                read_style(seq.params, pen)
            elif seq.kind == 2:
                read_link(seq.data, link)
            elif seq.kind == 3:
                yy += 1
                x = area.min_x
            elif seq.kind == 4:
                x = area.min_x
            elif seq.kind == 5:
                # A combining mark separated from its base by an escape
                # folds into the last cell written (TERM-131).
                if last_x >= 0:
                    var prev = buf[].cell_at(last_x, last_y)
                    if prev != None:
                        var folded = prev.value()
                        folded.content += seq.text
                        buf[].set_cell(last_x, last_y, Optional[Cell](folded))
            elif seq.kind == 6:
                pending += seq.text
            if yy >= area.max_y:
                break
        # Pass-through sequences with no following glyph fold into the last
        # cell written (TERM-130).
        if pending.byte_length() > 0 and last_x >= 0:
            var prev = buf[].cell_at(last_x, last_y)
            if prev != None:
                var folded = prev.value()
                folded.content += pending
                buf[].set_cell(last_x, last_y, Optional[Cell](folded))


def _bytes_of(s: String) -> List[UInt8]:  # string_to_bytes alias
    var out = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        out.append(b)
    return out^


# ---------------------------------------------------------------------------
# Draw target (ScreenBuffer shape: RenderBuffer plus width method)
# ---------------------------------------------------------------------------


struct RenderBufferLike(Copyable, Movable):
    """The Draw target: a RenderBuffer plus its width method."""

    var buf: RenderBuffer
    var method: WidthMethod

    def __init__(out self, width: Int, height: Int, method: WidthMethod):
        self.buf = RenderBuffer(width, height)
        self.method = method

    def set_cell(mut self, x: Int, y: Int, c: Optional[Cell]):
        self.buf.set_cell(x, y, c)

    def cell_at(self, x: Int, y: Int) -> Optional[Cell]:
        return self.buf.cell_at(x, y)
