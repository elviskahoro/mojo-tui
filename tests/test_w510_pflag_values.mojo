"""W5.10 tests — pflag value kinds: the gocompat-dependent scalars,
slices and maps, plus the typed getters (10-pflag §4.14-§4.20; goldens
under tests/goldens/pflag/values and errors/getters.json).

Every table row is compared byte for byte against the generated data in
tests/pflag_values_data.mojo (regenerate with
`python3 tools/pflag/gen_golden_data.py gen`). Strings travel as hex so
invalid UTF-8 inputs are transported exactly. The `func`/`boolfunc`
tables stay excluded: their values are callback-only, and storable
callables do not exist on Mojo 1.2 (docs/decisions/w5-8-pflag-flagset.md
adaptation #1; see docs/decisions/w5-10-pflag-values.md).

Requirement coverage (test name -> IDs):

- test_FLG_170_bool .. test_FLG_190_time: per-kind defaults/usage/DefValue
  (FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 rows live in every defaults table),
  fresh + sequential Set semantics, and slice append/replace/get_slice
  (FLG-161/FLG-200/FLG-212/FLG-231) where the kind is a slice.
- test_FLG_178_atomic_invalid_set: a failed Set leaves value and
  changed-state untouched (asserted by every error row above; this test
  pins it explicitly).
- test_FLG_230_233_235_192_typed_getters: the errors/getters.json ops.
"""

from std.collections import List
from std.memory import alloc, dealloc, Layout
from std.testing import TestSuite, assert_equal, assert_true

from tui.binding import Binding
from tui.gocompat import GoDuration
from tui.pflag.flagset import ErrorHandling, FlagSet
from tui.pflag.values import (
    FlagValue,
    Kind,
    KBool,
    KCount,
    KString,
    KInt,
    KInt8,
    KInt16,
    KInt32,
    KInt64,
    KUint,
    KUint8,
    KUint16,
    KUint32,
    KUint64,
    KFloat32,
    KFloat64,
    KDuration,
    KIP,
    KIPMask,
    KIPNet,
    KBytesHex,
    KBytesBase64,
    KTime,
    KBoolSlice,
    KIntSlice,
    KInt32Slice,
    KInt64Slice,
    KUintSlice,
    KFloat32Slice,
    KFloat64Slice,
    KDurationSlice,
    KIPSlice,
    KIPNetSlice,
    KStringSlice,
    KStringArray,
    KStringToString,
    KStringToInt,
    KStringToInt64,
    fv_append,
    fv_get_slice,
    fv_is_bool_flag,
    fv_replace,
    fv_set,
    fv_string,
)

