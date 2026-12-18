"""tui.gocompat.gotime: Go `time` layout parsing and RFC3339Nano
formatting (FLG-276; shared with 05-log LOG-159).

Pinned byte for byte by tests/goldens/pflag/gocompat/time_parse.json
(84 rows over six layouts). The parser mirrors Go's `time.Parse` loop:
the layout is tokenized into chunks (`2006`, `01`, `02`, `15`, `04`,
`05`, `3`, `PM`, `Jan`, `Mon`, `.999999999`, `Z07:00`, `-0700`), each
chunk validates and range-checks the corresponding value slice the way
Go does (month/hour/minute/second during the chunk, the day after the
full match since it needs the month and leap years), literals must
match exactly, and errors reproduce Go's three forms:
`parsing time %q as %q: cannot parse %q as %q`, `parsing time %q:
extra text: %q` and `parsing time %q: <unit> out of range`.
"""

from tui.gocompat.quote import go_quote


@fieldwise_init
struct GoTime(Copyable, ImplicitlyCopyable, Movable):
    """A parsed civil time plus its zone offset (seconds east of UTC).

    Unspecified fields default to Go's parse defaults: year 0,
    January 1, midnight, zero nanoseconds, UTC.
    """

    var year: Int
    var month: Int
    var day: Int
    var hour: Int
    var minute: Int
    var second: Int
    var nanos: Int
    var offset: Int

    def __eq__(self, other: GoTime) -> Bool:
        return (
            self.year == other.year
            and self.month == other.month
            and self.day == other.day
            and self.hour == other.hour
            and self.minute == other.minute
            and self.second == other.second
            and self.nanos == other.nanos
            and self.offset == other.offset
        )


def days_from_civil(y: Int, m: Int, d: Int) -> Int:
    """Days since 0001-01-01 (Hinnant's civil_from_days inverse with the
    epoch moved to the Go zero instant).

    `days_from_civil(1, 1, 1) == 0`, so a zero GoTime is simply day 0.
    """
    var yy = y
    if m <= 2:
        yy -= 1
    var era: Int
    if yy >= 0:
        era = yy // 400
    else:
        era = (yy - 399) // 400
    var yoe = yy - era * 400
    var mp = (m + 9) % 12
    var doy = (153 * mp + 2) // 5 + d - 1
    var doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
    return era * 146097 + doe - 306


comptime _ZERO_INSTANT_DAYS = 0  # days_from_civil(1, 1, 1)


def go_time_is_zero(t: GoTime) -> Bool:
    """Go `Time.IsZero`: the instant equals 0001-01-01T00:00:00Z."""
    var secs = (
        (days_from_civil(t.year, t.month, t.day) - _ZERO_INSTANT_DAYS) * 86400
        + t.hour * 3600
        + t.minute * 60
        + t.second
        - t.offset
    )
    return secs == 0 and t.nanos == 0


def _is_digit(b: Int) -> Bool:
    return b >= 48 and b <= 57


def _getnum(value: String, fixed: Bool) -> Tuple[Int, Int, Bool]:
    """Go `getnum`: (number, consumed count, ok).

    With `fixed` exactly two digits are required; otherwise one or two
    are taken.
    """
    var n = value.byte_length()
    if n == 0 or not _is_digit(Int(value.unsafe_ptr()[unsafe_offset=0])):
        return Tuple(0, 0, False)
    if n >= 2 and _is_digit(Int(value.unsafe_ptr()[unsafe_offset=1])):
        var x = (Int(value.unsafe_ptr()[unsafe_offset=0]) - 48) * 10 + (
            Int(value.unsafe_ptr()[unsafe_offset=1]) - 48
        )
        return Tuple(x, 2, True)
    if fixed:
        return Tuple(0, 0, False)
    return Tuple(Int(value.unsafe_ptr()[unsafe_offset=0]) - 48, 1, True)


