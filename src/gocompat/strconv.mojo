"""tui.gocompat.strconv: Go `strconv` parsing with exact `NumError`
text and value-on-error semantics (FLG-271).

Pinned byte for byte by tests/goldens/pflag/gocompat/strconv_parse.json
(300 inputs x ParseInt(base 0, 8/16/32/64), ParseInt(base 10, 64),
ParseUint, Atoi, ParseBool, ParseFloat 32|64).

Value-on-error mirrors Go: syntax errors return the zero value; range
errors return the clamped extreme (±MaxInt for the bit size, ±Inf for
floats). Underscores follow Go literal syntax: allowed only between
digits, or right after a base prefix (`0x_1F` is valid, `_1` and `1_`
are not).
"""

from std.memory import bitcast

from tui.gocompat.quote import go_quote


def _digit_value(b: Int) -> Int:
    """ASCII byte -> digit value, or -1 when not a digit or letter."""
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 122:
        return b - 97 + 10
    if b >= 65 and b <= 90:
        return b - 65 + 10
    return -1


def _dec_digit_value(b: Int) -> Int:
    """ASCII byte -> decimal digit value, or -1."""
    if b >= 48 and b <= 57:
        return b - 48
    return -1


def _hex_digit_value(b: Int) -> Int:
    """ASCII byte -> hex digit value, or -1."""
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 102:
        return b - 97 + 10
    if b >= 65 and b <= 70:
        return b - 65 + 10
    return -1


def _int_err(func: String, s: String, reason: String) -> String:
    return "strconv." + func + ": parsing " + go_quote(s) + ": " + reason


# ---------------------------------------------------------------------------
# Shared magnitude scanner (ints, base 0 or explicit)
# ---------------------------------------------------------------------------
# prev_kind for the scanner start: 0 = nothing before (leading '_' is a
# syntax error), 1 = a base prefix was just consumed ('_' is legal), 2 = a
# digit was just consumed ('_' is legal, octal-0 form).


def _underscore_ok(s: String, start: Int, base: Int, prev_kind: Int) -> Bool:
    """Go `underscoreOK` for the digit run at s[start:] (the base prefix
    or a leading zero before `start` counts as a preceding digit)."""
    var saw = prev_kind >= 1  # '0' when a digit-ish char precedes
    var n = s.byte_length()
    var i = start
    while i < n:
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b == 0x5F:  # '_'
            if not saw:
                return False
            saw = False
        else:
            saw = True
        i += 1
    return saw  # a trailing underscore fails


def _scan_magnitude(
    s: String,
    start: Int,
    base: Int,
    allow_underscore: Bool,
    prev_kind: Int,
    cutoff: UInt64,
) -> Tuple[UInt64, Int]:
    """Go `ParseUint` digit loop over s[start:] in `base`.

    Returns (magnitude, outcome): 0 ok, 1 syntax error, 2 range error.
    Like Go, an overflow against `cutoff` (2^bit_size - 1) aborts the
    scan *immediately* with a range error -- before any later bad
    character ("1_000.5" at 8 bits overflows before the '.'), while
    underscore placement is validated only after the run completes, so
    it never preempts a range error.
    """
    var mag: UInt64 = 0
    var underscores = False
    var n = s.byte_length()
    var i = start
    var cut = cutoff / UInt64(base)
    var rem = cutoff % UInt64(base)
    while i < n:
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b == 0x5F:  # '_'
            if not allow_underscore:
                return Tuple(UInt64(0), 1)
            underscores = True
            i += 1
            continue
        var d = _digit_value(b)
        if d < 0 or d >= base:
            return Tuple(UInt64(0), 1)
        if mag > cut or (mag == cut and UInt64(d) > rem):
            return Tuple(cutoff, 2)
        mag = mag * UInt64(base) + UInt64(d)
        i += 1
    if underscores and not _underscore_ok(s, start, base, prev_kind):
        return Tuple(UInt64(0), 1)
    return Tuple(mag, 0)


