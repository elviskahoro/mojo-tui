"""Golden-file test helpers (D16).

Mojo 1.2.0 ships no JSON module, so this file provides the small reader the
golden tests need: byte-exact file reads, a strict JSON parser (objects keep
insertion order; numbers are Float64; strings decode escapes including
surrogate pairs), and a TSV reader. Golden files are read from
``tests/goldens/...`` exactly as committed — never regenerated or rewritten
by tests.
"""

from std.collections import List
from std.ffi import external_call, c_int
from std.memory import ArcPointer, Pointer, stack_allocation


# ---------------------------------------------------------------------------
# File reading (libc FFI)
# ---------------------------------------------------------------------------


def read_file_bytes(path: String) raises -> List[UInt8]:
    """Read a whole file as raw bytes (byte-exact golden comparison)."""
    comptime U8 = Scalar[DType.uint8]
    var path_buf = path
    var fd = external_call["open", c_int](path_buf.as_c_string_span(), 0)
    if fd < 0:
        raise Error("golden: cannot open " + path)
    var chunks = List[List[UInt8]]()
    var total = 0
    while True:
        var buf = stack_allocation[65536, U8]()
        var n = Int(external_call["read", c_int](fd, buf, 65536))
        if n <= 0:
            break
        var piece = List[UInt8](capacity=n)
        var i = 0
        while i < n:
            piece.append(buf[unsafe_offset=i])
            i += 1
        chunks.append(piece^)
        total += n
    _ = external_call["close", c_int](fd)
    var out = List[UInt8](capacity=total)
    for piece in chunks:
        for b in piece:
            out.append(b)
    return out^


def read_file_string(path: String) raises -> String:
    """Read a whole file as a UTF-8 String (byte-exact golden comparison)."""
    var bytes_ = read_file_bytes(path)
    return bytes_to_string(bytes_)


def bytes_of(s: String) -> List[UInt8]:
    var out = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        out.append(b)
    return out^


def bytes_equal(a: List[UInt8], b: List[UInt8]) -> Bool:
    if len(a) != len(b):
        return False
    var i = 0
    while i < len(a):
        if a[i] != b[i]:
            return False
        i += 1
    return True


def append_utf8(mut sink: List[UInt8], cp: UInt32):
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
            raise Error("golden: invalid UTF-8 in golden data")
        var cp = UInt32(b & UInt8(0x3F >> (seq - 2)))
        var j = 1
        while j < seq:
            var cont = bytes_[i + j]
            if cont < 0x80 or cont > 0xBF:
                raise Error("golden: invalid UTF-8 continuation byte")
            cp = (cp << 6) | UInt32(cont & 0x3F)
            j += 1
        out += String(Codepoint(unsafe_unchecked_codepoint=cp))
        i += seq
    return out


def utf8_len(b: UInt8) -> Int:
    if b >= 0xF0:
        return 4
    if b >= 0xE0:
        return 3
    if b >= 0xC0:
        return 2
    return 1


# ---------------------------------------------------------------------------
# JSON
# ---------------------------------------------------------------------------


comptime JSON_NULL = 0
comptime JSON_BOOL = 1
comptime JSON_NUMBER = 2
comptime JSON_STRING = 3
comptime JSON_ARRAY = 4
comptime JSON_OBJECT = 5