def _match_short(value: String, vi: Int, names: List[String]) -> Tuple[Int, Int]:
    """Match `value[vi:vi+3]` against 3-letter names (the `Jan`/`Mon`
    layout chunks match exactly three letters, like Go's `match`); returns
    (month/day index, consumed length) or (-1, 0)."""
    if value.byte_length() - vi < 3:
        return Tuple(-1, 0)
    for i in range(len(names)):
        var nm = names[i]
        if nm.byte_length() != 3:
            continue
        var ok = True
        for j in range(3):
            if Int(value.unsafe_ptr()[unsafe_offset=vi + j]) != Int(
                nm.unsafe_ptr()[unsafe_offset=j]
            ):
                ok = False
                break
        if ok:
            return Tuple(i, 3)
    return Tuple(-1, 0)


def _month_names() -> List[String]:
    """Three-letter month names (what the `Jan` layout chunk matches)."""
    var names = List[String](capacity=12)
    names.append("Jan")
    names.append("Feb")
    names.append("Mar")
    names.append("Apr")
    names.append("May")
    names.append("Jun")
    names.append("Jul")
    names.append("Aug")
    names.append("Sep")
    names.append("Oct")
    names.append("Nov")
    names.append("Dec")
    return names^


def _day_names() -> List[String]:
    """Three-letter weekday names (what the `Mon` layout chunk matches)."""
    var names = List[String](capacity=7)
    names.append("Sun")
    names.append("Mon")
    names.append("Tue")
    names.append("Wed")
    names.append("Thu")
    names.append("Fri")
    names.append("Sat")
    return names^


def _days_in(month: Int, year: Int) -> Int:
    if month == 2:
        var leap = False
        if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
            leap = True
        if leap:
            return 29
        return 28
    if month == 4 or month == 6 or month == 9 or month == 11:
        return 30
    return 31


def _cannot_parse(
    layout: String, value: String, layout_elem: String, value_elem: String
) -> String:
    return (
        "parsing time "
        + go_quote(value)
        + " as "
        + go_quote(layout)
        + ": cannot parse "
        + go_quote(value_elem)
        + " as "
        + go_quote(layout_elem)
    )


def _range_err(value: String, what: String) -> String:
    return "parsing time " + go_quote(value) + ": " + what + " out of range"


# chunk kinds
comptime _CHUNK_LITERAL = 0
comptime _CHUNK_YEAR4 = 1
comptime _CHUNK_MONTH2 = 2
comptime _CHUNK_DAY2 = 3
comptime _CHUNK_HOUR24 = 4
comptime _CHUNK_MINUTE = 5
comptime _CHUNK_SECOND = 6
comptime _CHUNK_HOUR12 = 7
comptime _CHUNK_PM = 8
comptime _CHUNK_MONTH_NAME = 9
comptime _CHUNK_DAY_NAME = 10
comptime _CHUNK_FRAC9 = 11
comptime _CHUNK_ISO_TZ = 12
comptime _CHUNK_NUM_TZ = 13


@fieldwise_init
struct _Chunk(Copyable, Movable):
    var kind: Int
    var text: String  # literal text, or the canonical chunk spelling


