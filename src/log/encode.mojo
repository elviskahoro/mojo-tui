"""tui.log.encode: quoting and escaping for the three formatters.

Text: LOG-077 .. LOG-081. JSON: LOG-102. logfmt: LOG-122 (go-logfmt rules).
Strings are treated as raw bytes decoded Go-style, so invalid UTF-8 is
reported as U+FFFD of width 1.
"""

from tui.gocompat import is_go_printable, utf8_decode, utf8_encode, utf8_seq_len

comptime _HEX = "0123456789abcdef"


def _byte(s: String, i: Int) -> Int:
    return Int(s.unsafe_ptr()[unsafe_offset=i])


def decode_rune(s: String, i: Int) -> Tuple[Int, Int]:
    """(rune, width); invalid input yields (0xFFFD, 1) like Go."""
    var w = utf8_seq_len(s, i)
    if w == 0:
        return Tuple(0xFFFD, 1)
    return Tuple(utf8_decode(s, i), w)


def go_is_space(r: Int) -> Bool:
    """Go `unicode.IsSpace`."""
    if r == 0x20 or (r >= 0x09 and r <= 0x0D) or r == 0x85 or r == 0xA0:
        return True
    if r < 0x100:
        return False
    return (
        r == 0x1680
        or (r >= 0x2000 and r <= 0x200A)
        or r == 0x2028
        or r == 0x2029
        or r == 0x202F
        or r == 0x205F
        or r == 0x3000
    )


def _hex(v: Int, digits: Int) -> String:
    var out = String()
    var sh = (digits - 1) * 4
    while sh >= 0:
        out += chr(Int(_HEX.unsafe_ptr()[unsafe_offset=(v >> sh) & 0xF]))
        sh -= 4
    return out


def needs_quoting(s: String) -> Bool:
    """LOG-078 (text formatter)."""
    var i = 0
    var n = s.byte_length()
    while i < n:
        var b = _byte(s, i)
        if b < 0x80:
            if b == 0x22 or b == 0x3D or go_is_space(b) or not is_go_printable(b):
                return True
            i += 1
            continue
        var rw = decode_rune(s, i)
        var r = rw[0]
        if utf8_seq_len(s, i) == 0 or go_is_space(r) or not is_go_printable(r):
            return True
        i += rw[1]
    return False


def escape_text(s: String, escape_quotes: Bool) -> String:
    """LOG-080/081."""
    var dirty = False
    var i = 0
    var n = s.byte_length()
    while i < n:
        var rw = decode_rune(s, i)
        var r = rw[0]
        if (r == 0x22 and escape_quotes) or not is_go_printable(r):
            dirty = True
            break
        i += rw[1]
    if not dirty:
        return s
    var out = String()
    i = 0
    while i < n:
        var w = utf8_seq_len(s, i)
        var r: Int
        if w == 0:
            out += utf8_encode(0xFFFD)
            i += 1
            continue
        r = utf8_decode(s, i)
        if r == 0x22 and escape_quotes:
            out += '\\"'
        elif is_go_printable(r):
            out += String(s[byte = i : i + w])
        elif r == 7:
            out += "\\a"
        elif r == 8:
            out += "\\b"
        elif r == 12:
            out += "\\f"
        elif r == 10:
            out += "\\n"
        elif r == 13:
            out += "\\r"
        elif r == 9:
            out += "\\t"
        elif r == 11:
            out += "\\v"
        elif r < 0x20:
            out += "\\x" + _hex(r, 2)
        elif r < 0x10000:
            out += "\\u" + _hex(r, 4)
        else:
            out += "\\U" + _hex(r, 8)
        i += w
    return out


def json_string(s: String) -> String:
    """Go `encoding/json` string, HTML escaping off (LOG-102)."""
    var out = String('"')
    var i = 0
    var n = s.byte_length()
    while i < n:
        var w = utf8_seq_len(s, i)
        if w == 0:
            out += utf8_encode(0xFFFD)
            i += 1
            continue
        var r = utf8_decode(s, i)
        if r == 0x22:
            out += '\\"'
        elif r == 0x5C:
            out += "\\\\"
        elif r == 10:
            out += "\\n"
        elif r == 13:
            out += "\\r"
        elif r == 9:
            out += "\\t"
        elif r == 8:
            out += "\\b"
        elif r == 12:
            out += "\\f"
        elif r < 0x20:
            out += "\\u" + _hex(r, 4)
        elif r == 0x2028 or r == 0x2029:
            out += "\\u" + _hex(r, 4)
        else:
            out += String(s[byte = i : i + w])
        i += w
    out += '"'
    return out


def logfmt_needs_quoting(s: String) -> Bool:
    """go-logfmt value rule: <= ' ', '=', '"', DEL, U+FFFD / invalid."""
    var i = 0
    var n = s.byte_length()
    while i < n:
        var w = utf8_seq_len(s, i)
        if w == 0:
            return True
        var r = utf8_decode(s, i)
        if r <= 0x20 or r == 0x3D or r == 0x22 or r == 0x7F or r == 0xFFFD:
            return True
        i += w
    return False


def logfmt_quote(s: String) -> String:
    """go-logfmt quoted string (JSON-style escapes)."""
    var out = String('"')
    var i = 0
    var n = s.byte_length()
    while i < n:
        var w = utf8_seq_len(s, i)
        if w == 0:
            out += "\\ufffd"
            i += 1
            continue
        var r = utf8_decode(s, i)
        if r == 0x22:
            out += '\\"'
        elif r == 0x5C:
            out += "\\\\"
        elif r == 10:
            out += "\\n"
        elif r == 13:
            out += "\\r"
        elif r == 9:
            out += "\\t"
        elif r < 0x20 or r == 0x7F:
            out += "\\u" + _hex(r, 4)
        elif r == 0xFFFD:
            out += "\\ufffd"
        else:
            out += String(s[byte = i : i + w])
        i += w
    out += '"'
    return out


def logfmt_value(s: String) -> String:
    if s == "":
        return ""
    if logfmt_needs_quoting(s):
        return logfmt_quote(s)
    return s


def logfmt_key(s: String) -> String:
    """go-logfmt key rule: space, control, '=', '"' and invalid runes are
    stripped; an empty result means the pair is omitted (LOG-125/126)."""
    var out = String()
    var i = 0
    var n = s.byte_length()
    while i < n:
        var w = utf8_seq_len(s, i)
        if w == 0:
            i += 1
            continue
        var r = utf8_decode(s, i)
        if not (r <= 0x20 or r == 0x3D or r == 0x22 or r == 0xFFFD):
            out += String(s[byte = i : i + w])
        i += w
    return out


def drop_invalid_bytes(s: String) -> String:
    """Drop bytes that can never occur in UTF-8 (0xC0, 0xC1, 0xF5..0xFF) and
    stray continuation bytes, which Go's ANSI stripper discards on the way
    out of a no-colour writer (observed in the quote_invalid_utf8 golden)."""
    var out = List[UInt8]()
    var i = 0
    var n = s.byte_length()
    var dirty = False
    while i < n:
        var w = utf8_seq_len(s, i)
        if w == 0:
            var b = _byte(s, i)
            if b == 0xC0 or b == 0xC1 or b >= 0xF5 or (b >= 0x80 and b <= 0xBF):
                dirty = True
                i += 1
                continue
            out.append(UInt8(b))
            i += 1
            continue
        for k in range(w):
            out.append(UInt8(_byte(s, i + k)))
        i += w
    if not dirty:
        return s
    return String(unsafe_from_utf8=Span(out))
