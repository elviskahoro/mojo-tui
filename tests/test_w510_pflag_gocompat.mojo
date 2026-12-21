"""W5.10 tests — the shared gocompat module: Go stdlib behaviour pinned
by tests/goldens/pflag/gocompat/*.json (10-pflag §4.23; FLG-270..FLG-276
plus the FLG-185/FLG-186 hex/base64 backing and FLG-272 duration).

Every table row is compared byte for byte against the generated data in
tests/pflag_gocompat_data.mojo (regenerate with
`python3 tools/pflag/gen_golden_data.py gen`). Strings travel as hex so
invalid UTF-8 inputs are transported exactly.
"""

from std.collections import List
from std.memory import alloc, dealloc, Layout
from std.testing import TestSuite, assert_equal, assert_true

from tui.gocompat import (
    GoDuration,
    CSVReader,
    base64_std_decode,
    base64_std_encode,
    csv_read,
    csv_write_record,
    duration_string,
    f32_from_bits,
    f64_bits,
    f64_from_bits,
    format_float_f6,
    format_float_g_shortest,
    go_atoi,
    go_parse_bool,
    go_parse_float,
    go_parse_int,
    go_parse_uint,
    go_quote,
    go_quote_rune,
    go_time_format_rfc3339nano,
    go_time_is_zero,
    go_time_parse,
    hex_decode,
    hex_encode_upper,
    ip_is_v4,
    ip_string,
    mask_string,
    net_string,
    parse_cidr,
    parse_ip,
    parse_duration,
    parse_ipv4_mask,
)

from tests.pflag_gocompat_data import (
    b64_rows,
    csv_read_rows,
    csv_write_rows,
    duration_parse_rows,
    duration_string_rows,
    format_float_rows,
    hex_rows,
    net_cidr_rows,
    net_ip_rows,
    net_mask_rows,
    quote_rune_rows,
    quote_rows,
    strconv_rows,
    time_parse_rows,
)


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------


def _hexval(c: String) -> Int:
    var b = Int(c.unsafe_ptr()[unsafe_offset=0])
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 102:
        return b - 97 + 10
    if b >= 65 and b <= 70:
        return b - 65 + 10
    return -1


def _hx(h: String) raises -> String:
    """Decode a hex string into a String (byte-exact, no validation)."""
    var n = h.byte_length() // 2
    var a = alloc(Layout[UInt8](length=n))
    var p = a.unsafe_ptr()
    var i: Int = 0
    var ok = True
    while i < n:
        var hi = _hexval(String(h[byte = i * 2 : i * 2 + 1]))
        var lo = _hexval(String(h[byte = i * 2 + 1 : i * 2 + 2]))
        if hi < 0 or lo < 0:
            ok = False
            break
        p[unsafe_offset=i] = UInt8(hi * 16 + lo)
        i += 1
    var s = String(unsafe_from_utf8=Span[UInt8](unsafe_ptr=p, length=i))
    dealloc(a^)
    if not ok:
        raise Error("bad hex digit")
    return s


comptime _HEXL = "0123456789abcdef"


def _bytes_hex_lower(bs: List[UInt8]) -> String:
    var out = String()
    for i in range(len(bs)):
        var v = Int(bs[i])
        out += String(_HEXL[byte = (v >> 4) : (v >> 4) + 1]) + String(
            _HEXL[byte = (v & 0xF) : (v & 0xF) + 1]
        )
    return out


def _bits_hex64(x: Float64) -> String:
    var b = f64_bits(x)
    var out = "0x"
    var shift = 60
    while shift >= 0:
        var d = Int((b >> UInt64(shift)) & UInt64(0xF))
        out += String(_HEXL[byte = d : d + 1])
        shift -= 4
    return out


def _split(s: String, sep: Int) -> List[String]:
    var out = List[String]()
    var start: Int = 0
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == sep:
            out.append(String(s[byte=start:i]))
            start = i + 1
        i += 1
    out.append(String(s[byte=start:n]))
    return out^


def _join(parts: List[String]) -> String:
    var out = String()
    for i in range(len(parts)):
        if i > 0:
            out += "\x1f"
        out += parts[i]
    return out


# ---------------------------------------------------------------------------
# FLG-270: strconv.Quote / QuoteRune (500 + 269 rows)
# ---------------------------------------------------------------------------


def test_FLG_270_go_quote() raises:
    var rows = quote_rows()
    for r in rows:
        var got = go_quote(_hx(r[0]))
        assert_equal(got, _hx(r[1]))


def test_FLG_270_go_quote_rune() raises:
    var rows = quote_rune_rows()
    for r in rows:
        var rune = Int(r[0])
        assert_equal(go_quote_rune(rune), _hx(r[1]))


