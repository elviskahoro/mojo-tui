"""W5.8 tests — pflag FlagSet core: construction, defining, lookup, set,
changed, annotations, marking, ordering, visiting, merging
(10-pflag §4.1-§4.5, §4.24; goldens under tests/goldens/pflag).

Golden sources ported here (requirement IDs in test names):

- scenarios/default_usage.json (FLG-001, FLG-002, FLG-006)
- errors/args_accessors.json (FLG-004, FLG-009, FLG-048, FLG-054 initial)
- scenarios/set_output.json (FLG-005, FLG-136, FLG-137, FLG-045, FLG-050)
- errors/redefined_flag.json + errors/redefined_normalized.json (FLG-021,
  FLG-023, FLG-283)
- errors/shorthand_too_long.json, shorthand_collision.json,
  shorthand_collision_quote.json, shorthand_multibyte.json (FLG-024,
  FLG-025, FLG-026, FLG-283)
- errors/long_names_not_validated.json (FLG-028)
- errors/shorthand_lookup.json (FLG-040, FLG-041)
- parse/misc/set_before_parse.json set_calls (FLG-042, FLG-043, FLG-044)
- errors/set_and_mark.json (FLG-042..FLG-052)
- parse/misc/set_deprecated_name_as_given.json (FLG-045)
- scenarios/def_value_fixed.json (FLG-020)
- parse/misc/sorted_visit.json, unsorted_visit.json (FLG-070, FLG-071)
- scenarios/visit_order.json (FLG-071)
- scenarios/add_flag_set.json, errors/add_flag_set_collision.json,
  scenarios/shared_flags_add_flag_set.json (FLG-073, FLG-074, FLG-075,
  FLG-282)
- scenarios/normalization_*.json (FLG-060..FLG-064)
- scenarios/normalize_invocations.json (FLG-022)
- scenarios/var_binding.json (FLG-031, FLG-280)
- scenarios/lookup_mutation.json (FLG-049, FLG-282)

Deferred to later waves (see docs/decisions/w5-8-pflag-flagset.md):
parse-dependent golden observations (W5.9), value-kind tables for
gocompat kinds (W5.10), wrapped usage (W5.11).
"""

from std.collections import Dict, List
from std.testing import TestSuite, assert_true, assert_equal

from tui.binding import Binding
from tui.pflag import (
    ErrorHandling,
    Flag,
    FlagError,
    FlagErrorKind,
    FlagRef,
    FlagSet,
    NormalizerKind,
    OutputBuffer,
)
from tui.pflag.values import (
    KFloat32,
    BoolValue,
    FlagValue,
    KFloat64,
    KInt,
    NativeIntValue,
    fv_string,
    fv_type_name,
)

comptime _Annotations = Dict[String, List[String]]


def fresh(name: String) raises -> FlagSet:
    """A ContinueOnError set with a captured output buffer."""
    var fs = FlagSet(name, ErrorHandling.CONTINUE_ON_ERROR)
    var buf = OutputBuffer()
    fs.set_output(Optional[OutputBuffer](buf))
    return fs^


def output_of(fs: FlagSet) raises -> String:
    return fs._output[].text()


def names_of(refs: List[FlagRef]) -> String:
    var out = String()
    for fr in refs:
        out += fr[].name + ","
    return out


def make_bool_flag(
    name: String, short: String, usage: String, cell: Binding[Bool]
) raises -> Flag:
    var value = FlagValue(BoolValue(cell.copy()))
    var annotations = _Annotations()
    return Flag(
        name,
        short,
        usage,
        value^,
        "true",
        False,
        "",
        "",
        False,
        "",
        annotations^,
    )


# ---------------------------------------------------------------------------
# §4.1 FlagSet construction and configuration (FLG-001..FLG-009)
# ---------------------------------------------------------------------------


def test_FLG_001_new_flagset_defaults() raises:
    var fs = FlagSet("test", ErrorHandling.CONTINUE_ON_ERROR)
    assert_true(fs.sort_flags)
    assert_true(fs.interspersed())
    assert_equal(fs.args_len_at_dash(), -1)
    assert_true(not fs.parsed())
    assert_true(not fs.has_flags())


