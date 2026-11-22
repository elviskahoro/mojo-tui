"""tui.gocompat.hexb64: Go `encoding/hex` and `encoding/base64` std
encoding (FLG-185, FLG-186 backing).

Pinned byte for byte by tests/goldens/pflag/gocompat/hex_base64.json
(11 hex rows, 14 base64 rows). The hex error quotes the offending byte
as Go's `%#U` (`U+0071 'q'`, with the character part only when the rune
is printable). Base64 skips `\\r` and `\\n`, reports
`illegal base64 data at input byte N` with Go's index arithmetic, and
returns the partially decoded bytes alongside the error.
"""

from std.collections import List

from tui.gocompat.quote import is_go_printable, utf8_encode


def _hex_digit(b: Int) -> Int:
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 102:
        return b - 97 + 10
    if b >= 65 and b <= 70:
        return b - 65 + 10
    return -1


def _hex_byte_str(v: Int) -> String:
    var h = "0123456789ABCDEF"
    return String(h[byte = (v >> 4) : (v >> 4) + 1]) + String(
        h[byte = (v & 0xF) : (v & 0xF) + 1]
    )


def _invalid_byte_err(b: Int) -> String:
    """Go `hex.InvalidByteError`: `encoding/hex: invalid byte: %#U`."""
    var rune = b  # Go interprets the byte as a rune (0..255)
    var part = "U+" + _pad4(rune)
    if is_go_printable(rune):
        part += " '" + utf8_encode(rune) + "'"
    return "encoding/hex: invalid byte: " + part


def _pad4(v: Int) -> String:
    """Four uppercase hex digits (Go's %#U codepoint form: U+007A)."""
    var h = "0123456789ABCDEF"
    var out = String()
    var shift = 12
    while shift >= 0:
        var d = (v >> shift) & 0xF
        out += String(h[byte = d : d + 1])
        shift -= 4
    return out


def hex_decode(s: String) -> Tuple[List[UInt8], String]:
    """Go `hex.DecodeString`: (bytes, error; "" means ok).

    Like Go's `Decode`, the pairs decoded before the failure are
    returned alongside the error, and an odd trailing byte reports
    `InvalidByteError` when it isn't a hex digit, `ErrLength` otherwise.
    """
    var out = List[UInt8]()
    var n = s.byte_length()
    var i: Int = 0
    while i + 1 < n:
        var hi = _hex_digit(Int(s.unsafe_ptr()[unsafe_offset=i]))
        var lo = _hex_digit(Int(s.unsafe_ptr()[unsafe_offset=i + 1]))
        if hi < 0:
            return Tuple(
                out^,
                _invalid_byte_err(Int(s.unsafe_ptr()[unsafe_offset=i])),
            )
        if lo < 0:
            return Tuple(
                out^,
                _invalid_byte_err(Int(s.unsafe_ptr()[unsafe_offset=i + 1])),
            )
        out.append(UInt8(hi * 16 + lo))
        i += 2
    if i < n:
        if _hex_digit(Int(s.unsafe_ptr()[unsafe_offset=i])) < 0:
            return Tuple(
                out^,
                _invalid_byte_err(Int(s.unsafe_ptr()[unsafe_offset=i])),
            )
        return Tuple(out^, "encoding/hex: odd length hex string")
    return Tuple(out^, "")


def hex_encode_upper(bytes: List[UInt8]) -> String:
    """Go `hex.EncodeToString` (uppercase)."""
    var out = String()
    for i in range(len(bytes)):
        out += _hex_byte_str(Int(bytes[i]))
    return out


# ---------------------------------------------------------------------------
# base64 (standard, padded)
# ---------------------------------------------------------------------------


comptime _B64_ALPHABET = (
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
)


def _b64_value(c: Int) -> Int:
    """Decode table value, -1 invalid, -2 padding '='."""
    if c == 0x3D:
        return -2
    var i = 0
    while i < 64:
        if Int(_B64_ALPHABET.unsafe_ptr()[unsafe_offset=i]) == c:
            return i
        i += 1
    return -1


