"""tui.log.value: loggable values (replaces Go `any`, spec 05 §3.2).

Mojo has no `any` and no reflection, so each `Value` carries the three
renderings the formatters need, computed once at construction:

- `text`: Go `%+v` (Text formatter and the logfmt fallback),
- `json`: the JSON encoding (`json_ok` false means "invalid value", LOG-107),
- `lf`: the raw logfmt value before quoting.

Special kinds (`TIME`, `LEVEL`) are kept typed because the reserved keys
`time` and `level` route through dedicated rendering (LOG-048).
"""

from tui.gocompat import (
    GoTime,
    base64_std_encode,
    duration_string,
    GoDuration,
    format_float_g_shortest,
    go_time_format_rfc3339nano,
)
from tui.log.encode import json_string
from tui.log.level import Level
from tui.log.timefmt import go_time_string

comptime K_NONE = 0
comptime K_STR = 1
comptime K_ERR = 2
comptime K_BOOL = 3
comptime K_INT = 4
comptime K_FLOAT = 5
comptime K_TIME = 6
comptime K_LEVEL = 7
comptime K_OTHER = 8


@fieldwise_init
struct Value(Copyable, ImplicitlyCopyable, Movable):
    var kind: Int
    var text: String
    var json: String
    var json_ok: Bool
    var lf: String
    var level: Int
    var time: GoTime

    def is_empty_text(self) -> Bool:
        return self.kind == K_NONE or self.text == ""


def _zero_time() -> GoTime:
    return GoTime(1, 1, 1, 0, 0, 0, 0, 0)


def _mk(kind: Int, text: String, json: String, lf: String) -> Value:
    return Value(kind, text, json, True, lf, 0, _zero_time())


def v_none() -> Value:
    """Go nil: text `<nil>`, JSON `null`, logfmt `null` (LOG-127)."""
    return _mk(K_NONE, "<nil>", "null", "null")


def v_str(s: String) -> Value:
    return _mk(K_STR, s, json_string(s), s)


def v_err(message: String) -> Value:
    """Go `error`: its message everywhere (LOG-103)."""
    return _mk(K_ERR, message, json_string(message), message)


def v_bool(b: Bool) -> Value:
    var s = "true" if b else "false"
    return _mk(K_BOOL, s, s, s)


def v_int(i: Int) -> Value:
    var s = String(i)
    return _mk(K_INT, s, s, s)


def v_uint(u: UInt64) -> Value:
    var s = String(u)
    return _mk(K_INT, s, s, s)


# -- float JSON encoding (encoding/json: 'f' unless <1e-6 or >=1e21) ---------


def _digits_exp(g: String) -> Tuple[Bool, String, Int]:
    """Parse a `%g`/'e' shortest string into (neg, digits, dp) such that
    value = 0.digits * 10**dp."""
    var neg = False
    var i = 0
    var n = g.byte_length()
    if n > 0 and Int(g.unsafe_ptr()[unsafe_offset=0]) == 0x2D:
        neg = True
        i = 1
    var digits = String()
    var point = -1
    var exp = 0
    while i < n:
        var c = Int(g.unsafe_ptr()[unsafe_offset=i])
        if c == 0x2E:
            point = digits.byte_length()
        elif c == 0x65:
            var sign = 1
            i += 1
            if Int(g.unsafe_ptr()[unsafe_offset=i]) == 0x2D:
                sign = -1
            i += 1
            var e = 0
            while i < n:
                e = e * 10 + Int(g.unsafe_ptr()[unsafe_offset=i]) - 48
                i += 1
            exp = sign * e
            break
        else:
            digits += chr(c)
        i += 1
    if point < 0:
        point = digits.byte_length()
    # strip leading zeros
    var lead = 0
    while (
        lead < digits.byte_length() - 1
        and Int(digits.unsafe_ptr()[unsafe_offset=lead]) == 0x30
    ):
        lead += 1
    var dp = point + exp - lead
    var rest = String(digits[byte = lead : digits.byte_length()])
    digits = rest
    if digits == "0":
        dp = 1
    return Tuple(neg, digits, dp)


