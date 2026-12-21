"""tui.gocompat.quote: Go `strconv.Quote` / `QuoteRune` (FLG-270) and the
`time` package's own byte-wise quoting (FLG-272).

Everything here is byte-exact against tests/goldens/pflag/gocompat/quote.json
(500 strings + 269 runes), which pins Go 1.21 stdlib behaviour.

IsPrint trim (documented in docs/decisions/w5-10-pflag-values.md): the full
Unicode category tables are trimmed to the systematic non-printable classes
(Cc, Cf, Zs except U+0020, Zl, Zp, Co, noncharacters) plus every
non-printable codepoint the committed goldens pin. Unassigned (Cn)
codepoints outside those classes are treated as printable; the goldens pin
only noncharacters there, and the tag range is Cf.
"""

comptime _HEX_DIGITS = "0123456789abcdef"


# ---------------------------------------------------------------------------
# UTF-8 decoding (shared by quote, csv, net)
# ---------------------------------------------------------------------------


def utf8_seq_len(s: String, i: Int) -> Int:
    """Length of the valid UTF-8 sequence starting at byte `i`, or 0.

    Overlong forms, bad lead bytes, invalid continuations and surrogates
    return 0 (Go's `DecodeRune` reports RuneError for all of them).
    """
    var n = s.byte_length()
    if i >= n:
        return 0
    var b = Int(s.unsafe_ptr()[unsafe_offset=i])
    if b < 0x80:
        return 1
    var need: Int
    if b >= 0xC2 and b <= 0xDF:
        need = 1
    elif b == 0xE0:
        need = 2  # first continuation must be >= 0xA0 (no overlong)
    elif b >= 0xE1 and b <= 0xEC:
        need = 2
    elif b == 0xED:
        need = 2  # first continuation must be < 0xA0 (no surrogates)
    elif b >= 0xEE and b <= 0xEF:
        need = 2
    elif b == 0xF0:
        need = 3  # first continuation must be >= 0x90 (no overlong)
    elif b >= 0xF1 and b <= 0xF3:
        need = 3
    elif b == 0xF4:
        need = 3  # first continuation must be <= 0x8F (<= U+10FFFF)
    else:
        return 0
    if i + need > n - 1:
        return 0
    var lo = 0
    var hi = 0
    if b == 0xE0:
        lo = 0xA0
    elif b == 0xED:
        hi = 0x9F
    elif b == 0xF0:
        lo = 0x90
    elif b == 0xF4:
        hi = 0x8F
    var j = i + 1
    while j <= i + need:
        var c = Int(s.unsafe_ptr()[unsafe_offset=j])
        if c < 0x80 or c > 0xBF:
            return 0
        if j == i + 1:
            if lo != 0 and c < lo:
                return 0
            if hi != 0 and c > hi:
                return 0
        j += 1
    return need + 1


def utf8_decode(s: String, i: Int) -> Int:
    """Codepoint of the valid sequence at `s[i]`, or -1 when invalid."""
    var n = utf8_seq_len(s, i)
    if n == 0:
        return -1
    var b0 = Int(s.unsafe_ptr()[unsafe_offset=i])
    if n == 1:
        return b0
    var cp = b0 & (0x7F >> n)
    var j = i + 1
    while j < i + n:
        cp = (cp << 6) | (Int(s.unsafe_ptr()[unsafe_offset=j]) & 0x3F)
        j += 1
    return cp


from std.memory import alloc, dealloc, Layout, Pointer
from std.collections import Span


def utf8_encode(r: Int) -> String:
    """UTF-8 encoding of one codepoint (caller guarantees validity).

    Built byte-wise: `chr` takes a codepoint, not a byte, so multibyte
    sequences must be assembled from raw UTF-8 bytes.
    """
    var a = alloc(Layout[UInt8](length=4))
    var p = a.unsafe_ptr()
    var n: Int
    if r < 0x80:
        p[unsafe_offset=0] = UInt8(r)
        n = 1
    elif r < 0x800:
        p[unsafe_offset=0] = UInt8(0xC0 | (r >> 6))
        p[unsafe_offset=1] = UInt8(0x80 | (r & 0x3F))
        n = 2
    elif r < 0x10000:
        p[unsafe_offset=0] = UInt8(0xE0 | (r >> 12))
        p[unsafe_offset=1] = UInt8(0x80 | ((r >> 6) & 0x3F))
        p[unsafe_offset=2] = UInt8(0x80 | (r & 0x3F))
        n = 3
    else:
        p[unsafe_offset=0] = UInt8(0xF0 | (r >> 18))
        p[unsafe_offset=1] = UInt8(0x80 | ((r >> 12) & 0x3F))
        p[unsafe_offset=2] = UInt8(0x80 | ((r >> 6) & 0x3F))
        p[unsafe_offset=3] = UInt8(0x80 | (r & 0x3F))
        n = 4
    var s = String(unsafe_from_utf8=Span[UInt8](unsafe_ptr=p, length=n))
    dealloc(a^)
    return s


# ---------------------------------------------------------------------------
# IsPrint (trimmed; see module docstring)
# ---------------------------------------------------------------------------


