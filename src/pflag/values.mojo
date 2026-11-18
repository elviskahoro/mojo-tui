"""tui.pflag.values: value kinds and the closed `FlagValue` union
(10-pflag §3.1-§3.2; W5.8 scope).

What lands here in W5.8:

- The `Value` trait shape (§3.2) and the `Kind` marker pattern (§3.1):
  one zero-size marker per built-in kind, carrying the Mojo native type,
  the exact upstream `Type()` string, and a `make_value` constructor.
- The closed `FlagValue` union (`Variant`) over the value structs whose
  native types exist on this toolchain: bool, count, string, int,
  int8/int16/int32/int64, uint and uint8..uint64, float32/float64.
  W5.10 extends the same union with the gocompat-dependent kinds
  (duration, ip, bytes, time, slices, maps, func).
- Full value semantics (`set`/`string`/`type_name`/`is_bool_flag`) for
  bool, string, count and every int/uint kind — their parsing is plain
  token/base-0 arithmetic with fixed upstream causes ("must be an
  integer" etc.), not gocompat formatting. `FloatValue` parses nothing
  yet: Go formats defaults with `strconv.FormatFloat(x, 'g', -1, bits)`
  (FLG-275), which lands with the shared gocompat module in W5.10;
  Mojo's own float formatting disagrees with Go (e.g. `100.0`), so
  producing a DefValue now would be silently wrong — both members raise
  instead.

Toolchain constraints that shaped this file (Mojo 1.2.0; probes in
docs/decisions/w5-8-pflag-flagset.md):

- Struct fields cannot hold callable/trait values, so the spec's
  `AnyValue` vtable cannot exist yet; custom `Value` types do not enter
  `FlagValue` in this wave (deferred with W5.10, §4.13).
- Value structs hold only `Binding` cells (one pointer word each) — the
  payload class the W0.2 spike proved safe across generic instantiation
  boundaries.
- `fn` is removed from the language; everything is `def`.
"""

from std.sys import size_of
from std.utils import Variant

from tui.binding import Binding


# ---------------------------------------------------------------------------
# Value trait (10 §3.2; conformance semantics are FLG-160, W5.10)
# ---------------------------------------------------------------------------


trait Value(Movable):
    """The pflag value contract (Go `pflag.Value`)."""

    def set(self, text: String) raises:
        raise Error("pflag: Value conformer must implement set")

    def value_string(self) raises -> String:
        return ""

    def type_name(self) -> String:
        return ""

    def is_bool_flag(self) -> Bool:
        return False


# ---------------------------------------------------------------------------
# Go-compatible integer parsing (strconv.ParseInt/ParseUint with base 0)
# ---------------------------------------------------------------------------


def _digit_value(byte: UInt8) -> Int:
    """ASCII byte -> digit value, or -1 when not a digit or letter."""
    var b = Int(byte)
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 122:
        return b - 97 + 10
    if b >= 65 and b <= 90:
        return b - 65 + 10
    return -1


def _parse_digits(
    s: String,
    start: Int,
    base: Int,
    allow_underscore: Bool,
    saw_digit: Bool,
    limit: UInt64,
) raises -> UInt64:
    """Parse `s[start:]` as digits in `base` and return the magnitude.

    Go literal-syntax rules (base 0, strconv `underscoreOK`):
    underscores sit between digits — or right after a base prefix or a
    leading zero, which count as digits for this purpose — never
    leading, trailing, or doubled. `saw_digit` is true when the caller
    already consumed a prefix or leading `0`. Raises `Error("_syntax_")`
    on a malformed digit run and `Error("_range_")` when the magnitude
    would pass `limit` (the callers translate both into the exact
    strconv NumError text; found by the W5.9 parser goldens, which pin
    one-past-the-limit values and `1_000`-style literals).
    """
    var value: UInt64 = 0
    var digits: Int = 0
    var prev_underscore: Bool = False
    var leading = not saw_digit
    var n = s.byte_length()
    var i = start
    var b64 = UInt64(base)
    while i < n:
        var byte = s.unsafe_ptr()[unsafe_offset=i]
        if byte == UInt8(ord("_")):
            if not allow_underscore or leading or prev_underscore:
                raise Error("_syntax_")
            prev_underscore = True
            i += 1
            continue
        var d = _digit_value(byte)
        if d < 0 or d >= base:
            raise Error("_syntax_")
        var d64 = UInt64(d)
        # value*base + d overflows `limit` iff value > (limit-d)/base.
        if value > (limit - d64) // b64:
            raise Error("_range_")
        value = value * b64 + d64
        digits += 1
        prev_underscore = False
        leading = False
        i += 1
    if digits == 0 or prev_underscore:
        raise Error("_syntax_")
    return value