def _json_float(x: Float64, bits: Int) -> String:
    var g = format_float_g_shortest(x, bits)
    var t = _digits_exp(g)
    var neg = t[0]
    var digits = t[1]
    var dp = t[2]
    var sign = "-" if neg else ""
    var abs_x = x if x >= 0 else -x
    var use_exp = abs_x != 0 and (abs_x < 1e-6 or abs_x >= 1e21)
    if bits == 32:
        use_exp = abs_x != 0 and (abs_x < 1e-6 or abs_x >= 1e21)
    if digits == "0":
        return sign + "0"
    if use_exp:
        var mant = String(digits[byte=0:1])
        if digits.byte_length() > 1:
            mant += "." + String(digits[byte = 1 : digits.byte_length()])
        var e = dp - 1
        var es = String()
        if e < 0:
            es = "-"
            e = -e
        else:
            es = "+"
        var estr = String(e)
        if es == "-" and e < 10:
            return sign + mant + "e-" + estr
        if e < 10:
            estr = "0" + estr.copy()
        return sign + mant + "e" + es + estr
    var n = digits.byte_length()
    if dp <= 0:
        var z = String()
        for _ in range(-dp):
            z += "0"
        return sign + "0." + z + digits
    if dp >= n:
        var z = String()
        for _ in range(dp - n):
            z += "0"
        return sign + digits + z
    return sign + String(digits[byte=0:dp]) + "." + String(digits[byte=dp:n])


def v_float(x: Float64, bits: Int = 64) -> Value:
    """`%v` text; JSON per encoding/json; NaN/Inf are invalid JSON (LOG-117)."""
    var text = format_float_g_shortest(x, bits)
    var bad = (x - x) != 0.0
    var v = _mk(K_FLOAT, text, "", text)
    if bad:
        v.json_ok = False
    else:
        v.json = _json_float(x, bits)
    return v^


def v_duration(ns: Int, as_json_int: Bool = False) -> Value:
    """`time.Duration`: Stringer text; plain Go JSON uses the string (golden
    `value_duration`), slog durations use integer nanoseconds (LOG-112)."""
    var s = duration_string(GoDuration(Int64(ns)))
    var j = String(ns) if as_json_int else json_string(s)
    return _mk(K_OTHER, s, j, s)


def v_time(t: GoTime, slog: Bool = False) -> Value:
    """`time.Time`: `%v` text; slog JSON is RFC 3339, plain Go JSON uses the
    Stringer text (golden `value_time`); logfmt is RFC 3339."""
    var v = _mk(K_TIME, go_time_string(t), "", go_time_format_rfc3339nano(t))
    if slog:
        v.json = json_string(go_time_format_rfc3339nano(t))
        v.lf = go_time_string(t)
    else:
        v.json = json_string(go_time_string(t))
    v.time = t
    return v^


def v_bytes(b: List[UInt8]) -> Value:
    """`[]byte`: text is the decimal list, JSON base64 (LOG-105), logfmt the
    raw bytes as a string."""
    var text = String("[")
    var raw = String()
    for i in range(len(b)):
        if i > 0:
            text += " "
        text += String(Int(b[i]))
        raw += chr(Int(b[i]))
    text += "]"
    return _mk(K_OTHER, text, json_string(base64_std_encode(b)), raw)


def v_level(l: Level) -> Value:
    var v = _mk(K_LEVEL, l.name(), "", l.name())
    v.level = l.value
    return v^


def v_opaque(text: String, json: String, lf: String = "") -> Value:
    """User type pre-rendered per formatter (`Opaque`, spec 05 §3.2). An empty
    `lf` falls back to `text` (LOG-124)."""
    var l = lf if lf != "" else text
    return _mk(K_OTHER, text, json, l)


def v_invalid_json(text: String) -> Value:
    """A value whose JSON encoding fails (LOG-107): text form only."""
    var v = _mk(K_OTHER, text, "", text)
    v.json_ok = False
    return v^


def v_list(items: List[Value]) -> Value:
    """Slice/array: `[a b]`, JSON array (LOG-075, LOG-104)."""
    var text = String("[")
    var json = String("[")
    var ok = True
    for i in range(len(items)):
        if i > 0:
            text += " "
            json += ","
        text += items[i].text
        if items[i].json_ok:
            json += items[i].json
        else:
            ok = False
    text += "]"
    json += "]"
    var v = _mk(K_OTHER, text, json, text)
    v.json_ok = ok
    return v^


def v_map(keys: List[String], values: List[Value]) -> Value:
    """Map in the caller-given text order (Go sorts keys for `%v`); the JSON
    object is sorted by key string (LOG-104)."""
    var text = String("map[")
    for i in range(len(keys)):
        if i > 0:
            text += " "
        text += keys[i] + ":" + values[i].text
    text += "]"
    var order = List[Int]()
    for i in range(len(keys)):
        order.append(i)
    # insertion sort by key bytes
    for i in range(1, len(order)):
        var j = i
        while j > 0 and keys[order[j]] < keys[order[j - 1]]:
            var tmp = order[j]
            order[j] = order[j - 1]
            order[j - 1] = tmp
            j -= 1
    var json = String("{")
    var ok = True
    for k in range(len(order)):
        var i = order[k]
        if k > 0:
            json += ","
        json += json_string(keys[i]) + ":"
        if values[i].json_ok:
            json += values[i].json
        else:
            ok = False
    json += "}"
    var v = _mk(K_OTHER, text, json, text)
    v.json_ok = ok
    return v^
