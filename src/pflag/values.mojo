"""tui.pflag.values: value kinds and the closed `FlagValue` union
(10-pflag §3.1-§3.2, §3.8; W5.8 + W5.10 scope).

What landed in W5.8:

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
  integer" etc.), not gocompat formatting.

What W5.10 adds (this file):

- `FloatValue` completes through the shared gocompat module
  (`go_parse_float`, `format_float_g_shortest`; FLG-174/FLG-275).
- Every gocompat-dependent kind: duration, ip, ipMask, ipNet, bytesHex,
  bytesBase64, time, the twelve slice kinds and the three map kinds
  (§4.14-§4.19), with the `SliceValue` surface (append/replace/
  get_slice, FLG-161/FLG-212) and the per-kind `changed` state that
  makes the first successful `set` replace a slice/map default
  (FLG-200/FLG-221).
- The `Kind` markers grow `zero`/`render`/`current` so FlagSet's typed
  getters (§4.20) stay generic (FLG-285).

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

from std.collections import Dict, List
from std.sys import size_of
from std.utils import Variant

from tui.binding import Binding
from tui.gocompat import (
    CSVReader,
    GoDuration,
    GoTime,
    IP,
    IPMask,
    IPNet,
    base64_std_decode,
    base64_std_encode,
    csv_read,
    csv_write_record,
    duration_string,
    format_float_f6,
    format_float_g_shortest,
    go_atoi,
    go_parse_bool,
    go_parse_float,
    go_parse_int as _gocompat_go_parse_int,
    go_parse_uint as _gocompat_go_parse_uint,
    go_quote as _gocompat_go_quote,
    go_quote_rune as _gocompat_go_quote_rune,
    go_time_format_rfc3339nano,
    go_time_is_zero,
    go_time_parse,
    hex_decode,
    hex_encode_upper,
    ip_string,
    mask_string,
    net_string,
    parse_cidr,
    parse_duration,
    parse_ip,
    parse_ipv4_mask,
    utf8_seq_len as _gocompat_utf8_seq_len,
)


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
# Go-compatible integer parsing (strconv.ParseInt/ParseUint base 0)
# ---------------------------------------------------------------------------
# W5.8 carried local base-0 parsers; the full gocompat module (FLG-271)
# landed with W5.10 and replaces them. These thin wrappers keep the
# raising call signature the W5.8 value structs use.


def go_parse_int(s: String, bit_size: Int) raises -> Int:
    """Go `strconv.ParseInt(s, 0, bit_size)`, raising its exact text."""
    var pair = _gocompat_go_parse_int(s, 0, bit_size)
    if pair[1] != "":
        raise Error(pair[1])
    return pair[0]


def go_parse_uint(s: String, bit_size: Int) raises -> UInt64:
    """Go `strconv.ParseUint(s, 0, bit_size)`, raising its exact text."""
    var pair = _gocompat_go_parse_uint(s, 0, bit_size)
    if pair[1] != "":
        raise Error(pair[1])
    return pair[0]


# ---------------------------------------------------------------------------
# Go quoting (fmt %q for strings and runes) — FLG-270 gocompat
# ---------------------------------------------------------------------------
# W5.8 carried a minimal local quoter; the full Go `strconv.Quote`
# (unicode escapes, invalid UTF-8 bytes, `\a \b \f \v`, ...) landed
# with the shared gocompat module in W5.10 and replaces it (the W5.8
# decision doc's instruction). The old entry points stay so the FlagSet
# core and the W5.9 parser keep their imports.


def go_quote(s: String) -> String:
    """Go `%q` of a string (double quotes) — gocompat FLG-270."""
    return _gocompat_go_quote(s)


def go_quote_rune(s: String) -> String:
    """Go `%q` of the first rune of `s` (single quotes) — FLG-270.

    The W5.9 parser passes whole characters here (FLG-113); an invalid
    lead byte degrades to the Latin-1 rune, like Go quoting a lone byte.
    """
    from tui.gocompat import utf8_decode

    var r = utf8_decode(s, 0)
    if r < 0:
        r = Int(s.unsafe_ptr()[unsafe_offset=0])
    return _gocompat_go_quote_rune(r)


def utf8_seq_len(b: UInt8, s: String, i: Int) -> Int:
    """How many bytes the valid UTF-8 sequence starting at `s[i]` spans
    (0 when invalid) — gocompat FLG-270 (W5.9 parser FLG-113 quirk)."""
    return _gocompat_utf8_seq_len(s, i)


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
    """float32/float64 (float32.go/float64.go; FLG-174 via gocompat)."""

    var cell: Binding[Scalar[Self.dt]]

    def set(self, text: String) raises:
        comptime bits: Int = 8 * size_of[Scalar[Self.dt]]()
        var pair = go_parse_float(text, bits)
        if pair[1] != "":
            raise Error("must be a number")
        self.cell[] = pair[0].cast[Self.dt]()

    def value_string(self) raises -> String:
        comptime bits: Int = 8 * size_of[Scalar[Self.dt]]()
        return format_float_g_shortest(Float64(self.cell[]), bits)

    def type_name(self) -> String:
        if Self.dt == DType.float64:
            return "float64"
        return "float32"


# ---------------------------------------------------------------------------
# Shared text helpers for the gocompat-dependent kinds (W5.10)
# ---------------------------------------------------------------------------


def _go_is_space_rune(r: Int) -> Bool:
    """Go `unicode.IsSpace` (same set as the csv writer's check)."""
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


def _trim_space(s: String) -> String:
    """Go `strings.TrimSpace` (Unicode whitespace at both ends)."""
    from tui.gocompat import utf8_decode

    var n = s.byte_length()
    var start: Int = 0
    while start < n:
        var r = utf8_decode(s, start)
        if r < 0:
            r = Int(s.unsafe_ptr()[unsafe_offset=start])
            if not _go_is_space_rune(r):
                break
            start += 1
            continue
        if not _go_is_space_rune(r):
            break
        var seq = _gocompat_utf8_seq_len(s, start)
        if seq < 1:
            seq = 1
        start += seq
    var end: Int = n
    while end > start:
        # walk back one rune
        var back = end - 1
        while back > start and (Int(s.unsafe_ptr()[unsafe_offset=back]) & 0xC0) == 0x80:
            back -= 1
        var r = utf8_decode(s, back)
        if r < 0:
            r = Int(s.unsafe_ptr()[unsafe_offset=back])
            if not _go_is_space_rune(r):
                break
            end -= 1
            continue
        if not _go_is_space_rune(r):
            break
        end = back
    var t = String(s[byte=start:end])
    return t^


def _strip_quote_chars(s: String) -> String:
    """Remove every `"`, `'` and backtick byte (boolSlice/ipSlice input)."""
    var out = String()
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b != 0x22 and b != 0x27 and b != 0x60:
            out += chr(b)
        i += 1
    return out


def _split_commas(s: String) -> List[String]:
    """Split on every ',' with no CSV and no trimming."""
    var out = List[String]()
    var start: Int = 0
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == 0x2C:
            var t = String(s[byte=start:i])
            out.append(t^)
            start = i + 1
        i += 1
    var last = String(s[byte=start:n])
    out.append(last^)
    return out^


def _csv_first_record(text: String) raises -> List[String]:
    """Go pflag `readAsCSV`: one csv record; "" is the empty record."""
    if text == "":
        return List[String]()
    var reader = CSVReader(text)
    var pair = csv_read(reader)
    if pair[1] != "":
        raise Error(pair[1])
    return pair[0].copy()


def _write_as_csv(fields: List[String]) -> String:
    """Go pflag `writeAsCSV`: one csv record without the trailing newline."""
    var line = csv_write_record(fields)
    var n = line.byte_length()
    if n > 0 and Int(line.unsafe_ptr()[unsafe_offset=n - 1]) == 0x0A:
        var t = String(line[byte = 0 : n - 1])
        return t^
    return line


def _wrap_brackets(body: String) -> String:
    return "[" + body + "]"


def _join_commas(parts: List[String]) -> String:
    var out = String()
    for i in range(len(parts)):
        if i > 0:
            out += ","
        out += parts[i]
    return out


def _find_byte(s: String, b: Int) -> Int:
    var i: Int = 0
    var n = s.byte_length()
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == b:
            return i
        i += 1
    return -1


def _trim_quotes(s: String) -> String:
    """Strip ALL leading and trailing double quotes (Go strings.Trim
    with the `"` cutset)."""
    var n = s.byte_length()
    var start: Int = 0
    var end: Int = n
    while start < end and Int(s.unsafe_ptr()[unsafe_offset=start]) == 0x22:
        start += 1
    while end > start and Int(s.unsafe_ptr()[unsafe_offset=end - 1]) == 0x22:
        end -= 1
    var t = String(s[byte=start:end])
    return t^


def _sort_strings(mut items: List[String]):
    """In-place insertion sort by byte value (maps render sorted keys,
    FLG-223/FLG-225)."""
    var n = len(items)
    var i: Int = 1
    while i < n:
        var key = items[i]
        var j = i - 1
        while j >= 0 and items[j] > key:
            items[j + 1] = items[j]
            j -= 1
        items[j + 1] = key
        i += 1
    return None


# ---------------------------------------------------------------------------
# SliceValue trait (10 §3.2; FLG-161, FLG-212)
# ---------------------------------------------------------------------------


trait SliceValue(Value):
    """The pflag slice surface: Append/Replace/GetSlice (FLG-161).

    `append` parses exactly one element with the element rules (no
    splitting; ip/ipNet trim, bool does not), `replace` parses every
    element and swaps the value atomically, `get_slice` renders elements
    as in `string()`. None of them touch the FLG-200 first-set state.
    """

    def append(self, text: String) raises:
        raise Error("pflag: SliceValue conformer must implement append")

    def replace(self, values: List[String]) raises:
        raise Error("pflag: SliceValue conformer must implement replace")

    def get_slice(self) -> List[String]:
        return List[String]()


# ---------------------------------------------------------------------------
# Scalar built-ins on gocompat (W5.10; §4.14-§4.17)
# ---------------------------------------------------------------------------


comptime RFC3339NANO_LAYOUT = "2006-01-02T15:04:05.999999999Z07:00"
comptime RFC1123Z_LAYOUT = "Mon, 02 Jan 2006 15:04:05 -0700"


@fieldwise_init
struct DurationValue(Copyable, Movable, Value):
    """`duration` (duration.go; FLG-177 through gocompat FLG-272)."""

    var cell: Binding[GoDuration]

    def set(self, text: String) raises:
        var pair = parse_duration(text)
        if pair[1] != "":
            raise Error('must be a duration like "30s" or "5m"')
        self.cell[] = pair[0]

    def value_string(self) raises -> String:
        return duration_string(self.cell[])

    def type_name(self) -> String:
        return "duration"


@fieldwise_init
struct IPValue(Copyable, Movable, Value):
    """`ip` (ip.go; FLG-180/FLG-181)."""

    var cell: Binding[IP]

    def set(self, text: String) raises:
        if text == "":
            return  # empty succeeds without changing the value
        var pair = parse_ip(_trim_space(text))
        if not pair[1]:
            raise Error("failed to parse IP: " + go_quote(text))
        self.cell[] = pair[0]

    def value_string(self) raises -> String:
        return ip_string(self.cell[])

    def type_name(self) -> String:
        return "ip"


@fieldwise_init
struct IPMaskValue(Copyable, Movable, Value):
    """`ipMask` (ipmask.go; FLG-182)."""

    var cell: Binding[IPMask]

    def set(self, text: String) raises:
        var pair = parse_ipv4_mask(text)
        if not pair[1]:
            raise Error("failed to parse IP mask: " + go_quote(text))
        self.cell[] = pair[0]

    def value_string(self) raises -> String:
        return mask_string(self.cell[])

    def type_name(self) -> String:
        return "ipMask"


@fieldwise_init
struct IPNetValue(Copyable, Movable, Value):
    """`ipNet` (ipnet.go; FLG-183): stores the network address."""

    var cell: Binding[IPNet]

    def set(self, text: String) raises:
        var triple = parse_cidr(_trim_space(text))
        if triple[2] != "":
            raise Error(triple[2])
        self.cell[] = triple[1]

    def value_string(self) raises -> String:
        return net_string(self.cell[])

    def type_name(self) -> String:
        return "ipNet"


@fieldwise_init
struct BytesHexValue(Copyable, Movable, Value):
    """`bytesHex` (bytes.go; FLG-185)."""

    var cell: Binding[List[UInt8]]

    def set(self, text: String) raises:
        var pair = hex_decode(_trim_space(text))
        if pair[1] != "":
            raise Error(pair[1])
        self.cell[] = pair[0].copy()

    def value_string(self) raises -> String:
        return hex_encode_upper(self.cell[])

    def type_name(self) -> String:
        return "bytesHex"


@fieldwise_init
struct BytesBase64Value(Copyable, Movable, Value):
    """`bytesBase64` (bytes.go; FLG-186)."""

    var cell: Binding[List[UInt8]]

    def set(self, text: String) raises:
        var pair = base64_std_decode(_trim_space(text))
        if pair[1] != "":
            raise Error(pair[1])
        self.cell[] = pair[0].copy()

    def value_string(self) raises -> String:
        return base64_std_encode(self.cell[])

    def type_name(self) -> String:
        return "bytesBase64"


@fieldwise_init
struct TimeValue(Copyable, Movable, Value):
    """`time` (time.go; FLG-190/FLG-191): first matching layout wins."""

    var cell: Binding[GoTime]

    def set(self, text: String) raises:
        var trimmed = _trim_space(text)
        var pair = go_time_parse(RFC3339NANO_LAYOUT, trimmed)
        if pair[1] == "":
            self.cell[] = pair[0]
            return
        pair = go_time_parse(RFC1123Z_LAYOUT, trimmed)
        if pair[1] == "":
            self.cell[] = pair[0]
            return
        raise Error(
            "invalid time format `"
            + trimmed
            + "` must be one of: `"
            + RFC3339NANO_LAYOUT
            + "`, `"
            + RFC1123Z_LAYOUT
            + "`"
        )

    def value_string(self) raises -> String:
        var t = self.cell[]
        if go_time_is_zero(t):
            return ""  # FLG-191: the zero time renders empty
        return go_time_format_rfc3339nano(t)

    def type_name(self) -> String:
        return "time"


# ---------------------------------------------------------------------------
# Slice built-ins (W5.10; §4.18, FLG-200..FLG-213)
# ---------------------------------------------------------------------------
# Every slice value keeps the caller's cell plus the per-value `changed`
# state (a shared Bool cell, so `set` can flip it through a borrowed
# self): the first successful `set` replaces the constructor-supplied
# default, later sets append (FLG-200). `append`/`replace` never touch
# that state. All sets parse into a temporary list first, so a failure
# leaves the value and the state unchanged (FLG-178/FLG-222).


@fieldwise_init
struct BoolSliceValue(Copyable, Movable, SliceValue):
    """`boolSlice` (bool_slice.go; FLG-209)."""

    var cell: Binding[List[Bool]]
    var changed: Binding[Bool]

    def _parse_one(self, text: String) raises -> Bool:
        # append/replace rules: no quote stripping, no trimming
        var pair = go_parse_bool(text)
        if pair[1] != "":
            raise Error(pair[1])
        return pair[0]

    def set(self, text: String) raises:
        var fields = _csv_first_record(_strip_quote_chars(text))
        var parsed = List[Bool]()
        for f in fields:
            var pair = go_parse_bool(_trim_space(f))
            if pair[1] != "":
                raise Error(pair[1])
            parsed.append(pair[0])
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var fields = List[String]()
        for x in self.cell[]:
            fields.append("true" if x else "false")
        return _wrap_brackets(_write_as_csv(fields))

    def type_name(self) -> String:
        return "boolSlice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_one(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[Bool]()
        for v in values:
            parsed.append(self._parse_one(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append("true" if x else "false")
        return out^


@fieldwise_init
struct NativeIntSliceValue(Copyable, Movable, SliceValue):
    """`intSlice` (int_slice.go; FLG-204): Atoi, base 10 only."""

    var cell: Binding[List[Int]]
    var changed: Binding[Bool]

    def _parse_one(self, text: String) raises -> Int:
        var pair = go_atoi(text)
        if pair[1] != "":
            raise Error(pair[1])
        return pair[0]

    def set(self, text: String) raises:
        var parsed = List[Int]()
        for piece in _split_commas(text):
            parsed.append(self._parse_one(piece))
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var parts = List[String]()
        for x in self.cell[]:
            parts.append(String(x))
        return _wrap_brackets(_join_commas(parts))

    def type_name(self) -> String:
        return "intSlice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_one(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[Int]()
        for v in values:
            parsed.append(self._parse_one(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append(String(x))
        return out^


@fieldwise_init
struct SignedSliceValue[dt: DType](Copyable, Movable, SliceValue):
    """int32Slice/int64Slice (FLG-205): ParseInt base 0 at the width."""

    var cell: Binding[List[Scalar[Self.dt]]]
    var changed: Binding[Bool]

    def _parse_one(self, text: String) raises -> Scalar[Self.dt]:
        comptime bits: Int = 8 * size_of[Scalar[Self.dt]]()
        var pair = _gocompat_go_parse_int(text, 0, bits)
        if pair[1] != "":
            raise Error(pair[1])
        return pair[0].cast[Self.dt]()

    def set(self, text: String) raises:
        var parsed = List[Scalar[Self.dt]]()
        for piece in _split_commas(text):
            parsed.append(self._parse_one(piece))
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var parts = List[String]()
        for x in self.cell[]:
            parts.append(String(x))
        return _wrap_brackets(_join_commas(parts))

    def type_name(self) -> String:
        if Self.dt == DType.int32:
            return "int32Slice"
        return "int64Slice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_one(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[Scalar[Self.dt]]()
        for v in values:
            parsed.append(self._parse_one(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append(String(x))
        return out^


@fieldwise_init
struct UintSliceValue(Copyable, Movable, SliceValue):
    """`uintSlice` (uint_slice.go; FLG-206)."""

    var cell: Binding[List[UInt]]
    var changed: Binding[Bool]

    def _parse_one(self, text: String) raises -> UInt:
        var pair = _gocompat_go_parse_uint(text, 0, 64)
        if pair[1] != "":
            raise Error(pair[1])
        return UInt(pair[0])

    def set(self, text: String) raises:
        var parsed = List[UInt]()
        for piece in _split_commas(text):
            parsed.append(self._parse_one(piece))
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var parts = List[String]()
        for x in self.cell[]:
            parts.append(String(x))
        return _wrap_brackets(_join_commas(parts))

    def type_name(self) -> String:
        return "uintSlice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_one(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[UInt]()
        for v in values:
            parsed.append(self._parse_one(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append(String(x))
        return out^


@fieldwise_init
struct FloatSliceValue[dt: DType](Copyable, Movable, SliceValue):
    """float32Slice/float64Slice (FLG-207): string() uses Go %f."""

    var cell: Binding[List[Scalar[Self.dt]]]
    var changed: Binding[Bool]

    comptime bits: Int = 8 * size_of[Scalar[Self.dt]]()

    def _parse_one(self, text: String) raises -> Scalar[Self.dt]:
        var pair = go_parse_float(text, Self.bits)
        if pair[1] != "":
            raise Error(pair[1])
        return pair[0].cast[Self.dt]()

    def _render_f6(self, x: Scalar[Self.dt]) -> String:
        return format_float_f6(Float64(x), Self.bits)

    def set(self, text: String) raises:
        var parsed = List[Scalar[Self.dt]]()
        for piece in _split_commas(text):
            parsed.append(self._parse_one(piece))
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var parts = List[String]()
        for x in self.cell[]:
            parts.append(self._render_f6(x))
        return _wrap_brackets(_join_commas(parts))

    def type_name(self) -> String:
        if Self.dt == DType.float32:
            return "float32Slice"
        return "float64Slice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_one(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[Scalar[Self.dt]]()
        for v in values:
            parsed.append(self._parse_one(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        # FLG-212: element strings formatted as in string() (%f)
        var out = List[String]()
        for x in self.cell[]:
            out.append(self._render_f6(x))
        return out^


@fieldwise_init
struct DurationSliceValue(Copyable, Movable, SliceValue):
    """`durationSlice` (duration_slice.go; FLG-208)."""

    var cell: Binding[List[GoDuration]]
    var changed: Binding[Bool]

    def _parse_one(self, text: String) raises -> GoDuration:
        var pair = parse_duration(text)
        if pair[1] != "":
            raise Error(pair[1])
        return pair[0]

    def set(self, text: String) raises:
        var parsed = List[GoDuration]()
        for piece in _split_commas(text):
            parsed.append(self._parse_one(piece))
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var parts = List[String]()
        for x in self.cell[]:
            parts.append(duration_string(x))
        return _wrap_brackets(_join_commas(parts))

    def type_name(self) -> String:
        return "durationSlice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_one(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[GoDuration]()
        for v in values:
            parsed.append(self._parse_one(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append(duration_string(x))
        return out^


@fieldwise_init
struct IPSliceValue(Copyable, Movable, SliceValue):
    """`ipSlice` (ip_slice.go; FLG-210)."""

    var cell: Binding[List[IP]]
    var changed: Binding[Bool]

    def _parse_field(self, text: String) raises -> IP:
        # set rules: trim, then parse; errors name the untrimmed text
        var pair = parse_ip(_trim_space(text))
        if not pair[1]:
            raise Error("invalid string being converted to IP address: " + text)
        return pair[0]

    def set(self, text: String) raises:
        var parsed = List[IP]()
        for f in _csv_first_record(_strip_quote_chars(text)):
            parsed.append(self._parse_field(f))
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var fields = List[String]()
        for x in self.cell[]:
            fields.append(ip_string(x))
        return _wrap_brackets(_write_as_csv(fields))

    def type_name(self) -> String:
        return "ipSlice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_field(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[IP]()
        for v in values:
            parsed.append(self._parse_field(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append(ip_string(x))
        return out^


@fieldwise_init
struct IPNetSliceValue(Copyable, Movable, SliceValue):
    """`ipNetSlice` (ipnet_slice.go; FLG-211)."""

    var cell: Binding[List[IPNet]]
    var changed: Binding[Bool]

    def _parse_field(self, text: String) raises -> IPNet:
        var triple = parse_cidr(_trim_space(text))
        if triple[2] != "":
            raise Error("invalid string being converted to CIDR: " + text)
        return triple[1]

    def set(self, text: String) raises:
        var parsed = List[IPNet]()
        for f in _csv_first_record(_strip_quote_chars(text)):
            parsed.append(self._parse_field(f))
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        var fields = List[String]()
        for x in self.cell[]:
            fields.append(net_string(x))
        return _wrap_brackets(_write_as_csv(fields))

    def type_name(self) -> String:
        return "ipNetSlice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(self._parse_field(text))
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[IPNet]()
        for v in values:
            parsed.append(self._parse_field(v))
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append(net_string(x))
        return out^


@fieldwise_init
struct StringSliceValue[is_array: Bool](Copyable, Movable, SliceValue):
    """stringSlice/stringArray (FLG-201/FLG-202/FLG-203)."""

    var cell: Binding[List[String]]
    var changed: Binding[Bool]

    def set(self, text: String) raises:
        var parsed = List[String]()
        if Self.is_array:
            # stringArray: exactly one verbatim element (FLG-203)
            parsed.append(text)
        else:
            # stringSlice: one csv record (FLG-201)
            for f in _csv_first_record(text):
                parsed.append(f)
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for x in parsed:
                cur.append(x)
            self.cell[] = cur^

    def value_string(self) raises -> String:
        # FLG-202: csv encoding of the elements, wrapped in brackets
        return _wrap_brackets(_write_as_csv(self.cell.get()))

    def type_name(self) -> String:
        if Self.is_array:
            return "stringArray"
        return "stringSlice"

    def append(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(text)
        self.cell[] = cur^

    def replace(self, values: List[String]) raises:
        var parsed = List[String]()
        for v in values:
            parsed.append(v)
        self.cell[] = parsed^

    def get_slice(self) -> List[String]:
        var out = List[String]()
        for x in self.cell[]:
            out.append(x)
        return out^


# ---------------------------------------------------------------------------
# Map built-ins (W5.10; §4.19, FLG-220..FLG-227)
# ---------------------------------------------------------------------------


@fieldwise_init
struct StringToStringValue(Copyable, Movable, Value):
    """`stringToString` (string_to_string.go; FLG-220..FLG-223)."""

    var cell: Binding[Dict[String, String]]
    var changed: Binding[Bool]

    def set(self, text: String) raises:
        var n_eq: Int = 0
        for i in range(text.byte_length()):
            if Int(text.unsafe_ptr()[unsafe_offset=i]) == 0x3D:
                n_eq += 1
        var fields = List[String]()
        if n_eq == 0:
            raise Error(text + " must be formatted as key=value")
        elif n_eq == 1:
            fields.append(_trim_quotes(text))
        else:
            # one csv record; a second record is rejected (FLG-220)
            if text == "":
                raise Error(" must be formatted as key=value")
            var reader = CSVReader(text)
            var pair = csv_read(reader)
            if pair[1] != "":
                raise Error(pair[1])
            fields = pair[0].copy()
            var second = csv_read(reader)
            if second[1] != "EOF":
                raise Error(
                    "must be a single CSV record; quote fields containing newlines"
                )
        var parsed = Dict[String, String]()
        for f in fields:
            var eq = _find_byte(f, 0x3D)
            if eq < 0:
                raise Error(f + " must be formatted as key=value")
            parsed[String(f[byte=0:eq])] = String(f[byte = eq + 1 : f.byte_length()])
        if not self.changed[]:
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for k in parsed.keys():
                cur[k] = parsed[k]
            self.cell[] = cur^

    def value_string(self) raises -> String:
        # FLG-223: sorted keys, one csv record of `k=v`, trailing
        # newline removed, wrapped in brackets
        var m = self.cell.get()
        var keys = List[String]()
        for k in m.keys():
            keys.append(k)
        _sort_strings(keys)
        var records = List[String]()
        for k in keys:
            records.append(k + "=" + m[k])
        return _wrap_brackets(_write_as_csv(records))

    def type_name(self) -> String:
        return "stringToString"


@fieldwise_init
struct StringToIntValue[is64: Bool](Copyable, Movable, Value):
    """stringToInt/stringToInt64 (FLG-224/FLG-225)."""

    var cell: Binding[Dict[String, Int]]
    var changed: Binding[Bool]

    def _parse_value(self, text: String) raises -> Int:
        if Self.is64:
            # stringToInt64: ParseInt(v, 10, 64)
            var pair = _gocompat_go_parse_int(text, 10, 64)
            if pair[1] != "":
                raise Error(pair[1])
            return pair[0]
        # stringToInt: Atoi
        var pair = go_atoi(text)
        if pair[1] != "":
            raise Error(pair[1])
        return pair[0]

    def set(self, text: String) raises:
        var parsed = Dict[String, Int]()
        for piece in _split_commas(text):
            var eq = _find_byte(piece, 0x3D)
            if eq < 0:
                raise Error(piece + " must be formatted as key=value")
            var key = String(piece[byte=0:eq])
            parsed[key] = self._parse_value(
                String(piece[byte = eq + 1 : piece.byte_length()])
            )
        if not self.changed[]:
            # FLG-224: the first set replaces the map entirely
            self.cell[] = parsed^
            self.changed[] = True
        else:
            var cur = self.cell.get()
            for k in parsed.keys():
                cur[k] = parsed[k]
            self.cell[] = cur^

    def value_string(self) raises -> String:
        # FLG-225: sorted keys, plain `k=v` joined with commas, no csv
        var m = self.cell.get()
        var keys = List[String]()
        for k in m.keys():
            keys.append(k)
        _sort_strings(keys)
        var parts = List[String]()
        for k in keys:
            parts.append(k + "=" + String(m[k]))
        return _wrap_brackets(_join_commas(parts))

    def type_name(self) -> String:
        if Self.is64:
            return "stringToInt64"
        return "stringToInt"


# ---------------------------------------------------------------------------
# Closed union + kind tag (10 §3.2, FLG-281)
# ---------------------------------------------------------------------------


struct FuncValue[is_bool: Bool](Copyable, Movable, Value):
    """`func` / `boolfunc` (func.go, bool_func.go; FLG-032, 193, 194): every
    `set` is recorded in `cell` (the callback stand-in); `string()` is ""."""

    var cell: Binding[List[String]]
    var reject: String  # a value the callback refuses (after logging it)

    def __init__(out self, var cell: Binding[List[String]], reject: String = ""):
        self.cell = cell^
        self.reject = reject

    def set(self, text: String) raises:
        var cur = self.cell.get()
        cur.append(text)
        self.cell[] = cur^
        if self.reject != "" and text == self.reject:
            raise Error("callback rejected " + text)

    def value_string(self) raises -> String:
        return ""

    def type_name(self) -> String:
        return "boolfunc" if Self.is_bool else "func"

    def is_bool_flag(self) -> Bool:
        return Self.is_bool


struct CustomValue(Copyable, Movable, Value):
    """A user-defined value as data (FLG-162..165): `set` records every call
    in `calls`, rejects text outside `allowed` (when non-empty) with `error`
    verbatim, and otherwise stores the text in `cell`."""

    var cell: Binding[String]
    var calls: Binding[List[String]]
    var allowed: List[String]
    var bool_like: Bool
    var error: String
    var type: String
    var parse_int: Bool  # flag_test.go customValue: ParseInt(s, 0, 64)
    var as_list: Bool  # flag_test.go flagVar: appends; String is `[a b c]`

    def __init__(
        out self,
        var cell: Binding[String],
        var calls: Binding[List[String]],
        allowed: List[String],
        bool_like: Bool,
        error: String,
        type: String,
        parse_int: Bool = False,
        as_list: Bool = False,
    ):
        self.parse_int = parse_int
        self.as_list = as_list
        self.cell = cell^
        self.calls = calls^
        self.allowed = allowed.copy()
        self.bool_like = bool_like
        self.error = error
        self.type = type

    def set(self, text: String) raises:
        if len(self.allowed) > 0:
            var ok = False
            for a in self.allowed:
                if a == text:
                    ok = True
            if not ok:
                var msg = self.error if self.error != "" else "invalid value"
                raise Error(msg.replace("{q}", go_quote(text)))
        var cur = self.calls.get()
        cur.append(text)
        self.calls[] = cur^
        if self.parse_int:
            # Go stores the parsed value even when ParseInt fails.
            var pair = _gocompat_go_parse_int(text, 0, 64)
            self.cell[] = String(pair[0])
            if pair[1] != "":
                raise Error(pair[1])
            return
        self.cell[] = text

    def value_string(self) raises -> String:
        if self.as_list:
            return "[" + " ".join(self.calls.get()) + "]"
        return self.cell[]

    def type_name(self) -> String:
        return self.type

    def is_bool_flag(self) -> Bool:
        return self.bool_like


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
    DurationValue,
    IPValue,
    IPMaskValue,
    IPNetValue,
    BytesHexValue,
    BytesBase64Value,
    TimeValue,
    BoolSliceValue,
    NativeIntSliceValue,
    SignedSliceValue[DType.int32],
    SignedSliceValue[DType.int64],
    UintSliceValue,
    FloatSliceValue[DType.float32],
    FloatSliceValue[DType.float64],
    DurationSliceValue,
    IPSliceValue,
    IPNetSliceValue,
    StringSliceValue[False],
    StringSliceValue[True],
    StringToStringValue,
    StringToIntValue[False],
    StringToIntValue[True],
    FuncValue[False],
    FuncValue[True],
    CustomValue,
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
    comptime DURATION = ValueKind(15)
    comptime IP = ValueKind(16)
    comptime IPMASK = ValueKind(17)
    comptime IPNET = ValueKind(18)
    comptime BYTES_HEX = ValueKind(19)
    comptime BYTES_BASE64 = ValueKind(20)
    comptime TIME = ValueKind(21)
    comptime BOOL_SLICE = ValueKind(22)
    comptime INT_SLICE = ValueKind(23)
    comptime INT32_SLICE = ValueKind(24)
    comptime INT64_SLICE = ValueKind(25)
    comptime UINT_SLICE = ValueKind(26)
    comptime FLOAT32_SLICE = ValueKind(27)
    comptime FLOAT64_SLICE = ValueKind(28)
    comptime DURATION_SLICE = ValueKind(29)
    comptime IP_SLICE = ValueKind(30)
    comptime IPNET_SLICE = ValueKind(31)
    comptime STRING_SLICE = ValueKind(32)
    comptime STRING_ARRAY = ValueKind(33)
    comptime STRING_TO_STRING = ValueKind(34)
    comptime STRING_TO_INT = ValueKind(35)
    comptime STRING_TO_INT64 = ValueKind(36)
    comptime FUNC = ValueKind(37)
    comptime BOOLFUNC = ValueKind(38)
    comptime CUSTOM = ValueKind(39)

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
        if self == ValueKind.FLOAT64:
            return "float64"
        if self == ValueKind.DURATION:
            return "duration"
        if self == ValueKind.IP:
            return "ip"
        if self == ValueKind.IPMASK:
            return "ipMask"
        if self == ValueKind.IPNET:
            return "ipNet"
        if self == ValueKind.BYTES_HEX:
            return "bytesHex"
        if self == ValueKind.BYTES_BASE64:
            return "bytesBase64"
        if self == ValueKind.TIME:
            return "time"
        if self == ValueKind.BOOL_SLICE:
            return "boolSlice"
        if self == ValueKind.INT_SLICE:
            return "intSlice"
        if self == ValueKind.INT32_SLICE:
            return "int32Slice"
        if self == ValueKind.INT64_SLICE:
            return "int64Slice"
        if self == ValueKind.UINT_SLICE:
            return "uintSlice"
        if self == ValueKind.FLOAT32_SLICE:
            return "float32Slice"
        if self == ValueKind.FLOAT64_SLICE:
            return "float64Slice"
        if self == ValueKind.DURATION_SLICE:
            return "durationSlice"
        if self == ValueKind.IP_SLICE:
            return "ipSlice"
        if self == ValueKind.IPNET_SLICE:
            return "ipNetSlice"
        if self == ValueKind.STRING_SLICE:
            return "stringSlice"
        if self == ValueKind.STRING_ARRAY:
            return "stringArray"
        if self == ValueKind.STRING_TO_STRING:
            return "stringToString"
        if self == ValueKind.STRING_TO_INT:
            return "stringToInt"
        if self == ValueKind.FUNC:
            return "func"
        if self == ValueKind.BOOLFUNC:
            return "boolfunc"
        if self == ValueKind.CUSTOM:
            return "custom"
        return "stringToInt64"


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
    if v.isa[FloatValue[DType.float64]]():
        return ValueKind.FLOAT64
    if v.isa[DurationValue]():
        return ValueKind.DURATION
    if v.isa[IPValue]():
        return ValueKind.IP
    if v.isa[IPMaskValue]():
        return ValueKind.IPMASK
    if v.isa[IPNetValue]():
        return ValueKind.IPNET
    if v.isa[BytesHexValue]():
        return ValueKind.BYTES_HEX
    if v.isa[BytesBase64Value]():
        return ValueKind.BYTES_BASE64
    if v.isa[TimeValue]():
        return ValueKind.TIME
    if v.isa[BoolSliceValue]():
        return ValueKind.BOOL_SLICE
    if v.isa[NativeIntSliceValue]():
        return ValueKind.INT_SLICE
    if v.isa[SignedSliceValue[DType.int32]]():
        return ValueKind.INT32_SLICE
    if v.isa[SignedSliceValue[DType.int64]]():
        return ValueKind.INT64_SLICE
    if v.isa[UintSliceValue]():
        return ValueKind.UINT_SLICE
    if v.isa[FloatSliceValue[DType.float32]]():
        return ValueKind.FLOAT32_SLICE
    if v.isa[FloatSliceValue[DType.float64]]():
        return ValueKind.FLOAT64_SLICE
    if v.isa[DurationSliceValue]():
        return ValueKind.DURATION_SLICE
    if v.isa[IPSliceValue]():
        return ValueKind.IP_SLICE
    if v.isa[IPNetSliceValue]():
        return ValueKind.IPNET_SLICE
    if v.isa[StringSliceValue[False]]():
        return ValueKind.STRING_SLICE
    if v.isa[StringSliceValue[True]]():
        return ValueKind.STRING_ARRAY
    if v.isa[StringToStringValue]():
        return ValueKind.STRING_TO_STRING
    if v.isa[StringToIntValue[False]]():
        return ValueKind.STRING_TO_INT
    if v.isa[FuncValue[False]]():
        return ValueKind.FUNC
    if v.isa[FuncValue[True]]():
        return ValueKind.BOOLFUNC
    if v.isa[CustomValue]():
        return ValueKind.CUSTOM
    return ValueKind.STRING_TO_INT64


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
    elif v.isa[FloatValue[DType.float64]]():
        v.unsafe_get[FloatValue[DType.float64]]().set(text)
    elif v.isa[DurationValue]():
        v.unsafe_get[DurationValue]().set(text)
    elif v.isa[IPValue]():
        v.unsafe_get[IPValue]().set(text)
    elif v.isa[IPMaskValue]():
        v.unsafe_get[IPMaskValue]().set(text)
    elif v.isa[IPNetValue]():
        v.unsafe_get[IPNetValue]().set(text)
    elif v.isa[BytesHexValue]():
        v.unsafe_get[BytesHexValue]().set(text)
    elif v.isa[BytesBase64Value]():
        v.unsafe_get[BytesBase64Value]().set(text)
    elif v.isa[TimeValue]():
        v.unsafe_get[TimeValue]().set(text)
    elif v.isa[BoolSliceValue]():
        v.unsafe_get[BoolSliceValue]().set(text)
    elif v.isa[NativeIntSliceValue]():
        v.unsafe_get[NativeIntSliceValue]().set(text)
    elif v.isa[SignedSliceValue[DType.int32]]():
        v.unsafe_get[SignedSliceValue[DType.int32]]().set(text)
    elif v.isa[SignedSliceValue[DType.int64]]():
        v.unsafe_get[SignedSliceValue[DType.int64]]().set(text)
    elif v.isa[UintSliceValue]():
        v.unsafe_get[UintSliceValue]().set(text)
    elif v.isa[FloatSliceValue[DType.float32]]():
        v.unsafe_get[FloatSliceValue[DType.float32]]().set(text)
    elif v.isa[FloatSliceValue[DType.float64]]():
        v.unsafe_get[FloatSliceValue[DType.float64]]().set(text)
    elif v.isa[DurationSliceValue]():
        v.unsafe_get[DurationSliceValue]().set(text)
    elif v.isa[IPSliceValue]():
        v.unsafe_get[IPSliceValue]().set(text)
    elif v.isa[IPNetSliceValue]():
        v.unsafe_get[IPNetSliceValue]().set(text)
    elif v.isa[StringSliceValue[False]]():
        v.unsafe_get[StringSliceValue[False]]().set(text)
    elif v.isa[StringSliceValue[True]]():
        v.unsafe_get[StringSliceValue[True]]().set(text)
    elif v.isa[StringToStringValue]():
        v.unsafe_get[StringToStringValue]().set(text)
    elif v.isa[StringToIntValue[False]]():
        v.unsafe_get[StringToIntValue[False]]().set(text)
    elif v.isa[FuncValue[False]]():
        v.unsafe_get[FuncValue[False]]().set(text)
    elif v.isa[FuncValue[True]]():
        v.unsafe_get[FuncValue[True]]().set(text)
    elif v.isa[CustomValue]():
        v.unsafe_get[CustomValue]().set(text)
    else:
        v.unsafe_get[StringToIntValue[True]]().set(text)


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
    if v.isa[FloatValue[DType.float64]]():
        return v.unsafe_get[FloatValue[DType.float64]]().value_string()
    if v.isa[DurationValue]():
        return v.unsafe_get[DurationValue]().value_string()
    if v.isa[IPValue]():
        return v.unsafe_get[IPValue]().value_string()
    if v.isa[IPMaskValue]():
        return v.unsafe_get[IPMaskValue]().value_string()
    if v.isa[IPNetValue]():
        return v.unsafe_get[IPNetValue]().value_string()
    if v.isa[BytesHexValue]():
        return v.unsafe_get[BytesHexValue]().value_string()
    if v.isa[BytesBase64Value]():
        return v.unsafe_get[BytesBase64Value]().value_string()
    if v.isa[TimeValue]():
        return v.unsafe_get[TimeValue]().value_string()
    if v.isa[BoolSliceValue]():
        return v.unsafe_get[BoolSliceValue]().value_string()
    if v.isa[NativeIntSliceValue]():
        return v.unsafe_get[NativeIntSliceValue]().value_string()
    if v.isa[SignedSliceValue[DType.int32]]():
        return v.unsafe_get[SignedSliceValue[DType.int32]]().value_string()
    if v.isa[SignedSliceValue[DType.int64]]():
        return v.unsafe_get[SignedSliceValue[DType.int64]]().value_string()
    if v.isa[UintSliceValue]():
        return v.unsafe_get[UintSliceValue]().value_string()
    if v.isa[FloatSliceValue[DType.float32]]():
        return v.unsafe_get[FloatSliceValue[DType.float32]]().value_string()
    if v.isa[FloatSliceValue[DType.float64]]():
        return v.unsafe_get[FloatSliceValue[DType.float64]]().value_string()
    if v.isa[DurationSliceValue]():
        return v.unsafe_get[DurationSliceValue]().value_string()
    if v.isa[IPSliceValue]():
        return v.unsafe_get[IPSliceValue]().value_string()
    if v.isa[IPNetSliceValue]():
        return v.unsafe_get[IPNetSliceValue]().value_string()
    if v.isa[StringSliceValue[False]]():
        return v.unsafe_get[StringSliceValue[False]]().value_string()
    if v.isa[StringSliceValue[True]]():
        return v.unsafe_get[StringSliceValue[True]]().value_string()
    if v.isa[StringToStringValue]():
        return v.unsafe_get[StringToStringValue]().value_string()
    if v.isa[StringToIntValue[False]]():
        return v.unsafe_get[StringToIntValue[False]]().value_string()
    if v.isa[FuncValue[False]]() or v.isa[FuncValue[True]]():
        return ""
    if v.isa[CustomValue]():
        return v.unsafe_get[CustomValue]().value_string()
    return v.unsafe_get[StringToIntValue[True]]().value_string()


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
    if v.isa[FloatValue[DType.float64]]():
        return v.unsafe_get[FloatValue[DType.float64]]().type_name()
    if v.isa[DurationValue]():
        return v.unsafe_get[DurationValue]().type_name()
    if v.isa[IPValue]():
        return v.unsafe_get[IPValue]().type_name()
    if v.isa[IPMaskValue]():
        return v.unsafe_get[IPMaskValue]().type_name()
    if v.isa[IPNetValue]():
        return v.unsafe_get[IPNetValue]().type_name()
    if v.isa[BytesHexValue]():
        return v.unsafe_get[BytesHexValue]().type_name()
    if v.isa[BytesBase64Value]():
        return v.unsafe_get[BytesBase64Value]().type_name()
    if v.isa[TimeValue]():
        return v.unsafe_get[TimeValue]().type_name()
    if v.isa[BoolSliceValue]():
        return v.unsafe_get[BoolSliceValue]().type_name()
    if v.isa[NativeIntSliceValue]():
        return v.unsafe_get[NativeIntSliceValue]().type_name()
    if v.isa[SignedSliceValue[DType.int32]]():
        return v.unsafe_get[SignedSliceValue[DType.int32]]().type_name()
    if v.isa[SignedSliceValue[DType.int64]]():
        return v.unsafe_get[SignedSliceValue[DType.int64]]().type_name()
    if v.isa[UintSliceValue]():
        return v.unsafe_get[UintSliceValue]().type_name()
    if v.isa[FloatSliceValue[DType.float32]]():
        return v.unsafe_get[FloatSliceValue[DType.float32]]().type_name()
    if v.isa[FloatSliceValue[DType.float64]]():
        return v.unsafe_get[FloatSliceValue[DType.float64]]().type_name()
    if v.isa[DurationSliceValue]():
        return v.unsafe_get[DurationSliceValue]().type_name()
    if v.isa[IPSliceValue]():
        return v.unsafe_get[IPSliceValue]().type_name()
    if v.isa[IPNetSliceValue]():
        return v.unsafe_get[IPNetSliceValue]().type_name()
    if v.isa[StringSliceValue[False]]():
        return v.unsafe_get[StringSliceValue[False]]().type_name()
    if v.isa[StringSliceValue[True]]():
        return v.unsafe_get[StringSliceValue[True]]().type_name()
    if v.isa[StringToStringValue]():
        return v.unsafe_get[StringToStringValue]().type_name()
    if v.isa[StringToIntValue[False]]():
        return v.unsafe_get[StringToIntValue[False]]().type_name()
    if v.isa[FuncValue[False]]():
        return "func"
    if v.isa[FuncValue[True]]():
        return "boolfunc"
    if v.isa[CustomValue]():
        return v.unsafe_get[CustomValue]().type_name()
    return v.unsafe_get[StringToIntValue[True]]().type_name()


def fv_is_bool_flag(v: FlagValue) -> Bool:
    """Go `IsBoolFlag()` (drives FLG-027 and short-form parsing)."""
    if v.isa[BoolValue]():
        return v.unsafe_get[BoolValue]().is_bool_flag()
    if v.isa[CustomValue]():
        return v.unsafe_get[CustomValue]().is_bool_flag()
    return v.isa[FuncValue[True]]()


def fv_append(ref v: FlagValue, text: String) raises:
    """Apply one element to a slice value (Go `SliceValue.Append`)."""
    if v.isa[BoolSliceValue]():
        v.unsafe_get[BoolSliceValue]().append(text)
    elif v.isa[NativeIntSliceValue]():
        v.unsafe_get[NativeIntSliceValue]().append(text)
    elif v.isa[SignedSliceValue[DType.int32]]():
        v.unsafe_get[SignedSliceValue[DType.int32]]().append(text)
    elif v.isa[SignedSliceValue[DType.int64]]():
        v.unsafe_get[SignedSliceValue[DType.int64]]().append(text)
    elif v.isa[UintSliceValue]():
        v.unsafe_get[UintSliceValue]().append(text)
    elif v.isa[FloatSliceValue[DType.float32]]():
        v.unsafe_get[FloatSliceValue[DType.float32]]().append(text)
    elif v.isa[FloatSliceValue[DType.float64]]():
        v.unsafe_get[FloatSliceValue[DType.float64]]().append(text)
    elif v.isa[DurationSliceValue]():
        v.unsafe_get[DurationSliceValue]().append(text)
    elif v.isa[IPSliceValue]():
        v.unsafe_get[IPSliceValue]().append(text)
    elif v.isa[IPNetSliceValue]():
        v.unsafe_get[IPNetSliceValue]().append(text)
    elif v.isa[StringSliceValue[False]]():
        v.unsafe_get[StringSliceValue[False]]().append(text)
    elif v.isa[StringSliceValue[True]]():
        v.unsafe_get[StringSliceValue[True]]().append(text)
    else:
        raise Error("pflag: value is not a slice")


def fv_replace(ref v: FlagValue, values: List[String]) raises:
    """Atomically swap a slice value (Go `SliceValue.Replace`)."""
    if v.isa[BoolSliceValue]():
        v.unsafe_get[BoolSliceValue]().replace(values)
    elif v.isa[NativeIntSliceValue]():
        v.unsafe_get[NativeIntSliceValue]().replace(values)
    elif v.isa[SignedSliceValue[DType.int32]]():
        v.unsafe_get[SignedSliceValue[DType.int32]]().replace(values)
    elif v.isa[SignedSliceValue[DType.int64]]():
        v.unsafe_get[SignedSliceValue[DType.int64]]().replace(values)
    elif v.isa[UintSliceValue]():
        v.unsafe_get[UintSliceValue]().replace(values)
    elif v.isa[FloatSliceValue[DType.float32]]():
        v.unsafe_get[FloatSliceValue[DType.float32]]().replace(values)
    elif v.isa[FloatSliceValue[DType.float64]]():
        v.unsafe_get[FloatSliceValue[DType.float64]]().replace(values)
    elif v.isa[DurationSliceValue]():
        v.unsafe_get[DurationSliceValue]().replace(values)
    elif v.isa[IPSliceValue]():
        v.unsafe_get[IPSliceValue]().replace(values)
    elif v.isa[IPNetSliceValue]():
        v.unsafe_get[IPNetSliceValue]().replace(values)
    elif v.isa[StringSliceValue[False]]():
        v.unsafe_get[StringSliceValue[False]]().replace(values)
    elif v.isa[StringSliceValue[True]]():
        v.unsafe_get[StringSliceValue[True]]().replace(values)
    else:
        raise Error("pflag: value is not a slice")


def fv_get_slice(v: FlagValue) raises -> List[String]:
    """Element strings of a slice value (Go `SliceValue.GetSlice`)."""
    if v.isa[BoolSliceValue]():
        return v.unsafe_get[BoolSliceValue]().get_slice()
    if v.isa[NativeIntSliceValue]():
        return v.unsafe_get[NativeIntSliceValue]().get_slice()
    if v.isa[SignedSliceValue[DType.int32]]():
        return v.unsafe_get[SignedSliceValue[DType.int32]]().get_slice()
    if v.isa[SignedSliceValue[DType.int64]]():
        return v.unsafe_get[SignedSliceValue[DType.int64]]().get_slice()
    if v.isa[UintSliceValue]():
        return v.unsafe_get[UintSliceValue]().get_slice()
    if v.isa[FloatSliceValue[DType.float32]]():
        return v.unsafe_get[FloatSliceValue[DType.float32]]().get_slice()
    if v.isa[FloatSliceValue[DType.float64]]():
        return v.unsafe_get[FloatSliceValue[DType.float64]]().get_slice()
    if v.isa[DurationSliceValue]():
        return v.unsafe_get[DurationSliceValue]().get_slice()
    if v.isa[IPSliceValue]():
        return v.unsafe_get[IPSliceValue]().get_slice()
    if v.isa[IPNetSliceValue]():
        return v.unsafe_get[IPNetSliceValue]().get_slice()
    if v.isa[StringSliceValue[False]]():
        return v.unsafe_get[StringSliceValue[False]]().get_slice()
    if v.isa[StringSliceValue[True]]():
        return v.unsafe_get[StringSliceValue[True]]().get_slice()
    raise Error("pflag: value is not a slice")


# ---------------------------------------------------------------------------
# Kind markers (10 §3.1) — one per built-in kind with a native type today
# ---------------------------------------------------------------------------


trait Kind:
    """A built-in value kind (10 §3.1): native type + Type() string.

    W5.10 additions (§4.20, FLG-285): `zero` is the native zero the
    definers use when no default is given, `render` formats a native
    value the way the golden tables transport getter results (list and
    map elements joined with U+001F), and `current` extracts the live
    cell value out of a `FlagValue` for the typed getters.
    """

    comptime Native: Copyable & Deinitable
    comptime TYPE_NAME: StaticString

    @staticmethod
    def make_value(var cell: Binding[Self.Native]) raises -> FlagValue:
        raise Error("pflag: Kind conformer must implement make_value")

    @staticmethod
    def zero() raises -> Self.Native:
        raise Error("pflag: Kind conformer must implement zero")

    @staticmethod
    def render(value: Self.Native) raises -> String:
        raise Error("pflag: Kind conformer must implement render")

    @staticmethod
    def current(v: FlagValue) raises -> Self.Native:
        raise Error("pflag: Kind conformer must implement current")


struct KBool(Kind):
    comptime Native = Bool
    comptime TYPE_NAME = "bool"

    @staticmethod
    def make_value(var cell: Binding[Bool]) -> FlagValue:
        return FlagValue(BoolValue(cell^))

    @staticmethod
    def zero() raises -> Bool:
        return False

    @staticmethod
    def render(value: Bool) raises -> String:
        return "true" if value else "false"

    @staticmethod
    def current(v: FlagValue) raises -> Bool:
        return v.unsafe_get[BoolValue]().cell[]


struct KCount(Kind):
    comptime Native = Int
    comptime TYPE_NAME = "count"

    @staticmethod
    def make_value(var cell: Binding[Int]) -> FlagValue:
        return FlagValue(CountValue(cell^))

    @staticmethod
    def zero() raises -> Int:
        return 0

    @staticmethod
    def render(value: Int) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> Int:
        return v.unsafe_get[CountValue]().cell[]


struct KString(Kind):
    comptime Native = String
    comptime TYPE_NAME = "string"

    @staticmethod
    def make_value(var cell: Binding[String]) -> FlagValue:
        return FlagValue(StringValue(cell^))

    @staticmethod
    def zero() raises -> String:
        return ""

    @staticmethod
    def render(value: String) raises -> String:
        return value

    @staticmethod
    def current(v: FlagValue) raises -> String:
        return v.unsafe_get[StringValue]().cell[]


struct KInt(Kind):
    comptime Native = Int
    comptime TYPE_NAME = "int"

    @staticmethod
    def make_value(var cell: Binding[Int]) -> FlagValue:
        return FlagValue(NativeIntValue(cell^))

    @staticmethod
    def zero() raises -> Int:
        return 0

    @staticmethod
    def render(value: Int) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> Int:
        return v.unsafe_get[NativeIntValue]().cell[]


struct KInt8(Kind):
    comptime Native = Int8
    comptime TYPE_NAME = "int8"

    @staticmethod
    def make_value(var cell: Binding[Int8]) -> FlagValue:
        return FlagValue(SignedValue[DType.int8](cell^))

    @staticmethod
    def zero() raises -> Int8:
        return 0

    @staticmethod
    def render(value: Int8) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> Int8:
        return v.unsafe_get[SignedValue[DType.int8]]().cell[]


struct KInt16(Kind):
    comptime Native = Int16
    comptime TYPE_NAME = "int16"

    @staticmethod
    def make_value(var cell: Binding[Int16]) -> FlagValue:
        return FlagValue(SignedValue[DType.int16](cell^))

    @staticmethod
    def zero() raises -> Int16:
        return 0

    @staticmethod
    def render(value: Int16) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> Int16:
        return v.unsafe_get[SignedValue[DType.int16]]().cell[]


struct KInt32(Kind):
    comptime Native = Int32
    comptime TYPE_NAME = "int32"

    @staticmethod
    def make_value(var cell: Binding[Int32]) -> FlagValue:
        return FlagValue(SignedValue[DType.int32](cell^))

    @staticmethod
    def zero() raises -> Int32:
        return 0

    @staticmethod
    def render(value: Int32) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> Int32:
        return v.unsafe_get[SignedValue[DType.int32]]().cell[]


struct KInt64(Kind):
    comptime Native = Int64
    comptime TYPE_NAME = "int64"

    @staticmethod
    def make_value(var cell: Binding[Int64]) -> FlagValue:
        return FlagValue(SignedValue[DType.int64](cell^))

    @staticmethod
    def zero() raises -> Int64:
        return 0

    @staticmethod
    def render(value: Int64) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> Int64:
        return v.unsafe_get[SignedValue[DType.int64]]().cell[]


struct KUint(Kind):
    comptime Native = UInt
    comptime TYPE_NAME = "uint"

    @staticmethod
    def make_value(var cell: Binding[UInt]) -> FlagValue:
        return FlagValue(NativeUintValue(cell^))

    @staticmethod
    def zero() raises -> UInt:
        return 0

    @staticmethod
    def render(value: UInt) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> UInt:
        return v.unsafe_get[NativeUintValue]().cell[]


struct KUint8(Kind):
    comptime Native = UInt8
    comptime TYPE_NAME = "uint8"

    @staticmethod
    def make_value(var cell: Binding[UInt8]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint8](cell^))

    @staticmethod
    def zero() raises -> UInt8:
        return 0

    @staticmethod
    def render(value: UInt8) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> UInt8:
        return v.unsafe_get[UnsignedValue[DType.uint8]]().cell[]


struct KUint16(Kind):
    comptime Native = UInt16
    comptime TYPE_NAME = "uint16"

    @staticmethod
    def make_value(var cell: Binding[UInt16]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint16](cell^))

    @staticmethod
    def zero() raises -> UInt16:
        return 0

    @staticmethod
    def render(value: UInt16) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> UInt16:
        return v.unsafe_get[UnsignedValue[DType.uint16]]().cell[]


struct KUint32(Kind):
    comptime Native = UInt32
    comptime TYPE_NAME = "uint32"

    @staticmethod
    def make_value(var cell: Binding[UInt32]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint32](cell^))

    @staticmethod
    def zero() raises -> UInt32:
        return 0

    @staticmethod
    def render(value: UInt32) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> UInt32:
        return v.unsafe_get[UnsignedValue[DType.uint32]]().cell[]


struct KUint64(Kind):
    comptime Native = UInt64
    comptime TYPE_NAME = "uint64"

    @staticmethod
    def make_value(var cell: Binding[UInt64]) -> FlagValue:
        return FlagValue(UnsignedValue[DType.uint64](cell^))

    @staticmethod
    def zero() raises -> UInt64:
        return 0

    @staticmethod
    def render(value: UInt64) raises -> String:
        return String(value)

    @staticmethod
    def current(v: FlagValue) raises -> UInt64:
        return v.unsafe_get[UnsignedValue[DType.uint64]]().cell[]


struct KFloat32(Kind):
    comptime Native = Float32
    comptime TYPE_NAME = "float32"

    @staticmethod
    def make_value(var cell: Binding[Float32]) raises -> FlagValue:
        return FlagValue(FloatValue[DType.float32](cell^))

    @staticmethod
    def zero() raises -> Float32:
        return 0.0

    @staticmethod
    def render(value: Float32) raises -> String:
        return format_float_g_shortest(Float64(value), 32)

    @staticmethod
    def current(v: FlagValue) raises -> Float32:
        return v.unsafe_get[FloatValue[DType.float32]]().cell[]


struct KFloat64(Kind):
    comptime Native = Float64
    comptime TYPE_NAME = "float64"

    @staticmethod
    def make_value(var cell: Binding[Float64]) raises -> FlagValue:
        return FlagValue(FloatValue[DType.float64](cell^))

    @staticmethod
    def zero() raises -> Float64:
        return 0.0

    @staticmethod
    def render(value: Float64) raises -> String:
        return format_float_g_shortest(value, 64)

    @staticmethod
    def current(v: FlagValue) raises -> Float64:
        return v.unsafe_get[FloatValue[DType.float64]]().cell[]


# ---------------------------------------------------------------------------
# Kind markers for the W5.10 kinds (§4.14-§4.19)
# ---------------------------------------------------------------------------


def _hex_lower(bytes: List[UInt8]) -> String:
    """Lowercase hex of a byte list (the getter rendering for bytes)."""
    comptime digits = "0123456789abcdef"
    var out = String()
    for i in range(len(bytes)):
        var v = Int(bytes[i])
        out += String(digits[byte = (v >> 4) : (v >> 4) + 1]) + String(
            digits[byte = (v & 0xF) : (v & 0xF) + 1]
        )
    return out


def _join_us(parts: List[String]) -> String:
    var out = String()
    for i in range(len(parts)):
        if i > 0:
            out += "\x1f"
        out += parts[i]
    return out


def _nil_ip() -> IP:
    return IP(0, SIMD[DType.uint8, 16]())


def _nil_mask() -> IPMask:
    return IPMask(0, SIMD[DType.uint8, 16]())


def _zero_time() -> GoTime:
    return GoTime(1, 1, 1, 0, 0, 0, 0, 0)


struct KDuration(Kind):
    comptime Native = GoDuration
    comptime TYPE_NAME = "duration"

    @staticmethod
    def make_value(var cell: Binding[GoDuration]) raises -> FlagValue:
        return FlagValue(DurationValue(cell^))

    @staticmethod
    def zero() raises -> GoDuration:
        return GoDuration(0)

    @staticmethod
    def render(value: GoDuration) raises -> String:
        return String(value.ns)

    @staticmethod
    def current(v: FlagValue) raises -> GoDuration:
        return v.unsafe_get[DurationValue]().cell[]


struct KIP(Kind):
    comptime Native = IP
    comptime TYPE_NAME = "ip"

    @staticmethod
    def make_value(var cell: Binding[IP]) raises -> FlagValue:
        return FlagValue(IPValue(cell^))

    @staticmethod
    def zero() raises -> IP:
        return _nil_ip()

    @staticmethod
    def render(value: IP) raises -> String:
        return ip_string(value)

    @staticmethod
    def current(v: FlagValue) raises -> IP:
        return v.unsafe_get[IPValue]().cell[]


struct KIPMask(Kind):
    comptime Native = IPMask
    comptime TYPE_NAME = "ipMask"

    @staticmethod
    def make_value(var cell: Binding[IPMask]) raises -> FlagValue:
        return FlagValue(IPMaskValue(cell^))

    @staticmethod
    def zero() raises -> IPMask:
        return _nil_mask()

    @staticmethod
    def render(value: IPMask) raises -> String:
        return mask_string(value)

    @staticmethod
    def current(v: FlagValue) raises -> IPMask:
        # FLG-182: the getter converts through String() and re-parses
        # with ParseIPv4Mask; the nil mask fails with upstream's text.
        var text = mask_string(v.unsafe_get[IPMaskValue]().cell[])
        var pair = parse_ipv4_mask(text)
        if not pair[1]:
            raise Error("unable to parse " + text + " as net.IPMask")
        return pair[0]


struct KIPNet(Kind):
    comptime Native = IPNet
    comptime TYPE_NAME = "ipNet"

    @staticmethod
    def make_value(var cell: Binding[IPNet]) raises -> FlagValue:
        return FlagValue(IPNetValue(cell^))

    @staticmethod
    def zero() raises -> IPNet:
        return IPNet(_nil_ip(), _nil_mask())

    @staticmethod
    def render(value: IPNet) raises -> String:
        return net_string(value)

    @staticmethod
    def current(v: FlagValue) raises -> IPNet:
        # the getter converts through String(); "<nil>" is the error the
        # golden records for the empty network
        var text = net_string(v.unsafe_get[IPNetValue]().cell[])
        var triple = parse_cidr(_trim_space(text))
        if triple[2] != "":
            raise Error("invalid string being converted to IPNet: " + text)
        return triple[1]


struct KBytesHex(Kind):
    comptime Native = List[UInt8]
    comptime TYPE_NAME = "bytesHex"

    @staticmethod
    def make_value(var cell: Binding[List[UInt8]]) raises -> FlagValue:
        return FlagValue(BytesHexValue(cell^))

    @staticmethod
    def zero() raises -> List[UInt8]:
        return List[UInt8]()

    @staticmethod
    def render(value: List[UInt8]) raises -> String:
        return _hex_lower(value)

    @staticmethod
    def current(v: FlagValue) raises -> List[UInt8]:
        return v.unsafe_get[BytesHexValue]().cell.get()


struct KBytesBase64(Kind):
    comptime Native = List[UInt8]
    comptime TYPE_NAME = "bytesBase64"

    @staticmethod
    def make_value(var cell: Binding[List[UInt8]]) raises -> FlagValue:
        return FlagValue(BytesBase64Value(cell^))

    @staticmethod
    def zero() raises -> List[UInt8]:
        return List[UInt8]()

    @staticmethod
    def render(value: List[UInt8]) raises -> String:
        return _hex_lower(value)

    @staticmethod
    def current(v: FlagValue) raises -> List[UInt8]:
        return v.unsafe_get[BytesBase64Value]().cell.get()


struct KTime(Kind):
    comptime Native = GoTime
    comptime TYPE_NAME = "time"

    @staticmethod
    def make_value(var cell: Binding[GoTime]) raises -> FlagValue:
        return FlagValue(TimeValue(cell^))

    @staticmethod
    def zero() raises -> GoTime:
        return _zero_time()

    @staticmethod
    def render(value: GoTime) raises -> String:
        if go_time_is_zero(value):
            return ""
        return go_time_format_rfc3339nano(value)

    @staticmethod
    def current(v: FlagValue) raises -> GoTime:
        return v.unsafe_get[TimeValue]().cell[]


struct KBoolSlice(Kind):
    comptime Native = List[Bool]
    comptime TYPE_NAME = "boolSlice"

    @staticmethod
    def make_value(var cell: Binding[List[Bool]]) raises -> FlagValue:
        return FlagValue(BoolSliceValue(cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[Bool]:
        return List[Bool]()

    @staticmethod
    def render(value: List[Bool]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append("true" if x else "false")
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[Bool]:
        return v.unsafe_get[BoolSliceValue]().cell.get()


struct KIntSlice(Kind):
    comptime Native = List[Int]
    comptime TYPE_NAME = "intSlice"

    @staticmethod
    def make_value(var cell: Binding[List[Int]]) raises -> FlagValue:
        return FlagValue(NativeIntSliceValue(cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[Int]:
        return List[Int]()

    @staticmethod
    def render(value: List[Int]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(String(x))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[Int]:
        return v.unsafe_get[NativeIntSliceValue]().cell.get()


struct KInt32Slice(Kind):
    comptime Native = List[Int32]
    comptime TYPE_NAME = "int32Slice"

    @staticmethod
    def make_value(var cell: Binding[List[Int32]]) raises -> FlagValue:
        return FlagValue(SignedSliceValue[DType.int32](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[Int32]:
        return List[Int32]()

    @staticmethod
    def render(value: List[Int32]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(String(x))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[Int32]:
        return v.unsafe_get[SignedSliceValue[DType.int32]]().cell.get()


struct KInt64Slice(Kind):
    comptime Native = List[Int64]
    comptime TYPE_NAME = "int64Slice"

    @staticmethod
    def make_value(var cell: Binding[List[Int64]]) raises -> FlagValue:
        return FlagValue(SignedSliceValue[DType.int64](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[Int64]:
        return List[Int64]()

    @staticmethod
    def render(value: List[Int64]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(String(x))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[Int64]:
        return v.unsafe_get[SignedSliceValue[DType.int64]]().cell.get()


struct KUintSlice(Kind):
    comptime Native = List[UInt]
    comptime TYPE_NAME = "uintSlice"

    @staticmethod
    def make_value(var cell: Binding[List[UInt]]) raises -> FlagValue:
        return FlagValue(UintSliceValue(cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[UInt]:
        return List[UInt]()

    @staticmethod
    def render(value: List[UInt]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(String(x))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[UInt]:
        return v.unsafe_get[UintSliceValue]().cell.get()


struct KFloat32Slice(Kind):
    comptime Native = List[Float32]
    comptime TYPE_NAME = "float32Slice"

    @staticmethod
    def make_value(var cell: Binding[List[Float32]]) raises -> FlagValue:
        return FlagValue(FloatSliceValue[DType.float32](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[Float32]:
        return List[Float32]()

    @staticmethod
    def render(value: List[Float32]) raises -> String:
        # FLG-232 (Deviation): the getter returns the stored values,
        # rendered with the shortest round-trip form
        var parts = List[String]()
        for x in value:
            parts.append(format_float_g_shortest(Float64(x), 32))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[Float32]:
        return v.unsafe_get[FloatSliceValue[DType.float32]]().cell.get()


struct KFloat64Slice(Kind):
    comptime Native = List[Float64]
    comptime TYPE_NAME = "float64Slice"

    @staticmethod
    def make_value(var cell: Binding[List[Float64]]) raises -> FlagValue:
        return FlagValue(FloatSliceValue[DType.float64](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[Float64]:
        return List[Float64]()

    @staticmethod
    def render(value: List[Float64]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(format_float_g_shortest(x, 64))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[Float64]:
        return v.unsafe_get[FloatSliceValue[DType.float64]]().cell.get()


struct KDurationSlice(Kind):
    comptime Native = List[GoDuration]
    comptime TYPE_NAME = "durationSlice"

    @staticmethod
    def make_value(var cell: Binding[List[GoDuration]]) raises -> FlagValue:
        return FlagValue(DurationSliceValue(cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[GoDuration]:
        return List[GoDuration]()

    @staticmethod
    def render(value: List[GoDuration]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(String(x.ns))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[GoDuration]:
        return v.unsafe_get[DurationSliceValue]().cell.get()


struct KIPSlice(Kind):
    comptime Native = List[IP]
    comptime TYPE_NAME = "ipSlice"

    @staticmethod
    def make_value(var cell: Binding[List[IP]]) raises -> FlagValue:
        return FlagValue(IPSliceValue(cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[IP]:
        return List[IP]()

    @staticmethod
    def render(value: List[IP]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(ip_string(x))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[IP]:
        return v.unsafe_get[IPSliceValue]().cell.get()


struct KIPNetSlice(Kind):
    comptime Native = List[IPNet]
    comptime TYPE_NAME = "ipNetSlice"

    @staticmethod
    def make_value(var cell: Binding[List[IPNet]]) raises -> FlagValue:
        return FlagValue(IPNetSliceValue(cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[IPNet]:
        return List[IPNet]()

    @staticmethod
    def render(value: List[IPNet]) raises -> String:
        var parts = List[String]()
        for x in value:
            parts.append(net_string(x))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> List[IPNet]:
        return v.unsafe_get[IPNetSliceValue]().cell.get()


struct KStringSlice(Kind):
    comptime Native = List[String]
    comptime TYPE_NAME = "stringSlice"

    @staticmethod
    def make_value(var cell: Binding[List[String]]) raises -> FlagValue:
        return FlagValue(StringSliceValue[False](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[String]:
        return List[String]()

    @staticmethod
    def render(value: List[String]) raises -> String:
        return _join_us(value)

    @staticmethod
    def current(v: FlagValue) raises -> List[String]:
        # FLG-231: the getter converts string() back — Go's
        # stringSliceConv strips the brackets and reads one csv record
        # (so a single empty element reads back as the empty list, and
        # a raw-appended "a\r\nb" normalises to "a\nb" on the re-read).
        var text = v.unsafe_get[StringSliceValue[False]]().value_string()
        var inner = String(text[byte = 1 : text.byte_length() - 1])
        return _csv_first_record(inner)^


struct KStringArray(Kind):
    comptime Native = List[String]
    comptime TYPE_NAME = "stringArray"

    @staticmethod
    def make_value(var cell: Binding[List[String]]) raises -> FlagValue:
        return FlagValue(StringSliceValue[True](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> List[String]:
        return List[String]()

    @staticmethod
    def render(value: List[String]) raises -> String:
        return _join_us(value)

    @staticmethod
    def current(v: FlagValue) raises -> List[String]:
        # FLG-231: the getter converts string() back — Go's
        # stringArrayConv strips the brackets and reads one csv record
        # (so a single empty element reads back as the empty list).
        var text = v.unsafe_get[StringSliceValue[True]]().value_string()
        var inner = String(text[byte = 1 : text.byte_length() - 1])
        return _csv_first_record(inner)^


struct KStringToString(Kind):
    comptime Native = Dict[String, String]
    comptime TYPE_NAME = "stringToString"

    @staticmethod
    def make_value(var cell: Binding[Dict[String, String]]) raises -> FlagValue:
        return FlagValue(StringToStringValue(cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> Dict[String, String]:
        return Dict[String, String]()

    @staticmethod
    def render(value: Dict[String, String]) raises -> String:
        var keys = List[String]()
        for k in value.keys():
            keys.append(k)
        _sort_strings(keys)
        var parts = List[String]()
        for k in keys:
            parts.append(k + "=" + value[k])
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> Dict[String, String]:
        return v.unsafe_get[StringToStringValue]().cell.get()


struct KStringToInt(Kind):
    comptime Native = Dict[String, Int]
    comptime TYPE_NAME = "stringToInt"

    @staticmethod
    def make_value(var cell: Binding[Dict[String, Int]]) raises -> FlagValue:
        return FlagValue(StringToIntValue[False](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> Dict[String, Int]:
        return Dict[String, Int]()

    @staticmethod
    def render(value: Dict[String, Int]) raises -> String:
        var keys = List[String]()
        for k in value.keys():
            keys.append(k)
        _sort_strings(keys)
        var parts = List[String]()
        for k in keys:
            parts.append(k + "=" + String(value[k]))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> Dict[String, Int]:
        return v.unsafe_get[StringToIntValue[False]]().cell.get()


struct KStringToInt64(Kind):
    # Mojo's Int is 64-bit; Int and Int64 are distinct generic
    # instantiations, so the cell holds Dict[String, Int] (the struct's
    # own choice) and the marker follows it.
    comptime Native = Dict[String, Int]
    comptime TYPE_NAME = "stringToInt64"

    @staticmethod
    def make_value(var cell: Binding[Dict[String, Int]]) raises -> FlagValue:
        return FlagValue(StringToIntValue[True](cell^, Binding[Bool](False)))

    @staticmethod
    def zero() raises -> Dict[String, Int]:
        return Dict[String, Int]()

    @staticmethod
    def render(value: Dict[String, Int]) raises -> String:
        var keys = List[String]()
        for k in value.keys():
            keys.append(k)
        _sort_strings(keys)
        var parts = List[String]()
        for k in keys:
            parts.append(k + "=" + String(value[k]))
        return _join_us(parts)

    @staticmethod
    def current(v: FlagValue) raises -> Dict[String, Int]:
        return v.unsafe_get[StringToIntValue[True]]().cell.get()


struct KFunc(Kind):
    comptime Native = List[String]
    comptime TYPE_NAME = "func"

    @staticmethod
    def make_value(var cell: Binding[List[String]]) -> FlagValue:
        return FlagValue(FuncValue[False](cell^))

    @staticmethod
    def zero() raises -> List[String]:
        return List[String]()

    @staticmethod
    def render(value: List[String]) raises -> String:
        return ""

    @staticmethod
    def current(v: FlagValue) raises -> List[String]:
        return v.unsafe_get[FuncValue[False]]().cell[].copy()


struct KBoolFunc(Kind):
    comptime Native = List[String]
    comptime TYPE_NAME = "boolfunc"

    @staticmethod
    def make_value(var cell: Binding[List[String]]) -> FlagValue:
        return FlagValue(FuncValue[True](cell^))

    @staticmethod
    def zero() raises -> List[String]:
        return List[String]()

    @staticmethod
    def render(value: List[String]) raises -> String:
        return ""

    @staticmethod
    def current(v: FlagValue) raises -> List[String]:
        return v.unsafe_get[FuncValue[True]]().cell[].copy()