def base64_std_decode(s: String) -> Tuple[List[UInt8], String]:
    """Go `base64.StdEncoding.DecodeString` (partial bytes on error).

    Once a quantum ends with padding, any further significant character
    is corrupt at its own index (Go's `AQ==AQ==` -> byte 4).
    """
    var out = List[UInt8]()
    var n = s.byte_length()
    var i: Int = 0
    var prev_padded = False
    while i < n:
        # gather one quantum of 4 significant chars, skipping \r and \n
        var vals = List[Int](capacity=4)
        var seen_pad = False
        var group_start = i
        var done = False
        while i < n and not done:
            var c = Int(s.unsafe_ptr()[unsafe_offset=i])
            if c == 0x0D or c == 0x0A:
                i += 1
                continue
            if prev_padded:
                # data (or more padding) after a padded quantum
                return Tuple(
                    out^,
                    "illegal base64 data at input byte " + String(i),
                )
            var v = _b64_value(c)
            if v == -2:
                # '=' padding
                if len(vals) < 2:
                    # '=' before two data chars (or at the very start)
                    return Tuple(
                        out^,
                        "illegal base64 data at input byte " + String(i),
                    )
                seen_pad = True
                vals.append(-2)
                i += 1
                # expect the rest of the quantum to be padding
                while len(vals) < 4:
                    if i < n:
                        var c2 = Int(s.unsafe_ptr()[unsafe_offset=i])
                        if c2 == 0x0D or c2 == 0x0A:
                            i += 1
                            continue
                        if c2 == 0x3D:
                            vals.append(-2)
                            i += 1
                            continue
                        # data after padding
                        return Tuple(
                            out^,
                            "illegal base64 data at input byte " + String(i),
                        )
                    else:
                        # EOF while completing the padded quantum
                        return Tuple(
                            out^,
                            "illegal base64 data at input byte " + String(n),
                        )
                done = True
                continue
            if v == -1:
                return Tuple(
                    out^,
                    "illegal base64 data at input byte " + String(i),
                )
            if seen_pad:
                # data after a completed padded quantum
                return Tuple(
                    out^,
                    "illegal base64 data at input byte " + String(group_start),
                )
            vals.append(v)
            i += 1
            if len(vals) == 4:
                done = True
        if len(vals) == 0:
            # clean EOF
            break
        if len(vals) < 4:
            # EOF with an incomplete group: error at the group start
            if seen_pad:
                return Tuple(
                    out^,
                    "illegal base64 data at input byte " + String(n),
                )
            return Tuple(
                out^,
                "illegal base64 data at input byte " + String(group_start),
            )
        # decode the quantum
        var dcount = 4
        if vals[3] == -2:
            dcount = 3 if vals[2] != -2 else 2
            prev_padded = True
        var x = (vals[0] << 18) | (vals[1] << 12)
        if dcount > 2:
            x = x | (vals[2] << 6)
        if dcount > 3:
            x = x | vals[3]
        if dcount >= 2:
            out.append(UInt8((x >> 16) & 0xFF))
        if dcount >= 3:
            out.append(UInt8((x >> 8) & 0xFF))
        if dcount >= 4:
            out.append(UInt8(x & 0xFF))
    return Tuple(out^, "")


def base64_std_encode(bytes: List[UInt8]) -> String:
    """Go `base64.StdEncoding.EncodeToString` (padded)."""
    var out = String()
    var i = 0
    var n = len(bytes)
    while i < n:
        var b0 = Int(bytes[i])
        var b1 = 0
        var b2 = 0
        var have = 1
        if i + 1 < n:
            b1 = Int(bytes[i + 1])
            have = 2
        if i + 2 < n:
            b2 = Int(bytes[i + 2])
            have = 3
        var x = (b0 << 16) | (b1 << 8) | b2
        var c0 = (x >> 18) & 0x3F
        var c1 = (x >> 12) & 0x3F
        var c2 = (x >> 6) & 0x3F
        var c3 = x & 0x3F
        out += String(_B64_ALPHABET[byte = c0 : c0 + 1])
        out += String(_B64_ALPHABET[byte = c1 : c1 + 1])
        if have >= 2:
            out += String(_B64_ALPHABET[byte = c2 : c2 + 1])
        else:
            out += "="
        if have >= 3:
            out += String(_B64_ALPHABET[byte = c3 : c3 + 1])
        else:
            out += "="
        i += 3
    return out