@fieldwise_init
struct Json(Copyable, Movable):
    """A parsed JSON value. Object member order is preserved (keys/members).

    Nested values are held behind `ArcPointer` so the type can be recursive.
    """

    var kind: Int
    var boolean: Bool
    var number: Float64
    var text: String
    var _items: List[ArcPointer[Json]]
    var keys: List[String]
    var _members: List[ArcPointer[Json]]

    def __init__(out self):
        # Null value.
        self.kind = JSON_NULL
        self.boolean = False
        self.number = 0.0
        self.text = String()
        self._items = List[ArcPointer[Json]]()
        self.keys = List[String]()
        self._members = List[ArcPointer[Json]]()

    def __init__(out self, b: Bool):
        self = Json()
        self.kind = JSON_BOOL
        self.boolean = b

    def __init__(out self, n: Float64):
        self = Json()
        self.kind = JSON_NUMBER
        self.number = n

    def __init__(out self, s: String):
        self = Json()
        self.kind = JSON_STRING
        self.text = s


    def is_null(self) -> Bool:
        return self.kind == JSON_NULL

    def is_bool(self) -> Bool:
        return self.kind == JSON_BOOL

    def is_number(self) -> Bool:
        return self.kind == JSON_NUMBER

    def is_string(self) -> Bool:
        return self.kind == JSON_STRING

    def is_array(self) -> Bool:
        return self.kind == JSON_ARRAY

    def is_object(self) -> Bool:
        return self.kind == JSON_OBJECT

    def to_bool(self) raises -> Bool:
        if self.kind != JSON_BOOL:
            raise Error("golden: expected JSON bool, got kind " + String(self.kind))
        return self.boolean

    def to_float(self) raises -> Float64:
        if self.kind != JSON_NUMBER:
            raise Error("golden: expected JSON number, got kind " + String(self.kind))
        return self.number

    def to_int(self) raises -> Int:
        if self.kind != JSON_NUMBER:
            raise Error("golden: expected JSON number, got kind " + String(self.kind))
        return Int(self.number)

    def to_string(self) raises -> String:
        if self.kind != JSON_STRING:
            raise Error("golden: expected JSON string, got kind " + String(self.kind))
        return self.text

    def __getitem__(self, key: String) raises -> Json:
        if self.kind != JSON_OBJECT:
            raise Error("golden: expected JSON object, got kind " + String(self.kind))
        var i = 0
        while i < len(self.keys):
            if self.keys[i] == key:
                return self._members[i][].copy()
            i += 1
        raise Error("golden: missing object key " + key)

    def get(self, key: String) -> Json:
        # Missing key -> null (never raises).
        if self.kind == JSON_OBJECT:
            var i = 0
            while i < len(self.keys):
                if self.keys[i] == key:
                    return self._members[i][].copy().copy()
                i += 1
        return Json().copy()

    def has(self, key: String) -> Bool:
        if self.kind != JSON_OBJECT:
            return False
        var i = 0
        while i < len(self.keys):
            if self.keys[i] == key:
                return True
            i += 1
        return False

    def __getitem__(self, index: Int) raises -> Json:
        if self.kind != JSON_ARRAY:
            raise Error("golden: expected JSON array, got kind " + String(self.kind))
        if index < 0 or index >= len(self._items):
            raise Error("golden: array index out of range")
        return self._items[index][].copy()

    def len(self) -> Int:
        if self.kind == JSON_ARRAY:
            return len(self._items)
        if self.kind == JSON_OBJECT:
            return len(self.keys)
        return 0

    def elements(self) -> List[Json]:
        """Array elements (copies)."""
        var out = List[Json]()
        for it in self._items:
            out.append(it[].copy())
        return out^

    def values(self) -> List[Json]:
        """Object values in member order (copies)."""
        var out = List[Json]()
        for it in self._members:
            out.append(it[].copy())
        return out^


def _hex_digit(b: UInt8) raises -> Int:
    if b >= UInt8(ord("0")) and b <= UInt8(ord("9")):
        return Int(b - UInt8(ord("0")))
    if b >= UInt8(ord("a")) and b <= UInt8(ord("f")):
        return Int(b - UInt8(ord("a")) + 10)
    if b >= UInt8(ord("A")) and b <= UInt8(ord("F")):
        return Int(b - UInt8(ord("A")) + 10)
    raise Error("golden: bad hex digit in \\u escape")