def go_parse_int(s: String, bit_size: Int) raises -> Int:
    """Go `strconv.ParseInt(s, 0, bit_size)`, raising its exact error text.

    The NumError message is `strconv.ParseInt: parsing "<s>": <reason>`
    with `invalid syntax` or `value out of range` (FLG-271 shape; the
    full gocompat table lands with W5.10). The magnitude accumulates
    in UInt64 against a per-sign limit so one-past-the-limit values
    report `value out of range` instead of silently wrapping (a W5.8
    bug the W5.9 parser goldens pinned), and `-2^(bit_size-1)` stays
    accepted (upstream native_int_range_test).
    """
    if bit_size <= 0 or bit_size > 64:
        raise Error("strconv.ParseInt: parsing " + go_quote(s) + ": invalid bit size")
    var n = s.byte_length()
    if n == 0:
        raise Error("strconv.ParseInt: parsing " + go_quote(s) + ": invalid syntax")
    var neg: Bool = False
    var start: Int = 0
    var first = s.unsafe_ptr()[unsafe_offset=0]
    if first == UInt8(ord("+")):
        start = 1
    elif first == UInt8(ord("-")):
        neg = True
        start = 1
    if start == n:
        raise Error("strconv.ParseInt: parsing " + go_quote(s) + ": invalid syntax")
    var base: Int = 10
    var digits_at: Int = start
    var rest = n - start
    if rest > 2:
        var b0 = s.unsafe_ptr()[unsafe_offset=start]
        var b1 = s.unsafe_ptr()[unsafe_offset=start + 1]
        if b0 == UInt8(ord("0")):
            if b1 == UInt8(ord("x")) or b1 == UInt8(ord("X")):
                base = 16
                digits_at = start + 2
            elif b1 == UInt8(ord("o")) or b1 == UInt8(ord("O")):
                base = 8
                digits_at = start + 2
            elif b1 == UInt8(ord("b")) or b1 == UInt8(ord("B")):
                base = 2
                digits_at = start + 2
            elif _digit_value(b1) >= 0 or b1 == UInt8(ord("_")):
                base = 8
                digits_at = start + 1
    elif rest > 1:
        var b0 = s.unsafe_ptr()[unsafe_offset=start]
        var b1 = s.unsafe_ptr()[unsafe_offset=start + 1]
        if b0 == UInt8(ord("0")) and (_digit_value(b1) >= 0 or b1 == UInt8(ord("_"))):
            base = 8
            digits_at = start + 1
    # Underscores follow Go's base-0 literal rules everywhere here
    # (both parsers are base-0 only): `digits_at != start` means a base
    # prefix or a leading zero was consumed, which counts as a digit.
    var half = UInt64(1) << UInt64(bit_size - 1)
    var limit = half - UInt64(1)  # max positive magnitude
    if neg:
        limit = half  # -2^(bit_size-1) is representable
    var value: UInt64
    try:
        value = _parse_digits(
            s, digits_at, base, True, digits_at != start, limit
        )
    except e:
        var m = String(e)
        if m == "_range_":
            raise Error(
                "strconv.ParseInt: parsing " + go_quote(s) + ": value out of range"
            )
        raise Error("strconv.ParseInt: parsing " + go_quote(s) + ": invalid syntax")
    if neg:
        if value == half:
            if bit_size == 64:
                # -2^63 has no positive Int64 counterpart.
                return -Int(value - UInt64(1)) - 1
            return -Int(value)
        return -Int(value)
    return Int(value)


