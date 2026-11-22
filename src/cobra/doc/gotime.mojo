"""tui.cobra.doc.gotime: the Go time pieces the doc generators need.

Mojo 1.2's stdlib has no wall clock (`std.time` is monotonic only), so every
date the doc package renders is supplied by the caller (`DocEnv`). What this
module ports from Go:

- `GoTime`: a broken-down UTC time, and `from_epoch` (the
  days-from-civil / civil-from-days algorithms, valid for the whole int64
  epoch range the doc generators can see).
- `format`: the two reference layouts cobra's doc package uses —
  `"Jan 2006"` (man `.TH` date) and `"2-Jan-2006"` (man HISTORY and the
  markdown/reST footers). Only these layouts exist upstream, so only these
  are accepted here.
- `parse_source_date_epoch`: `SOURCE_DATE_EPOCH` parsing with Go
  `strconv.ParseInt(_, 10, 64)` semantics, including the exact error text
  (`strconv.ParseInt: parsing "abc": invalid syntax` / `... value out of
  range`) so the invalid-epoch golden (`docs/man-header/epoch_invalid.1`)
  compares byte for byte.
"""

from tui.pflag.values import go_quote


def _month_name(month: Int) raises -> String:
    """The month abbreviation of Go's reference layout (`Jan`)."""
    if month == 1:
        return "Jan"
    if month == 2:
        return "Feb"
    if month == 3:
        return "Mar"
    if month == 4:
        return "Apr"
    if month == 5:
        return "May"
    if month == 6:
        return "Jun"
    if month == 7:
        return "Jul"
    if month == 8:
        return "Aug"
    if month == 9:
        return "Sep"
    if month == 10:
        return "Oct"
    if month == 11:
        return "Nov"
    return "Dec"


struct GoTime(Copyable, ImplicitlyCopyable, Movable):
    """A broken-down UTC time (Go's `time.Time` for the doc layouts)."""

    var year: Int
    var month: Int  # 1..12
    var day: Int  # 1..31
    var hour: Int
    var minute: Int
    var second: Int

    def __init__(
        out self,
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 0,
        minute: Int = 0,
        second: Int = 0,
    ):
        self.year = year
        self.month = month
        self.day = day
        self.hour = hour
        self.minute = minute
        self.second = second


def _civil_from_days(z0: Int) -> Tuple[Int, Int, Int]:
    """Howard Hinnant's `civil_from_days` (days since 1970-01-01 → y/m/d)."""
    var z = z0 + 719468
    var era: Int
    if z >= 0:
        era = z // 146097
    else:
        era = (z - 146096) // 146097
    var doe = z - era * 146097
    var yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    var y = yoe + era * 400
    var doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    var mp = (5 * doy + 2) // 153
    var d = doy - (153 * mp + 2) // 5 + 1
    var m: Int
    if mp < 10:
        m = mp + 3
    else:
        m = mp - 9
    if m <= 2:
        y += 1
    return (y, m, d)


def from_epoch(seconds: Int) -> GoTime:
    """Go `time.Unix(seconds, 0)` read as UTC (the goldens were generated in
    a UTC environment; reproducible builds pin SOURCE_DATE_EPOCH in UTC)."""
    var days = seconds // 86400
    var rem = seconds - days * 86400
    if rem < 0:
        rem += 86400
        days -= 1
    var ymd = _civil_from_days(days)
    var hour = rem // 3600
    var minute = (rem - hour * 3600) // 60
    var second = rem - hour * 3600 - minute * 60
    return GoTime(ymd[0], ymd[1], ymd[2], hour, minute, second)


def format(t: GoTime, layout: String) raises -> String:
    """Go `t.Format(layout)` for the two cobra doc layouts.

    - `"Jan 2006"` → `Nov 2023`
    - `"2-Jan-2006"` → `14-Nov-2023` (day without zero padding)
    """
    var month_name = _month_name(t.month)
    if layout == "Jan 2006":
        return month_name + " " + String(t.year)
    if layout == "2-Jan-2006":
        return String(t.day) + "-" + month_name + "-" + String(t.year)
    raise Error("gotime: unsupported layout " + go_quote(layout))


def _is_digit(c: UInt8) -> Bool:
    return c >= UInt8(48) and c <= UInt8(57)


def parse_int64_base10(s: String) raises -> Int:
    """Go `strconv.ParseInt(s, 10, 64)` with its exact error strings (sign,
    digits, int64 range; no underscores at base 10)."""
    var n = s.byte_length()
    if n == 0:
        raise Error("strconv.ParseInt: parsing " + go_quote(s) + ": invalid syntax")
    var i: Int = 0
    var neg = False
    var first = s.unsafe_ptr()[unsafe_offset=0]
    if first == UInt8(43) or first == UInt8(45):
        neg = first == UInt8(45)
        i = 1
    if i == n:
        raise Error("strconv.ParseInt: parsing " + go_quote(s) + ": invalid syntax")
    var value: Int = 0
    while i < n:
        var c = s.unsafe_ptr()[unsafe_offset=i]
        if not _is_digit(c):
            raise Error("strconv.ParseInt: parsing " + go_quote(s) + ": invalid syntax")
        var d = Int(c) - 48
        # int64 range check without depending on Int overflow behaviour
        var limit: Int = 9223372036854775807
        if not neg:
            if value > (limit - d) // 10:
                raise Error(
                    "strconv.ParseInt: parsing " + go_quote(s) + ": value out of range"
                )
        else:
            # magnitude may reach 2**63 exactly (math.MinInt64)
            if value > (limit + 1 - d) // 10:
                raise Error(
                    "strconv.ParseInt: parsing " + go_quote(s) + ": value out of range"
                )
        value = value * 10 + d
        i += 1
    if neg:
        return -value
    return value


def parse_source_date_epoch(raw: String) raises -> Int:
    """`SOURCE_DATE_EPOCH` → epoch seconds (cobra man_docs.go fillHeader);
    the caller supplies the raw string because Mojo cannot read the
    environment."""
    return parse_int64_base10(raw)
