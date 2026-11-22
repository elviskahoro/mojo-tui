"""W5.11 tests — pflag usage formatting (10-pflag §4.21) against the
committed usage goldens.

Golden sources ported through the generator (requirement IDs in test
names; data in tests/w511_usage_data.mojo, regenerate with
`python3 scripts/gen_w511_usage_cases.py`):

- usage/print_defaults.{w0,w80} (FLG-253 derived subset: the three
  custom-kind flags are unrepresentable, so the case runs with the 20
  representable flags and the golden filtered of exactly their lines,
  alignment unchanged — see docs/decisions/w5-11-pflag-usage.md)
- usage/print_usage*.w* (FLG-249, FLG-250, FLG-251)
- usage/wrapping.w* (FLG-246, FLG-249..FLG-252, FLG-254)
- usage/long_prefix.w* (FLG-250)
- usage/too_narrow_multiline.w* (FLG-250)
- usage/unbreakable_word.w* (FLG-251)
- usage/deprecated_in_docs.w0, hidden_flag_in_usage.w0,
  unhidden_deprecated_in_docs.w0 (FLG-242, FLG-247)
- usage/deprecated_shorthand_in_docs.w0 (FLG-243)
- usage/empty_collections.w0 (FLG-248, plus FLG-213/FLG-227 rows)
- usage/string_default_quoting.w0 (FLG-247)
- usage/sorted_order.w0 / unsorted_order.w0 (FLG-070/FLG-071 rendering)

Skipped by the generator (blocked kinds: func/boolfunc/custom/
custom_bool/tristate — W5.8 adaptation #1) and covered by the
hand-written tests below instead: usage/placeholders (FLG-240, FLG-241),
usage/noopt_suffixes (FLG-244, FLG-245), usage/zero_value_by_type and
zero_value_def_text (FLG-248), usage/custom_bool_omits_default
(FLG-163/FLG-245/FLG-248), usage/all_kinds_* (FLG-241/FLG-247/FLG-248).

FLG-261 (MUST NOT) needs no test: the Go-flag interop surface
(AddGoFlag/AddGoFlagSet/PFlagFromGoFlag/CopyToGoFlagSet/
ParseSkippedFlags/-test.* skipping/TextVar/GetText) simply does not
exist in tui.pflag — asserted by omission and recorded in
docs/decisions/w5-11-pflag-usage.md.
"""

from std.collections import Dict, List
from std.testing import TestSuite, assert_equal, assert_true

from tui.binding import Binding
from tui.gocompat import GoDuration, GoTime, IP, IPMask, IPNet
from tui.pflag import ErrorHandling, FlagRef, FlagSet, NormalizerKind
from tui.pflag.flagset import unquote_usage
from tui.pflag.values import FlagValue, BoolValue, fv_string

from w511_usage_data import UsageFlag, UsageCase, w511_usage_cases_for


# ---------------------------------------------------------------------------
# Runner helpers
# ---------------------------------------------------------------------------


def _hexval(b: Int) -> Int:
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 102:
        return b - 97 + 10
    if b >= 65 and b <= 70:
        return b - 65 + 10
    return -1


def _hx(h: String) raises -> String:
    """Decode a hex string into a String (byte-exact, no validation)."""
    if h.byte_length() % 2 != 0:
        raise Error("odd hex length")
    var bs = List[UInt8]()
    var i: Int = 0
    while i + 1 < h.byte_length():
        var hi = _hexval(Int(h.unsafe_ptr()[unsafe_offset=i]))
        var lo = _hexval(Int(h.unsafe_ptr()[unsafe_offset=i + 1]))
        if hi < 0 or lo < 0:
            raise Error("bad hex digit")
        bs.append(UInt8((hi << 4) | lo))
        i += 2
    return String(unsafe_from_utf8=Span[UInt8](bs))


def _parse_bool(text: String) -> Bool:
    if (
        text == "1"
        or text == "t"
        or text == "T"
        or text == "TRUE"
        or text == "true"
        or text == "True"
    ):
        return True
    return False


def _norm_kind(name: String) -> NormalizerKind:
    if name == "word_sep_dot":
        return NormalizerKind.WORD_SEP_DOT
    if name == "alias_old_valid":
        return NormalizerKind.ALIAS_OLD_VALID
    if name == "alias_dir_src":
        return NormalizerKind.ALIAS_DIR_SRC
    return NormalizerKind.IDENTITY