from tests.pflag_values_data import (
    bool_defaults,
    bool_fresh_sets,
    bool_sequential_sets,
    bool_table_default,
    count_defaults,
    count_fresh_sets,
    count_sequential_sets,
    count_table_default,
    string_defaults,
    string_fresh_sets,
    string_sequential_sets,
    string_table_default,
    int_defaults,
    int_fresh_sets,
    int_sequential_sets,
    int_table_default,
    int8_defaults,
    int8_fresh_sets,
    int8_sequential_sets,
    int8_table_default,
    int16_defaults,
    int16_fresh_sets,
    int16_sequential_sets,
    int16_table_default,
    int32_defaults,
    int32_fresh_sets,
    int32_sequential_sets,
    int32_table_default,
    int64_defaults,
    int64_fresh_sets,
    int64_sequential_sets,
    int64_table_default,
    uint_defaults,
    uint_fresh_sets,
    uint_sequential_sets,
    uint_table_default,
    uint8_defaults,
    uint8_fresh_sets,
    uint8_sequential_sets,
    uint8_table_default,
    uint16_defaults,
    uint16_fresh_sets,
    uint16_sequential_sets,
    uint16_table_default,
    uint32_defaults,
    uint32_fresh_sets,
    uint32_sequential_sets,
    uint32_table_default,
    uint64_defaults,
    uint64_fresh_sets,
    uint64_sequential_sets,
    uint64_table_default,
    float32_defaults,
    float32_fresh_sets,
    float32_sequential_sets,
    float32_table_default,
    float64_defaults,
    float64_fresh_sets,
    float64_sequential_sets,
    float64_table_default,
    duration_defaults,
    duration_fresh_sets,
    duration_sequential_sets,
    duration_table_default,
    ip_defaults,
    ip_fresh_sets,
    ip_sequential_sets,
    ip_table_default,
    ipMask_defaults,
    ipMask_fresh_sets,
    ipMask_sequential_sets,
    ipMask_table_default,
    ipNet_defaults,
    ipNet_fresh_sets,
    ipNet_sequential_sets,
    ipNet_table_default,
    bytesHex_defaults,
    bytesHex_fresh_sets,
    bytesHex_sequential_sets,
    bytesHex_table_default,
    bytesBase64_defaults,
    bytesBase64_fresh_sets,
    bytesBase64_sequential_sets,
    bytesBase64_table_default,
    time_defaults,
    time_fresh_sets,
    time_sequential_sets,
    time_table_default,
    boolSlice_defaults,
    boolSlice_fresh_sets,
    boolSlice_sequential_sets,
    boolSlice_table_default,
    boolSlice_slice_ops,
    intSlice_defaults,
    intSlice_fresh_sets,
    intSlice_sequential_sets,
    intSlice_table_default,
    intSlice_slice_ops,
    int32Slice_defaults,
    int32Slice_fresh_sets,
    int32Slice_sequential_sets,
    int32Slice_table_default,
    int32Slice_slice_ops,
    int64Slice_defaults,
    int64Slice_fresh_sets,
    int64Slice_sequential_sets,
    int64Slice_table_default,
    int64Slice_slice_ops,
    uintSlice_defaults,
    uintSlice_fresh_sets,
    uintSlice_sequential_sets,
    uintSlice_table_default,
    uintSlice_slice_ops,
    float32Slice_defaults,
    float32Slice_fresh_sets,
    float32Slice_sequential_sets,
    float32Slice_table_default,
    float32Slice_slice_ops,
    float64Slice_defaults,
    float64Slice_fresh_sets,
    float64Slice_sequential_sets,
    float64Slice_table_default,
    float64Slice_slice_ops,
    durationSlice_defaults,
    durationSlice_fresh_sets,
    durationSlice_sequential_sets,
    durationSlice_table_default,
    durationSlice_slice_ops,
    ipSlice_defaults,
    ipSlice_fresh_sets,
    ipSlice_sequential_sets,
    ipSlice_table_default,
    ipSlice_slice_ops,
    ipNetSlice_defaults,
    ipNetSlice_fresh_sets,
    ipNetSlice_sequential_sets,
    ipNetSlice_table_default,
    ipNetSlice_slice_ops,
    stringSlice_defaults,
    stringSlice_fresh_sets,
    stringSlice_sequential_sets,
    stringSlice_table_default,
    stringSlice_slice_ops,
    stringArray_defaults,
    stringArray_fresh_sets,
    stringArray_sequential_sets,
    stringArray_table_default,
    stringToString_defaults,
    stringToString_fresh_sets,
    stringToString_sequential_sets,
    stringToString_table_default,
    stringToInt_defaults,
    stringToInt_fresh_sets,
    stringToInt_sequential_sets,
    stringToInt_table_default,
    stringToInt64_defaults,
    stringToInt64_fresh_sets,
    stringToInt64_sequential_sets,
    stringToInt64_table_default,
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


def _split(s: String, sep: Int) -> List[String]:
    var out = List[String]()
    var start: Int = 0
    var n = s.byte_length()
    var i: Int = 0
    while i < n:
        if Int(s.unsafe_ptr()[unsafe_offset=i]) == sep:
            var t = String(s[byte=start:i])
            out.append(t^)
            start = i + 1
        i += 1
    var last = String(s[byte=start:n])
    out.append(last^)
    return out^


def _join_us(parts: List[String]) -> String:
    var out = String()
    for i in range(len(parts)):
        if i > 0:
            out += "\x1f"
        out += parts[i]
    return out


def fresh(name: String) raises -> FlagSet:
    return FlagSet(name, ErrorHandling.CONTINUE_ON_ERROR)


def _parse_default[K: Kind](text: String) raises -> K.Native:
    """Apply a default text to a fresh value, exactly the way the golden
    generator built Go's defaults (Set on a temporary value)."""
    var cell = Binding[K.Native](K.zero())
    var value = K.make_value(cell.copy())
    fv_set(value, text)
    return cell.get()


def _define_flag[
    K: Kind
](mut fs: FlagSet, has_default: Bool, default_hex: String) raises:
    # An empty default text means "no default" in the golden generator
    # (`.def("")` clears it), so it maps to the native zero here too.
    var default_value: K.Native = K.zero()
    if has_default and default_hex != "":
        default_value = _parse_default[K](_hx(default_hex))
    _ = fs.add[K]("flag", default_value^, "usage text", "")
    if String(K.TYPE_NAME) == "count":
        var maybe = fs.lookup("flag")
        var fr = maybe[]
        fr[].no_opt_def_val = "+1"


def _check_getter[K: Kind](value: FlagValue, want_hex: String) raises:
    """Compare the typed getter result with a golden `getter` field
    ("#E:<message>" marks a getter error, e.g. the nil ipMask)."""
    var want = _hx(want_hex)
    if want.byte_length() >= 2 and String(want[byte=0:2]) == "#E":
        var caught = False
        var msg = ""
        try:
            _ = K.render(K.current(value))
        except e:
            caught = True
            msg = String(e)
        assert_true(caught)
        assert_equal(msg, String(want[byte = 3 : want.byte_length()]))
        return
    assert_equal(K.render(K.current(value)), want)


def _apply(value: FlagValue, text: String) raises -> String:
    """One Set call; returns the error text ("" on success)."""
    try:
        fv_set(value, text)
    except e:
        return String(e)
    return ""


def _run_defaults[K: Kind](rows: List[List[String]]) raises:
    """defaults rows: (has_default, default, def_value, no_opt_def_val,
    usage_line, is_bool_flag, getter)."""
    for r in rows:
        var fs = fresh("t")
        _define_flag[K](fs, r[0] == "1", r[1])
        var maybe = fs.lookup("flag")
        var fr = maybe[]
        assert_equal(fr[].def_value, _hx(r[2]))
        assert_equal(fr[].no_opt_def_val, _hx(r[3]))
        assert_equal(fs.flag_usages(), _hx(r[4]))
        assert_equal(
            "true" if fv_is_bool_flag(fr[].value) else "false",
            "true" if r[5] == "1" else "false",
        )
        _check_getter[K](fr[].value, r[6])


def _run_fresh[K: Kind](rows: List[List[String]]) raises:
    """fresh_value_set rows: (input, err, value, getter) on a zero-default
    value."""
    for r in rows:
        var cell = Binding[K.Native](K.zero())
        var value = K.make_value(cell.copy())
        assert_equal(_apply(value, _hx(r[0])), _hx(r[1]))
        assert_equal(fv_string(value), _hx(r[2]))
        _check_getter[K](value, r[3])


def _run_seq[K: Kind](rows: List[List[String]], default_hex: String) raises:
    """sequential_value_set rows on one value carrying the table default
    (FLG-200/FLG-221: first Set replaces, later Sets append/merge)."""
    # the table default goes through the constructor path (the cell is
    # pre-loaded), NOT through Set — a Set would consume the FLG-200
    # first-set state and turn the first row into an append
    var cell = Binding[K.Native](K.zero())
    if default_hex != "":
        cell = Binding[K.Native](_parse_default[K](_hx(default_hex)))
    var value = K.make_value(cell.copy())
    for r in rows:
        assert_equal(_apply(value, _hx(r[0])), _hx(r[1]))
        assert_equal(fv_string(value), _hx(r[2]))
        _check_getter[K](value, r[3])


def _run_ops[K: Kind](rows: List[List[String]], default_hex: String) raises:
    """slice_ops rows: (op, arg, err, value, get_slice, getter). The "#"
    get_slice field marks the empty list; a replace arg is the
    U+001F-joined element list (empty field = empty list)."""
    var cell = Binding[K.Native](K.zero())
    if default_hex != "":
        cell = Binding[K.Native](_parse_default[K](_hx(default_hex)))
    var value = K.make_value(cell.copy())
    for r in rows:
        var op = _hx(r[0])
        var arg = _hx(r[1])
        var err_text = ""
        if op == "initial":
            pass
        elif op == "append":
            err_text = _apply_op_append(value, arg)
        elif op == "replace":
            err_text = _apply_op_replace(value, arg)
        elif op == "set":
            err_text = _apply(value, arg)
        assert_equal(err_text, _hx(r[2]))
        assert_equal(fv_string(value), _hx(r[3]))
        var want_gs = _hx(r[4])
        var gs = fv_get_slice(value)
        if want_gs == "#":
            assert_equal(len(gs), 0)
        else:
            assert_equal(_join_us(gs), want_gs)
        _check_getter[K](value, r[5])


def _apply_op_append(value: FlagValue, arg: String) raises -> String:
    try:
        fv_append(value, arg)
    except e:
        return String(e)
    return ""


def _apply_op_replace(value: FlagValue, arg: String) raises -> String:
    var items = List[String]()
    if arg != "":
        for piece in _split(arg, 0x1F):
            items.append(piece)
    try:
        fv_replace(value, items)
    except e:
        return String(e)
    return ""


def test_FLG_170_bool_values() raises:
    """Bool: FLG-170 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KBool](bool_defaults())
    _run_fresh[KBool](bool_fresh_sets())
    _run_seq[KBool](bool_sequential_sets(), bool_table_default()[0][0])


def test_FLG_176_count_values() raises:
    """Count: FLG-176 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KCount](count_defaults())
    _run_fresh[KCount](count_fresh_sets())
    _run_seq[KCount](count_sequential_sets(), count_table_default()[0][0])