def _parse_json_string(buf: List[UInt8], mut pos: Int) raises -> String:
    """Parse a JSON string at buf[pos] == '"'; advances pos past the closing quote."""
    var i = pos
    if i >= len(buf) or buf[i] != UInt8(ord('"')):
        raise Error("golden: expected '\"' at " + String(i))
    i += 1
    var acc = List[UInt8]()
    while i < len(buf):
        var b = buf[i]
        if b == UInt8(ord('"')):
            pos = i + 1
            return bytes_to_string(acc)
        if b == UInt8(ord("\\")):
            i += 1
            if i >= len(buf):
                raise Error("golden: truncated escape")
            var e = buf[i]
            if e == UInt8(ord('"')):
                acc.append(UInt8(ord('"')))
            elif e == UInt8(ord("\\")):
                acc.append(UInt8(ord("\\")))
            elif e == UInt8(ord("/")):
                acc.append(UInt8(ord("/")))
            elif e == UInt8(ord("b")):
                acc.append(UInt8(8))
            elif e == UInt8(ord("f")):
                acc.append(UInt8(12))
            elif e == UInt8(ord("n")):
                acc.append(UInt8(10))
            elif e == UInt8(ord("r")):
                acc.append(UInt8(13))
            elif e == UInt8(ord("t")):
                acc.append(UInt8(9))
            elif e == UInt8(ord("u")):
                if i + 4 >= len(buf):
                    raise Error("golden: truncated \\u escape")
                var cp = UInt32(
                    _hex_digit(buf[i + 1]) * 4096
                    + _hex_digit(buf[i + 2]) * 256
                    + _hex_digit(buf[i + 3]) * 16
                    + _hex_digit(buf[i + 4])
                )
                i += 4
                if cp >= 0xD800 and cp <= 0xDBFF and i + 6 < len(buf):
                    if (
                        buf[i + 1] == UInt8(ord("\\"))
                        and buf[i + 2] == UInt8(ord("u"))
                    ):
                        var lo = UInt32(
                            _hex_digit(buf[i + 3]) * 4096
                            + _hex_digit(buf[i + 4]) * 256
                            + _hex_digit(buf[i + 5]) * 16
                            + _hex_digit(buf[i + 6])
                        )
                        if lo >= 0xDC00 and lo <= 0xDFFF:
                            cp = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00)
                            i += 6
                append_utf8(acc, cp)
            else:
                raise Error("golden: bad escape character")
            i += 1
            continue
        # Raw byte: copy the whole UTF-8 sequence through.
        var seq_len = utf8_len(b)
        var j = 0
        while j < seq_len and i + j < len(buf):
            acc.append(buf[i + j])
            j += 1
        i += seq_len
    raise Error("golden: unterminated JSON string")


def _parse_json_number(buf: List[UInt8], mut pos: Int) raises -> Json:
    var i = pos
    var digits = List[UInt8]()
    if i < len(buf) and (buf[i] == UInt8(ord("-")) or buf[i] == UInt8(ord("+"))):
        digits.append(buf[i])
        i += 1
    while i < len(buf):
        var b = buf[i]
        if (
            (b >= UInt8(ord("0")) and b <= UInt8(ord("9")))
            or b == UInt8(ord("."))
            or b == UInt8(ord("e"))
            or b == UInt8(ord("E"))
            or b == UInt8(ord("-"))
            or b == UInt8(ord("+"))
        ):
            digits.append(b)
            i += 1
        else:
            break
    if len(digits) == 0:
        raise Error("golden: bad number at " + String(pos))
    pos = i
    return Json(_atof(digits))


def _atof(digits: List[UInt8]) -> Float64:
    """Parse a decimal number the way Go's encoding/json does (float64)."""
    var i = 0
    var negative = False
    if i < len(digits) and digits[i] == UInt8(ord("-")):
        negative = True
        i += 1
    var int_part = 0.0
    while i < len(digits) and digits[i] >= UInt8(ord("0")) and digits[i] <= UInt8(ord("9")):
        int_part = int_part * 10.0 + Float64(Int(digits[i] - UInt8(ord("0"))))
        i += 1
    var frac_digits = 0
    var frac_scale = 1
    if i < len(digits) and digits[i] == UInt8(ord(".")):
        i += 1
        while i < len(digits) and digits[i] >= UInt8(ord("0")) and digits[i] <= UInt8(ord("9")):
            frac_digits = frac_digits * 10 + Int(digits[i] - UInt8(ord("0")))
            frac_scale *= 10
            i += 1
    var value = int_part + Float64(frac_digits) / Float64(frac_scale)
    if i < len(digits) and (digits[i] == UInt8(ord("e")) or digits[i] == UInt8(ord("E"))):
        i += 1
        var exp_negative = False
        if i < len(digits) and digits[i] == UInt8(ord("-")):
            exp_negative = True
            i += 1
        elif i < len(digits) and digits[i] == UInt8(ord("+")):
            i += 1
        var exp = 0
        while i < len(digits) and digits[i] >= UInt8(ord("0")) and digits[i] <= UInt8(ord("9")):
            exp = exp * 10 + Int(digits[i] - UInt8(ord("0")))
            i += 1
        var mul = 1.0
        var k = 0
        while k < exp:
            mul *= 10.0
            k += 1
        if exp_negative:
            value /= mul
        else:
            value *= mul
    if negative:
        value = -value
    return value