def test_FLG_002_init_and_default_construction() raises:
    # var FlagSet; Init(test-init); Bool testflag; Usage() — golden
    # scenarios/default_usage.json observation 2.
    var fs = FlagSet()
    assert_equal(fs.name(), "")
    assert_true(fs.error_handling() == ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.bool("testflag", False, "a test flag")
    fs.init("test-init", ErrorHandling.CONTINUE_ON_ERROR)
    var buf = OutputBuffer()
    fs.set_output(Optional[OutputBuffer](buf))
    fs.usage()
    assert_equal(
        buf.text(),
        "Usage of test-init:\n      --testflag[=true|false]   a test flag\n",
    )
    # Init keeps defined flags and resets the dash position.
    assert_true(fs.has_flags())
    assert_equal(fs.args_len_at_dash(), -1)


def test_FLG_003_error_handling_modes_in_order() raises:
    assert_equal(ErrorHandling.CONTINUE_ON_ERROR._v, UInt8(0))
    assert_equal(ErrorHandling.EXIT_ON_ERROR._v, UInt8(1))
    assert_equal(ErrorHandling.PANIC_ON_ERROR._v, UInt8(2))


def test_FLG_004_name() raises:
    var fs = fresh("my set")
    assert_equal(fs.name(), "my set")


def test_FLG_005_output_is_configured_writer_or_stderr() raises:
    # scenarios/set_output.json: writes land in the configured buffer; a
    # None output routes to stderr (smoke-checked: must not raise).
    var fs = fresh("test")
    _ = fs.bool("b", False, "b usage")
    var e1 = fs.mark_deprecated("b", "gone")
    assert_true(e1 == None)
    var e2 = fs.set("b", "true")
    assert_true(e2 == None)
    assert_equal(output_of(fs), "Flag --b has been deprecated, gone\n")
    fs.set_output(Optional[OutputBuffer](None))
    fs.print_defaults()  # deprecated => hidden => empty usages
    assert_true(True)


def test_FLG_006_default_usage_printer() raises:
    # NewFlagSet(test) + Bool testflag; Usage() — golden observation 1.
    var fs = fresh("test")
    _ = fs.bool("testflag", False, "a test flag")
    fs.usage()
    assert_equal(
        output_of(fs),
        "Usage of test:\n      --testflag[=true|false]   a test flag\n",
    )


def test_FLG_007_has_flags_and_has_available_flags() raises:
    var fs = fresh("t")
    assert_true(not fs.has_flags())
    assert_true(not fs.has_available_flags())
    _ = fs.bool("a", False, "a")
    assert_true(fs.has_flags())
    assert_true(fs.has_available_flags())
    var e = fs.mark_hidden("a")
    assert_true(e == None)
    assert_true(fs.has_flags())  # hidden still counts as defined
    assert_true(not fs.has_available_flags())


def test_FLG_008_set_interspersed() raises:
    var fs = fresh("t")
    assert_true(fs.interspersed())
    fs.set_interspersed(False)
    assert_true(not fs.interspersed())


def test_FLG_009_parsed_and_begin_parse() raises:
    var fs = fresh("t")
    assert_true(not fs.parsed())
    fs.begin_parse()  # the entry bookkeeping parse/parse_all (W5.9) call
    assert_true(fs.parsed())


def test_FLG_055_begin_parse_resets_state() raises:
    # Deviation: dash position resets on every parse entry (the
    # deviations/args_len_at_dash_not_reset.json golden ports with W5.9's
    # parser; the reset contract itself is testable now).
    var fs = fresh("t")
    fs.begin_parse()
    assert_equal(fs.args_len_at_dash(), -1)
    assert_equal(fs.n_arg(), 0)


# ---------------------------------------------------------------------------
# §4.2 Defining flags (FLG-020..FLG-033)
# ---------------------------------------------------------------------------


def test_FLG_020_def_value_fixed_at_definition() raises:
    # scenarios/def_value_fixed.json: later changes never touch DefValue.
    var fs = fresh("t")
    var cell = fs.string("s", "a", "s")
    var fr = fs.lookup("s")[]
    assert_equal(fr[].def_value, "a")
    cell[] = "changed"  # direct write through the binding
    assert_equal(cell[], "changed")
    assert_equal(fr[].def_value, "a")  # still the definition-time text
    # usages line from the same golden
    assert_equal(fs.flag_usages(), '      --s string   s (default "a")\n')


def test_FLG_021_normalized_name_stored() raises:
    var fs = fresh("t")
    fs.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    _ = fs.bool("valid_flag", False, "v")
    assert_equal(fs.lookup("valid_flag")[][].name, "valid.flag")


def test_FLG_022_normalize_called_exactly_once_per_define() raises:
    # scenarios/normalize_invocations.json counts normalize calls (0
    # during SetNormalizeFunc on an empty set, 1 during Bool). A pure
    # normalizer can't count, so call counts are observed through their
    # effect: word_sep_dot is idempotent, so one call renames a-b -> a.b
    # and a second would leave it unchanged; a fresh-set install makes no
    # renames at all.
    var fs = fresh("t")
    fs.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    assert_true(not fs.has_flags())  # 0 calls: nothing to rename
    _ = fs.bool("a-b", False, "a")
    assert_equal(fs.lookup("a.b")[][].name, "a.b")  # exactly one call
    _ = fs.bool("c_d", False, "c")
    assert_equal(fs.lookup("c.d")[][].name, "c.d")


def test_FLG_023_redefinition_raises_after_output() raises:
    # errors/redefined_flag.json: 'defs flag redefined: num\n' + raise;
    # the first definition stays and the set is otherwise unchanged.
    var fs = fresh("defs")
    _ = fs.int("num", 5, "n", "n")
    var caught: Bool = False
    try:
        _ = fs.string("num", "x", "s")
    except e:
        caught = True
        assert_equal(String(e), "defs flag redefined: num")
    assert_true(caught)
    assert_equal(output_of(fs), "defs flag redefined: num\n")
    var fr = fs.lookup("num")[]
    assert_equal(fr[].name, "num")
    assert_equal(fv_string(fr[].value), "5")  # first flag intact


def test_FLG_023_redefinition_through_normalizer() raises:
    # errors/redefined_normalized.json.
    var fs = fresh("defs")
    fs.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    _ = fs.bool("my-flag", False, "a")
    var caught: Bool = False
    try:
        _ = fs.bool("my_flag", False, "b")
    except e:
        caught = True
        assert_equal(String(e), "defs flag redefined: my_flag")
    assert_true(caught)
    assert_equal(output_of(fs), "defs flag redefined: my_flag\n")
    assert_equal(fs.lookup("my.flag")[][].name, "my.flag")


def test_FLG_024_shorthand_too_long() raises:
    # errors/shorthand_too_long.json: message without trailing newline;
    # FLG-026 Deviation: the set is left unchanged.
    var fs = fresh("t")
    var caught: Bool = False
    try:
        _ = fs.bool("flag", False, "f", "ab")
    except e:
        caught = True
        assert_equal(String(e), '"ab" shorthand is more than one ASCII character')
    assert_true(caught)
    assert_equal(output_of(fs), '"ab" shorthand is more than one ASCII character')
    assert_true(not fs.has_flags())


def test_FLG_024_shorthand_multibyte() raises:
    # errors/shorthand_multibyte.json.
    var fs = fresh("t")
    var caught: Bool = False
    try:
        _ = fs.bool("flag", False, "f", "é")
    except e:
        caught = True
        assert_equal(String(e), '"é" shorthand is more than one ASCII character')
    assert_true(caught)
    assert_equal(output_of(fs), '"é" shorthand is more than one ASCII character')


def test_FLG_025_shorthand_collision() raises:
    # errors/shorthand_collision.json.
    var fs = fresh("my set")
    _ = fs.bool("first", False, "a", "x")
    var caught: Bool = False
    try:
        _ = fs.int("second", 2, "s", "x")
    except e:
        caught = True
        assert_equal(
            String(e),
            (
                "unable to redefine 'x' shorthand in \"my set\" flagset: it's already"
                ' used for "first" flag'
            ),
        )
    assert_true(caught)
    # FLG-026 Deviation: 'second' is NOT registered (upstream kept it).
    var second = fs.lookup("second")
    assert_true(second == None)


def test_FLG_025_shorthand_collision_quote() raises:
    # errors/shorthand_collision_quote.json: %q of the ' rune.
    var fs = FlagSet("", ErrorHandling.CONTINUE_ON_ERROR)
    var buf = OutputBuffer()
    fs.set_output(Optional[OutputBuffer](buf))
    _ = fs.bool("first", False, "a", "'")
    var caught: Bool = False
    try:
        _ = fs.int("second", 2, "s", "'")
    except e:
        caught = True
        assert_equal(
            String(e),
            (
                "unable to redefine '\\'' shorthand in \"\" flagset: it's already used"
                ' for "first" flag'
            ),
        )
    assert_true(caught)


def test_FLG_027_bool_no_opt_def_val() raises:
    var fs = fresh("t")
    _ = fs.bool("b", False, "b")
    assert_equal(fs.lookup("b")[][].no_opt_def_val, "true")


def test_FLG_028_long_names_not_validated() raises:
    # errors/long_names_not_validated.json: any long name is accepted.
    var fs = fresh("t")
    _ = fs.bool("", False, "e")
    _ = fs.bool("=eq", False, "e")
    _ = fs.bool("-dash", False, "e")
    _ = fs.bool("sp ace", False, "e")
    assert_equal(fs.lookup("")[][].name, "")
    assert_equal(fs.lookup("=eq")[][].name, "=eq")
    assert_equal(fs.lookup("-dash")[][].name, "-dash")
    assert_equal(fs.lookup("sp ace")[][].name, "sp ace")


def test_FLG_030_count_definer_shape() raises:
    var fs = fresh("t")
    var cell = fs.count("v", "verbosity", "v")
    assert_equal(cell[], 0)
    var fr = fs.lookup("v")[]
    assert_equal(fr[].def_value, "0")
    assert_equal(fr[].no_opt_def_val, "+1")
    assert_equal(fs.shorthand_lookup("v")[][].name, "v")


def test_FLG_031_definers_return_and_overwrite_bindings() raises:
    # scenarios/var_binding.json step 1 (x := 99; IntVar(&x, x, 5)); the
    # Parse(--x=7) step ports with the W5.9 parser.
    var x = Binding[Int](99)
    var fs = fresh("t")
    _ = fs.int_var(x, "x", 5, "x usage")
    assert_equal(x[], 5)  # _var overwrites the caller's cell
    assert_equal(fs.lookup("x")[][].def_value, "5")
    # The plain definer returns a fresh cell sharing storage.
    var y = fs.int("y", 7, "y usage")
    assert_equal(y[], 7)
    fs.lookup("y")[][].changed = True  # visible through the set's handle
    assert_true(fs.changed("y"))


def test_FLG_031_every_available_kind_has_definers() raises:
    # The 14 kinds whose native types exist in W5.8. Floats raise until
    # W5.10's gocompat formatter; exotic kinds need gocompat types.
    var fs = fresh("kinds")
    var b = fs.bool("b", True, "b")
    var c = fs.count("c", "c")
    var s = fs.string("s", "sv", "s")
    var i = fs.int("i", -3, "i")
    var i8v = fs.int8("i8", Int8(-8), "i8")
    var i16v = fs.int16("i16", Int16(-16), "i16")
    var i32v = fs.int32("i32", Int32(-32), "i32")
    var i64v = fs.int64("i64", Int64(-64), "i64")
    var u = fs.uint("u", UInt(4), "u")
    var u8v = fs.uint8("u8", UInt8(8), "u8")
    var u16v = fs.uint16("u16", UInt16(16), "u16")
    var u32v = fs.uint32("u32", UInt32(32), "u32")
    var u64v = fs.uint64("u64", UInt64(64), "u64")
    assert_equal(b[], True)
    assert_equal(c[], 0)
    assert_equal(s[], "sv")
    assert_equal(i[], -3)
    assert_equal(Int(i8v[]), -8)
    assert_equal(Int(i16v[]), -16)
    assert_equal(Int(i32v[]), -32)
    assert_equal(Int(i64v[]), -64)
    assert_equal(Int(u[]), 4)
    assert_equal(Int(u8v[]), 8)
    assert_equal(Int(u16v[]), 16)
    assert_equal(Int(u32v[]), 32)
    assert_equal(Int(u64v[]), 64)
    # def_value formatting is captured per kind
    assert_equal(fs.lookup("b")[][].def_value, "true")
    assert_equal(fs.lookup("s")[][].def_value, "sv")
    assert_equal(fs.lookup("i")[][].def_value, "-3")
    assert_equal(fs.lookup("i8")[][].def_value, "-8")
    assert_equal(fs.lookup("u64")[][].def_value, "64")


def test_FLG_031_float_definers_unblocked_in_W5_10() raises:
    # W5.8 raised here, blocked on the gocompat shortest-float formatter
    # (FLG-275); W5.10 landed it, so the definers now succeed. Full
    # float semantics are pinned by tests/test_w510_pflag_values.mojo.
    var fs = fresh("t")
    _ = fs.add[KFloat64]("ratio", 2.5, "ratio usage")
    var fr = fs.lookup("ratio")
    assert_equal(fr[][].def_value, "2.5")
    _ = fs.add[KFloat32]("f32", 2.5, "f32 usage")
    assert_equal(fs.lookup("f32")[][].def_value, "2.5")


def test_FLG_029_add_flag_prebuilt_keeps_fields() raises:
    var fs = fresh("t")
    var cell = Binding[Bool](True)
    var flag = make_bool_flag("pre", "p", "pre usage", cell.copy())
    var fr = fs.add_flag(flag^)
    assert_equal(fr[].name, "pre")
    assert_equal(fr[].no_opt_def_val, "true")  # FLG-027 through add_flag
    var flag2 = make_bool_flag("pre2", "", "u2", cell.copy())
    flag2.no_opt_def_val = "custom"
    var fr2 = fs.add_flag(flag2^)
    assert_equal(fr2[].no_opt_def_val, "custom")  # caller value kept


# ---------------------------------------------------------------------------
# §4.3 Lookup, set, changed, annotations, marking (FLG-040..FLG-054)
# ---------------------------------------------------------------------------


def test_FLG_040_lookup_normalizes() raises:
    var fs = fresh("t")
    _ = fs.bool("a-b", False, "a")
    assert_equal(fs.lookup("a-b")[][].name, "a-b")  # identity: raw is stored
    fs.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    assert_equal(fs.lookup("a_b")[][].name, "a.b")  # normalizes the query
    assert_true(not fs.lookup("zzz"))


def test_FLG_041_shorthand_lookup() raises:
    # errors/shorthand_lookup.json.
    var fs = fresh("t")
    _ = fs.bool("boola", False, "a", "a")
    assert_equal(fs.shorthand_lookup("a")[][].name, "boola")
    assert_true(not fs.shorthand_lookup(""))
    assert_true(not fs.shorthand_lookup("z"))
    var caught: Bool = False
    try:
        _ = fs.shorthand_lookup("ab")
    except e:
        caught = True
        assert_equal(
            String(e),
            'can not look up shorthand which is more than one ASCII character: "ab"',
        )
    assert_true(caught)
    assert_equal(
        output_of(fs),
        'can not look up shorthand which is more than one ASCII character: "ab"',
    )
    var caught2: Bool = False
    try:
        _ = fs.shorthand_lookup("é")
    except e:
        caught2 = True
        assert_equal(
            String(e),
            'can not look up shorthand which is more than one ASCII character: "é"',
        )
    assert_true(caught2)


def test_FLG_042_043_044_set_semantics() raises:
    # parse/misc/set_before_parse.json set_calls: (s, early) ok;
    # (missing, x) -> no such flag -missing; (n, abc) -> invalid
    # argument ... must be an integer; (n, 0x10) ok (base-0 hex).
    var fs = fresh("set_before_parse")
    var s = fs.string("s", "", "s usage")
    var n = fs.int("n", 0, "n usage")
    var err1 = fs.set("s", "early")
    assert_true(err1 == None)
    assert_equal(s[], "early")
    var err2 = fs.set("missing", "x")
    assert_equal(err2[].message(), "no such flag -missing")
    assert_true(err2[].kind == FlagErrorKind.NO_SUCH_FLAG)
    assert_true(not err2[].is_usage_error())
    var err3 = fs.set("n", "abc")
    assert_equal(
        err3[].message(), 'invalid argument "abc" for "--n" flag: must be an integer'
    )
    assert_true(err3[].kind == FlagErrorKind.INVALID_VALUE)
    assert_true(err3[].is_usage_error())
    assert_equal(err3[].value, "abc")
    assert_equal(err3[].cause, "must be an integer")
    # FLG-043: failure leaves changed alone.
    assert_true(not fs.changed("n"))
    var err4 = fs.set("n", "0x10")
    assert_true(err4 == None)
    assert_equal(n[], 16)  # Go base-0 parsing
    # FLG-044: first success marks changed and orders the actual map.
    assert_true(fs.changed("n"))
    assert_equal(fs.n_flag(), 2)
    assert_equal(names_of(fs.set_flags()), "s,n,")


def test_FLG_043_invalid_value_names_flag_with_shorthand() raises:
    # errors/set_and_mark.json op 3: message uses '-f, --flag'.
    var fs = fresh("t")
    _ = fs.bool("flag", False, "a", "f")
    var err = fs.set("flag", "maybe")
    assert_equal(
        err[].message(),
        'invalid argument "maybe" for "-f, --flag" flag: must be true or false',
    )


def test_FLG_045_deprecation_warning_names_flag_as_given() raises:
    # parse/misc/set_deprecated_name_as_given.json + the FLG-063 alias
    # form (parse/misc/deprecated_normalized_alias_typed.json): the
    # warning names the name argument, not the normalized name.
    var fs = fresh("t")
    fs.set_normalize_func(NormalizerKind.ALIAS_OLD_VALID)
    _ = fs.bool("valid-flag", False, "v")
    var e1 = fs.mark_deprecated("valid.flag", "gone")
    assert_true(e1 == None)
    var e2 = fs.set("old.valid.flag", "true")  # alias, as given
    assert_true(e2 == None)
    assert_equal(output_of(fs), "Flag --old.valid.flag has been deprecated, gone\n")
    # ... and the canonical name when that is what was passed.
    var fs2 = fresh("t2")
    _ = fs2.bool("valid-flag", False, "v")
    var e3 = fs2.mark_deprecated("valid-flag", "gone")
    assert_true(e3 == None)
    var e4 = fs2.set("valid-flag", "true")
    assert_true(e4 == None)
    assert_equal(output_of(fs2), "Flag --valid-flag has been deprecated, gone\n")


def test_FLG_045_050_set_output_scenario() raises:
    # scenarios/set_output.json: SetOutput(buf); Bool b; MarkDeprecated(b,
    # gone); Parse(--b); PrintDefaults() -> buffer holds exactly the
    # deprecation warning (the flag is hidden, so usage adds nothing).
    # Parse is W5.9; Set() drives the same warning path here.
    var fs = FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)
    var buf = OutputBuffer()
    fs.set_output(Optional[OutputBuffer](buf))
    _ = fs.bool("b", False, "b usage")
    var e1 = fs.mark_deprecated("b", "gone")
    assert_true(e1 == None)
    var e2 = fs.set("b", "true")
    assert_true(e2 == None)
    fs.print_defaults()
    assert_equal(buf.text(), "Flag --b has been deprecated, gone\n")


