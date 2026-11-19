"""tui.term.utf8: raw byte <-> String helpers.

Mojo 1.2's `String(list_of_bytes)` stringifies instead of decoding UTF-8,
so this module carries the explicit decoder the terminal layer needs for
byte-exact sequence scanning (styled strings, pass-through payloads).
"""

from std.collections import List


def utf8_len(b: UInt8) -> Int:
    """Length in bytes of the UTF-8 sequence starting with `b`."""
    if b >= 0xF0:
        return 4
    if b >= 0xE0:
        return 3
    if b >= 0xC0:
        return 2
    return 1


def append_utf8(sink: List[UInt8], cp: UInt32):
    """Append one code point to a byte list as UTF-8."""
    if cp < 0x80:
        sink.append(UInt8(cp))
    elif cp < 0x800:
        sink.append(UInt8(0xC0 | (cp >> 6)))
        sink.append(UInt8(0x80 | (cp & 0x3F)))
    elif cp < 0x10000:
        sink.append(UInt8(0xE0 | (cp >> 12)))
        sink.append(UInt8(0x80 | ((cp >> 6) & 0x3F)))
        sink.append(UInt8(0x80 | (cp & 0x3F)))
    else:
        sink.append(UInt8(0xF0 | (cp >> 18)))
        sink.append(UInt8(0x80 | ((cp >> 12) & 0x3F)))
        sink.append(UInt8(0x80 | ((cp >> 6) & 0x3F)))
        sink.append(UInt8(0x80 | (cp & 0x3F)))


def bytes_to_string(bytes_: List[UInt8]) raises -> String:
    """Decode a UTF-8 byte list into a String (invalid sequences raise)."""
    var out = String()
    var i = 0
    while i < len(bytes_):
        var b = bytes_[i]
        if b < 0x80:
            out += String(Codepoint(unsafe_unchecked_codepoint=UInt32(b)))
            i += 1
            continue
        var seq = utf8_len(b)
        if seq < 2 or i + seq > len(bytes_):
            raise Error("invalid UTF-8 in byte list")
        var cp = UInt32(b & UInt8(0x3F >> (seq - 2)))
        var j = 1
        while j < seq:
            var cont = bytes_[i + j]
            if cont < 0x80 or cont > 0xBF:
                raise Error("invalid UTF-8 continuation byte")
            cp = (cp << 6) | UInt32(cont & 0x3F)
            j += 1
        out += String(Codepoint(unsafe_unchecked_codepoint=cp))
        i += seq
    return out


def string_to_bytes(s: String) -> List[UInt8]:
    """Encode a String as its raw UTF-8 bytes."""
    var out = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        out.append(b)
    return out^