def go_parse_uint(s: String, bit_size: Int) raises -> UInt64:
    """Go `strconv.ParseUint(s, 0, bit_size)` (signs rejected).

    Returns UInt64: the full uint64 range must survive (the W5.9
    goldens pin `18446744073709551615`), and `1 << 64` wrapped in the
    W5.8 Int-based limit check, rejecting every uint64 default.
    """
    if bit_size <= 0 or bit_size > 64:
        raise Error("strconv.ParseUint: parsing " + go_quote(s) + ": invalid bit size")
    var n = s.byte_length()
    if n == 0:
        raise Error("strconv.ParseUint: parsing " + go_quote(s) + ": invalid syntax")
    var first = s.unsafe_ptr()[unsafe_offset=0]
    if first == UInt8(ord("+")) or first == UInt8(ord("-")):
        raise Error("strconv.ParseUint: parsing " + go_quote(s) + ": invalid syntax")
    var base: Int = 10
    var digits_at: Int = 0
    if n > 2:
        var b0 = s.unsafe_ptr()[unsafe_offset=0]
        var b1 = s.unsafe_ptr()[unsafe_offset=1]
        if b0 == UInt8(ord("0")):
            if b1 == UInt8(ord("x")) or b1 == UInt8(ord("X")):
                base = 16
                digits_at = 2
            elif b1 == UInt8(ord("o")) or b1 == UInt8(ord("O")):
                base = 8
                digits_at = 2
            elif b1 == UInt8(ord("b")) or b1 == UInt8(ord("B")):
                base = 2
                digits_at = 2
            elif _digit_value(b1) >= 0 or b1 == UInt8(ord("_")):
                base = 8
                digits_at = 1
    elif n > 1:
        var b0 = s.unsafe_ptr()[unsafe_offset=0]
        var b1 = s.unsafe_ptr()[unsafe_offset=1]
        if b0 == UInt8(ord("0")) and (_digit_value(b1) >= 0 or b1 == UInt8(ord("_"))):
            base = 8
            digits_at = 1
    # 1<<64 wraps in UInt64 (the shift count masks to 0), so the 64-bit
    # limit is assembled from two 63-bit halves.
    var limit: UInt64
    if bit_size == 64:
        var half63 = UInt64(1) << UInt64(63)
        limit = half63 - UInt64(1) + half63
    else:
        limit = (UInt64(1) << UInt64(bit_size)) - UInt64(1)
    try:
        return _parse_digits(s, digits_at, base, True, digits_at != 0, limit)
    except e:
        var m = String(e)
        if m == "_range_":
            raise Error(
                "strconv.ParseUint: parsing " + go_quote(s) + ": value out of range"
            )
        raise Error("strconv.ParseUint: parsing " + go_quote(s) + ": invalid syntax")


# ---------------------------------------------------------------------------
# Minimal Go quoting (fmt %q for strings and runes)
# ---------------------------------------------------------------------------

comptime _HEX_DIGITS = "0123456789abcdef"


def _hex_byte(b: UInt8) -> String:
    var hi = Int(b) >> 4
    var lo = Int(b) & 0xF
    return String(_HEX_DIGITS[byte = hi : hi + 1]) + String(
        _HEX_DIGITS[byte = lo : lo + 1]
    )


def _utf8_seq_len(b: UInt8, s: String, i: Int) -> Int:
    """Length of the valid UTF-8 sequence starting at `s[i]`, or 0.

    Overlong forms, invalid lead bytes and truncated/bad continuation
    bytes return 0 so the caller quotes the byte as `\\xNN` (Go's
    behaviour for invalid UTF-8). Full printability classification
    (unicode escapes for non-printable runes) lands with the shared
    gocompat module in W5.10 (FLG-270).
    """
    var v = Int(b)
    var n = s.byte_length()
    var need: Int
    if v < 0x80:
        return 1
    elif v >= 0xC2 and v <= 0xDF:
        need = 1
    elif v >= 0xE0 and v <= 0xEF:
        need = 2
    elif v >= 0xF0 and v <= 0xF4:
        need = 3
    else:
        return 0
    if i + need > n - 1:
        return 0
    var j = i + 1
    while j <= i + need:
        var c = Int(s.unsafe_ptr()[unsafe_offset=j])
        if c < 0x80 or c > 0xBF:
            return 0
        j += 1
    return need + 1