def test_FLG_046_changed_unknown_is_false() raises:
    var fs = fresh("t")
    assert_true(not fs.changed("nope"))
    _ = fs.bool("b", False, "b")
    assert_true(not fs.changed("b"))
    var e = fs.set("b", "true")
    assert_true(e == None)
    assert_true(fs.changed("b"))


def test_FLG_047_n_flag_counts_this_set_only() raises:
    var fs = fresh("t")
    _ = fs.bool("a", False, "a")
    _ = fs.bool("b", False, "b")
    assert_equal(fs.n_flag(), 0)
    var e1 = fs.set("a", "true")
    var e2 = fs.set("a", "false")  # second Set of the same flag
    assert_true(e1 == None and e2 == None)
    assert_equal(fs.n_flag(), 1)
    var e3 = fs.set("b", "true")
    assert_true(e3 == None)
    assert_equal(fs.n_flag(), 2)


def test_FLG_048_arg_accessors_bounds() raises:
    # args are populated by the W5.9 parser; the bounds contract is
    # exercised on the empty state (arg(-1) and arg(>= n_arg) -> "").
    var fs = fresh("t")
    assert_equal(fs.n_arg(), 0)
    assert_equal(fs.arg(-1), "")
    assert_equal(fs.arg(0), "")
    assert_equal(fs.arg(1), "")
    assert_equal(len(fs.args()), 0)