def test_FLG_175_string_values() raises:
    """String: FLG-175 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KString](string_defaults())
    _run_fresh[KString](string_fresh_sets())
    _run_seq[KString](string_sequential_sets(), string_table_default()[0][0])


def test_FLG_171_int_values() raises:
    """Int: FLG-171 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows)."""
    _run_defaults[KInt](int_defaults())
    _run_fresh[KInt](int_fresh_sets())
    _run_seq[KInt](int_sequential_sets(), int_table_default()[0][0])


def test_FLG_172_int8_values() raises:
    """Int8: FLG-172 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KInt8](int8_defaults())
    _run_fresh[KInt8](int8_fresh_sets())
    _run_seq[KInt8](int8_sequential_sets(), int8_table_default()[0][0])


def test_FLG_172_int16_values() raises:
    """Int16: FLG-172 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KInt16](int16_defaults())
    _run_fresh[KInt16](int16_fresh_sets())
    _run_seq[KInt16](int16_sequential_sets(), int16_table_default()[0][0])


def test_FLG_172_int32_values() raises:
    """Int32: FLG-172 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KInt32](int32_defaults())
    _run_fresh[KInt32](int32_fresh_sets())
    _run_seq[KInt32](int32_sequential_sets(), int32_table_default()[0][0])