def utf8_seq_len(b: UInt8, s: String, i: Int) -> Int:
    """Public wrapper for `_utf8_seq_len`: how many bytes the valid UTF-8
    sequence starting at `s[i]` spans (0 when invalid). The W5.9 parser
    quotes unknown multibyte shorthand letters whole (FLG-113)."""
    return _utf8_seq_len(b, s, i)


def _go_quote_body(s: String, quote: UInt8) -> String:
    """Quote `s` with Go `fmt` semantics for the printable range.

    FLG-146/FLG-270 (full quoting incl. invalid UTF-8 and unicode escapes) land
    with the shared gocompat module (W5.10); every message this wave
    produces quotes printable names, which this handles byte-exact.
    Non-printable ASCII bytes take two-digit lowercase hex escapes; valid
    UTF-8 sequences pass through whole (slicing inside a multibyte rune is
    a codepoint-boundary trap on this toolchain); invalid bytes take
    `\\xNN`.
    """
    var q = chr(Int(quote))
    var out = String(q)
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        var b = s.unsafe_ptr()[unsafe_offset=i]
        if b == UInt8(ord("\\")):
            out += "\\\\"
        elif b == quote:
            out += "\\" + q
        elif b == UInt8(ord("\n")):
            out += "\\n"
        elif b == UInt8(ord("\t")):
            out += "\\t"
        elif b == UInt8(ord("\r")):
            out += "\\r"
        elif b < 0x20 or b == 0x7F:
            out += "\\x" + _hex_byte(b)
        else:
            var seq = _utf8_seq_len(b, s, i)
            if seq > 1:
                out += String(s[byte = i : i + seq])
                i += seq - 1
            elif seq == 1:
                out += String(s[byte = i : i + 1])
            else:
                out += "\\x" + _hex_byte(b)
        i += 1
    out += q
    return out


def go_quote(s: String) -> String:
    """Go `%q` of a string (double quotes)."""
    return _go_quote_body(s, UInt8(ord('"')))


def go_quote_rune(s: String) -> String:
    """Go `%q` of a one-byte rune (single quotes, `'` escaped)."""
    if s.byte_length() == 1 and s.unsafe_ptr()[unsafe_offset=0] == UInt8(ord("'")):
        return "'\\''"
    return _go_quote_body(s, UInt8(ord("'")))


# ---------------------------------------------------------------------------
# Built-in value structs (10 §3.2)
# ---------------------------------------------------------------------------


@fieldwise_init
struct BoolValue(Copyable, Movable, Value):
    """`bool` (bool.go; FLG-170 semantics)."""

    var cell: Binding[Bool]

    def set(self, text: String) raises:
        if (
            text == "1"
            or text == "t"
            or text == "T"
            or text == "TRUE"
            or text == "true"
            or text == "True"
        ):
            self.cell[] = True
        elif (
            text == "0"
            or text == "f"
            or text == "F"
            or text == "FALSE"
            or text == "false"
            or text == "False"
        ):
            self.cell[] = False
        else:
            raise Error("must be true or false")

    def value_string(self) raises -> String:
        return "true" if self.cell[] else "false"

    def type_name(self) -> String:
        return "bool"

    def is_bool_flag(self) -> Bool:
        return True


@fieldwise_init
struct CountValue(Copyable, Movable, Value):
    """`count` (count.go): "+1" increments; other text parses as int."""

    var cell: Binding[Int]

    def set(self, text: String) raises:
        if text == "+1":
            self.cell[] = self.cell[] + 1
            return
        # Raw strconv error text, exactly as upstream returns it.
        self.cell[] = go_parse_int(text, 64)

    def value_string(self) raises -> String:
        return String(self.cell[])

    def type_name(self) -> String:
        return "count"


@fieldwise_init
struct StringValue(Copyable, Movable, Value):
    """`string` (string.go)."""

    var cell: Binding[String]

    def set(self, text: String) raises:
        self.cell[] = text

    def value_string(self) raises -> String:
        return self.cell[]

    def type_name(self) -> String:
        return "string"


@fieldwise_init
struct NativeIntValue(Copyable, Movable, Value):
    """`int` (int.go): base-0 parse, "must be an integer" on failure."""

    var cell: Binding[Int]

    def set(self, text: String) raises:
        try:
            self.cell[] = go_parse_int(text, 64)
        except:
            raise Error("must be an integer")

    def value_string(self) raises -> String:
        return String(self.cell[])

    def type_name(self) -> String:
        return "int"