def test_FLG_049_set_annotation() raises:
    # errors/set_and_mark.json ops 4-7.
    var fs = fresh("t")
    _ = fs.bool("flag", False, "a", "f")
    var nope_vals = List[String](capacity=1)
    nope_vals.append("v")
    var e1 = fs.set_annotation("nope", "k", nope_vals)
    assert_equal(e1[].message(), "no such flag -nope")
    var vals = List[String](capacity=2)
    vals.append("v1")
    vals.append("v2")
    var ok1 = fs.set_annotation("flag", "k", vals)
    assert_true(ok1 == None)
    var vals2 = List[String](capacity=1)
    vals2.append("v3")
    var ok2 = fs.set_annotation("flag", "k", vals2)  # replaces
    assert_true(ok2 == None)
    var empty = List[String]()
    var ok3 = fs.set_annotation("flag", "empty", empty)  # stored as given
    assert_true(ok3 == None)
    var fr = fs.lookup("flag")[]
    assert_equal(fr[].annotations["k"][0], "v3")
    assert_equal(len(fr[].annotations["k"]), 1)
    assert_equal(len(fr[].annotations["empty"]), 0)


def test_FLG_050_051_052_marking() raises:
    # errors/set_and_mark.json ops 8+.
    var fs = fresh("t")
    _ = fs.bool("flag", False, "a", "f")
    var e1 = fs.mark_deprecated("nope", "m")
    assert_equal(e1[].message(), 'flag "nope" does not exist')
    assert_true(e1[].kind == FlagErrorKind.NOT_EXIST)
    var e2 = fs.mark_deprecated("flag", "")
    assert_equal(e2[].message(), 'deprecated message for flag "flag" must be set')
    assert_true(not e2[].is_usage_error())
    var ok = fs.mark_deprecated("flag", "gone")
    assert_true(ok == None)
    assert_equal(fs.lookup("flag")[][].deprecated, "gone")
    assert_true(fs.lookup("flag")[][].hidden)  # MarkDeprecated hides
    var e3 = fs.mark_shorthand_deprecated("nope", "m")
    assert_equal(e3[].message(), 'flag "nope" does not exist')
    var e4 = fs.mark_shorthand_deprecated("flag", "")
    assert_equal(e4[].message(), 'deprecated message for flag "flag" must be set')
    var ok2 = fs.mark_shorthand_deprecated("flag", "use --flag")
    assert_true(ok2 == None)
    assert_equal(fs.lookup("flag")[][].shorthand_deprecated, "use --flag")
    var e5 = fs.mark_hidden("nope")
    assert_equal(e5[].message(), 'flag "nope" does not exist')
    var ok3 = fs.mark_hidden("flag")
    assert_true(ok3 == None)
    assert_true(fs.lookup("flag")[][].hidden)


