"""tui.gocompat.floats: Go `strconv.FormatFloat` (FLG-275).

- `format_float_g_shortest(x, bits)`: shortest round-trip digits in Go's
  'g' format (exponent form iff the decimal exponent is < -4 or >= 6,
  exponent with sign and at least two digits).
- `format_float_f6(x, bits)`: `%f` — six decimals, correctly rounded
  (round half to even) from the exact binary value.

The shortest digits are computed from the exact binary value: the
candidate at each digit count is the round-half-even of the exact
decimal, and the search stops at the first count whose candidate lies
inside the float's rounding interval (inclusive boundaries when the
significand is even — the same selection Go's Ryu makes: shortest, then
closest, ties to even; Mojo's own shortest repr picks a different
equally-round-tripping candidate on some rows, e.g. f32 0x2f0e197e).
The fixed six-decimal form is computed from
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

# ---------------------------------------------------------------------------
# g-shortest helpers: exact decimal digits + interval search
# ---------------------------------------------------------------------------


def _mul_10_pow(digits: String, k: Int) -> String:
    """digits * 10^k as a digit string (appends k zeros)."""
    var out = digits
    var i = 0
    while i < k:
        out += "0"
        i += 1
    return out


def _strip_zeros(s: String) -> String:
    var start: Int = 0
    var n = s.byte_length()
    while start < n - 1 and Int(s.unsafe_ptr()[unsafe_offset=start]) == 0x30:
        start += 1
    if start == 0:
        return s
    var t = String(s[byte=start:n])
    return t^


def _cmp_decimal(a: String, ap: Int, b: String, bp: Int) -> Int:
    """Compare a*10^ap with b*10^bp (digit strings, no signs): -1/0/1.

    Aligning to the *smaller* exponent: appending k zeros to the digit
    string multiplies by 10^k, so both sides scale by the same factor
    10^-min(ap,bp) and become plain integers.
    """
    var e = ap
    if bp < e:
        e = bp
    var A = _strip_zeros(_mul_10_pow(a, ap - e))
    var B = _strip_zeros(_mul_10_pow(b, bp - e))
    var la = A.byte_length()
    var lb = B.byte_length()
    if la != lb:
        return -1 if la < lb else 1
    if A == B:
        return 0
    return -1 if A < B else 1


def _exact_decimal(m: UInt64, e2: Int) -> Tuple[String, Int]:
    """(digits, p) with m * 2^e2 == digits * 10^p, digits has no leading
    zero. e2 >= 0 doubles the digit array e2 times; e2 < 0 uses
    m * 2^-k == m * 5^k / 10^k."""
    if m == UInt64(0):
        return Tuple(String("0"), 0)
    var d = _digits_le(m)
    if e2 >= 0:
        var i = 0
        while i < e2:
            _double_le(d)
            i += 1
        return Tuple(_le_to_string(d), 0)
    var k = -e2
    var i = 0
    while i < k:
        _mul_small_le(d, 5)
        i += 1
    return Tuple(_le_to_string(d), e2)


def _inc_digits(s: String) -> String:
    """digit string + 1."""
    var n = s.byte_length()
    var i = n - 1
    var out = String()
    var carry = 1
    var chars = List[String](capacity=n + 1)
    while i >= 0:
        var v = Int(s.unsafe_ptr()[unsafe_offset=i]) - 48 + carry
        if v == 10:
            chars.insert(0, "0")
            carry = 1
        else:
            chars.insert(0, chr(v + 48))
            carry = 0
        i -= 1
    if carry == 1:
        chars.insert(0, "1")
    for j in range(len(chars)):
        out += chars[j]
    return out


def _round_sig(digits: String, l: Int, p: Int) -> Tuple[String, Int]:
    """Round digits*10^p to l significant digits (round half to even on
    the exact tail). Returns (new_digits, new_p) with the same value
    convention; trailing zeros are stripped."""
    var n = digits.byte_length()
    if l >= n:
        return Tuple(digits, p)
    var kept = String(digits[byte=0:l])
    var rest = String(digits[byte=l:n])
    var half = "5"
    var i = 1
    while i < rest.byte_length():
        half += "0"
        i += 1
    var up = False
    if rest > half:
        up = True
    elif rest == half:
        # exact tie: to even
        up = (Int(kept.unsafe_ptr()[unsafe_offset=l - 1]) - 48) % 2 == 1
    var nd = kept
    var np = p + (n - l)
    if up:
        nd = _inc_digits(kept)
    # strip trailing zeros: dropping z trailing zeros divides the digit
    # integer by 10^z, so the exponent gains z
    var z = 0
    var end = nd.byte_length()
    while end > 1 and Int(nd.unsafe_ptr()[unsafe_offset=end - 1]) == 0x30:
        end -= 1
        z += 1
    if z > 0:
        var t = String(nd[byte=0:end])
        nd = t^
        np += z
    return Tuple(nd, np)


def _format_g(digits: String, dp: Int, neg: Bool) -> String:
    """Go 'g' from shortest digits (value = 0.digits x 10^dp)."""
    var out = String()
    if neg:
        out += "-"
    var exp = dp - 1
    if exp < -4 or exp >= 6:
        out += String(digits[byte=0:1])
        if digits.byte_length() > 1:
            out += "." + String(digits[byte = 1 : digits.byte_length()])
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
    out += (
        String(digits[byte=0:dp])
        + "."
        + String(digits[byte = dp : digits.byte_length()])
    )
    return out


def _decompose_f64(x: Float64) -> Tuple[UInt64, Int]:
    """(m, e2) with |x| == m * 2^e2, m integral (m == 0 for zero)."""
    var b = f64_bits(x)
    var biased = (b >> UInt64(52)) & UInt64(0x7FF)
    var frac = b & UInt64(0xFFFFFFFFFFFFF)
    if biased == UInt64(0):
        return Tuple(frac, -1074)
    return Tuple(frac | (UInt64(1) << UInt64(52)), Int(biased) - 1075)


def _decompose_f32(x: Float64) -> Tuple[UInt64, Int]:
    """(m, e2) with |Float32(x)| == m * 2^e2 (m == 0 for zero)."""
    var b = UInt64(f32_bits(Float32(x)))
    var biased = (b >> UInt64(23)) & UInt64(0xFF)
    var frac = b & UInt64(0x7FFFFF)
    if biased == UInt64(0):
        return Tuple(frac, -149)
    return Tuple(frac | (UInt64(1) << UInt64(23)), Int(biased) - 150)


def format_float_g_shortest(x: Float64, bits: Int) -> String:
    """Go `strconv.FormatFloat(x, 'g', -1, bits)`.

    Shortest round-trip digits: for each digit count the candidate is
    the round-half-even of the exact decimal; the first candidate inside
    the rounding interval wins (boundaries inclusive iff the significand
    is even) — shortest, then closest, ties to even, like Go's Ryu.
    """
    var cls = _float_class(x)
    if cls == 2:
        if _is_neg(x):
            return "-Inf"
        return "+Inf"
    if cls == 3:
        return "NaN"
    var neg = _is_neg(x)
    var m: UInt64
    var e2: Int
    var mant_bits: Int
    var max_digits: Int
    if bits == 32:
        var pair = _decompose_f32(x)
        m = pair[0]
        e2 = pair[1]
        mant_bits = 23
        max_digits = 9
    else:
        var pair = _decompose_f64(x)
        m = pair[0]
        e2 = pair[1]
        mant_bits = 52
        max_digits = 17
    if m == UInt64(0):
        return _format_g(String("0"), 1, neg)
    # rounding interval [L, U]: V +- half an ulp, with the lower bound
    # half as far at the bottom of a binade (the neighbour below is one
    # binade closer together there)
    var vm = m
    var ve = e2
    var lm: UInt64
    var le: Int
    # smallest-normal binary exponent: -149 (f32) / -1074 (f64)
    var min_normal_e2 = -(mant_bits + (127 if bits == 32 else 1023))
    if vm == (UInt64(1) << UInt64(mant_bits)) and e2 > min_normal_e2:
        # binade bottom (normal, above the smallest one): the neighbour
        # below sits in the previous binade and is only 2^(e2-1) away,
        # so the lower boundary is half as far as usual
        lm = UInt64(4) * vm - UInt64(1)
        le = e2 - 2
    else:
        lm = UInt64(2) * vm - UInt64(1)
        le = e2 - 1
    var um = UInt64(2) * vm + UInt64(1)
    var ue = e2 - 1
    var inclusive = vm % UInt64(2) == UInt64(0)
    var vpair = _exact_decimal(vm, ve)
    var lpair = _exact_decimal(lm, le)
    var upair = _exact_decimal(um, ue)
    var l_digits = lpair[0]
    var l_p = lpair[1]
    var u_digits = upair[0]
    var u_p = upair[1]
    var digits = vpair[0]
    var dpow = vpair[1]
    var ell = 1
    while ell <= max_digits:
        var rp = _round_sig(digits, ell, dpow)
        var cd = rp[0]
        var cp = rp[1]
        var cu = _cmp_decimal(cd, cp, u_digits, u_p)
        var cl = _cmp_decimal(cd, cp, l_digits, l_p)
        var ok_u = cu < 0 or (cu == 0 and inclusive)
        var ok_l = cl > 0 or (cl == 0 and inclusive)
        if ok_u and ok_l:
            # value = 0.cd * 10^dp with dp = len(cd) + cp
            return _format_g(cd, cd.byte_length() + cp, neg)
        ell += 1
    # unreachable for IEEE floats (max_digits always round-trips)
    var rp2 = _round_sig(digits, max_digits, dpow)
    return _format_g(rp2[0], rp2[0].byte_length() + rp2[1], neg)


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
    # first six fraction digits, most significant first; a position p is
    # a real digit iff pad + 1 <= p <= k (beyond the fraction string the
    # digits are zero)
    var six = List[UInt8](capacity=6)
    var p = 1
    while p <= 6:
        if p >= pad + 1 and p <= k:
            six.append(d[k - p])
        else:
            six.append(UInt8(0))
        p += 1
    # 7th digit and sticky tail (same reality rule)
    var d7 = 0
    if 7 >= pad + 1 and 7 <= k:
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
