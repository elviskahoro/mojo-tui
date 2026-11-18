"""tui.gocompat.duration: Go `time.Duration` parse and format
(FLG-177, FLG-208, FLG-272; shared with 03-components CMP-TMR-008).

Pinned byte for byte by tests/goldens/pflag/gocompat/duration.json
(52 parse rows, 18 format rows). The parse mirrors Go's `ParseDuration`
exactly: leading sign, the special case `"0"`, repeated
`<digits>[.<digits>]<unit>` pieces with integer-part overflow checks and
the fraction added through float64 arithmetic truncated to an integer
(which is where Go's sub-nanosecond truncation comes from). Errors use
the `time` package's own byte-wise quoting.
"""

from tui.gocompat.quote import go_time_quote


comptime NS_PER_US = 1000
comptime NS_PER_MS = 1000 * 1000
comptime NS_PER_S = 1000 * 1000 * 1000
comptime NS_PER_M = 60 * NS_PER_S
comptime NS_PER_H = 60 * NS_PER_M


@fieldwise_init
struct GoDuration(Copyable, Movable, ImplicitlyCopyable):
    """Go `time.Duration`: a count of nanoseconds."""

    var ns: Int64

    def __eq__(self, other: GoDuration) -> Bool:
        return self.ns == other.ns


def _is_digit(b: Int) -> Bool:
    return b >= 48 and b <= 57


def _leading_int(s: String, var i: Int) -> Tuple[UInt64, Int, Bool]:
    """Go `leadingInt`: (value, new index, ok). Overflow -> not ok."""
    var x: UInt64 = 0
    var n = s.byte_length()
    while i < n:
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if not _is_digit(b):
            break
        if x > UInt64(0x7FFFFFFFFFFFFFFF) / UInt64(10):
            return Tuple(UInt64(0), i, False)
        var y = x * UInt64(10) + UInt64(b - 48)
        if y > UInt64(0x7FFFFFFFFFFFFFFF):
            return Tuple(UInt64(0), i, False)
        x = y
        i += 1
    return Tuple(x, i, True)


def _leading_fraction(
    s: String, var i: Int
) -> Tuple[UInt64, Float64, Int]:
    """Go `leadingFraction`: (value, scale, new index).

    Digits beyond the int64 range are consumed but ignored (the value
    and scale stop growing), exactly as Go does.
    """
    var x: UInt64 = 0
    var scale: Float64 = 1.0
    var overflow = False
    var n = s.byte_length()
    while i < n:
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if not _is_digit(b):
            break
        if overflow:
            i += 1
            continue
        if x > UInt64(0x7FFFFFFFFFFFFFFF) / UInt64(10):
            overflow = True
            i += 1
            continue
        var y = x * UInt64(10) + UInt64(b - 48)
        if y > UInt64(0x7FFFFFFFFFFFFFFF):
            overflow = True
            i += 1
            continue
        x = y
        scale *= 10.0
        i += 1
    return Tuple(x, scale, i)


def _unit_ns(unit: String) -> Int64:
    if unit == "ns":
        return 1
    if unit == "us":
        return NS_PER_US
    if unit == "µs":
        return NS_PER_US
    if unit == "μs":
        return NS_PER_US
    if unit == "ms":
        return NS_PER_MS
    if unit == "s":
        return NS_PER_S
    if unit == "m":
        return NS_PER_M
    if unit == "h":
        return NS_PER_H
    return -1  # unknown