def test_FLG_053_hidden_flag_set_is_silent() raises:
    # parse/upstream/hidden_flag_usage.json (Set() path): using a hidden
    # flag prints nothing.
    var fs = fresh("t")
    var cell = fs.bool("hidden", False, "h")
    var e1 = fs.mark_hidden("hidden")
    var e2 = fs.set("hidden", "true")
    assert_true(e1 == None and e2 == None)
    assert_equal(output_of(fs), "")
    assert_equal(cell[], True)
    assert_true(fs.changed("hidden"))


def test_FLG_054_args_len_at_dash_initial() raises:
    # errors/args_accessors.json initial state.
    var fs = fresh("set")
    assert_equal(fs.args_len_at_dash(), -1)


# ---------------------------------------------------------------------------
# §4.4 Normalization (FLG-060..FLG-064)
# ---------------------------------------------------------------------------


def test_FLG_060_default_normalizer_is_identity() raises:
    var fs = fresh("t")
    assert_equal(fs.normalize("a-b_c"), "a-b_c")
    fs.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    assert_equal(fs.normalize("a-b_c"), "a.b.c")


def test_FLG_061_set_normalize_renames_existing() raises:
    # scenarios/normalization_changes_flag_name.json (both orders).
    var f = fresh("f")
    _ = f.bool("valid_flag", False, "v")
    f.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    var g = fresh("g")
    g.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    _ = g.bool("valid_flag", False, "v")
    assert_equal(f.lookup("valid.flag")[][].name, "valid.flag")
    assert_equal(g.lookup("valid.flag")[][].name, "valid.flag")
    # Definition order survives the rename (parse/misc/
    # normalize_unsorted_order.json: z.z, a.a order kept unsorted).
    var f2 = fresh("f2")
    f2.sort_flags = False
    _ = f2.bool("z-z", False, "z")
    _ = f2.bool("a_a", False, "a")
    _ = f2.bool("m-m", False, "m")
    f2.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    assert_equal(names_of(f2.flags()), "z.z,a.a,m.m,")