def _tokenize_layout(layout: String) -> List[_Chunk]:
    """Go `nextStdChunk` restricted to the chunks the pinned layouts use."""
    var out = List[_Chunk]()
    var lit = String()
    var i = 0
    var n = layout.byte_length()
    while i < n:
        var c = Int(layout.unsafe_ptr()[unsafe_offset=i])
        var rest = n - i
        var kind = -1
        var ctext = String()
        if c == 0x32 and rest >= 4 and layout[byte = i : i + 4] == "2006":
            kind = _CHUNK_YEAR4
            ctext = "2006"
        elif c == 0x30 and rest >= 2:
            var c1 = Int(layout.unsafe_ptr()[unsafe_offset=i + 1])
            if c1 == 0x31:
                kind = _CHUNK_MONTH2
                ctext = "01"
            elif c1 == 0x32:
                kind = _CHUNK_DAY2
                ctext = "02"
            elif c1 == 0x34:
                kind = _CHUNK_MINUTE
                ctext = "04"
            elif c1 == 0x35:
                kind = _CHUNK_SECOND
                ctext = "05"
        elif (
            c == 0x31
            and rest >= 2
            and Int(layout.unsafe_ptr()[unsafe_offset=i + 1]) == 0x35
        ):
            kind = _CHUNK_HOUR24
            ctext = "15"
        elif c == 0x33:
            kind = _CHUNK_HOUR12
            ctext = "3"
        elif c == 0x50 and rest >= 2 and layout[byte = i : i + 2] == "PM":
            kind = _CHUNK_PM
            ctext = "PM"
        elif c == 0x4A and rest >= 3 and layout[byte = i : i + 3] == "Jan":
            kind = _CHUNK_MONTH_NAME
            ctext = "Jan"
        elif c == 0x4D and rest >= 3 and layout[byte = i : i + 3] == "Mon":
            kind = _CHUNK_DAY_NAME
            ctext = "Mon"
        elif c == 0x2E and rest >= 2 and layout[byte = i : i + 2] == ".9":
            kind = _CHUNK_FRAC9
            ctext = ".999999999"
        elif c == 0x5A and rest >= 6 and layout[byte = i : i + 6] == "Z07:00":
            kind = _CHUNK_ISO_TZ
            ctext = "Z07:00"
        elif c == 0x2D and rest >= 5 and layout[byte = i : i + 5] == "-0700":
            kind = _CHUNK_NUM_TZ
            ctext = "-0700"
        if kind >= 0:
            if lit != "":
                out.append(_Chunk(_CHUNK_LITERAL, lit))
                lit = String()
            out.append(_Chunk(kind, ctext))
            i += ctext.byte_length()
            continue
        lit += chr(c)
        i += 1
    if lit != "":
        out.append(_Chunk(_CHUNK_LITERAL, lit))
    return out^


def _consume_fraction(value: String, start: Int) -> Tuple[Int, Int]:
    """Go `parseNanoseconds` + its caller: consume `.`/`,` plus the full
    digit run at value[start:]; the first 9 digits become the
    nanoseconds (scaled), the rest are consumed and ignored. Returns
    (index after the run, nanoseconds)."""
    var vi = start + 1
    var digits = 0
    var ns = 0
    while vi < value.byte_length() and _is_digit(
        Int(value.unsafe_ptr()[unsafe_offset=vi])
    ):
        if digits < 9:
            ns = ns * 10 + (Int(value.unsafe_ptr()[unsafe_offset=vi]) - 48)
            digits += 1
        vi += 1
    var scale = 1
    var k = digits
    while k < 9:
        scale *= 10
        k += 1
    return Tuple(vi, ns * scale)


