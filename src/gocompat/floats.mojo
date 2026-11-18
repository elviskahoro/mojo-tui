"""tui.gocompat.floats: Go `strconv.FormatFloat` (FLG-275).

- `format_float_g_shortest(x, bits)`: shortest round-trip digits in Go's
  'g' format (exponent form iff the decimal exponent is < -4 or >= 6,
  exponent with sign and at least two digits).
- `format_float_f6(x, bits)`: `%f` — six decimals, correctly rounded
  (round half to even) from the exact binary value.

The shortest digits come from Mojo's own float formatting, which is
shortest-round-trip (verified digit for digit against the 300-row table
tests/goldens/pflag/gocompat/format_float.json, which gives the inputs
as IEEE-754 bit patterns). The fixed six-decimal form is computed from
the exact binary value: the mantissa is doubled `e2` times on a decimal
digit array when the exponent is positive, and the fraction digits come
from `fr * 5^k` (since `m / 2^k = m * 5^k / 10^k`) when it is negative
— exact integer arithmetic, no floating point in the loop.
"""

from std.collections import List
from std.memory import bitcast


def f64_from_bits(b: UInt64) -> Float64:
    """Float64 from its IEEE-754 bit pattern."""
    var v = SIMD[DType.uint64, 1](b)
    return Float64(bitcast[DType.float64](v)[0])


def f32_from_bits(b: UInt32) -> Float32:
    var v = SIMD[DType.uint32, 1](b)
    return Float32(bitcast[DType.float32](v)[0])


def f64_bits(x: Float64) -> UInt64:
    var v = SIMD[DType.float64, 1](x)
    return UInt64(bitcast[DType.uint64](v)[0])


def f32_bits(x: Float32) -> UInt32:
    var v = SIMD[DType.float32, 1](x)
    return UInt32(bitcast[DType.uint32](v)[0])


def _float_class(x: Float64) -> Int:
    """0 finite, 2 inf, 3 nan (sign handled separately)."""
    var b = f64_bits(x)
    var exp = (b >> UInt64(52)) & UInt64(0x7FF)
    var frac = b & UInt64(0xFFFFFFFFFFFFF)
    if exp == UInt64(0x7FF):
        if frac == UInt64(0):
            return 2
        return 3
    return 0


def _is_neg(x: Float64) -> Bool:
    return f64_bits(x) >> UInt64(63) == UInt64(1)


# ---------------------------------------------------------------------------
# g-shortest
# ---------------------------------------------------------------------------


def _parse_decimal_repr(text: String) -> Tuple[String, Int, Bool]:
    """Parse Mojo's shortest float repr into (digits, dp, neg).

    Value == 0.digits x 10^dp; leading and trailing zeros are stripped
    from `digits` (at least one digit remains).
    """
    var t = text
    var neg = False
    if t.byte_length() > 0 and Int(t.unsafe_ptr()[unsafe_offset=0]) == 0x2D:
        neg = True
        var tt = String(t[byte=1 : t.byte_length()])
        t = tt^
    var n = t.byte_length()
    var e_at = -1
    var p_at = -1
    var i = 0
    while i < n:
        var b = Int(t.unsafe_ptr()[unsafe_offset=i])
        if b == 0x65 or b == 0x45:  # e E
            e_at = i
            break
        if b == 0x2E:  # '.'
            p_at = i
        i += 1
    var mant = t
    var exp10 = 0
    if e_at >= 0:
        var tmant = String(t[byte=0:e_at])
        mant = tmant^
        var esign = 1
        var j = e_at + 1
        if j < n:
            var sb = Int(t.unsafe_ptr()[unsafe_offset=j])
            if sb == 0x2B or sb == 0x2D:
                if sb == 0x2D:
                    esign = -1
                j += 1
        var ev: Int = 0
        while j < n:
            ev = ev * 10 + (Int(t.unsafe_ptr()[unsafe_offset=j]) - 48)
            j += 1
        exp10 = ev * esign
    var digits = String()
    var point: Int
    if p_at >= 0:
        var int_part = String(mant[byte=0:p_at])
        var frac_part = String(mant[byte=p_at + 1 : mant.byte_length()])
        digits = int_part + frac_part
        point = int_part.byte_length()
    else:
        digits = mant
        point = mant.byte_length()
    var dp = point + exp10
    # strip leading zeros (each shifts dp down by one)
    var lead = 0
    while lead < digits.byte_length() and Int(digits.unsafe_ptr()[unsafe_offset=lead]) == 0x30:
        lead += 1
        dp -= 1
    var dtmp1 = String(digits[byte=lead : digits.byte_length()])
    digits = dtmp1^
    # strip trailing zeros (dp unchanged)
    var end = digits.byte_length()
    while end > 1 and Int(digits.unsafe_ptr()[unsafe_offset=end - 1]) == 0x30:
        end -= 1
    var dtmp2 = String(digits[byte=0:end])
    digits = dtmp2^
    if digits == "":
        # zero: Go's decimal form is digits "0" with dp 1 (renders "0")
        return Tuple(String("0"), 1, neg)
    return Tuple(digits, dp, neg)


def _format_g(digits: String, dp: Int, neg: Bool) -> String:
    """Go 'g' from shortest digits (value = 0.digits x 10^dp)."""
    var out = String()
    if neg:
        out += "-"
    var exp = dp - 1
    if exp < -4 or exp >= 6:
        out += String(digits[byte=0:1])
        if digits.byte_length() > 1:
            out += "." + String(digits[byte=1 : digits.byte_length()])
        out += "e"
        if exp >= 0:
            out += "+"
        else:
            out += "-"
            exp = -exp
        if exp < 10:
            out += "0"
        out += String(exp)
        return out
    if dp <= 0:
        out += "0."
        var i = dp
        while i < 0:
            out += "0"
            i += 1
        out += digits
        return out
    if dp >= digits.byte_length():
        out += digits
        var i = digits.byte_length()
        while i < dp:
            out += "0"
            i += 1
        return out
    out += String(digits[byte=0:dp]) + "." + String(
        digits[byte=dp : digits.byte_length()]
    )
    return out