def _zero_ip() -> IP:
    return IP(0, SIMD[DType.uint8, 16]())


def _zero_mask() -> IPMask:
    return IPMask(0, SIMD[DType.uint8, 16]())


def _zero_time() -> GoTime:
    return GoTime(0, 1, 1, 0, 0, 0, 0, 0)


def _define_flag(mut fs: FlagSet, fl: UsageFlag, c_unhide: Bool) raises:
    """Define one golden flag. The golden inputs give defaults as text
    applied with `Set` on a temporary value (§5.1 step 2), so the port
    defines with the kind's zero default and then, when the case
    specifies a non-zero default text, applies it through `set` and
    copies the value's canonical `string()` into `def_value` — exactly
    upstream's generator behaviour."""
    if fl.kind == "bool":
        _ = fs.bool(fl.name, False, fl.usage, fl.short)
    elif fl.kind == "count":
        _ = fs.count(fl.name, fl.usage, fl.short)
    elif fl.kind == "string":
        _ = fs.string(fl.name, "", fl.usage, fl.short)
    elif fl.kind == "int":
        _ = fs.int(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "int8":
        _ = fs.int8(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "int16":
        _ = fs.int16(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "int32":
        _ = fs.int32(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "int64":
        _ = fs.int64(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "uint":
        _ = fs.uint(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "uint8":
        _ = fs.uint8(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "uint16":
        _ = fs.uint16(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "uint32":
        _ = fs.uint32(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "uint64":
        _ = fs.uint64(fl.name, 0, fl.usage, fl.short)
    elif fl.kind == "float32":
        _ = fs.float32(fl.name, 0.0, fl.usage, fl.short)
    elif fl.kind == "float64":
        _ = fs.float64(fl.name, 0.0, fl.usage, fl.short)
    elif fl.kind == "duration":
        _ = fs.duration(fl.name, GoDuration(0), fl.usage, fl.short)
    elif fl.kind == "ip":
        _ = fs.ip(fl.name, _zero_ip(), fl.usage, fl.short)
    elif fl.kind == "ipMask":
        _ = fs.ip_mask(fl.name, _zero_mask(), fl.usage, fl.short)
    elif fl.kind == "ipNet":
        _ = fs.ip_net(
            fl.name, IPNet(_zero_ip(), _zero_mask()), fl.usage, fl.short
        )
    elif fl.kind == "bytesHex":
        _ = fs.bytes_hex(fl.name, List[UInt8](), fl.usage, fl.short)
    elif fl.kind == "bytesBase64":
        _ = fs.bytes_base64(fl.name, List[UInt8](), fl.usage, fl.short)
    elif fl.kind == "time":
        _ = fs.time(fl.name, _zero_time(), fl.usage, fl.short)
    elif fl.kind == "boolSlice":
        _ = fs.bool_slice(fl.name, List[Bool](), fl.usage, fl.short)
    elif fl.kind == "intSlice":
        _ = fs.int_slice(fl.name, List[Int](), fl.usage, fl.short)
    elif fl.kind == "int32Slice":
        _ = fs.int32_slice(fl.name, List[Int32](), fl.usage, fl.short)
    elif fl.kind == "int64Slice":
        _ = fs.int64_slice(fl.name, List[Int64](), fl.usage, fl.short)
    elif fl.kind == "uintSlice":
        _ = fs.uint_slice(fl.name, List[UInt](), fl.usage, fl.short)
    elif fl.kind == "float32Slice":
        _ = fs.float32_slice(fl.name, List[Float32](), fl.usage, fl.short)
    elif fl.kind == "float64Slice":
        _ = fs.float64_slice(fl.name, List[Float64](), fl.usage, fl.short)
    elif fl.kind == "durationSlice":
        _ = fs.duration_slice(
            fl.name, List[GoDuration](), fl.usage, fl.short
        )
    elif fl.kind == "ipSlice":
        _ = fs.ip_slice(fl.name, List[IP](), fl.usage, fl.short)
    elif fl.kind == "ipNetSlice":
        _ = fs.ip_net_slice(fl.name, List[IPNet](), fl.usage, fl.short)
    elif fl.kind == "stringSlice":
        _ = fs.string_slice(fl.name, List[String](), fl.usage, fl.short)
    elif fl.kind == "stringArray":
        _ = fs.string_array(fl.name, List[String](), fl.usage, fl.short)
    elif fl.kind == "stringToString":
        _ = fs.string_to_string(
            fl.name, Dict[String, String](), fl.usage, fl.short
        )
    elif fl.kind == "stringToInt":
        _ = fs.string_to_int(fl.name, Dict[String, Int](), fl.usage, fl.short)
    elif fl.kind == "stringToInt64":
        _ = fs.string_to_int64(
            fl.name, Dict[String, Int](), fl.usage, fl.short
        )
    else:
        raise Error("unsupported kind in usage case data: " + fl.kind)
    var maybe = fs.lookup(fl.name)
    if maybe == None:
        raise Error("flag vanished after definition: " + fl.name)
    var fr = maybe[]
    if fl.has_no_opt:
        fr[].no_opt_def_val = fl.no_opt
    # Non-zero default text (Go generator: Set on a temporary value, then
    # copy String() into DefValue). The zero texts match the definers'
    # zero defaults, so only the differing ones round-trip through set.
    if fl.default != "" and not _is_zero_default_text(fl.kind, fl.default):
        var err = fs.set(fl.name, fl.default)
        if err != None:
            raise Error(
                "golden default rejected for " + fl.name + ": " + err[].message()
            )
        fr[].def_value = fv_string(fr[].value)
    if fl.deprecated != "":
        _ = fs.mark_deprecated(fl.name, fl.deprecated)
        # MarkDeprecated hides the flag; the UnHiddenDeprecated golden
        # resets Hidden=false afterwards (flagged per case in the data).
        if c_unhide:
            fr[].hidden = False
    elif fl.hidden:
        _ = fs.mark_hidden(fl.name)
    if fl.shorthand_deprecated != "":
        _ = fs.mark_shorthand_deprecated(fl.name, fl.shorthand_deprecated)


def _is_zero_default_text(kind: String, text: String) -> Bool:
    """The zero default texts the generators emit for absent defaults;
    matching one means the case did not specify a default."""
    if text == "":
        return True
    if kind in ("bool",) and text == "false":
        return True
    if (
        kind in ("count", "int", "int8", "int16", "int32", "int64")
        or kind in ("uint", "uint8", "uint16", "uint32", "uint64")
        or kind in ("float32", "float64")
    ) and text == "0":
        return True
    if kind in ("ip", "ipMask", "ipNet") and text == "<nil>":
        return True
    if (
        kind.endswith("Slice")
        or kind in ("stringArray", "stringToString", "stringToInt", "stringToInt64", "bytesHex", "bytesBase64")
    ) and text == "[]":
        return True
    if kind == "duration" and text == "0s":
        return True
    if kind == "time" and text == "0001-01-01T00:00:00Z":
        return True
    return False


def _build_set(c: UsageCase) raises -> FlagSet:
    var spec = c.set.copy()
    var fs = FlagSet(spec.name, ErrorHandling.CONTINUE_ON_ERROR)
    fs.sort_flags = spec.sort_flags
    fs.set_interspersed(spec.interspersed)
    fs.set_normalize_func(_norm_kind(spec.normalizer))
    for fl in c.flags:
        _define_flag(fs, fl, c.unhide_deprecated)
    return fs^


def _run_cases(cases: List[UsageCase]) raises:
    for c in cases:
        var fs = _build_set(c)
        var i: Int = 0
        while i < len(c.widths):
            var got = fs.flag_usages_wrapped(c.widths[i])
            var want = _hx(c.goldens[i])
            if not (got == want):
                raise Error(
                    "usage case "
                    + c.source
                    + " width "
                    + String(c.widths[i])
                    + " mismatch:\n got=="
                    + got
                    + "\nwant=="
                    + want
                )
            i += 1


def _make_bool_flag(
    name: String, short: String, usage: String, cell: Binding[Bool]
) raises -> FlagRef:
    var fs = FlagSet("mk", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.bool(name, False, usage, short)
    var maybe = fs.lookup(name)
    return maybe[]


def _string_flag_ref(name: String, usage: String) raises -> FlagRef:
    var fs = FlagSet("mk", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.string(name, "", usage)
    var maybe = fs.lookup(name)
    return maybe[]


def _flag_ref_of(mut fs: FlagSet, name: String) raises -> FlagRef:
    var maybe = fs.lookup(name)
    if maybe == None:
        raise Error("missing flag " + name)
    return maybe[]


# ---------------------------------------------------------------------------
# Golden-driven tests (one per requirement ID with runnable cases)
# ---------------------------------------------------------------------------


def test_FLG_242_hidden_and_deprecated_flags_omitted() raises:
    # usage/deprecated_in_docs.w0, hidden_flag_in_usage.w0,
    # unhidden_deprecated_in_docs.w0
    _run_cases(w511_usage_cases_for("FLG-242"))


def test_FLG_243_prefix_shapes() raises:
    # usage/deprecated_shorthand_in_docs.w0 (no -n prefix when the
    # shorthand is deprecated) plus the prefix shapes in every other case.
    _run_cases(w511_usage_cases_for("FLG-243"))


def test_FLG_246_byte_length_alignment() raises:
    # usage/wrapping.w* and print_usage*.w*
    _run_cases(w511_usage_cases_for("FLG-246"))


def test_FLG_247_default_and_deprecated_annotations() raises:
    # usage/string_default_quoting.w0, unhidden_deprecated_in_docs.w0
    _run_cases(w511_usage_cases_for("FLG-247"))


def test_FLG_248_zero_default_rules() raises:
    # usage/empty_collections.w0 (which empty collections show
    # "(default [])" and which omit the annotation entirely)
    _run_cases(w511_usage_cases_for("FLG-248"))


def test_FLG_249_cols_zero_reindents_newlines() raises:
    # usage/print_usage.w0, print_usage_2.w0, wrapping.w0, ...
    _run_cases(w511_usage_cases_for("FLG-249"))


def test_FLG_250_narrow_width_fallbacks() raises:
    # usage/long_prefix.w*, too_narrow_multiline.w*, print_usage*.w*
    _run_cases(w511_usage_cases_for("FLG-250"))


def test_FLG_251_wrap_n_slop_and_unbreakable_words() raises:
    # usage/unbreakable_word.w*, wrapping.w*, print_usage*.w*
    _run_cases(w511_usage_cases_for("FLG-251"))


def test_FLG_252_flag_usages_equals_wrapped_zero() raises:
    # every w0 golden asserts the concatenation shape; plus the identity
    # and the empty-usage trailing spaces, hand-written here.
    _run_cases(w511_usage_cases_for("FLG-252"))
    var fs = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.bool("b", False, "b usage")
    _ = fs.bool("e", False, "")
    assert_equal(fs.flag_usages(), fs.flag_usages_wrapped(0))
    var out = fs.flag_usages()
    assert_true(
        out.find("      --e[=true|false]   \n") >= 0,
        "empty usage keeps its trailing spaces",
    )


def test_FLG_253_print_defaults_derived_subset() raises:
    # usage/print_defaults.{w0,w80}: upstream TestPrintDefaults byte for
    # byte, minus the three custom-kind lines (unrepresentable on this
    # toolchain; the derived golden is the untouched file filtered of
    # exactly those lines, alignment unchanged — generator-guarded).
    _run_cases(w511_usage_cases_for("FLG-253"))


def test_FLG_254_byte_alignment_non_ascii() raises:
    # usage/wrapping.w* carries the non-ASCII placeholder rows; plus a
    # hand-written byte-alignment check (see below).
    _run_cases(w511_usage_cases_for("FLG-254"))


def test_FLG_070_sorted_order_rendering() raises:
    # usage/sorted_order.w0: byte-order visiting (W5.8 FLG-070 seen
    # through the usage renderer)
    _run_cases(w511_usage_cases_for("FLG-070"))


def test_FLG_071_unsorted_order_rendering() raises:
    # usage/unsorted_order.w0: definition order (FLG-071)
    _run_cases(w511_usage_cases_for("FLG-071"))


# ---------------------------------------------------------------------------
# Hand-written tests for the requirements whose goldens need blocked kinds
# (spec text is the expectation source; goldens listed as blocked in the
# decision record, never faked)
# ---------------------------------------------------------------------------


def test_FLG_240_unquote_usage_backquotes() raises:
    # First backquote pair becomes the placeholder and is stripped from
    # the usage; a single backquote leaves the usage unchanged and falls
    # back to FLG-241; later pairs are left alone; an empty pair yields
    # an empty placeholder (usage/placeholders golden rows p1-p3, p7).
    var p1 = _string_flag_ref("p1", "set `path` here")
    assert_equal(unquote_usage(p1)[0], "path")
    assert_equal(unquote_usage(p1)[1], "set path here")
    var p2 = _string_flag_ref("p2", "one ` backquote")
    assert_equal(unquote_usage(p2)[0], "string")
    assert_equal(unquote_usage(p2)[1], "one ` backquote")
    var p3 = _string_flag_ref("p3", "`a` and `b`")
    assert_equal(unquote_usage(p3)[0], "a")
    assert_equal(unquote_usage(p3)[1], "a and `b`")
    var p7 = _string_flag_ref("p7", "``empty placeholder")
    assert_equal(unquote_usage(p7)[0], "")
    assert_equal(unquote_usage(p7)[1], "empty placeholder")
    # A bool flag's backquoted placeholder is extracted normally by
    # unquote_usage; it is the *renderer* that ignores it (FLG-244,
    # asserted in test_FLG_244 below).
    var cell = Binding[Bool](False)
    var p4 = _make_bool_flag("p4", "", "bool `ignored` placeholder", cell)
    assert_equal(unquote_usage(p4)[0], "ignored")
    assert_equal(unquote_usage(p4)[1], "bool ignored placeholder")


def test_FLG_241_type_name_fallback_mapping() raises:
    # The fallback placeholder is the type name, mapped: bool -> "",
    # float64 -> "float", int64 -> "int", uint64 -> "uint",
    # stringSlice -> "strings", intSlice -> "ints", uintSlice -> "uints",
    # boolSlice -> "bools"; everything else as is.
    var fs = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.bool("bool", False, "u")
    _ = fs.count("count", "u")
    _ = fs.string("string", "", "u")
    _ = fs.int("int", 0, "u")
    _ = fs.int16("int16", 0, "u")
    _ = fs.int64("int64", 0, "u")
    _ = fs.uint("uint", 0, "u")
    _ = fs.uint64("uint64", 0, "u")
    _ = fs.float32("float32", 0.0, "u")
    _ = fs.float64("float64", 0.0, "u")
    _ = fs.duration("duration", GoDuration(0), "u")
    _ = fs.ip("ip", _zero_ip(), "u")
    _ = fs.ip_mask("ipMask", _zero_mask(), "u")
    _ = fs.ip_net("ipNet", IPNet(_zero_ip(), _zero_mask()), "u")
    _ = fs.bytes_hex("bytesHex", List[UInt8](), "u")
    _ = fs.bytes_base64("bytesBase64", List[UInt8](), "u")
    _ = fs.time("time", _zero_time(), "u")
    _ = fs.bool_slice("boolSlice", List[Bool](), "u")
    _ = fs.int_slice("intSlice", List[Int](), "u")
    _ = fs.int32_slice("int32Slice", List[Int32](), "u")
    _ = fs.uint_slice("uintSlice", List[UInt](), "u")
    _ = fs.string_slice("stringSlice", List[String](), "u")
    _ = fs.string_array("stringArray", List[String](), "u")
    _ = fs.string_to_string("stringToString", Dict[String, String](), "u")
    var wants = Dict[String, String]()
    wants["bool"] = ""
    wants["count"] = "count"
    wants["string"] = "string"
    wants["int"] = "int"
    wants["int16"] = "int16"
    wants["int64"] = "int"
    wants["uint"] = "uint"
    wants["uint64"] = "uint"
    wants["float32"] = "float32"
    wants["float64"] = "float"
    wants["duration"] = "duration"
    wants["ip"] = "ip"
    wants["ipMask"] = "ipMask"
    wants["ipNet"] = "ipNet"
    wants["bytesHex"] = "bytesHex"
    wants["bytesBase64"] = "bytesBase64"
    wants["time"] = "time"
    wants["boolSlice"] = "bools"
    wants["intSlice"] = "ints"
    wants["int32Slice"] = "int32Slice"
    wants["uintSlice"] = "uints"
    wants["stringSlice"] = "strings"
    wants["stringArray"] = "stringArray"
    wants["stringToString"] = "stringToString"
    for name in wants:
        var fr = _flag_ref_of(fs, name)
        assert_equal(unquote_usage(fr)[0], wants[name], name + " placeholder")


def test_FLG_244_bool_placeholder_brackets() raises:
    # A bool-like value of type bool appends [=true|false] and ignores
    # any backquoted placeholder; any other kind appends " <placeholder>".
    var fs = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.bool("b", False, "b usage")
    var got = fs.flag_usages()
    assert_equal(got, "      --b[=true|false]   b usage\n")
    var fs2 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs2.bool("b", False, "bool `ignored` placeholder")
    assert_equal(fs2.flag_usages(), "      --b[=true|false]   bool ignored placeholder\n")
    var fs3 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs3.int("i", 0, "i usage")
    assert_equal(fs3.flag_usages(), "      --i int   i usage\n")


def test_FLG_245_no_opt_def_val_suffixes() raises:
    # string -> [="<v>"] (no escaping); bool -> [=v] only if v != "true";
    # count -> [=v] only if v != "+1"; any other type -> [=v]. So a bool
    # with no_opt_def_val "false" shows [=true|false][=false] and a
    # count with "+1" shows no suffix (usage/noopt_suffixes rows for the
    # representable kinds).
    var fs = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.bool("b", False, "u")
    var b = _flag_ref_of(fs, "b")
    b[].no_opt_def_val = "false"
    assert_equal(fs.flag_usages(), "      --b[=true|false][=false]   u\n")

    var fs2 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs2.bool("b2", False, "u")
    var b2 = _flag_ref_of(fs2, "b2")
    b2[].no_opt_def_val = "true"
    assert_equal(fs2.flag_usages(), "      --b2[=true|false]   u\n")

    var fs3 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs3.string("s", "", "u")
    var s = _flag_ref_of(fs3, "s")
    s[].no_opt_def_val = "bar"
    assert_equal(fs3.flag_usages(), '      --s string[="bar"]   u\n')

    var fs4 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs4.int("i", 0, "u")
    var i = _flag_ref_of(fs4, "i")
    i[].no_opt_def_val = "4321"
    assert_equal(fs4.flag_usages(), "      --i int[=4321]   u\n")

    # count defaults to no_opt_def_val "+1" (the definer sets it), which
    # adds no suffix.
    var fs5 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs5.count("c", "u")
    assert_equal(fs5.flag_usages(), "      --c count   u\n")
    var fs6 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs6.count("c2", "u")
    var c2 = _flag_ref_of(fs6, "c2")
    c2[].no_opt_def_val = "5"
    assert_equal(fs6.flag_usages(), "      --c2 count[=5]   u\n")


def test_FLG_248_zero_test_uses_def_value_text() raises:
    # The zero test reads def_value, never the current value: a string
    # whose def_value text is "0" is NOT the string zero ("") and shows
    # the annotation; an int whose def_value text is "00" shows it too;
    # int16 falls to the generic zero test (usage/zero_value_def_text
    # and zero_value_by_type rows for the representable kinds).
    var fs = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.string("s", "", "u")
    var s = _flag_ref_of(fs, "s")
    s[].def_value = "0"
    assert_equal(fs.flag_usages(), '      --s string   u (default "0")\n')

    var fs2 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs2.int("i", 0, "u")
    var i = _flag_ref_of(fs2, "i")
    i[].def_value = "00"
    assert_equal(fs2.flag_usages(), "      --i int   u (default 00)\n")

    var fs3 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs3.int16("i16", 0, "u")
    assert_equal(fs3.flag_usages(), "      --i16 int16   u\n")

    var fs4 = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs4.float64_slice("fs", List[Float64](), "u")
    assert_equal(fs4.flag_usages(), "      --fs float64Slice   u (default [])\n")


def test_FLG_254_non_ascii_placeholder_byte_alignment() raises:
    # Alignment counts bytes, so a 2-byte 'e-acute' placeholder aligns
    # with a 2-byte ASCII one even though it displays as one column
    # (Q4; usage/placeholders row p14, hand-written here).
    var fs = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.string("a", "", "x `é` y")
    _ = fs.string("b", "", "x `zz` y")
    var out = fs.flag_usages()
    # prefixes: "      --a é" and "      --b zz" are both 12 bytes, so
    # both descriptions start at byte column 15 (three separator spaces).
    assert_equal(
        out,
        "      --a é   x é y\n"
        + "      --b zz   x zz y\n",
    )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