def test_FLG_172_int64_values() raises:
    """Int64: FLG-172 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KInt64](int64_defaults())
    _run_fresh[KInt64](int64_fresh_sets())
    _run_seq[KInt64](int64_sequential_sets(), int64_table_default()[0][0])


def test_FLG_173_uint_values() raises:
    """Uint: FLG-173 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KUint](uint_defaults())
    _run_fresh[KUint](uint_fresh_sets())
    _run_seq[KUint](uint_sequential_sets(), uint_table_default()[0][0])


def test_FLG_173_uint8_values() raises:
    """Uint8: FLG-173 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KUint8](uint8_defaults())
    _run_fresh[KUint8](uint8_fresh_sets())
    _run_seq[KUint8](uint8_sequential_sets(), uint8_table_default()[0][0])


def test_FLG_173_uint16_values() raises:
    """Uint16: FLG-173 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KUint16](uint16_defaults())
    _run_fresh[KUint16](uint16_fresh_sets())
    _run_seq[KUint16](uint16_sequential_sets(), uint16_table_default()[0][0])


def test_FLG_173_uint32_values() raises:
    """Uint32: FLG-173 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KUint32](uint32_defaults())
    _run_fresh[KUint32](uint32_fresh_sets())
    _run_seq[KUint32](uint32_sequential_sets(), uint32_table_default()[0][0])


def test_FLG_173_uint64_values() raises:
    """Uint64: FLG-173 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KUint64](uint64_defaults())
    _run_fresh[KUint64](uint64_fresh_sets())
    _run_seq[KUint64](uint64_sequential_sets(), uint64_table_default()[0][0])


def test_FLG_174_float32_values() raises:
    """Float32: FLG-174 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KFloat32](float32_defaults())
    _run_fresh[KFloat32](float32_fresh_sets())
    _run_seq[KFloat32](float32_sequential_sets(), float32_table_default()[0][0])


def test_FLG_174_float64_values() raises:
    """Float64: FLG-174 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KFloat64](float64_defaults())
    _run_fresh[KFloat64](float64_fresh_sets())
    _run_seq[KFloat64](float64_sequential_sets(), float64_table_default()[0][0])


def test_FLG_177_duration_values() raises:
    """Duration: FLG-177 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KDuration](duration_defaults())
    _run_fresh[KDuration](duration_fresh_sets())
    _run_seq[KDuration](duration_sequential_sets(), duration_table_default()[0][0])


def test_FLG_180_ip_values() raises:
    """Ip: FLG-180/FLG-181 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KIP](ip_defaults())
    _run_fresh[KIP](ip_fresh_sets())
    _run_seq[KIP](ip_sequential_sets(), ip_table_default()[0][0])


