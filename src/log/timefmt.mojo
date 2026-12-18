"""tui.log.timefmt: Go reference-time layouts (Q1: decided Go layouts)."""

from tui.gocompat import GoTime, days_from_civil


def _pad(v: Int, w: Int) -> String:
    var s = String(v)
    while s.byte_length() < w:
        s = "0" + s.copy()
    return s


def _starts(layout: String, i: Int, lit: String) -> Bool:
    var n = lit.byte_length()
    if i + n > layout.byte_length():
        return False
    for j in range(n):
        if (
            layout.unsafe_ptr()[unsafe_offset=i + j]
            != lit.unsafe_ptr()[unsafe_offset=j]
        ):
            return False
    return True


def weekday(t: GoTime) -> Int:
    """0 = Sunday. Day 0 (0001-01-01) is a Monday."""
    return (days_from_civil(t.year, t.month, t.day) + 1) % 7


def day_of_year(t: GoTime) -> Int:
    """1-based day of the year."""
    return days_from_civil(t.year, t.month, t.day) - days_from_civil(t.year, 1, 1) + 1


def _month_long(m: Int) -> String:
    var names = List[String]()
    names.append("January")
    names.append("February")
    names.append("March")
    names.append("April")
    names.append("May")
    names.append("June")
    names.append("July")
    names.append("August")
    names.append("September")
    names.append("October")
    names.append("November")
    names.append("December")
    return names[m - 1]


def _day_long(d: Int) -> String:
    var names = List[String]()
    names.append("Sunday")
    names.append("Monday")
    names.append("Tuesday")
    names.append("Wednesday")
    names.append("Thursday")
    names.append("Friday")
    names.append("Saturday")
    return names[d]


def _frac(nanos: Int, digits: Int, trim: Bool) -> String:
    var f = _pad(nanos, 9)
    var s = String(f[byte=0:digits])
    if trim:
        var end = s.byte_length()
        while end > 0 and Int(s.unsafe_ptr()[unsafe_offset=end - 1]) == 0x30:
            end -= 1
        var t = String(s[byte=0:end])
        s = t
    return s