def _parse_int_body(
    s: String, base: Int, var bit_size: Int, is_uint: Bool
) -> Tuple[UInt64, String]:
    """Go `ParseInt`/`ParseUint` core: (bit pattern of the value, error)."""
    var func = "ParseUint" if is_uint else "ParseInt"
    if base != 0 and (base < 2 or base > 36):
        return Tuple(UInt64(0), _int_err(func, s, "invalid base " + String(base)))
    if bit_size == 0:
        bit_size = 64
    if bit_size != 8 and bit_size != 16 and bit_size != 32 and bit_size != 64:
        return Tuple(
            UInt64(0),
            _int_err(func, s, "invalid bit size " + String(bit_size)),
        )
    var n = s.byte_length()
    if n == 0:
        return Tuple(UInt64(0), _int_err(func, s, "invalid syntax"))
    var neg = False
    var start: Int = 0
    var first = Int(s.unsafe_ptr()[unsafe_offset=0])
    if not is_uint and first == 0x2B:  # '+'
        start = 1
    elif not is_uint and first == 0x2D:  # '-'
        neg = True
        start = 1
    elif is_uint and (first == 0x2B or first == 0x2D):
        return Tuple(UInt64(0), _int_err(func, s, "invalid syntax"))
    if start == n:
        return Tuple(UInt64(0), _int_err(func, s, "invalid syntax"))
    var base_eff = 10
    var digits_at = start
    var allow_underscore = False
    var prev_kind = 0
    if base == 0:
        allow_underscore = True
        var rest = n - start
        var consumed_prefix = False
        if rest > 2:
            var b0 = Int(s.unsafe_ptr()[unsafe_offset=start])
            var b1 = Int(s.unsafe_ptr()[unsafe_offset=start + 1])
            if b0 == 0x30:  # '0'
                if b1 == 0x78 or b1 == 0x58:  # x X
                    base_eff = 16
                    digits_at = start + 2
                    consumed_prefix = True
                elif b1 == 0x6F or b1 == 0x4F:  # o O
                    base_eff = 8
                    digits_at = start + 2
                    consumed_prefix = True
                elif b1 == 0x62 or b1 == 0x42:  # b B
                    base_eff = 2
                    digits_at = start + 2
                    consumed_prefix = True
                elif _digit_value(b1) >= 0 or b1 == 0x5F:
                    base_eff = 8
                    digits_at = start + 1
            # else: plain decimal
        elif rest > 1:
            var b0 = Int(s.unsafe_ptr()[unsafe_offset=start])
            var b1 = Int(s.unsafe_ptr()[unsafe_offset=start + 1])
            if b0 == 0x30 and (_digit_value(b1) >= 0 or b1 == 0x5F):
                base_eff = 8
                digits_at = start + 1
        if consumed_prefix:
            prev_kind = 1
        elif digits_at > start:
            prev_kind = 2  # octal-0 form: a digit precedes the scan
    else:
        base_eff = base
    if digits_at >= n:
        return Tuple(UInt64(0), _int_err(func, s, "invalid syntax"))
    # Go's ParseUint cutoff for this bit size (2^bits - 1, full range for
    # 64); the signed check happens afterwards, exactly as ParseInt
    # delegates to ParseUint and then range-checks the sign.
    var cutoff: UInt64
    if bit_size == 64:
        var half63 = UInt64(1) << UInt64(63)
        cutoff = half63 - UInt64(1) + half63
    else:
        cutoff = (UInt64(1) << UInt64(bit_size)) - UInt64(1)
    var triple = _scan_magnitude(
        s, digits_at, base_eff, allow_underscore, prev_kind, cutoff
    )
    var mag = triple[0]
    var outcome = triple[1]
    if outcome == 1:
        return Tuple(UInt64(0), _int_err(func, s, "invalid syntax"))
    if outcome == 2:
        # mid-scan overflow: range error, clamped to the bit-size extremes
        if is_uint:
            return Tuple(cutoff, _int_err(func, s, "value out of range"))
        if neg:
            return Tuple(
                (UInt64(1) << UInt64(bit_size - 1)),
                _int_err(func, s, "value out of range"),
            )
        return Tuple(
            (UInt64(1) << UInt64(bit_size - 1)) - UInt64(1),
            _int_err(func, s, "value out of range"),
        )
    if is_uint:
        return Tuple(mag, "")
    # signed range check over the successfully scanned magnitude
    var min_mag = UInt64(1) << UInt64(bit_size - 1)  # 2^(bits-1)
    var max_pos = min_mag - UInt64(1)
    if neg:
        if mag > min_mag:
            return Tuple(
                min_mag,
                _int_err(func, s, "value out of range"),
            )
        if mag == min_mag:
            return Tuple(min_mag, "")  # MinInt as a bit pattern
        return Tuple(UInt64(0) - mag, "")
    if mag > max_pos:
        return Tuple(max_pos, _int_err(func, s, "value out of range"))
    return Tuple(mag, "")