def go_time_parse(layout: String, value: String) -> Tuple[GoTime, String]:
    """Go `time.Parse`: (time, error text; "" means ok)."""
    var t = GoTime(0, 1, 1, 0, 0, 0, 0, 0)
    var pm = False
    var chunks = _tokenize_layout(layout)
    var vi = 0  # index into value
    var vn = value.byte_length()
    for ci in range(len(chunks)):
        var chunk = chunks[ci].copy()
        var vrest_len = vn - vi
        if chunk.kind == _CHUNK_LITERAL:
            # Go's `skip`: every layout space matches zero or more value
            # spaces (a trailing layout space matches even the empty
            # rest), non-space bytes must match exactly.
            var lj: Int = 0
            var ln = chunk.text.byte_length()
            var ok = True
            while lj < ln:
                var lb = Int(chunk.text.unsafe_ptr()[unsafe_offset=lj])
                if lb == 0x20:
                    if vi < vn and Int(value.unsafe_ptr()[unsafe_offset=vi]) != 0x20:
                        ok = False
                        break
                    while (
                        lj < ln
                        and Int(chunk.text.unsafe_ptr()[unsafe_offset=lj]) == 0x20
                    ):
                        lj += 1
                    while vi < vn and Int(value.unsafe_ptr()[unsafe_offset=vi]) == 0x20:
                        vi += 1
                    continue
                if vi >= vn or Int(value.unsafe_ptr()[unsafe_offset=vi]) != lb:
                    ok = False
                    break
                vi += 1
                lj += 1
            if not ok:
                return Tuple(
                    t,
                    _cannot_parse(layout, value, chunk.text, String(value[byte=vi:vn])),
                )
            continue
        var vrest = String(value[byte=vi:vn])
        if chunk.kind == _CHUNK_YEAR4:
            if vrest_len < 4:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            var oky = True
            var y = 0
            for j in range(4):
                var b = Int(value.unsafe_ptr()[unsafe_offset=vi + j])
                if not _is_digit(b):
                    oky = False
                    break
                y = y * 10 + (b - 48)
            if not oky:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            t.year = y
            vi += 4
        elif chunk.kind == _CHUNK_MONTH2:
            var g = _getnum(vrest, True)
            if not g[2]:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            if g[0] < 1 or g[0] > 12:
                return Tuple(t, _range_err(value, "month"))
            t.month = g[0]
            vi += g[1]
        elif chunk.kind == _CHUNK_DAY2:
            var g = _getnum(vrest, True)
            if not g[2]:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            t.day = g[0]
            vi += g[1]
        elif chunk.kind == _CHUNK_HOUR24:
            var g = _getnum(vrest, True)
            if not g[2]:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            if g[0] < 0 or g[0] > 23:
                return Tuple(t, _range_err(value, "hour"))
            t.hour = g[0]
            vi += g[1]
        elif chunk.kind == _CHUNK_MINUTE:
            var g = _getnum(vrest, True)
            if not g[2]:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            if g[0] < 0 or g[0] > 59:
                return Tuple(t, _range_err(value, "minute"))
            t.minute = g[0]
            vi += g[1]
        elif chunk.kind == _CHUNK_SECOND:
            var g = _getnum(vrest, True)
            if not g[2]:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            if g[0] < 0 or g[0] > 59:
                return Tuple(t, _range_err(value, "second"))
            t.second = g[0]
            vi += g[1]
            # Go's Parse special case: the input may carry a fractional
            # second right after the seconds even when the layout has no
            # fractional chunk — unless the NEXT layout chunk is one
            # (then that chunk consumes it). '.' or ',' both open it.
            if (
                vn - vi >= 2
                and (
                    Int(value.unsafe_ptr()[unsafe_offset=vi]) == 0x2E
                    or Int(value.unsafe_ptr()[unsafe_offset=vi]) == 0x2C
                )
                and _is_digit(Int(value.unsafe_ptr()[unsafe_offset=vi + 1]))
            ):
                var next_is_frac = False
                if ci + 1 < len(chunks):
                    if chunks[ci + 1].kind == _CHUNK_FRAC9:
                        next_is_frac = True
                if not next_is_frac:
                    var cf = _consume_fraction(value, vi)
                    vi = cf[0]
                    t.nanos = cf[1]
        elif chunk.kind == _CHUNK_HOUR12:
            var g = _getnum(vrest, False)
            if not g[2]:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            if g[0] < 0 or g[0] > 12:
                return Tuple(t, _range_err(value, "hour"))
            t.hour = g[0]
            vi += g[1]
        elif chunk.kind == _CHUNK_PM:
            if vrest_len >= 2 and value[byte = vi : vi + 2] == "PM":
                pm = True
                vi += 2
            elif vrest_len >= 2 and value[byte = vi : vi + 2] == "AM":
                pm = False
                vi += 2
            else:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
        elif chunk.kind == _CHUNK_MONTH_NAME:
            var m = _match_short(value, vi, _month_names())
            if m[0] < 0:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            t.month = m[0] + 1
            vi += m[1]
        elif chunk.kind == _CHUNK_DAY_NAME:
            var w = _match_short(value, vi, _day_names())
            if w[0] < 0:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
            vi += w[1]
        elif chunk.kind == _CHUNK_FRAC9:
            # optional: skipped unless '.' or ',' followed by a digit
            if (
                vrest_len >= 2
                and (
                    Int(value.unsafe_ptr()[unsafe_offset=vi]) == 0x2E
                    or Int(value.unsafe_ptr()[unsafe_offset=vi]) == 0x2C
                )
                and _is_digit(Int(value.unsafe_ptr()[unsafe_offset=vi + 1]))
            ):
                var cf2 = _consume_fraction(value, vi)
                vi = cf2[0]
                t.nanos = cf2[1]
        elif chunk.kind == _CHUNK_ISO_TZ:
            if vrest_len >= 1 and Int(value.unsafe_ptr()[unsafe_offset=vi]) == 0x5A:
                t.offset = 0
                vi += 1
            elif vrest_len >= 6:
                var sign = Int(value.unsafe_ptr()[unsafe_offset=vi])
                if sign != 0x2B and sign != 0x2D:
                    return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
                var hh: Int = 0
                var mm: Int = 0
                var okz = True
                for j in range(2):
                    var b = Int(value.unsafe_ptr()[unsafe_offset=vi + 1 + j])
                    if not _is_digit(b):
                        okz = False
                        break
                    hh = hh * 10 + (b - 48)
                if Int(value.unsafe_ptr()[unsafe_offset=vi + 3]) != 0x3A:
                    okz = False
                for j in range(2):
                    var b = Int(value.unsafe_ptr()[unsafe_offset=vi + 4 + j])
                    if not _is_digit(b):
                        okz = False
                        break
                    mm = mm * 10 + (b - 48)
                if not okz:
                    return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
                t.offset = hh * 3600 + mm * 60
                if sign == 0x2D:
                    t.offset = -t.offset
                vi += 6
            else:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
        elif chunk.kind == _CHUNK_NUM_TZ:
            if vrest_len >= 5:
                var sign = Int(value.unsafe_ptr()[unsafe_offset=vi])
                if sign != 0x2B and sign != 0x2D:
                    return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
                var hh: Int = 0
                var mm: Int = 0
                var okz = True
                for j in range(4):
                    var b = Int(value.unsafe_ptr()[unsafe_offset=vi + 1 + j])
                    if not _is_digit(b):
                        okz = False
                        break
                    if j < 2:
                        hh = hh * 10 + (b - 48)
                    else:
                        mm = mm * 10 + (b - 48)
                if not okz:
                    return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
                t.offset = hh * 3600 + mm * 60
                if sign == 0x2D:
                    t.offset = -t.offset
                vi += 5
            else:
                return Tuple(t, _cannot_parse(layout, value, chunk.text, vrest))
    if pm:
        t.hour = t.hour % 12 + 12
    if vi != vn:
        return Tuple(
            t,
            "parsing time "
            + go_quote(value)
            + ": extra text: "
            + go_quote(String(value[byte=vi:vn])),
        )
    if t.day < 1 or t.day > _days_in(t.month, t.year):
        return Tuple(t, _range_err(value, "day"))
    return Tuple(t, "")


def _pad(v: Int, width: Int) -> String:
    var s = String(v)
    while s.byte_length() < width:
        s = "0" + s.copy()
    return s


def go_time_format_rfc3339nano(t: GoTime) -> String:
    """Format as RFC3339Nano: `2006-01-02T15:04:05.999999999Z07:00`."""
    var out = _pad(t.year, 4) + "-" + _pad(t.month, 2) + "-" + _pad(t.day, 2)
    out += "T" + _pad(t.hour, 2) + ":" + _pad(t.minute, 2) + ":" + _pad(t.second, 2)
    if t.nanos != 0:
        var frac = _pad(t.nanos, 9)
        var end = frac.byte_length()
        while end > 0 and Int(frac.unsafe_ptr()[unsafe_offset=end - 1]) == 0x30:
            end -= 1
        out += "." + String(frac[byte=0:end])
    if t.offset == 0:
        out += "Z"
    else:
        var a = t.offset
        if a < 0:
            out += "-"
            a = -a
        else:
            out += "+"
        out += _pad(a // 3600, 2) + ":" + _pad((a % 3600) // 60, 2)
    return out