def parse_duration(s: String) -> Tuple[GoDuration, String]:
    """Go `time.ParseDuration`: (value, error text; "" means ok).

    Errors return the zero duration.
    """
    var orig = s
    var invalid = "time: invalid duration " + go_time_quote(orig)
    var body = s
    var neg = False
    if body != "" and Int(body.unsafe_ptr()[unsafe_offset=0]) == 0x2B:
        var t1 = String(body[byte=1 : body.byte_length()])
        body = t1^
    elif body != "" and Int(body.unsafe_ptr()[unsafe_offset=0]) == 0x2D:
        neg = True
        var t2 = String(body[byte=1 : body.byte_length()])
        body = t2^
    if body == "0":
        return Tuple(GoDuration(0), "")
    if body == "":
        return Tuple(GoDuration(0), invalid)
    var n = body.byte_length()
    var i: Int = 0
    var total: Int64 = 0
    while i < n:
        var b = Int(body.unsafe_ptr()[unsafe_offset=i])
        if not (b == 0x2E or _is_digit(b)):
            return Tuple(GoDuration(0), invalid)
        # integer part
        var piece_start = i
        var li = _leading_int(body, i)
        var v = li[0]
        i = li[1]
        if not li[2]:
            return Tuple(GoDuration(0), invalid)
        var pre = i > piece_start  # integer digits consumed here
        # fraction part
        var f: UInt64 = 0
        var scale: Float64 = 1.0
        var post = False
        if i < n and Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2E:
            i += 1
            var lf = _leading_fraction(body, i)
            f = lf[0]
            scale = lf[1]
            post = lf[2] > i
            i = lf[2]
        if not pre and not post:
            return Tuple(GoDuration(0), invalid)
        # unit: everything until a digit or '.'
        var ustart = i
        while i < n:
            var c = Int(body.unsafe_ptr()[unsafe_offset=i])
            if c == 0x2E or _is_digit(c):
                break
            i += 1
        if i == ustart:
            return Tuple(
                GoDuration(0),
                "time: missing unit in duration " + go_time_quote(orig),
            )
        var unit = String(body[byte=ustart:i])
        var uns = _unit_ns(unit)
        if uns == -1:
            return Tuple(
                GoDuration(0),
                "time: unknown unit "
                + go_time_quote(unit)
                + " in duration "
                + go_time_quote(orig),
            )
        # v *= unit with overflow check
        if v > UInt64(0x7FFFFFFFFFFFFFFF) / UInt64(Int(uns)):
            return Tuple(GoDuration(0), invalid)
        var piece = Int64(v * UInt64(Int(uns)))
        if f > UInt64(0):
            # Go adds the fraction through float64 and truncates.
            var add = Float64(f) * (Float64(Int(uns)) / scale)
            piece += Int64(UInt64(add))
            if piece < 0:
                return Tuple(GoDuration(0), invalid)
        var prev = total
        total += piece
        if total < prev:
            return Tuple(GoDuration(0), invalid)
    if neg:
        return Tuple(GoDuration(-total), "")
    return Tuple(GoDuration(total), "")


# ---------------------------------------------------------------------------
# Duration.String()
# ---------------------------------------------------------------------------


def _fmt_frac(buf: String, v: Int64, prec: Int) -> String:
    """Go `fmtFrac`: the fraction of v (in units of 10^prec) with
    trailing zeros trimmed; nothing is appended when it is zero."""
    var digits = String()
    var x = v
    var i = 0
    while i < prec:
        digits = chr(Int(x % 10) + 48) + digits
        x //= 10
        i += 1
    # trim trailing zeros
    var end = digits.byte_length()
    while end > 0 and Int(digits.unsafe_ptr()[unsafe_offset=end - 1]) == 0x30:
        end -= 1
    if end == 0:
        return buf
    return buf + "." + String(digits[byte=0:end])


def _fmt_int(buf: String, v: Int64) -> String:
    if v == 0:
        return buf + "0"
    var digits = String()
    var x = v
    while x > 0:
        digits = chr(Int(x % 10) + 48) + digits
        x //= 10
    return buf + digits


def _string_body(u: Int64) -> String:
    """Go `Duration.String()` for a non-negative nanosecond count."""
    if u == 0:
        return "0s"
    if u < NS_PER_S:
        # sub-second: ns, µs or ms with a trimmed fraction
        if u < NS_PER_US:
            return _fmt_int(String(), u) + "ns"
        if u < NS_PER_MS:
            var whole = u // NS_PER_US
            var frac = u % NS_PER_US
            var out = _fmt_int(String(), whole)
            out = _fmt_frac(out, frac, 3)
            return out + "µs"
        var whole_ms = u // NS_PER_MS
        var frac_ms = u % NS_PER_MS
        var out_ms = _fmt_int(String(), whole_ms)
        out_ms = _fmt_frac(out_ms, frac_ms, 6)
        return out_ms + "ms"
    var rem = u
    var h = rem // NS_PER_H
    rem = rem % NS_PER_H
    var m = rem // NS_PER_M
    rem = rem % NS_PER_M
    var out = String()
    if h > 0:
        out = _fmt_int(out, h) + "h"
    if h > 0 or m > 0:
        out = _fmt_int(out, m) + "m"
    var whole_s = rem // NS_PER_S
    var frac_s = rem % NS_PER_S
    out = _fmt_int(out, whole_s)
    out = _fmt_frac(out, frac_s, 9)
    return out + "s"


def duration_string(d: GoDuration) -> String:
    """Go `Duration.String()`."""
    if d.ns < 0:
        return "-" + _string_body(-d.ns)
    return _string_body(d.ns)
