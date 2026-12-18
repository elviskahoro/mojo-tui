"""tui.bubbles.duration: Go `time.Duration.String()` (spec 03 CMP-TMR-008).

Durations are integer nanoseconds. Output matches Go exactly: "0s", "1.5s",
"500ms", "1m0s", "1h2m3.5s", "100µs", "-500ms".
"""


def _frac(v: Int, prec: Int) -> Tuple[String, Int]:
    """Go fmtFrac: the fractional digits of v/10^prec (trailing zeros dropped,
    leading '.' only when non-empty) and v/10^prec."""
    var digits = String()
    var print_ = False
    var x = v
    for _ in range(prec):
        var digit = x % 10
        print_ = print_ or digit != 0
        if print_:
            digits = String(digit) + digits.copy()
        x //= 10
    if print_:
        digits = "." + digits.copy()
    return (digits, x)


def format_duration(d: Int) -> String:
    """Go `Duration.String()`."""
    if d == 0:
        return "0s"
    var neg = d < 0
    var u = -d if neg else d
    var out = String()
    if u < 1_000_000_000:
        var prec = 0
        var unit = String("ns")
        if u < 1_000:
            prec = 0
            unit = "ns"
        elif u < 1_000_000:
            prec = 3
            unit = "µs"
        else:
            prec = 6
            unit = "ms"
        var f = _frac(u, prec)
        out = String(f[1]) + f[0] + unit
    else:
        var f = _frac(u, 9)
        u = f[1]
        out = String(u % 60) + f[0] + "s"
        u //= 60
        if u > 0:
            out = String(u % 60) + "m" + out.copy()
            u //= 60
            if u > 0:
                out = String(u) + "h" + out.copy()
    if neg:
        out = "-" + out.copy()
    return out