def is_go_printable(r: Int) -> Bool:
    """Go `unicode.IsPrint` (trimmed; see module docstring): letters,
    marks, numbers, punctuation, symbols and U+0020 are printable."""
    if r < 0 or r > 0x10FFFF:
        return False
    if r == 0x20:
        return True
    if r < 0x20:
        return False
    if r >= 0x7F and r <= 0x9F:  # C1
        return False
    if r == 0x2028 or r == 0x2029:  # Zl / Zp
        return False
    if r >= 0xFDD0 and r <= 0xFDEF:  # noncharacters
        return False
    if (r & 0xFFFE) == 0xFFFE:  # plane-end noncharacters (incl. U+10FFFF)
        return False
    # Zs except U+0020
    if (
        r == 0xA0
        or r == 0x1680
        or (r >= 0x2000 and r <= 0x200A)
        or r == 0x202F
        or r == 0x205F
        or r == 0x3000
    ):
        return False
    # Cf (the systematic format blocks, incl. the tag range U+E0001..)
    if (
        r == 0xAD
        or (r >= 0x600 and r <= 0x605)
        or r == 0x61C
        or r == 0x6DD
        or r == 0x70F
        or r == 0x8E2
        or r == 0x180E
        or (r >= 0x200B and r <= 0x200F)
        or (r >= 0x202A and r <= 0x202E)
        or (r >= 0x2060 and r <= 0x2064)
        or (r >= 0x2066 and r <= 0x206F)
        or r == 0xFEFF
        or (r >= 0xFFF9 and r <= 0xFFFB)
        or r == 0x110BD
        or r == 0x110CD
        or (r >= 0x13430 and r <= 0x1343F)
        or (r >= 0x1BCA0 and r <= 0x1BCA3)
        or (r >= 0x1D173 and r <= 0x1D17A)
        or r == 0xE0001
        or (r >= 0xE0020 and r <= 0xE007F)
    ):
        return False
    # Co (private use)
    if (
        (r >= 0xE000 and r <= 0xF8FF)
        or (r >= 0xF0000 and r <= 0xFFFFD)
        or (r >= 0x100000 and r <= 0x10FFFD)
    ):
        return False
    return True


# ---------------------------------------------------------------------------
# strconv.Quote / QuoteRune
# ---------------------------------------------------------------------------


def _hex_byte(b: Int) -> String:
    return (
        "\\x"
        + String(_HEX_DIGITS[byte = (b >> 4) : (b >> 4) + 1])
        + String(_HEX_DIGITS[byte = (b & 0xF) : (b & 0xF) + 1])
    )


def _hex4(r: Int) -> String:
    var out = String()
    var i = 3
    while i >= 0:
        var d = (r >> (i * 4)) & 0xF
        out += String(_HEX_DIGITS[byte = d : d + 1])
        i -= 1
    return out


def _hex8(r: Int) -> String:
    var out = String()
    var i = 7
    while i >= 0:
        var d = (r >> (i * 4)) & 0xF
        out += String(_HEX_DIGITS[byte = d : d + 1])
        i -= 1
    return out


def _append_escaped_rune(buf: String, r: Int, quote: Int) -> String:
    """Go `strconv.appendEscapedRune` for a valid codepoint."""
    if r == quote or r == 0x5C:  # quote char or backslash
        return buf + "\\" + chr(r)
    if is_go_printable(r):
        return buf + utf8_encode(r)
    if r == 0x7:
        return buf + "\\a"
    if r == 0x8:
        return buf + "\\b"
    if r == 0xC:
        return buf + "\\f"
    if r == 0xA:
        return buf + "\\n"
    if r == 0xD:
        return buf + "\\r"
    if r == 0x9:
        return buf + "\\t"
    if r == 0xB:
        return buf + "\\v"
    if r < 0x20 or r == 0x7F:
        return buf + _hex_byte(r)
    if r < 0x10000:
        return buf + "\\u" + _hex4(r)
    return buf + "\\U" + _hex8(r)


def go_quote(s: String) -> String:
    """Go `strconv.Quote(s)`: double quotes, invalid UTF-8 bytes as \\xNN."""
    var out = String('"')
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        var r = utf8_decode(s, i)
        if r == -1:
            out += _hex_byte(Int(s.unsafe_ptr()[unsafe_offset=i]))
            i += 1
        else:
            out = _append_escaped_rune(out, r, 0x22)
            i += utf8_seq_len(s, i)
    out += '"'
    return out


def go_quote_rune(r: Int) -> String:
    """Go `strconv.QuoteRune(r)`: single quotes; invalid runes (negative,
    surrogate, > U+10FFFF) become a literal U+FFFD, exactly as Go's
    `appendQuotedRuneWith` does."""
    var rr = r
    if rr < 0 or rr > 0x10FFFF or (rr >= 0xD800 and rr <= 0xDFFF):
        rr = 0xFFFD
    var out = String("'")
    out = _append_escaped_rune(out, rr, 0x27)
    out += "'"
    return out


def go_time_quote(s: String) -> String:
    """The `time` package's private quoting (FLG-272): printable ASCII
    bytes pass through, every other byte becomes \\xNN (byte-wise, not
    rune-wise)."""
    var out = String('"')
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b == 0x22 or b == 0x5C:
            out += "\\" + chr(b)
        elif b >= 0x20 and b <= 0x7E:
            out += chr(b)
        else:
            out += _hex_byte(b)
        i += 1
    out += '"'
    return out