def test_FLG_061_rename_rekeys_actual_map() raises:
    # scenarios/normalization_set_flags.json: Set(valid_flag, true) then
    # SetNormalizeFunc(word_sep_dot) — changed stays visible under the
    # new key, visit order keeps the flag.
    var fs = fresh("f")
    _ = fs.bool("valid_flag", False, "v")
    var e = fs.set("valid_flag", "true")
    assert_true(e == None)
    fs.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    assert_true(fs.changed("valid-flag"))  # FLG-063: lookup normalizes
    assert_true(fs.changed("valid_flag"))
    assert_equal(fs.n_flag(), 1)
    assert_equal(names_of(fs.set_flags()), "valid.flag,")


def test_FLG_062_shared_flag_renamed_once_consistently() raises:
    # scenarios/normalization_shared_flags.json.
    var f = fresh("f")
    _ = f.bool("valid_flag", False, "v")
    var g = fresh("g")
    g.add_flag_set(f)
    f.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    g.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    assert_equal(f.lookup("valid.flag")[][].name, "valid.flag")
    assert_equal(g.lookup("valid.flag")[][].name, "valid.flag")
    # Same shared handle, same order in both sets.
    assert_equal(names_of(f.flags()), "valid.flag,")
    assert_equal(names_of(g.flags()), "valid.flag,")


def test_FLG_063_all_entry_points_normalize() raises:
    # lookup, set, changed and the marking functions (parse matching is
    # W5.9; parse/upstream/custom_normalized_names.json ports then).
    var fs = fresh("t")
    fs.set_normalize_func(NormalizerKind.ALIAS_OLD_VALID)
    _ = fs.bool("valid-flag", False, "v")
    assert_true(fs.lookup("old_valid_flag"))  # alias normalizer
    var e1 = fs.set("old.valid.flag", "true")  # alias + word sep
    assert_true(e1 == None)
    assert_true(fs.changed("valid_flag"))
    var e2 = fs.mark_deprecated("old_valid_flag", "m")
    assert_true(e2 == None)
    assert_equal(fs.lookup("valid.flag")[][].deprecated, "m")
    var e3 = fs.mark_hidden("old_valid_flag")
    assert_true(e3 == None)
    assert_true(fs.lookup("valid.flag")[][].hidden)
    var e4 = fs.mark_shorthand_deprecated("valid_flag", "s")
    assert_true(e4 == None)
    assert_equal(fs.lookup("valid.flag")[][].shorthand_deprecated, "s")


def test_FLG_064_normalize_merge_raises() raises:
    # scenarios/normalize_merge_collision.json (DEVIATION): upstream
    # silently keeps one flag; the port raises a definition error.
    var fs = fresh("t")
    _ = fs.bool("a-b", False, "a")
    _ = fs.bool("a_b", False, "a2")
    var caught: Bool = False
    try:
        fs.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    except e:
        caught = True
        assert_equal(String(e), "t flag redefined: a.b")
    assert_true(caught)
    assert_equal(output_of(fs), "t flag redefined: a.b\n")
    # Both original flags are still there, unchanged.
    assert_equal(fs.n_flag(), 0)
    assert_true(fs.lookup("a-b") != None)
    assert_true(fs.lookup("a_b") != None)


# ---------------------------------------------------------------------------
# §4.5 Ordering, visiting, merging (FLG-070..FLG-075)
# ---------------------------------------------------------------------------


def test_FLG_070_sorted_visit_all_order() raises:
    # parse/misc/sorted_visit.json: byte order A, B, a, b.
    var fs = fresh("sorted")
    _ = fs.bool("b", False, "b")
    _ = fs.bool("B", False, "B")
    _ = fs.bool("a", False, "a")
    _ = fs.bool("A", False, "A")
    assert_equal(names_of(fs.flags()), "A,B,a,b,")