def test_FLG_182_ipMask_values() raises:
    """IpMask: FLG-182 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KIPMask](ipMask_defaults())
    _run_fresh[KIPMask](ipMask_fresh_sets())
    _run_seq[KIPMask](ipMask_sequential_sets(), ipMask_table_default()[0][0])


def test_FLG_183_ipNet_values() raises:
    """IpNet: FLG-183 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KIPNet](ipNet_defaults())
    _run_fresh[KIPNet](ipNet_fresh_sets())
    _run_seq[KIPNet](ipNet_sequential_sets(), ipNet_table_default()[0][0])


def test_FLG_185_bytesHex_values() raises:
    """BytesHex: FLG-185 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KBytesHex](bytesHex_defaults())
    _run_fresh[KBytesHex](bytesHex_fresh_sets())
    _run_seq[KBytesHex](bytesHex_sequential_sets(), bytesHex_table_default()[0][0])


def test_FLG_186_bytesBase64_values() raises:
    """BytesBase64: FLG-186 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KBytesBase64](bytesBase64_defaults())
    _run_fresh[KBytesBase64](bytesBase64_fresh_sets())
    _run_seq[KBytesBase64](
        bytesBase64_sequential_sets(), bytesBase64_table_default()[0][0]
    )


def test_FLG_190_time_values() raises:
    """Time: FLG-190/FLG-191 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KTime](time_defaults())
    _run_fresh[KTime](time_fresh_sets())
    _run_seq[KTime](time_sequential_sets(), time_table_default()[0][0])


def test_FLG_209_boolSlice_values() raises:
    """BoolSlice: FLG-209/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KBoolSlice](boolSlice_defaults())
    _run_fresh[KBoolSlice](boolSlice_fresh_sets())
    _run_seq[KBoolSlice](boolSlice_sequential_sets(), boolSlice_table_default()[0][0])
    _run_ops[KBoolSlice](boolSlice_slice_ops(), boolSlice_table_default()[0][0])


def test_FLG_204_intSlice_values() raises:
    """IntSlice: FLG-204/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KIntSlice](intSlice_defaults())
    _run_fresh[KIntSlice](intSlice_fresh_sets())
    _run_seq[KIntSlice](intSlice_sequential_sets(), intSlice_table_default()[0][0])
    _run_ops[KIntSlice](intSlice_slice_ops(), intSlice_table_default()[0][0])


def test_FLG_205_int32Slice_values() raises:
    """Int32Slice: FLG-205/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KInt32Slice](int32Slice_defaults())
    _run_fresh[KInt32Slice](int32Slice_fresh_sets())
    _run_seq[KInt32Slice](
        int32Slice_sequential_sets(), int32Slice_table_default()[0][0]
    )
    _run_ops[KInt32Slice](int32Slice_slice_ops(), int32Slice_table_default()[0][0])


def test_FLG_205_int64Slice_values() raises:
    """Int64Slice: FLG-205/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KInt64Slice](int64Slice_defaults())
    _run_fresh[KInt64Slice](int64Slice_fresh_sets())
    _run_seq[KInt64Slice](
        int64Slice_sequential_sets(), int64Slice_table_default()[0][0]
    )
    _run_ops[KInt64Slice](int64Slice_slice_ops(), int64Slice_table_default()[0][0])


def test_FLG_206_uintSlice_values() raises:
    """UintSlice: FLG-206/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KUintSlice](uintSlice_defaults())
    _run_fresh[KUintSlice](uintSlice_fresh_sets())
    _run_seq[KUintSlice](uintSlice_sequential_sets(), uintSlice_table_default()[0][0])
    _run_ops[KUintSlice](uintSlice_slice_ops(), uintSlice_table_default()[0][0])


def test_FLG_207_float32Slice_values() raises:
    """Float32Slice: FLG-207/FLG-232/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KFloat32Slice](float32Slice_defaults())
    _run_fresh[KFloat32Slice](float32Slice_fresh_sets())
    _run_seq[KFloat32Slice](
        float32Slice_sequential_sets(), float32Slice_table_default()[0][0]
    )
    _run_ops[KFloat32Slice](
        float32Slice_slice_ops(), float32Slice_table_default()[0][0]
    )


def test_FLG_207_float64Slice_values() raises:
    """Float64Slice: FLG-207/FLG-232/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KFloat64Slice](float64Slice_defaults())
    _run_fresh[KFloat64Slice](float64Slice_fresh_sets())
    _run_seq[KFloat64Slice](
        float64Slice_sequential_sets(), float64Slice_table_default()[0][0]
    )
    _run_ops[KFloat64Slice](
        float64Slice_slice_ops(), float64Slice_table_default()[0][0]
    )