# ---------------------------------------------------------------------------
# FLG-271: ParseInt / ParseUint / Atoi / ParseBool / ParseFloat (300 rows)
# ---------------------------------------------------------------------------


def _check_int(
    got: Tuple[Int, String], value_hex: String, err_hex: String, label: String
) raises:
    var err = _hx(err_hex)
    if err == "":
        if got[1] != "":
            raise Error(label + ": unexpected error: " + got[1])
        assert_equal(String(got[0]), _hx(value_hex))
    else:
        assert_equal(got[1], err)
        assert_equal(String(got[0]), _hx(value_hex))


def test_FLG_271_parse_int_uint_atoi_bool() raises:
    var rows = strconv_rows()
    for r in rows:
        var s = _hx(r[0])
        # fields: 1..2 ParseInt_0_8, 3..4 _16, 5..6 _32, 7..8 _64,
        # 9..10 ParseInt_10_64, 11..12 ParseUint_0_8, 13..14 _16,
        # 15..16 _32, 17..18 _64, 19..20 Atoi, 21..22 ParseBool,
        # 23..24 ParseFloat_32, 25..26 ParseFloat_64
        _check_int(go_parse_int(s, 0, 8), r[1], r[2], "ParseInt_0_8")
        _check_int(go_parse_int(s, 0, 16), r[3], r[4], "ParseInt_0_16")
        _check_int(go_parse_int(s, 0, 32), r[5], r[6], "ParseInt_0_32")
        _check_int(go_parse_int(s, 0, 64), r[7], r[8], "ParseInt_0_64")
        _check_int(go_parse_int(s, 10, 64), r[9], r[10], "ParseInt_10_64")
        # uints: value is a UInt64 decimal
        var u8 = go_parse_uint(s, 0, 8)
        assert_equal(u8[1], _hx(r[12]))
        assert_equal(String(u8[0]), _hx(r[11]))
        var u16 = go_parse_uint(s, 0, 16)
        assert_equal(u16[1], _hx(r[14]))
        assert_equal(String(u16[0]), _hx(r[13]))
        var u32 = go_parse_uint(s, 0, 32)
        assert_equal(u32[1], _hx(r[16]))
        assert_equal(String(u32[0]), _hx(r[15]))
        var u64 = go_parse_uint(s, 0, 64)
        assert_equal(u64[1], _hx(r[18]))
        assert_equal(String(u64[0]), _hx(r[17]))
        var at = go_atoi(s)
        assert_equal(at[1], _hx(r[20]))
        assert_equal(String(at[0]), _hx(r[19]))
        var pb = go_parse_bool(s)
        assert_equal(pb[1], _hx(r[22]))
        assert_equal("true" if pb[0] else "false", _hx(r[21]))


def test_FLG_271_parse_float() raises:
    var rows = strconv_rows()
    for r in rows:
        var s = _hx(r[0])
        var f32 = go_parse_float(s, 32)
        assert_equal(f32[1], _hx(r[24]))
        var rendered32 = (
            format_float_g_shortest(f32[0], 32) + " bits=" + _bits_hex64(f32[0])
        )
        assert_equal(rendered32, _hx(r[23]))
        var f64 = go_parse_float(s, 64)
        assert_equal(f64[1], _hx(r[26]))
        var rendered64 = (
            format_float_g_shortest(f64[0], 64) + " bits=" + _bits_hex64(f64[0])
        )
        assert_equal(rendered64, _hx(r[25]))


# ---------------------------------------------------------------------------
# FLG-275: FormatFloat 'g' shortest and %f (300 rows)
# ---------------------------------------------------------------------------


def _dec_to_u64(s: String) raises -> UInt64:
    """Decimal text -> UInt64 (bits64 patterns reach 1<<63, past Int)."""
    var v: UInt64 = 0
    for i in range(s.byte_length()):
        var b = Int(s.unsafe_ptr()[unsafe_offset=i])
        if b < 48 or b > 57:
            raise Error("bad decimal in generated table")
        v = v * UInt64(10) + UInt64(b - 48)
    return v


def test_FLG_275_format_float() raises:
    var rows = format_float_rows()
    for r in rows:
        var b64 = _dec_to_u64(r[0])
        var x64 = f64_from_bits(b64)
        assert_equal(format_float_g_shortest(x64, 64), _hx(r[2]))
        assert_equal(format_float_f6(x64, 64), _hx(r[4]))
        var b32 = UInt32(_dec_to_u64(r[1]))
        var x32 = f32_from_bits(b32)
        assert_equal(format_float_g_shortest(Float64(x32), 32), _hx(r[3]))
        assert_equal(format_float_f6(Float64(x32), 32), _hx(r[5]))


# ---------------------------------------------------------------------------
# FLG-272: time.ParseDuration + Duration.String (52 + 18 rows)
# ---------------------------------------------------------------------------