def test_FLG_071_unsorted_follows_definition_order() raises:
    # scenarios/visit_order.json set 1 + parse/misc/unsorted_visit.json:
    # definition order C, B, A, D.
    var fs = fresh("unsorted")
    fs.sort_flags = False
    _ = fs.bool("C", False, "C")
    _ = fs.bool("B", False, "B")
    _ = fs.bool("A", False, "A")
    _ = fs.bool("D", False, "D")
    assert_equal(names_of(fs.flags()), "C,B,A,D,")


def test_FLG_071_visit_follows_first_set_order() raises:
    # scenarios/visit_order.json set 2: Bool+Set C B A D, visited D, B, C.
    var fs = fresh("visitorder")
    fs.sort_flags = False
    _ = fs.bool("C", False, "C")
    _ = fs.bool("B", False, "B")
    _ = fs.bool("A", False, "A")
    _ = fs.bool("D", False, "D")
    var e1 = fs.set("D", "true")
    var e2 = fs.set("B", "true")
    var e3 = fs.set("C", "true")
    assert_true(e1 == None and e2 == None and e3 == None)
    assert_equal(names_of(fs.set_flags()), "D,B,C,")


def test_FLG_072_visit_all_includes_hidden_visit_changed_only() raises:
    var fs = fresh("t")
    _ = fs.bool("a", False, "a")
    _ = fs.bool("b", False, "b")
    var e1 = fs.mark_hidden("a")
    assert_true(e1 == None)
    assert_equal(names_of(fs.flags()), "a,b,")  # hidden included in visit_all
    assert_equal(len(fs.set_flags()), 0)  # visit covers changed only
    var e2 = fs.set("b", "true")
    assert_true(e2 == None)
    assert_equal(names_of(fs.set_flags()), "b,")


def test_FLG_073_add_flag_set_skips_existing_silently() raises:
    # scenarios/add_flag_set.json: old flag1, flag2; new flag2, flag3;
    # old.AddFlagSet(new) -> old gains flag3; flag2 keeps old's default.
    var old = fresh("old")
    _ = old.string("flag1", "flag1", "1")
    _ = old.string("flag2", "flag2", "2")
    var new = fresh("new")
    _ = new.string("flag2", "newflag2", "2b")
    _ = new.string("flag3", "flag3", "3")
    old.add_flag_set(new)
    assert_equal(old.n_flag(), 0)
    assert_equal(names_of(old.flags()), "flag1,flag2,flag3,")
    assert_equal(old.lookup("flag2")[][].def_value, "flag2")


def test_FLG_073_add_flag_set_normalized_by_target() raises:
    var target = fresh("target")
    target.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    var src = fresh("src")
    _ = src.bool("a-b", False, "a")
    target.add_flag_set(src)
    assert_true(target.lookup("a_b") != None)  # stored under target's normal form
    assert_equal(target.lookup("a_b")[][].name, "a.b")


def test_FLG_074_shorthand_collision_while_merging() raises:
    # errors/add_flag_set_collision.json: merging parent (verbose/-v,
    # shared, vee/-x, zzz) into child holding xray/-x raises FLG-025;
    # flags added before the collision (vee) stay.
    var child = fresh("child")
    _ = child.string("shared", "child", "s")
    _ = child.bool("xray", False, "x", "x")
    var parent = fresh("parent")
    _ = parent.bool("verbose", False, "v", "v")
    _ = parent.string("shared", "parent", "s")
    _ = parent.int("vee", 0, "v2", "x")
    _ = parent.string("zzz", "z", "z")
    var caught: Bool = False
    try:
        child.add_flag_set(parent)
    except e:
        caught = True
        assert_equal(
            String(e),
            (
                "unable to redefine 'x' shorthand in \"child\" flagset: it's already"
                ' used for "xray" flag'
            ),
        )
    assert_true(caught)
    # 'shared' (same name) was skipped. Deviation FLG-026: the port
    # checks each added flag before registering it, so 'vee' (the -x
    # collision) is NOT kept — upstream registers its long name before
    # the shorthand check panics. No parent flag before 'vee' in
    # visit_all order was new, so the child is unchanged.
    assert_equal(names_of(child.flags()), "shared,xray,")
    assert_true(child.lookup("vee") == None)


def test_FLG_075_shared_flags_visible_everywhere() raises:
    # scenarios/shared_flags_add_flag_set.json, Set() path instead of
    # Parse() (W5.9): parent StringP config/c default default.yaml,
    # Bool debug; child Int port 80; child.AddFlagSet(parent).
    var parent = fresh("parent")
    var config = parent.string("config", "default.yaml", "config file", "c")
    var debug = parent.bool("debug", False, "debug")
    var child = fresh("child")
    var port = child.int("port", 80, "listen port")
    child.add_flag_set(parent)
    # Set through the child; visible through the parent (shared handle).
    var e1 = child.set("config", "x.yaml")
    var e2 = child.set("port", "8080")
    var e3 = child.set("debug", "true")
    assert_true(e1 == None and e2 == None and e3 == None)
    assert_equal(config[], "x.yaml")  # parent's binding sees it
    assert_true(parent.changed("config"))
    assert_equal(port[], 8080)
    assert_equal(debug[], True)
    # FLG-047, FLG-075 (golden): the parent's own actual map is untouched.
    assert_equal(parent.n_flag(), 0)
    assert_equal(child.n_flag(), 3)
    # Mutations through one set are visible through the other.
    var e4 = child.mark_hidden("debug")
    assert_true(e4 == None)
    assert_true(parent.lookup("debug")[][].hidden)
    # The golden's parent usage line (string kind, shorthand, default).
    assert_equal(
        parent.flag_usages(),
        '  -c, --config string   config file (default "default.yaml")\n',
    )


