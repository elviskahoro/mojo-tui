"""tui.gocompat.csv: Go `encoding/csv` Reader.Read and Writer.Write with
default settings (FLG-273; used by the slice/map value kinds).

Pinned byte for byte by tests/goldens/pflag/gocompat/csv.json (39 read
rows, each observing the first and second `Read`, and 22 write rows).
The reader mirrors Go's `readRecord`: empty lines are skipped, `\\r\\n`
normalizes to `\\n`, a bare `\\r` before EOF is dropped, quoted fields may
span lines (the embedded newline stays in the field), and the error
text carries Go's line/column arithmetic (including the
"record on line N; parse error on line M, column C" form for multiline
errors and "record on line N: wrong number of fields" once the first
record fixes the field count). On a parse error the partial record is
returned alongside the error, exactly as Go does.
"""

from std.collections import List

from tui.gocompat.quote import utf8_decode, utf8_seq_len


@fieldwise_init
struct CSVReader(Copyable, Movable):
    """A `csv.Reader` over an in-memory string (default settings)."""

    var _src: String
    var _pos: Int  # byte offset of the next unread line
    var _num_line: Int  # lines consumed so far (readLine increments)
    var _fields_per_record: Int  # 0 = set by the first record

    def __init__(out self, src: String):
        self._src = src
        self._pos = 0
        self._num_line = 0
        self._fields_per_record = 0


def _read_line(mut self: CSVReader) -> Tuple[String, String]:
    """Go `Reader.readLine`: (line incl. trailing \\n, err).

    `\\r\\n` normalizes to `\\n`; a final line without a newline is
    returned with err "" (EOF is swallowed when data is present) and a
    trailing `\\r` before EOF is dropped; err "EOF" only when nothing is
    left.
    """
    var n = self._src.byte_length()
    if self._pos >= n:
        self._num_line += 1
        return Tuple(String(), "EOF")
    var i = self._pos
    while i < n:
        if Int(self._src.unsafe_ptr()[unsafe_offset=i]) == 0x0A:
            i += 1
            break
        i += 1
    var line = String(self._src[byte = self._pos : i])
    if i >= n:
        # final line without a newline: drop a trailing \r
        if (
            line.byte_length() > 0
            and Int(line.unsafe_ptr()[unsafe_offset=line.byte_length() - 1]) == 0x0D
        ):
            var ltmp = String(line[byte = 0 : line.byte_length() - 1])
            line = ltmp^
    else:
        # normalize \r\n to \n
        if (
            line.byte_length() >= 2
            and Int(line.unsafe_ptr()[unsafe_offset=line.byte_length() - 2]) == 0x0D
            and Int(line.unsafe_ptr()[unsafe_offset=line.byte_length() - 1]) == 0x0A
        ):
            line = String(line[byte = 0 : line.byte_length() - 2]) + "\n"
    self._pos = i
    self._num_line += 1
    return Tuple(line, "")


def _length_nl(b: String) -> Int:
    if (
        b.byte_length() > 0
        and Int(b.unsafe_ptr()[unsafe_offset=b.byte_length() - 1]) == 0x0A
    ):
        return 1
    return 0


def _is_empty_line(line: String) -> Bool:
    return line.byte_length() == _length_nl(line)


def _index_byte(s: String, b: Int, from_index: Int) -> Int:
    """First index >= from_index of byte `b`, or -1."""
    var i = from_index
    var n = s.byte_length()
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == b:
            return i
        i += 1
    return -1


def _parse_err(start_line: Int, line: Int, column: Int, what: String) -> String:
    if what == "wrong number of fields":
        return "record on line " + String(line) + ": " + what
    if start_line != line:
        return (
            "record on line "
            + String(start_line)
            + "; parse error on line "
            + String(line)
            + ", column "
            + String(column)
            + ": "
            + what
        )
    return (
        "parse error on line "
        + String(line)
        + ", column "
        + String(column)
        + ": "
        + what
    )