def _skip_ws(buf: List[UInt8], pos: Int) -> Int:
    var i = pos
    while i < len(buf):
        var b = buf[i]
        if (
            b == UInt8(ord(" "))
            or b == UInt8(ord("\t"))
            or b == UInt8(ord("\n"))
            or b == UInt8(ord("\r"))
        ):
            i += 1
        else:
            break
    return i


def _parse_json_value(buf: List[UInt8], mut pos: Int) raises -> Json:
    pos = _skip_ws(buf, pos)
    if pos >= len(buf):
        raise Error("golden: unexpected end of JSON")
    var b = buf[pos]
    if b == UInt8(ord("{")):
        var obj = Json()
        obj.kind = JSON_OBJECT
        pos = _skip_ws(buf, pos + 1)
        if pos < len(buf) and buf[pos] == UInt8(ord("}")):
            pos += 1
            return obj^
        while True:
            pos = _skip_ws(buf, pos)
            var key = _parse_json_string(buf, pos)
            pos = _skip_ws(buf, pos)
            if pos >= len(buf) or buf[pos] != UInt8(ord(":")):
                raise Error("golden: expected ':' in object")
            pos += 1
            var member = _parse_json_value(buf, pos)
            obj.keys.append(key)
            obj._members.append(ArcPointer[Json](member^))
            pos = _skip_ws(buf, pos)
            if pos < len(buf) and buf[pos] == UInt8(ord(",")):
                pos += 1
                continue
            if pos < len(buf) and buf[pos] == UInt8(ord("}")):
                pos += 1
                return obj^
            raise Error("golden: expected ',' or '}' in object")
    if b == UInt8(ord("[")):
        var arr = Json()
        arr.kind = JSON_ARRAY
        pos = _skip_ws(buf, pos + 1)
        if pos < len(buf) and buf[pos] == UInt8(ord("]")):
            pos += 1
            return arr^
        while True:
            var element = _parse_json_value(buf, pos)
            arr._items.append(ArcPointer[Json](element^))
            pos = _skip_ws(buf, pos)
            if pos < len(buf) and buf[pos] == UInt8(ord(",")):
                pos += 1
                continue
            if pos < len(buf) and buf[pos] == UInt8(ord("]")):
                pos += 1
                return arr^
            raise Error("golden: expected ',' or ']' in array")
    if b == UInt8(ord('"')):
        return Json(_parse_json_string(buf, pos))
    if b == UInt8(ord("t")):
        pos += 4
        return Json(True)
    if b == UInt8(ord("f")):
        pos += 5
        return Json(False)
    if b == UInt8(ord("n")):
        pos += 4
        return Json()
    return _parse_json_number(buf, pos)


def parse_json_file(path: String) raises -> Json:
    var buf = read_file_bytes(path)
    var pos = 0
    var doc = _parse_json_value(buf, pos)
    return doc^


def parse_json_string(text: String) raises -> Json:
    var buf = bytes_of(text)
    var pos = 0
    var doc = _parse_json_value(buf, pos)
    return doc^


# ---------------------------------------------------------------------------
# TSV / line splitting
# ---------------------------------------------------------------------------


def split_byte(text: String, sep: UInt8) raises -> List[String]:
    """Split a string on a single ASCII separator byte, keeping empty fields."""
    var parts = List[String]()
    var current = List[UInt8]()
    for b in text.bytes():
        if b == sep:
            parts.append(bytes_to_string(current))
            current = List[UInt8]()
        else:
            current.append(b)
    parts.append(bytes_to_string(current))
    return parts^


def split_lines(text: String) raises -> List[String]:
    """Split on '\\n' (dropping one trailing '\\r' per line and the final empty line)."""
    var raw = split_byte(text, UInt8(ord("\n")))
    var lines = List[String]()
    for line in raw:
        var lb = bytes_of(line)
        if len(lb) > 0 and lb[len(lb) - 1] == UInt8(ord("\r")):
            var _ = lb.pop()
            lines.append(bytes_to_string(lb))
        else:
            lines.append(line)
    if len(lines) > 0 and lines[len(lines) - 1].byte_length() == 0:
        var _ = lines.pop()
    return lines^


def split_tab(line: String) raises -> List[String]:
    return split_byte(line, UInt8(ord("\t")))


def read_tsv(path: String) raises -> List[List[String]]:
    """Read a TSV file as a list of rows (header included)."""
    var text = read_file_string(path)
    var rows = List[List[String]]()
    for line in split_lines(text):
        rows.append(split_tab(line)^)
    return rows^