def _u64_to_int(bits: UInt64) -> Int:
    """Reinterpret a UInt64 bit pattern as Int (two's complement)."""
    var v = SIMD[DType.uint64, 1](bits)
    return Int(bitcast[DType.int64](v)[0])


def go_parse_int(s: String, base: Int, bit_size: Int) -> Tuple[Int, String]:
    """Go `strconv.ParseInt(s, base, bit_size)`."""
    var pair = _parse_int_body(s, base, bit_size, False)
    var bits = bit_size
    if bits == 0:
        bits = 64
    if bits == 64:
        return Tuple(_u64_to_int(pair[0]), pair[1])
    # sign-extend the bit_size-wide pattern (Go returns MinInt8..MaxInt8
    # style values, e.g. ParseInt("-128", 0, 8) = -128, and the clamped
    # range-error values carry the same sign extension; negative values
    # are stored as full 2^64-mag patterns, so mask to `bits` first)
    var mask = (UInt64(1) << UInt64(bits)) - UInt64(1)
    var low = pair[0] & mask
    var v = Int(low)
    if (low >> UInt64(bits - 1)) & UInt64(1) != UInt64(0):
        v = v - (Int(1) << bits)
    return Tuple(v, pair[1])


def go_parse_uint(s: String, base: Int, bit_size: Int) -> Tuple[UInt64, String]:
    """Go `strconv.ParseUint(s, base, bit_size)`."""
    return _parse_int_body(s, base, bit_size, True)


def go_atoi(s: String) -> Tuple[Int, String]:
    """Go `strconv.Atoi` (base 10, int; reports `Atoi` in errors)."""
    var pair = _parse_int_body(s, 10, 0, False)
    var value = _u64_to_int(pair[0])
    var err = pair[1]
    if err.byte_length() > 0:
        # splice the function name: "strconv.ParseInt: ..." -> "strconv.Atoi: ..."
        return Tuple(value, "strconv.Atoi" + err[byte = 16 : err.byte_length()])
    return Tuple(value, "")


def go_parse_bool(s: String) -> Tuple[Bool, String]:
    """Go `strconv.ParseBool`."""
    if s == "1" or s == "t" or s == "T" or s == "TRUE" or s == "true" or s == "True":
        return Tuple(True, "")
    if s == "0" or s == "f" or s == "F" or s == "FALSE" or s == "false" or s == "False":
        return Tuple(False, "")
    return Tuple(False, _int_err("ParseBool", s, "invalid syntax"))


# ---------------------------------------------------------------------------
# ParseFloat (FLG-271; decimal, hex floats, inf/nan, underscores)
# ---------------------------------------------------------------------------


def _f64_from_bits(b: UInt64) -> Float64:
    var v = SIMD[DType.uint64, 1](b)
    return Float64(bitcast[DType.float64](v)[0])


def _f32_widened_from_bits(b: UInt32) -> Float64:
    var v = SIMD[DType.uint32, 1](b)
    var f = Float32(bitcast[DType.float32](v)[0])
    return Float64(f)