def test_FLG_208_durationSlice_values() raises:
    """DurationSlice: FLG-208/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KDurationSlice](durationSlice_defaults())
    _run_fresh[KDurationSlice](durationSlice_fresh_sets())
    _run_seq[KDurationSlice](
        durationSlice_sequential_sets(), durationSlice_table_default()[0][0]
    )
    _run_ops[KDurationSlice](
        durationSlice_slice_ops(), durationSlice_table_default()[0][0]
    )


def test_FLG_210_ipSlice_values() raises:
    """IpSlice: FLG-210/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KIPSlice](ipSlice_defaults())
    _run_fresh[KIPSlice](ipSlice_fresh_sets())
    _run_seq[KIPSlice](ipSlice_sequential_sets(), ipSlice_table_default()[0][0])
    _run_ops[KIPSlice](ipSlice_slice_ops(), ipSlice_table_default()[0][0])


def test_FLG_211_ipNetSlice_values() raises:
    """IpNetSlice: FLG-211/FLG-161/FLG-212 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KIPNetSlice](ipNetSlice_defaults())
    _run_fresh[KIPNetSlice](ipNetSlice_fresh_sets())
    _run_seq[KIPNetSlice](
        ipNetSlice_sequential_sets(), ipNetSlice_table_default()[0][0]
    )
    _run_ops[KIPNetSlice](ipNetSlice_slice_ops(), ipNetSlice_table_default()[0][0])


def test_FLG_201_stringSlice_values() raises:
    """StringSlice: FLG-201/FLG-202/FLG-213/FLG-161/FLG-212/FLG-231 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KStringSlice](stringSlice_defaults())
    _run_fresh[KStringSlice](stringSlice_fresh_sets())
    _run_seq[KStringSlice](
        stringSlice_sequential_sets(), stringSlice_table_default()[0][0]
    )
    _run_ops[KStringSlice](stringSlice_slice_ops(), stringSlice_table_default()[0][0])


def test_FLG_203_stringArray_values() raises:
    """StringArray: FLG-203/FLG-202/FLG-161/FLG-212/FLG-231 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KStringArray](stringArray_defaults())
    _run_fresh[KStringArray](stringArray_fresh_sets())
    _run_seq[KStringArray](
        stringArray_sequential_sets(), stringArray_table_default()[0][0]
    )


def test_FLG_220_stringToString_values() raises:
    """StringToString: FLG-220/FLG-221/FLG-222/FLG-223/FLG-227 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KStringToString](stringToString_defaults())
    _run_fresh[KStringToString](stringToString_fresh_sets())
    _run_seq[KStringToString](
        stringToString_sequential_sets(), stringToString_table_default()[0][0]
    )