def format_float_g_shortest(x: Float64, bits: Int) -> String:
    """Go `strconv.FormatFloat(x, 'g', -1, bits)`."""
    var cls = _float_class(x)
    if cls == 2:
        if _is_neg(x):
            return "-Inf"
        return "+Inf"
    if cls == 3:
        return "NaN"
    if bits == 32:
        var triple = _parse_decimal_repr(String(Float32(x)))
        return _format_g(triple[0], triple[1], triple[2])
    var triple = _parse_decimal_repr(String(x))
    return _format_g(triple[0], triple[1], triple[2])


# ---------------------------------------------------------------------------
# %f — six decimals, exact (decimal digit arrays, least significant first)
# ---------------------------------------------------------------------------


def _digits_le(v: UInt64) -> List[UInt8]:
    """Decimal digits of v, least significant first (v > 0)."""
    var out = List[UInt8](capacity=20)
    var x = v
    while x > UInt64(0):
        out.append(UInt8(x % UInt64(10)))
        x = x / UInt64(10)
    return out^


def _double_le(mut d: List[UInt8]) -> None:
    """d *= 2 in place (least significant digit first)."""
    var carry = 0
    var i = 0
    while i < len(d):
        var v = Int(d[i]) * 2 + carry
        if v >= 10:
            d[i] = UInt8(v - 10)
            carry = 1
        else:
            d[i] = UInt8(v)
            carry = 0
        i += 1
    if carry == 1:
        d.append(UInt8(1))


def _mul_small_le(mut d: List[UInt8], m: Int) -> None:
    """d *= m in place (least significant digit first; m < 100)."""
    var carry = 0
    var i = 0
    while i < len(d):
        var v = Int(d[i]) * m + carry
        d[i] = UInt8(v % 10)
        carry = v // 10
        i += 1
    while carry > 0:
        d.append(UInt8(carry % 10))
        carry //= 10


def _le_to_string(d: List[UInt8]) -> String:
    var out = String()
    var i = len(d) - 1
    while i >= 0:
        out += chr(Int(d[i]) + 48)
        i -= 1
    return out


def format_float_f6(x: Float64, bits: Int) -> String:
    """Go `%%f` of x: six decimals, correctly rounded from the exact
    binary value (round half to even on exact ties)."""
    var cls = _float_class(x)
    if cls == 2:
        if _is_neg(x):
            return "-Inf"
        return "+Inf"
    if cls == 3:
        return "NaN"
    var b = f64_bits(x)
    var neg = _is_neg(x)
    var biased = (b >> UInt64(52)) & UInt64(0x7FF)
    var frac = b & UInt64(0xFFFFFFFFFFFFF)
    var m: UInt64
    var e2: Int
    if biased == UInt64(0):
        m = frac
        e2 = -1074
    else:
        m = frac | (UInt64(1) << UInt64(52))
        e2 = Int(biased) - 1075
    var out = String()
    if neg:
        out += "-"
    if m == UInt64(0):
        return ("-" if neg else "") + "0.000000"
    if e2 >= 0:
        # pure integer: m * 2^e2
        var d = _digits_le(m)
        var i = 0
        while i < e2:
            _double_le(d)
            i += 1
        return out + _le_to_string(d) + ".000000"
    # e2 < 0: value = int_part + fr / 2^k
    var k = -e2
    var int_part: UInt64 = 0
    var fr: UInt64 = m
    if k < 64:
        int_part = m >> UInt64(k)
        fr = m - (int_part << UInt64(k))
    # fraction digit at 1-based position p (from the left of the k-digit
    # fraction string): 0 while p-1 < k-len(d), else d[k-p]
    var d = _digits_le(fr)
    var i = 0
    while i < k:
        _mul_small_le(d, 5)
        i += 1
    var L = len(d)
    var pad = k - L  # leading zeros of the fraction string
    # first six fraction digits, most significant first
    var six = List[UInt8](capacity=6)
    var p = 1
    while p <= 6:
        if p - 1 < pad:
            six.append(UInt8(0))
        else:
            six.append(d[k - p])
        p += 1
    # 7th digit and sticky tail (position p <-> array index k-p)
    var d7 = 0
    if k >= 7 and 6 >= pad:
        d7 = Int(d[k - 7])
    var sticky = False
    var top = k - 8
    if top > L - 1:
        top = L - 1
    var t = top
    while t >= 0:
        if d[t] != UInt8(0):
            sticky = True
            break
        t -= 1
    # round: >5 up; ==5 with sticky up; ==5 clean tie -> half to even
    var round_up = False
    if d7 > 5:
        round_up = True
    elif d7 == 5:
        if sticky:
            round_up = True
        else:
            if Int(six[5]) % 2 == 1:
                round_up = True
    if round_up:
        # increment the 6-digit MSD-first tail, carry into int_part
        var c = 1
        var j = 5
        while j >= 0:
            var v = Int(six[j]) + c
            if v == 10:
                six[j] = UInt8(0)
                c = 1
            else:
                six[j] = UInt8(v)
                c = 0
                break
            j -= 1
        if c == 1:
            int_part = int_part + UInt64(1)
    var int_str = "0"
    if int_part > UInt64(0):
        int_str = String(int_part)
    # `six` holds the six fraction digits, most significant first
    var frac_str = String()
    var q = 0
    while q < 6:
        frac_str += chr(Int(six[q]) + 48)
        q += 1
    return out + int_str + "." + frac_str