def _zone_hm(off: Int, colon: Bool) -> String:
    var a = off
    var sign = "+"
    if a < 0:
        sign = "-"
        a = -a
    var sep = ":" if colon else ""
    return sign + _pad(a // 3600, 2) + sep + _pad((a % 3600) // 60, 2)


def go_time_format(layout: String, t: GoTime) -> String:
    """`time.Time.Format` for the common std chunks (year, month, day,
    weekday, 12/24h clock, AM/PM, fractions, numeric and ISO zones; `MST`
    prints `UTC` or a numeric zone)."""
    var out = String()
    var i = 0
    var n = layout.byte_length()
    var hour12 = t.hour % 12
    if hour12 == 0:
        hour12 = 12
    while i < n:
        var c = Int(layout.unsafe_ptr()[unsafe_offset=i])
        if _starts(layout, i, "2006"):
            out += _pad(t.year, 4)
            i += 4
        elif _starts(layout, i, "January"):
            out += _month_long(t.month)
            i += 7
        elif _starts(layout, i, "Jan"):
            out += String(_month_long(t.month)[byte=0:3])
            i += 3
        elif _starts(layout, i, "Monday"):
            out += _day_long(weekday(t))
            i += 6
        elif _starts(layout, i, "Mon"):
            out += String(_day_long(weekday(t))[byte=0:3])
            i += 3
        elif _starts(layout, i, "MST"):
            out += "UTC" if t.offset == 0 else _zone_hm(t.offset, False)
            i += 3
        elif _starts(layout, i, "01"):
            out += _pad(t.month, 2)
            i += 2
        elif _starts(layout, i, "02"):
            out += _pad(t.day, 2)
            i += 2
        elif _starts(layout, i, "03"):
            out += _pad(hour12, 2)
            i += 2
        elif _starts(layout, i, "04"):
            out += _pad(t.minute, 2)
            i += 2
        elif _starts(layout, i, "05"):
            out += _pad(t.second, 2)
            i += 2
        elif _starts(layout, i, "06"):
            out += _pad(t.year % 100, 2)
            i += 2
        elif _starts(layout, i, "15"):
            out += _pad(t.hour, 2)
            i += 2
        elif _starts(layout, i, "PM"):
            out += "PM" if t.hour >= 12 else "AM"
            i += 2
        elif _starts(layout, i, "pm"):
            out += "pm" if t.hour >= 12 else "am"
            i += 2
        elif _starts(layout, i, "Z07:00:00"):
            out += "Z" if t.offset == 0 else _zone_hm(t.offset, True) + ":00"
            i += 9
        elif _starts(layout, i, "-07:00:00"):
            out += _zone_hm(t.offset, True) + ":00"
            i += 9
        elif _starts(layout, i, "Z07:00"):
            out += "Z" if t.offset == 0 else _zone_hm(t.offset, True)
            i += 6
        elif _starts(layout, i, "-07:00"):
            out += _zone_hm(t.offset, True)
            i += 6
        elif _starts(layout, i, "Z0700"):
            out += "Z" if t.offset == 0 else _zone_hm(t.offset, False)
            i += 5
        elif _starts(layout, i, "-0700"):
            out += _zone_hm(t.offset, False)
            i += 5
        elif _starts(layout, i, "Z07"):
            out += "Z" if t.offset == 0 else String(_zone_hm(t.offset, False)[byte=0:3])
            i += 3
        elif _starts(layout, i, "-07"):
            out += String(_zone_hm(t.offset, False)[byte=0:3])
            i += 3
        elif _starts(layout, i, "__2"):
            var yd = String(day_of_year(t))
            while yd.byte_length() < 3:
                yd = " " + yd.copy()
            out += yd
            i += 3
        elif _starts(layout, i, "002"):
            out += _pad(day_of_year(t), 3)
            i += 3
        elif _starts(layout, i, "_2"):
            var d = String(t.day)
            out += (" " + d) if t.day < 10 else d
            i += 2
        elif (
            (c == 0x2E or c == 0x2C)
            and i + 1 < n
            and (
                Int(layout.unsafe_ptr()[unsafe_offset=i + 1]) == 0x30
                or Int(layout.unsafe_ptr()[unsafe_offset=i + 1]) == 0x39
            )
        ):
            var ch = Int(layout.unsafe_ptr()[unsafe_offset=i + 1])
            var j = i + 1
            while j < n and Int(layout.unsafe_ptr()[unsafe_offset=j]) == ch:
                j += 1
            var digits = j - i - 1
            var trim = ch == 0x39
            if digits > 9:
                digits = 9
            var f = _frac(t.nanos, digits, trim)
            if f != "":
                out += chr(c) + f
            i = j
        elif c == 0x31:  # "1"
            out += String(t.month)
            i += 1
        elif c == 0x32:  # "2"
            out += String(t.day)
            i += 1
        elif c == 0x33:  # "3"
            out += String(hour12)
            i += 1
        elif c == 0x34:  # "4"
            out += String(t.minute)
            i += 1
        elif c == 0x35:  # "5"
            out += String(t.second)
            i += 1
        else:
            out += chr(c)
            i += 1
    return out


def go_time_string(t: GoTime) -> String:
    """`time.Time.String()` / `%v`: `2006-01-02 15:04:05.999999999 -0700 MST`."""
    var zone = "+0000 UTC" if t.offset == 0 else _zone_hm(
        t.offset, False
    ) + " " + _zone_hm(t.offset, False)
    return go_time_format("2006-01-02 15:04:05.999999999", t) + " " + zone


def civil_from_days(days: Int) -> Tuple[Int, Int, Int]:
    """Inverse of `days_from_civil` (day 0 = 0001-01-01): (year, month, day)."""
    var z = days + 306  # shift to the 0000-03-01 era base used by Hinnant
    var era = z // 146097 if z >= 0 else (z - 146096) // 146097
    var doe = z - era * 146097
    var yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    var y = yoe + era * 400
    var doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    var mp = (5 * doy + 2) // 153
    var d = doy - (153 * mp + 2) // 5 + 1
    var m = mp + 3 if mp < 10 else mp - 9
    if m <= 2:
        y += 1
    return Tuple(y, m, d)