def test_FLG_224_stringToInt_values() raises:
    """StringToInt: FLG-224/FLG-225/FLG-226 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KStringToInt](stringToInt_defaults())
    _run_fresh[KStringToInt](stringToInt_fresh_sets())
    _run_seq[KStringToInt](
        stringToInt_sequential_sets(), stringToInt_table_default()[0][0]
    )


def test_FLG_224_stringToInt64_values() raises:
    """StringToInt64: FLG-224/FLG-225/FLG-226 (plus the FLG-020/FLG-160/FLG-241/FLG-247/FLG-248 defaults rows).
    """
    _run_defaults[KStringToInt64](stringToInt64_defaults())
    _run_fresh[KStringToInt64](stringToInt64_fresh_sets())
    _run_seq[KStringToInt64](
        stringToInt64_sequential_sets(), stringToInt64_table_default()[0][0]
    )


def test_FLG_178_atomic_invalid_set() raises:
    """A failed Set leaves the stored value and the FLG-200 first-set
    state alone: failures never consume the replace-once state, so the
    first *successful* Set after them still replaces the default."""
    var cell = Binding[List[String]](List[String]())
    var value = KStringSlice.make_value(cell.copy())
    # failing sets while the state is still "never set"
    assert_true(_apply(value, 'a"b') != "")
    assert_equal(fv_string(value), "[]")
    assert_true(_apply(value, '"unterminated') != "")
    assert_equal(fv_string(value), "[]")
    # the state was not consumed by the failures: this Set replaces
    assert_equal(_apply(value, "a,b"), "")
    assert_equal(fv_string(value), "[a,b]")
    # from here on Sets append, and failures still change nothing
    assert_true(_apply(value, '"a"b') != "")
    assert_equal(fv_string(value), "[a,b]")
    assert_equal(_apply(value, "x"), "")
    assert_equal(fv_string(value), "[a,b,x]")


@fieldwise_init
struct GetterOp(Copyable, Movable):
    var op: String
    var target: String
    var message: String


def getter_ops() -> List[GetterOp]:
    var out = List[GetterOp]()
    out.append(GetterOp("get_bool", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp("get_bool", "dur", "trying to get bool value of flag of type duration")
    )
    out.append(GetterOp("get_int", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp("get_int", "dur", "trying to get int value of flag of type duration")
    )
    out.append(GetterOp("get_int8", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp("get_int8", "dur", "trying to get int8 value of flag of type duration")
    )
    out.append(GetterOp("get_int16", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_int16", "dur", "trying to get int16 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_int32", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_int32", "dur", "trying to get int32 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_int64", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_int64", "dur", "trying to get int64 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_uint", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp("get_uint", "dur", "trying to get uint value of flag of type duration")
    )
    out.append(GetterOp("get_uint8", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_uint8", "dur", "trying to get uint8 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_uint16", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_uint16", "dur", "trying to get uint16 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_uint32", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_uint32", "dur", "trying to get uint32 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_uint64", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_uint64", "dur", "trying to get uint64 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_float32", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_float32", "dur", "trying to get float32 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_float64", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_float64", "dur", "trying to get float64 value of flag of type duration"
        )
    )
    out.append(GetterOp("get_string", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_string", "dur", "trying to get string value of flag of type duration"
        )
    )
    out.append(GetterOp("get_count", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_count", "dur", "trying to get count value of flag of type duration"
        )
    )
    out.append(GetterOp("get_duration", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_duration", "num", "trying to get duration value of flag of type int"
        )
    )
    out.append(GetterOp("get_ip", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp("get_ip", "dur", "trying to get ip value of flag of type duration")
    )
    out.append(GetterOp("get_ipMask", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_ipMask", "dur", "trying to get ipMask value of flag of type duration"
        )
    )
    out.append(GetterOp("get_ipNet", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_ipNet", "dur", "trying to get ipNet value of flag of type duration"
        )
    )
    out.append(GetterOp("get_bytesHex", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_bytesHex",
            "dur",
            "trying to get bytesHex value of flag of type duration",
        )
    )
    out.append(GetterOp("get_bytesBase64", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_bytesBase64",
            "dur",
            "trying to get bytesBase64 value of flag of type duration",
        )
    )
    out.append(
        GetterOp("get_time", "missing", "flag accessed but not defined: missing")
    )
    out.append(
        GetterOp("get_time", "dur", "trying to get time value of flag of type duration")
    )
    out.append(GetterOp("get_boolSlice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_boolSlice",
            "dur",
            "trying to get boolSlice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_intSlice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_intSlice",
            "dur",
            "trying to get intSlice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_int32Slice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_int32Slice",
            "dur",
            "trying to get int32Slice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_int64Slice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_int64Slice",
            "dur",
            "trying to get int64Slice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_uintSlice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_uintSlice",
            "dur",
            "trying to get uintSlice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_float32Slice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_float32Slice",
            "dur",
            "trying to get float32Slice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_float64Slice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_float64Slice",
            "dur",
            "trying to get float64Slice value of flag of type duration",
        )
    )
    out.append(
        GetterOp("get_durationSlice", "missing", 'flag "missing" does not exist')
    )
    out.append(
        GetterOp(
            "get_durationSlice",
            "dur",
            "trying to get durationSlice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_ipSlice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_ipSlice", "dur", "trying to get ipSlice value of flag of type duration"
        )
    )
    out.append(GetterOp("get_ipNetSlice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_ipNetSlice",
            "dur",
            "trying to get ipNetSlice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_stringSlice", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_stringSlice",
            "dur",
            "trying to get stringSlice value of flag of type duration",
        )
    )
    out.append(GetterOp("get_stringArray", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_stringArray",
            "dur",
            "trying to get stringArray value of flag of type duration",
        )
    )
    out.append(
        GetterOp("get_stringToString", "missing", 'flag "missing" does not exist')
    )
    out.append(
        GetterOp(
            "get_stringToString",
            "dur",
            "trying to get stringToString value of flag of type duration",
        )
    )
    out.append(GetterOp("get_stringToInt", "missing", 'flag "missing" does not exist'))
    out.append(
        GetterOp(
            "get_stringToInt",
            "dur",
            "trying to get stringToInt value of flag of type duration",
        )
    )
    out.append(
        GetterOp("get_stringToInt64", "missing", 'flag "missing" does not exist')
    )
    out.append(
        GetterOp(
            "get_stringToInt64",
            "dur",
            "trying to get stringToInt64 value of flag of type duration",
        )
    )
    out.append(
        GetterOp("get_int", "cnt", "trying to get int value of flag of type count")
    )
    return out^


def _check_getter_op(mut fs: FlagSet, op: GetterOp) raises:
    var caught = False
    var msg = ""
    try:
        if op.op == "get_bool":
            _ = fs.get_bool(op.target)
        elif op.op == "get_int":
            _ = fs.get_int(op.target)
        elif op.op == "get_int8":
            _ = fs.get_int8(op.target)
        elif op.op == "get_int16":
            _ = fs.get_int16(op.target)
        elif op.op == "get_int32":
            _ = fs.get_int32(op.target)
        elif op.op == "get_int64":
            _ = fs.get_int64(op.target)
        elif op.op == "get_uint":
            _ = fs.get_uint(op.target)
        elif op.op == "get_uint8":
            _ = fs.get_uint8(op.target)
        elif op.op == "get_uint16":
            _ = fs.get_uint16(op.target)
        elif op.op == "get_uint32":
            _ = fs.get_uint32(op.target)
        elif op.op == "get_uint64":
            _ = fs.get_uint64(op.target)
        elif op.op == "get_float32":
            _ = fs.get_float32(op.target)
        elif op.op == "get_float64":
            _ = fs.get_float64(op.target)
        elif op.op == "get_string":
            _ = fs.get_string(op.target)
        elif op.op == "get_count":
            _ = fs.get_count(op.target)
        elif op.op == "get_duration":
            _ = fs.get_duration(op.target)
        elif op.op == "get_ip":
            _ = fs.get_ip(op.target)
        elif op.op == "get_ipMask":
            _ = fs.get_ipv4_mask(op.target)
        elif op.op == "get_ipNet":
            _ = fs.get_ip_net(op.target)
        elif op.op == "get_bytesHex":
            _ = fs.get_bytes_hex(op.target)
        elif op.op == "get_bytesBase64":
            _ = fs.get_bytes_base64(op.target)
        elif op.op == "get_time":
            _ = fs.get_time(op.target)
        elif op.op == "get_boolSlice":
            _ = fs.get_bool_slice(op.target)
        elif op.op == "get_intSlice":
            _ = fs.get_int_slice(op.target)
        elif op.op == "get_int32Slice":
            _ = fs.get_int32_slice(op.target)
        elif op.op == "get_int64Slice":
            _ = fs.get_int64_slice(op.target)
        elif op.op == "get_uintSlice":
            _ = fs.get_uint_slice(op.target)
        elif op.op == "get_float32Slice":
            _ = fs.get_float32_slice(op.target)
        elif op.op == "get_float64Slice":
            _ = fs.get_float64_slice(op.target)
        elif op.op == "get_durationSlice":
            _ = fs.get_duration_slice(op.target)
        elif op.op == "get_ipSlice":
            _ = fs.get_ip_slice(op.target)
        elif op.op == "get_ipNetSlice":
            _ = fs.get_ip_net_slice(op.target)
        elif op.op == "get_stringSlice":
            _ = fs.get_string_slice(op.target)
        elif op.op == "get_stringArray":
            _ = fs.get_string_array(op.target)
        elif op.op == "get_stringToString":
            _ = fs.get_string_to_string(op.target)
        elif op.op == "get_stringToInt":
            _ = fs.get_string_to_int(op.target)
        elif op.op == "get_stringToInt64":
            _ = fs.get_string_to_int64(op.target)
        else:
            raise Error("unknown getter op: " + op.op)
    except e:
        caught = True
        msg = String(e)
    assert_true(caught)
    assert_equal(msg, op.message)


def test_FLG_230_233_235_192_typed_getters() raises:
    """The errors/getters.json ops: every typed getter on a missing flag
    (FLG-230 `flag "x" does not exist`; FLG-192's time variant) and on a
    flag of another type (FLG-233 mismatch text; FLG-235 wrappers exist
    for every valued kind). The golden's `fn` func flag is omitted: func
    stays blocked on storable callables and has no getter anyway."""
    var fs = fresh("getters")
    _ = fs.count("cnt", "cnt usage")
    _ = fs.duration("dur", GoDuration(0), "dur usage")
    _ = fs.int("num", 0, "num usage")
    for op in getter_ops():
        _check_getter_op(fs, op)
    # final flags from the golden (func omitted)
    assert_equal(fv_string(fs.lookup("cnt")[][].value), "0")
    assert_equal(fs.lookup("cnt")[][].def_value, "0")
    assert_equal(fs.lookup("cnt")[][].no_opt_def_val, "+1")
    assert_equal(fv_string(fs.lookup("dur")[][].value), "0s")
    assert_equal(fv_string(fs.lookup("num")[][].value), "0")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