def _pow2(e: Int) -> Float64:
    """Exactly representable 2^e for e in [-1074, 1023] (built from bits)."""
    if e == 0:
        return 1.0
    if e >= -1022:
        # normal range: biased exponent (e in [-1022, 1023])
        var biased = UInt64(1023 + e) << UInt64(52)
        return _f64_from_bits(biased)
    # subnormal: e in [-1074, -1023] -> mantissa bit 2^(1074+e) <= 2^51
    var m = UInt64(1) << UInt64(1074 + e)
    return _f64_from_bits(m)


comptime _F64_INF = Float64(_f64_from_bits(UInt64(0x7FF0000000000000)))


def _lower_ascii(s: String) -> String:
    var out = String()
    for i in range(s.byte_length()):
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b >= 65 and b <= 90:
            out += chr(b + 32)
        else:
            out += chr(b)
    return out


def _strip_float_underscores(
    s: String, start: Int, end: Int, dec: Bool, prev_kind: Int
) -> Tuple[String, Bool]:
    """Copy `s[start:end]` dropping legal underscores.

    prev_kind: 0 nothing before (leading '_' illegal), 1 base prefix just
    before (legal), 2 digit just before (legal). dec selects decimal vs
    hex digit validation of the follower.
    """
    var out = String()
    var prev_underscore = False
    var prev_ok = prev_kind >= 1
    var i = start
    while i < end:
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b == 0x5F:  # '_'
            var dnext: Int = -1
            if i + 1 < end:
                if dec:
                    dnext = _dec_digit_value(Int(s.unsafe_ptr()[unsafe_offset=i + 1]))
                else:
                    dnext = _hex_digit_value(Int(s.unsafe_ptr()[unsafe_offset=i + 1]))
            if prev_underscore or not prev_ok or dnext < 0:
                return Tuple(String(), False)
            prev_underscore = True
            prev_ok = False
            i += 1
            continue
        out += chr(b)
        prev_underscore = False
        prev_ok = True
        i += 1
    return Tuple(out, True)


def _is_dec_byte(b: Int) -> Bool:
    return b >= 48 and b <= 57


def _hex_nonzero_from(s: String, from_index: Int) -> Bool:
    var i = from_index
    while i < s.byte_length():
        if _hex_digit_value(Int(s.unsafe_ptr()[unsafe_offset=i])) != 0:
            return True
        i += 1
    return False