@fieldwise_init
struct SignedValue[dt: DType](Copyable, Movable, Value):
    """int8/int16/int32/int64 (int8.go...): same contract as `int`."""

    var cell: Binding[Scalar[Self.dt]]

    def set(self, text: String) raises:
        comptime bits: Int = 8 * size_of[Scalar[Self.dt]]()
        try:
            self.cell[] = go_parse_int(text, bits).cast[Self.dt]()
        except:
            raise Error("must be an integer")

    def value_string(self) raises -> String:
        return String(self.cell[])

    def type_name(self) -> String:
        if Self.dt == DType.int8:
            return "int8"
        elif Self.dt == DType.int16:
            return "int16"
        elif Self.dt == DType.int32:
            return "int32"
        return "int64"


@fieldwise_init
struct NativeUintValue(Copyable, Movable, Value):
    """`uint` (uint.go): "must be a non-negative integer" on failure."""

    var cell: Binding[UInt]

    def set(self, text: String) raises:
        try:
            self.cell[] = UInt(go_parse_uint(text, 64))
        except:
            raise Error("must be a non-negative integer")

    def value_string(self) raises -> String:
        return String(self.cell[])

    def type_name(self) -> String:
        return "uint"


@fieldwise_init
struct UnsignedValue[dt: DType](Copyable, Movable, Value):
    """uint8..uint64 (uint8.go...): same contract as `uint`."""

    var cell: Binding[Scalar[Self.dt]]

    def set(self, text: String) raises:
        comptime bits: Int = 8 * size_of[Scalar[Self.dt]]()
        try:
            self.cell[] = go_parse_uint(text, bits).cast[Self.dt]()
        except:
            raise Error("must be a non-negative integer")

    def value_string(self) raises -> String:
        return String(self.cell[])

    def type_name(self) -> String:
        if Self.dt == DType.uint8:
            return "uint8"
        elif Self.dt == DType.uint16:
            return "uint16"
        elif Self.dt == DType.uint32:
            return "uint32"
        return "uint64"


@fieldwise_init
struct FloatValue[dt: DType](Copyable, Movable, Value):
    """float32/float64 — parse/format deferred to W5.10 gocompat (FLG-275).

    Mojo's own float formatting disagrees with Go's 'g'/shortest form
    (e.g. `100.0`), so producing a DefValue now would be silently wrong;
    both members raise until the shared formatter lands.
    """

    var cell: Binding[Scalar[Self.dt]]

    def set(self, text: String) raises:
        raise Error("pflag: float value semantics land with W5.10 (FLG-275 gocompat)")

    def value_string(self) raises -> String:
        raise Error("pflag: float value semantics land with W5.10 (FLG-275 gocompat)")

    def type_name(self) -> String:
        if Self.dt == DType.float64:
            return "float64"
        return "float32"


# ---------------------------------------------------------------------------
# Closed union + kind tag (10 §3.2, FLG-281)
# ---------------------------------------------------------------------------

comptime FlagValue = Variant[
    BoolValue,
    CountValue,
    StringValue,
    NativeIntValue,
    SignedValue[DType.int8],
    SignedValue[DType.int16],
    SignedValue[DType.int32],
    SignedValue[DType.int64],
    NativeUintValue,
    UnsignedValue[DType.uint8],
    UnsignedValue[DType.uint16],
    UnsignedValue[DType.uint32],
    UnsignedValue[DType.uint64],
    FloatValue[DType.float32],
    FloatValue[DType.float64],
]