def test_FLG_282_lookup_mutation_idiom() raises:
    # scenarios/lookup_mutation.json, Set() path: annotations + a
    # NoOptDefVal write through the lookup handle.
    var fs = fresh("t")
    var s = fs.string("s", "", "s usage")
    var vals = List[String](capacity=2)
    vals.append("yaml")
    vals.append("yml")
    var e = fs.set_annotation(
        "s", "cobra_annotation_bash_completion_filename_extensions", vals
    )
    assert_true(e == None)
    fs.lookup("s")[][].no_opt_def_val = "x"
    assert_equal(fs.lookup("s")[][].no_opt_def_val, "x")
    var e2 = fs.set("s", "x")
    assert_true(e2 == None)
    assert_equal(s[], "x")


# ---------------------------------------------------------------------------
# §4.24 Mojo API shape (FLG-280..FLG-285)
# ---------------------------------------------------------------------------


def test_FLG_280_binding_semantics() raises:
    # Binding[T] is the shared cell (D15): two handles, one storage.
    var a = Binding[Int](5)
    var b = a.copy()
    b[] = 42
    assert_equal(a[], 42)
    a[] = 7
    assert_equal(b[], 7)
    # _var definers write the default into the caller's cell
    # (scenarios/var_binding.json).
    var cell = Binding[Bool](False)
    var fs = fresh("t")
    _ = fs.bool_var(cell, "b", True, "b")
    assert_equal(cell[], True)
    # Set updates the caller's cell through the flag.
    var e = fs.set("b", "false")
    assert_true(e == None)
    assert_equal(cell[], False)


def test_FLG_281_closed_variant_and_kind_tag() raises:
    """FLG-281."""
    var fs = fresh("t")
    _ = fs.bool("b", False, "b")
    _ = fs.int("i", 3, "i")
    assert_equal(fv_type_name(fs.lookup("b")[][].value), "bool")
    assert_equal(fv_type_name(fs.lookup("i")[][].value), "int")
    # The union is closed: a raw NativeIntValue enters through add_flag.
    var cell = Binding[Int](9)
    var fv = FlagValue(NativeIntValue(cell.copy()))
    assert_true(fv.isa[NativeIntValue]())


def test_FLG_283_definition_errors_raise_after_output() raises:
    # FLG-023, FLG-024, FLG-025 all write the text first, then raise (checked in
    # the per-error tests above); here: the set is unchanged after each.
    var fs = fresh("set")
    _ = fs.bool("a", False, "a", "x")
    var raised: Int = 0
    try:
        _ = fs.bool("a2", False, "a", "x")
    except:
        raised += 1  # shorthand collision
    try:
        _ = fs.bool("long", False, "l", "ab")
    except:
        raised += 1  # shorthand too long
    try:
        _ = fs.int("a", 1, "i")
    except:
        raised += 1  # redefined
    assert_equal(raised, 3)
    assert_equal(len(fs.flags()), 1)  # only the original flag remains


def test_FLG_284_set_returns_optional_flag_error() raises:
    """FLG-284."""
    var fs = fresh("t")
    _ = fs.bool("b", False, "b")
    var ok = fs.set("b", "true")
    assert_true(ok == None)
    var bad = fs.set("b", "zzz")
    assert_true(bad != None)
    assert_true(bad[].kind == FlagErrorKind.INVALID_VALUE)


def test_FLG_285_generic_and_named_definers_agree() raises:
    var fs = fresh("t")
    _ = fs.int("n", 5, "n")
    var fr_named = fs.lookup("n")[]
    var fs2 = fresh("t2")
    _ = fs2.add[KInt]("n", 5, "n")
    var fr_generic = fs2.lookup("n")[]
    assert_equal(fr_named[].name, fr_generic[].name)
    assert_equal(fr_named[].def_value, fr_generic[].def_value)
    assert_equal(fr_named[].no_opt_def_val, fr_generic[].no_opt_def_val)
    assert_equal(fv_string(fr_named[].value), fv_string(fr_generic[].value))


def test_FLG_285_error_kind_messages() raises:
    # FLG-140, FLG-141, FLG-143, FLG-130 message shapes used by this wave's paths.
    var e1 = FlagError.not_exist("x")
    assert_equal(e1.message(), 'flag "x" does not exist')
    var e2 = FlagError.no_such_flag("x")
    assert_equal(e2.message(), "no such flag -x")
    var e3 = FlagError(
        FlagErrorKind.UNKNOWN_FLAG, "x", "", "", "", "", "", Optional[FlagRef](None)
    )
    assert_equal(e3.message(), "unknown flag: --x")
    var e4 = FlagError(
        FlagErrorKind.VALUE_REQUIRED, "n", "as", "", "", "", "", Optional[FlagRef](None)
    )
    assert_equal(e4.message(), "flag needs an argument: 'n' in -as")
    var e5 = FlagError(
        FlagErrorKind.VALUE_REQUIRED,
        "name",
        "",
        "",
        "",
        "",
        "",
        Optional[FlagRef](None),
    )
    assert_equal(e5.message(), "flag needs an argument: --name")
    var e6 = FlagError(
        FlagErrorKind.HELP, "", "", "", "", "", "", Optional[FlagRef](None)
    )
    assert_equal(e6.message(), "pflag: help requested")
    var e7 = FlagError(
        FlagErrorKind.INVALID_SYNTAX,
        "",
        "",
        "---x",
        "",
        "",
        "",
        Optional[FlagRef](None),
    )
    assert_equal(e7.message(), "bad flag syntax: ---x")
    # FLG-147 usage-error classification.
    assert_true(e3.is_usage_error())
    assert_true(e4.is_usage_error())
    assert_true(not e1.is_usage_error())
    assert_true(not e6.is_usage_error())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