def go_parse_float(s: String, bits: Int) -> Tuple[Float64, String]:
    """Go `strconv.ParseFloat(s, bits)` (bits 32 or 64).

    Returns (value, err). Syntax errors give 0; overflow gives ±Inf.
    The float32 path parses to float64 and narrows (single rounding),
    which matches Go's table on every pinned row.
    """
    var err_syntax = _int_err("ParseFloat", s, "invalid syntax")
    var err_range = _int_err("ParseFloat", s, "value out of range")
    var low = _lower_ascii(s)
    var sign: Float64 = 1.0
    var body = low
    if low.byte_length() > 0 and Int(low.unsafe_ptr()[unsafe_offset=0]) == 0x2B:
        body = String(low[byte = 1 : low.byte_length()])
    elif low.byte_length() > 0 and Int(low.unsafe_ptr()[unsafe_offset=0]) == 0x2D:
        sign = -1.0
        body = String(low[byte = 1 : low.byte_length()])
    # specials (case-insensitive, no underscores allowed there by Go).
    # Go accepts a sign on inf/infinity but NOT on nan ("-nan" is a
    # syntax error), so nan is checked on the sign-stripped original.
    if body == "inf" or body == "infinity":
        return Tuple(sign * _F64_INF, "")
    if _lower_ascii(s) == "nan":
        if bits == 32:
            return Tuple(_f32_widened_from_bits(UInt32(0x7FC00000)), "")
        return Tuple(_f64_from_bits(UInt64(0x7FF8000000000001)), "")
    var n = body.byte_length()
    if n == 0:
        return Tuple(0.0, err_syntax)
    # hex float: 0x<hex>[.<hex>]p<sign?><dec>  ('_' may separate digits
    # in the mantissa and the exponent; validation happens in
    # _strip_float_underscores, the scans here only delimit the regions).
    # The prefix check reads raw bytes: slicing 2 bytes off a multibyte
    # rune asserts at runtime (the '�' golden row).
    if (
        n > 2
        and Int(body.unsafe_ptr()[unsafe_offset=0]) == 0x30
        and (
            Int(body.unsafe_ptr()[unsafe_offset=1]) == 0x78
            or Int(body.unsafe_ptr()[unsafe_offset=1]) == 0x58
        )
    ):
        var i = 2
        var int_start = 2
        var int_digits = 0
        while i < n and (
            _hex_digit_value(Int(body.unsafe_ptr()[unsafe_offset=i])) >= 0
            or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x5F
        ):
            if Int(body.unsafe_ptr()[unsafe_offset=i]) != 0x5F:
                int_digits += 1
            i += 1
        var int_end = i
        var frac_digits = 0
        var frac_start = -1
        var frac_end = -1
        if i < n and Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2E:
            i += 1
            frac_start = i
            while i < n and (
                _hex_digit_value(Int(body.unsafe_ptr()[unsafe_offset=i])) >= 0
                or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x5F
            ):
                if Int(body.unsafe_ptr()[unsafe_offset=i]) != 0x5F:
                    frac_digits += 1
                i += 1
            frac_end = i
        if int_digits + frac_digits == 0:
            return Tuple(0.0, err_syntax)
        if i >= n or Int(body.unsafe_ptr()[unsafe_offset=i]) != 0x70:
            return Tuple(0.0, err_syntax)  # 'p' exponent required
        i += 1
        var esign = 1
        if i < n and (
            Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2B
            or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2D
        ):
            if Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2D:
                esign = -1
            i += 1
        var estart = i
        while i < n and (
            _is_dec_byte(Int(body.unsafe_ptr()[unsafe_offset=i]))
            or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x5F
        ):
            i += 1
        if i != n or estart == i:
            return Tuple(0.0, err_syntax)
        # underscore validation (hex region: prefix precedes; exponent: dec)
        var mregion = _strip_float_underscores(body, int_start, int_end, False, 2)
        if frac_digits > 0:
            var fregion = _strip_float_underscores(body, frac_start, frac_end, False, 0)
            if not fregion[1]:
                return Tuple(0.0, err_syntax)
            mregion = Tuple(mregion[0] + fregion[0], True)
        if not mregion[1]:
            return Tuple(0.0, err_syntax)
        var eregion = _strip_float_underscores(body, estart, n, True, 0)
        if not eregion[1]:
            return Tuple(0.0, err_syntax)
        var mant_text = mregion[0]
        var exp_text = eregion[0]
        var p: Int = 0
        try:
            p = Int(exp_text)
        except:
            return Tuple(0.0, err_syntax)
        p = p * esign
        # mantissa as integer; cap at 16 hex digits with round-to-even
        var mag: UInt64 = 0
        var kept = 0
        for j in range(mant_text.byte_length()):
            var d = UInt64(
                _hex_digit_value(Int(mant_text.unsafe_ptr()[unsafe_offset=j]))
            )
            if kept < 16:
                mag = (mag << UInt64(4)) | d
                kept += 1
            else:
                var round_up = False
                if d > 8:
                    round_up = True
                elif d == 8:
                    if _hex_nonzero_from(mant_text, j + 1):
                        round_up = True
                    elif mag & UInt64(1) == UInt64(1):
                        round_up = True  # tie to even
                if round_up:
                    mag = mag + UInt64(1)
        var e = p - 4 * frac_digits
        # normalize mag to <= 53 bits so every later multiply is exact
        while mag > UInt64(0x1FFFFFFFFFFFFF):
            var rem = mag & UInt64(1)
            mag = (mag >> UInt64(1)) + rem
            e += 1
        var v: Float64
        if e > 1023:
            v = sign * _F64_INF
            return Tuple(v, err_range)
        if e < -1128:
            # deep underflow: 0 or the smallest subnormal
            var k = -e - 1074  # value = mag * 2^(-1074-k)
            if k > 64 or (UInt64(2) * mag) >> UInt64(k) == UInt64(0):
                v = 0.0
            else:
                v = sign * _f64_from_bits(UInt64(1))
            if bits == 32:
                return Tuple(Float64(Float32(v)), "")
            return Tuple(v, "")
        if e >= -1074:
            v = Float64(mag) * _pow2(e)
        else:
            v = Float64(mag) * _pow2(-1074) * _pow2(e + 1074)
        v = sign * v
        if v == _F64_INF or v == -_F64_INF:
            return Tuple(v, err_range)
        if bits == 32:
            var f32v = Float32(v)
            if f32v == Float32(_F64_INF) or f32v == -Float32(_F64_INF):
                return Tuple(Float64(f32v), err_range)
            return Tuple(Float64(f32v), "")
        return Tuple(v, "")
    # decimal float ('_' may separate digits anywhere a digit run is;
    # the scans below delimit the regions, _strip_float_underscores
    # validates their placement)
    var i = 0
    var int_digits = 0
    while i < n and (
        _is_dec_byte(Int(body.unsafe_ptr()[unsafe_offset=i]))
        or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x5F
    ):
        if Int(body.unsafe_ptr()[unsafe_offset=i]) != 0x5F:
            int_digits += 1
        i += 1
    var int_end = i
    var frac_digits = 0
    var frac_start = -1
    var frac_end = -1
    if i < n and Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2E:
        i += 1
        frac_start = i
        while i < n and (
            _is_dec_byte(Int(body.unsafe_ptr()[unsafe_offset=i]))
            or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x5F
        ):
            if Int(body.unsafe_ptr()[unsafe_offset=i]) != 0x5F:
                frac_digits += 1
            i += 1
        frac_end = i
    if int_digits + frac_digits == 0:
        return Tuple(0.0, err_syntax)
    var mant_end = i
    var exp_start = -1
    var exp_sign = ""
    if i < n and (
        Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x65
        or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x45
    ):
        i += 1
        if i < n and (
            Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2B
            or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x2D
        ):
            exp_sign = String(body[byte = i : i + 1])
            i += 1
        exp_start = i
        while i < n and (
            _is_dec_byte(Int(body.unsafe_ptr()[unsafe_offset=i]))
            or Int(body.unsafe_ptr()[unsafe_offset=i]) == 0x5F
        ):
            i += 1
        if exp_start == i:
            return Tuple(0.0, err_syntax)
    if i != n:
        return Tuple(0.0, err_syntax)
    # underscore validation, then a canonical text for the delegated parse
    var mant_region = _strip_float_underscores(body, 0, int_end, True, 0)
    if not mant_region[1]:
        return Tuple(0.0, err_syntax)
    var mant_text = mant_region[0]
    if frac_digits > 0:
        # a '.' must begin the fractional run ('1._5' is illegal), and
        # the '.' itself is kept in the canonical text
        var fregion = _strip_float_underscores(body, frac_start, frac_end, True, 0)
        if not fregion[1]:
            return Tuple(0.0, err_syntax)
        mant_text = mant_text + "." + fregion[0]
    if mant_text == "" or mant_text == ".":
        return Tuple(0.0, err_syntax)
    if Int(mant_text.unsafe_ptr()[unsafe_offset=0]) == 0x2E:
        mant_text = "0" + mant_text.copy()
    var exp_region = ""
    if exp_start >= 0:
        var er = _strip_float_underscores(body, exp_start, n, True, 0)
        if not er[1]:
            return Tuple(0.0, err_syntax)
        exp_region = exp_sign + er[0]
    var canon = mant_text
    if exp_region.byte_length() > 0:
        canon = canon + "e" + exp_region
    var v: Float64
    try:
        v = Float64(canon)
    except:
        return Tuple(0.0, err_syntax)
    v = sign * v
    if v == _F64_INF or v == -_F64_INF:
        return Tuple(v, err_range)
    if bits == 32:
        var f32v = Float32(v)
        if f32v == Float32(_F64_INF) or f32v == -Float32(_F64_INF):
            return Tuple(Float64(f32v), err_range)
        return Tuple(Float64(f32v), "")
    return Tuple(v, "")