@fieldwise_init
struct ValueKind(Copyable, ImplicitlyCopyable, Movable):
    """Closed value-kind tag (replaces Go type switches; FLG-281)."""

    var _v: UInt8

    comptime BOOL = ValueKind(0)
    comptime COUNT = ValueKind(1)
    comptime STRING = ValueKind(2)
    comptime INT = ValueKind(3)
    comptime INT8 = ValueKind(4)
    comptime INT16 = ValueKind(5)
    comptime INT32 = ValueKind(6)
    comptime INT64 = ValueKind(7)
    comptime UINT = ValueKind(8)
    comptime UINT8 = ValueKind(9)
    comptime UINT16 = ValueKind(10)
    comptime UINT32 = ValueKind(11)
    comptime UINT64 = ValueKind(12)
    comptime FLOAT32 = ValueKind(13)
    comptime FLOAT64 = ValueKind(14)

    def __eq__(self, other: ValueKind) -> Bool:
        return self._v == other._v

    def label(self) -> String:
        """The upstream `Type()` string for this kind."""
        if self == ValueKind.BOOL:
            return "bool"
        if self == ValueKind.COUNT:
            return "count"
        if self == ValueKind.STRING:
            return "string"
        if self == ValueKind.INT:
            return "int"
        if self == ValueKind.INT8:
            return "int8"
        if self == ValueKind.INT16:
            return "int16"
        if self == ValueKind.INT32:
            return "int32"
        if self == ValueKind.INT64:
            return "int64"
        if self == ValueKind.UINT:
            return "uint"
        if self == ValueKind.UINT8:
            return "uint8"
        if self == ValueKind.UINT16:
            return "uint16"
        if self == ValueKind.UINT32:
            return "uint32"
        if self == ValueKind.UINT64:
            return "uint64"
        if self == ValueKind.FLOAT32:
            return "float32"
        return "float64"


def fv_kind(v: FlagValue) -> ValueKind:
    """Tag of a `FlagValue` (FLG-281: match on the tag, never a user type)."""
    if v.isa[BoolValue]():
        return ValueKind.BOOL
    if v.isa[CountValue]():
        return ValueKind.COUNT
    if v.isa[StringValue]():
        return ValueKind.STRING
    if v.isa[NativeIntValue]():
        return ValueKind.INT
    if v.isa[SignedValue[DType.int8]]():
        return ValueKind.INT8
    if v.isa[SignedValue[DType.int16]]():
        return ValueKind.INT16
    if v.isa[SignedValue[DType.int32]]():
        return ValueKind.INT32
    if v.isa[SignedValue[DType.int64]]():
        return ValueKind.INT64
    if v.isa[NativeUintValue]():
        return ValueKind.UINT
    if v.isa[UnsignedValue[DType.uint8]]():
        return ValueKind.UINT8
    if v.isa[UnsignedValue[DType.uint16]]():
        return ValueKind.UINT16
    if v.isa[UnsignedValue[DType.uint32]]():
        return ValueKind.UINT32
    if v.isa[UnsignedValue[DType.uint64]]():
        return ValueKind.UINT64
    if v.isa[FloatValue[DType.float32]]():
        return ValueKind.FLOAT32
    return ValueKind.FLOAT64


def fv_set(ref v: FlagValue, text: String) raises:
    """Apply `text` to the value in place (Go `Value.Set`)."""
    if v.isa[BoolValue]():
        v.unsafe_get[BoolValue]().set(text)
    elif v.isa[CountValue]():
        v.unsafe_get[CountValue]().set(text)
    elif v.isa[StringValue]():
        v.unsafe_get[StringValue]().set(text)
    elif v.isa[NativeIntValue]():
        v.unsafe_get[NativeIntValue]().set(text)
    elif v.isa[SignedValue[DType.int8]]():
        v.unsafe_get[SignedValue[DType.int8]]().set(text)
    elif v.isa[SignedValue[DType.int16]]():
        v.unsafe_get[SignedValue[DType.int16]]().set(text)
    elif v.isa[SignedValue[DType.int32]]():
        v.unsafe_get[SignedValue[DType.int32]]().set(text)
    elif v.isa[SignedValue[DType.int64]]():
        v.unsafe_get[SignedValue[DType.int64]]().set(text)
    elif v.isa[NativeUintValue]():
        v.unsafe_get[NativeUintValue]().set(text)
    elif v.isa[UnsignedValue[DType.uint8]]():
        v.unsafe_get[UnsignedValue[DType.uint8]]().set(text)
    elif v.isa[UnsignedValue[DType.uint16]]():
        v.unsafe_get[UnsignedValue[DType.uint16]]().set(text)
    elif v.isa[UnsignedValue[DType.uint32]]():
        v.unsafe_get[UnsignedValue[DType.uint32]]().set(text)
    elif v.isa[UnsignedValue[DType.uint64]]():
        v.unsafe_get[UnsignedValue[DType.uint64]]().set(text)
    elif v.isa[FloatValue[DType.float32]]():
        v.unsafe_get[FloatValue[DType.float32]]().set(text)
    else:
        v.unsafe_get[FloatValue[DType.float64]]().set(text)