def csv_read(mut self: CSVReader) raises -> Tuple[List[String], String]:
    """Go `Reader.Read`: (record, error text; "" means ok, "EOF" at end)."""
    var line: String
    var err_read: String
    var rec_line: Int
    # skip empty lines (Go's read-line loop)
    while True:
        var pair = _read_line(self)
        line = pair[0]
        err_read = pair[1]
        rec_line = self._num_line
        if err_read != "":
            break
        if _is_empty_line(line):
            continue
        break
    if err_read == "EOF":
        return Tuple(List[String](), "EOF")
    var fields = List[String]()
    var buffer = String()
    var err = ""
    # 1-based column of the next unread byte within the current line
    var pos_line = rec_line
    var pos_col: Int = 1
    var li: Int = 0  # index into `line` of the next unread byte
    # outer loop == Go's parseField loop; -1 breaks everything,
    # 0 continues the outer loop, 1 ends the record successfully —
    # the loop must exit on both 1 and -1, so it runs only while 0.
    var action = 0
    while action == 0:
        if li >= line.byte_length() or Int(line.unsafe_ptr()[unsafe_offset=li]) != 0x22:
            # non-quoted field
            var comma_at = _index_byte(line, 0x2C, li)
            var field_end: Int
            if comma_at >= 0:
                field_end = comma_at
            else:
                field_end = line.byte_length() - _length_nl(line)
            var field = String(line[byte=li:field_end])
            var quote_at = _index_byte(field, 0x22, 0)
            if quote_at >= 0:
                err = _parse_err(
                    rec_line,
                    pos_line,
                    pos_col + quote_at,
                    'bare " in non-quoted-field',
                )
                action = -1
                continue
            buffer += field
            fields.append(buffer)
            buffer = String()
            if comma_at >= 0:
                pos_col += (comma_at - li) + 1
                li = comma_at + 1
                action = 0  # continue parseField
                continue
            action = 1  # end of record
            continue
        # quoted field
        li += 1
        pos_col += 1
        # inner loop == Go's quoted-field scan
        var inner = 0  # 0 continue inner, 1 field done -> more, 2 record done, -1 error
        while inner == 0:
            var q = _index_byte(line, 0x22, li)
            if q >= 0:
                buffer += String(line[byte=li:q])
                pos_col += (q - li) + 1
                li = q + 1
                var nxt = -1
                if li < line.byte_length():
                    nxt = Int(line.unsafe_ptr()[unsafe_offset=li])
                if nxt == 0x22:
                    # "" sequence: literal quote
                    buffer += '"'
                    li += 1
                    pos_col += 1
                    inner = 0
                    continue
                if nxt == 0x2C:
                    # ", sequence: end of field, more fields follow
                    li += 1
                    pos_col += 1
                    fields.append(buffer)
                    buffer = String()
                    inner = 1
                    continue
                if li >= line.byte_length() or (
                    line.byte_length() - li == 1
                    and Int(line.unsafe_ptr()[unsafe_offset=li]) == 0x0A
                ):
                    # end of line: end of record
                    fields.append(buffer)
                    buffer = String()
                    inner = 2
                    continue
                # invalid non-escaped quote (extraneous)
                err = _parse_err(
                    rec_line,
                    pos_line,
                    pos_col - 1,
                    'extraneous or missing " in quoted-field',
                )
                inner = -1
                continue
            if li < line.byte_length():
                # no quote in the rest of the line: copy it, read the next
                var rest = String(line[byte = li : line.byte_length()])
                buffer += rest
                if err_read != "":
                    inner = -1
                    continue
                pos_col += rest.byte_length()
                var pair = _read_line(self)
                if pair[1] == "EOF":
                    # Abrupt end of file inside a quoted field (Go's
                    # ErrQuote): the error names the line the data ended
                    # on (pos_line, before this EOF read) and the column
                    # one past its last byte — not the phantom next line.
                    err = _parse_err(
                        rec_line,
                        pos_line,
                        pos_col,
                        'extraneous or missing " in quoted-field',
                    )
                    inner = -1
                    continue
                line = pair[0]
                err_read = pair[1]
                pos_line = self._num_line
                li = 0
                if line.byte_length() > 0:
                    pos_col = 1
                inner = 0
                continue
            # rest empty: abrupt EOF inside a quoted field
            err = _parse_err(
                rec_line,
                pos_line,
                pos_col,
                'extraneous or missing " in quoted-field',
            )
            inner = -1
        if inner == -1:
            action = -1
        elif inner == 1:
            action = 0
        else:
            action = 1
    if err == "" and len(fields) > 0:
        # field count check (Go sets the expectation from record 1)
        if self._fields_per_record > 0:
            if len(fields) != self._fields_per_record:
                err = _parse_err(rec_line, rec_line, 1, "wrong number of fields")
        elif self._fields_per_record == 0:
            self._fields_per_record = len(fields)
    return Tuple(fields^, err)


# ---------------------------------------------------------------------------
# Writer
# ---------------------------------------------------------------------------


def _go_is_space(r: Int) -> Bool:
    """Go `unicode.IsSpace`: the fixed set plus Unicode White_Space."""
    if (
        r == 0x09
        or r == 0x0A
        or r == 0x0B
        or r == 0x0C
        or r == 0x0D
        or r == 0x20
        or r == 0x85
        or r == 0xA0
    ):
        return True
    if r >= 0x2000 and r <= 0x200A:
        return True
    if (
        r == 0x1680
        or r == 0x2028
        or r == 0x2029
        or r == 0x202F
        or r == 0x205F
        or r == 0x3000
    ):
        return True
    return False


def _field_needs_quotes(field: String) -> Bool:
    """Go `Writer.fieldNeedsQuotes` (default comma)."""
    if field == "":
        return False
    if field == "\\.":
        return True
    var i: Int = 0
    var n = field.byte_length()
    while i < n:
        var b = Int(field.unsafe_ptr()[unsafe_offset=i])
        if b == 0x22 or b == 0x2C or b == 0x0D or b == 0x0A:
            return True
        i += 1
    # leading Unicode space?
    if n > 0:
        var r = utf8_decode(field, 0)
        if r >= 0:
            if utf8_seq_len(field, 0) == 1:
                if _go_is_space(r):
                    return True
            else:
                if _go_is_space(r):
                    return True
    return False


def csv_write_record(fields: List[String]) -> String:
    """Go `Writer.Write` + `Flush` for one record (default settings)."""
    var out = String()
    for i in range(len(fields)):
        if i > 0:
            out += ","
        var f = fields[i]
        if _field_needs_quotes(f):
            var quoted = String('"')
            var j: Int = 0
            var flen = f.byte_length()
            while j < flen:
                var b = Int(f.unsafe_ptr()[unsafe_offset=j])
                if b == 0x22:
                    quoted += '""'
                else:
                    # copy whole UTF-8 sequences: `chr(byte)` re-encodes a
                    # raw byte >= 0x80 as a 2-byte rune (the WIP CSV
                    # golden for a NBSP-leading field caught exactly that)
                    var seq = utf8_seq_len(f, j)
                    if seq > 1:
                        quoted += String(f[byte = j : j + seq])
                        j += seq - 1
                    elif seq == 1:
                        quoted += chr(b)
                    else:
                        # invalid UTF-8 lead byte: best effort, pass through
                        quoted += chr(b)
                j += 1
            quoted += '"'
            out += quoted
        else:
            out += f
    out += "\n"
    return out