def test_FLG_272_parse_duration() raises:
    var rows = duration_parse_rows()
    for r in rows:
        var pair = parse_duration(_hx(r[0]))
        var err = _hx(r[2])
        assert_equal(pair[1], err)
        assert_equal(String(pair[0].ns), r[1])
        if err == "":
            assert_equal(duration_string(pair[0]), _hx(r[3]))


def test_FLG_272_duration_string() raises:
    var rows = duration_string_rows()
    for r in rows:
        var ns = Int64(Int(r[0]))
        assert_equal(duration_string(GoDuration(ns)), _hx(r[1]))


# ---------------------------------------------------------------------------
# FLG-273: csv Reader + Writer (39 + 22 rows)
# ---------------------------------------------------------------------------


def test_FLG_273_csv_read() raises:
    var rows = csv_read_rows()
    for r in rows:
        var reader = CSVReader(_hx(r[0]))
        var first = csv_read(reader)
        var rec1 = _hx(r[1])
        if rec1 == "#":
            assert_equal(len(first[0]), 0)
        else:
            assert_equal(_join(first[0]), rec1)
        assert_equal(first[1], _hx(r[2]))
        if r[3] == "1":
            var second = csv_read(reader)
            var rec2 = _hx(r[4])
            if rec2 == "#":
                assert_equal(len(second[0]), 0)
            else:
                assert_equal(_join(second[0]), rec2)
            assert_equal(second[1], _hx(r[5]))


def test_FLG_273_csv_write() raises:
    var rows = csv_write_rows()
    for r in rows:
        var fields = _split(_hx(r[0]), 0x1F)
        assert_equal(csv_write_record(fields), _hx(r[1]))


# ---------------------------------------------------------------------------
# FLG-274: net.ParseIP / ParseCIDR / ParseIPv4Mask (31 + 20 + 12 rows)
# ---------------------------------------------------------------------------


def test_FLG_274_parse_ip() raises:
    var rows = net_ip_rows()
    for r in rows:
        var pair = parse_ip(_hx(r[0]))
        assert_equal("true" if pair[1] else "false", "true" if r[1] == "1" else "false")
        assert_equal(ip_string(pair[0]), _hx(r[3]))
        if pair[1]:
            assert_equal(
                "true" if ip_is_v4(pair[0]) else "false",
                "true" if r[2] == "1" else "false",
            )


def test_FLG_274_parse_cidr() raises:
    var rows = net_cidr_rows()
    for r in rows:
        var triple = parse_cidr(_hx(r[0]))
        var ok = r[5] == "1"
        assert_equal(triple[2] == "", ok)
        if ok:
            assert_equal(ip_string(triple[0]), _hx(r[1]))
            assert_equal(net_string(triple[1]), _hx(r[2]))
        else:
            assert_equal(triple[2], _hx(r[6]))


def test_FLG_274_parse_ipv4_mask() raises:
    var rows = net_mask_rows()
    for r in rows:
        var pair = parse_ipv4_mask(_hx(r[0]))
        assert_equal("true" if pair[1] else "false", "true" if r[1] == "1" else "false")
        assert_equal(mask_string(pair[0]), _hx(r[2]))


# ---------------------------------------------------------------------------
# FLG-185 / FLG-186: hex + base64 (11 + 14 rows)
# ---------------------------------------------------------------------------


def test_FLG_185_hex_decode() raises:
    var rows = hex_rows()
    for r in rows:
        var pair = hex_decode(_hx(r[0]))
        assert_equal(pair[1], _hx(r[2]))
        if pair[1] == "":
            assert_equal(hex_encode_upper(pair[0]), _hx(r[1]))


def test_FLG_186_base64() raises:
    var rows = b64_rows()
    for r in rows:
        var pair = base64_std_decode(_hx(r[0]))
        assert_equal(pair[1], _hx(r[3]))
        if pair[1] == "":
            assert_equal(_bytes_hex_lower(pair[0]), _hx(r[1]))
            assert_equal(base64_std_encode(pair[0]), _hx(r[2]))


# ---------------------------------------------------------------------------
# FLG-276: time.Parse + RFC3339Nano formatting (84 rows)
# ---------------------------------------------------------------------------


def test_FLG_276_time_parse() raises:
    var rows = time_parse_rows()
    for r in rows:
        var pair = go_time_parse(_hx(r[0]), _hx(r[1]))
        assert_equal(pair[1], _hx(r[2]))
        if pair[1] == "":
            assert_equal(go_time_format_rfc3339nano(pair[0]), _hx(r[3]))
            assert_equal(
                "true" if go_time_is_zero(pair[0]) else "false",
                "true" if r[4] == "1" else "false",
            )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