def fv_string(v: FlagValue) raises -> String:
    """Render the current value (Go `Value.String`)."""
    if v.isa[BoolValue]():
        return v.unsafe_get[BoolValue]().value_string()
    if v.isa[CountValue]():
        return v.unsafe_get[CountValue]().value_string()
    if v.isa[StringValue]():
        return v.unsafe_get[StringValue]().value_string()
    if v.isa[NativeIntValue]():
        return v.unsafe_get[NativeIntValue]().value_string()
    if v.isa[SignedValue[DType.int8]]():
        return v.unsafe_get[SignedValue[DType.int8]]().value_string()
    if v.isa[SignedValue[DType.int16]]():
        return v.unsafe_get[SignedValue[DType.int16]]().value_string()
    if v.isa[SignedValue[DType.int32]]():
        return v.unsafe_get[SignedValue[DType.int32]]().value_string()
    if v.isa[SignedValue[DType.int64]]():
        return v.unsafe_get[SignedValue[DType.int64]]().value_string()
    if v.isa[NativeUintValue]():
        return v.unsafe_get[NativeUintValue]().value_string()
    if v.isa[UnsignedValue[DType.uint8]]():
        return v.unsafe_get[UnsignedValue[DType.uint8]]().value_string()
    if v.isa[UnsignedValue[DType.uint16]]():
        return v.unsafe_get[UnsignedValue[DType.uint16]]().value_string()
    if v.isa[UnsignedValue[DType.uint32]]():
        return v.unsafe_get[UnsignedValue[DType.uint32]]().value_string()
    if v.isa[UnsignedValue[DType.uint64]]():
        return v.unsafe_get[UnsignedValue[DType.uint64]]().value_string()
    if v.isa[FloatValue[DType.float32]]():
        return v.unsafe_get[FloatValue[DType.float32]]().value_string()
    return v.unsafe_get[FloatValue[DType.float64]]().value_string()


def fv_type_name(v: FlagValue) -> String:
    """The upstream `Type()` string."""
    if v.isa[BoolValue]():
        return v.unsafe_get[BoolValue]().type_name()
    if v.isa[CountValue]():
        return v.unsafe_get[CountValue]().type_name()
    if v.isa[StringValue]():
        return v.unsafe_get[StringValue]().type_name()
    if v.isa[NativeIntValue]():
        return v.unsafe_get[NativeIntValue]().type_name()
    if v.isa[SignedValue[DType.int8]]():
        return v.unsafe_get[SignedValue[DType.int8]]().type_name()
    if v.isa[SignedValue[DType.int16]]():
        return v.unsafe_get[SignedValue[DType.int16]]().type_name()
    if v.isa[SignedValue[DType.int32]]():
        return v.unsafe_get[SignedValue[DType.int32]]().type_name()
    if v.isa[SignedValue[DType.int64]]():
        return v.unsafe_get[SignedValue[DType.int64]]().type_name()
    if v.isa[NativeUintValue]():
        return v.unsafe_get[NativeUintValue]().type_name()
    if v.isa[UnsignedValue[DType.uint8]]():
        return v.unsafe_get[UnsignedValue[DType.uint8]]().type_name()
    if v.isa[UnsignedValue[DType.uint16]]():
        return v.unsafe_get[UnsignedValue[DType.uint16]]().type_name()
    if v.isa[UnsignedValue[DType.uint32]]():
        return v.unsafe_get[UnsignedValue[DType.uint32]]().type_name()
    if v.isa[UnsignedValue[DType.uint64]]():
        return v.unsafe_get[UnsignedValue[DType.uint64]]().type_name()
    if v.isa[FloatValue[DType.float32]]():
        return v.unsafe_get[FloatValue[DType.float32]]().type_name()
    return v.unsafe_get[FloatValue[DType.float64]]().type_name()


def fv_is_bool_flag(v: FlagValue) -> Bool:
    """Go `IsBoolFlag()` (drives FLG-027 and short-form parsing)."""
    if v.isa[BoolValue]():
        return v.unsafe_get[BoolValue]().is_bool_flag()
    return False


# ---------------------------------------------------------------------------
# Kind markers (10 §3.1) — one per built-in kind with a native type today
# ---------------------------------------------------------------------------


trait Kind:
    """A built-in value kind (10 §3.1): native type + Type() string."""

    comptime Native: Copyable & Deinitable
    comptime TYPE_NAME: StaticString

    @staticmethod
    def make_value(var cell: Binding[Self.Native]) raises -> FlagValue:
        raise Error("pflag: Kind conformer must implement make_value")


struct KBool(Kind):
    comptime Native = Bool
    comptime TYPE_NAME = "bool"

    @staticmethod
    def make_value(var cell: Binding[Bool]) -> FlagValue:
        return FlagValue(BoolValue(cell^))


struct KCount(Kind):
    comptime Native = Int
    comptime TYPE_NAME = "count"

    @staticmethod
    def make_value(var cell: Binding[Int]) -> FlagValue:
        return FlagValue(CountValue(cell^))


struct KString(Kind):
    comptime Native = String
    comptime TYPE_NAME = "string"

    @staticmethod
    def make_value(var cell: Binding[String]) -> FlagValue:
        return FlagValue(StringValue(cell^))


struct KInt(Kind):
    comptime Native = Int
    comptime TYPE_NAME = "int"

    @staticmethod
    def make_value(var cell: Binding[Int]) -> FlagValue:
        return FlagValue(NativeIntValue(cell^))


struct KInt8(Kind):
    comptime Native = Int8
    comptime TYPE_NAME = "int8"

    @staticmethod
    def make_value(var cell: Binding[Int8]) -> FlagValue:
        return FlagValue(SignedValue[DType.int8](cell^))


struct KInt16(Kind):
    comptime Native = Int16
    comptime TYPE_NAME = "int16"

    @staticmethod
    def make_value(var cell: Binding[Int16]) -> FlagValue:
        return FlagValue(SignedValue[DType.int16](cell^))


struct KInt32(Kind):
    comptime Native = Int32
    comptime TYPE_NAME = "int32"

    @staticmethod
    def make_value(var cell: Binding[Int32]) -> FlagValue:
        return FlagValue(SignedValue[DType.int32](cell^))


struct KInt64(Kind):
    comptime Native = Int64
    comptime TYPE_NAME = "int64"

    @staticmethod
    def make_value(var cell: Binding[Int64]) -> FlagValue:
        return FlagValue(SignedValue[DType.int64](cell^))


struct KUint(Kind):
    comptime Native = UInt
    comptime TYPE_NAME = "uint"

    @staticmethod
    def make_value(var cell: Binding[UInt]) -> FlagValue:
        return FlagValue(NativeUintValue(cell^))


struct KUint8(Kind):
    comptime Native = UInt8
    comptime TYPE_NAME = "uint8"

    @staticmethod
    def make_value(var cell: Binding[UInt8]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint8](cell^))


struct KUint16(Kind):
    comptime Native = UInt16
    comptime TYPE_NAME = "uint16"

    @staticmethod
    def make_value(var cell: Binding[UInt16]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint16](cell^))


struct KUint32(Kind):
    comptime Native = UInt32
    comptime TYPE_NAME = "uint32"

    @staticmethod
    def make_value(var cell: Binding[UInt32]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint32](cell^))


struct KUint64(Kind):
    comptime Native = UInt64
    comptime TYPE_NAME = "uint64"

    @staticmethod
    def make_value(var cell: Binding[UInt64]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint64](cell^))


struct KFloat32(Kind):
    comptime Native = Float32
    comptime TYPE_NAME = "float32"

    @staticmethod
    def make_value(var cell: Binding[Float32]) raises -> FlagValue:
        # Blocked on the gocompat shortest-float formatter (FLG-275).
        raise Error("pflag: float value semantics land with W5.10 (FLG-275 gocompat)")


struct KFloat64(Kind):
    comptime Native = Float64
    comptime TYPE_NAME = "float64"

    @staticmethod
    def make_value(var cell: Binding[Float64]) raises -> FlagValue:
        raise Error("pflag: float value semantics land with W5.10 (FLG-275 gocompat)")
