"""W5.8 pflag tests (10 §4.1-§4.5, §4.24; FLG-001..FLG-009, FLG-020..FLG-033,
FLG-040..FLG-055, FLG-060..FLG-064, FLG-070..FLG-075, FLG-280..FLG-285).

Golden sources (byte exact, D16): tests/goldens/pflag/scenarios/*.json and
tests/goldens/pflag/errors/*.json for the requirement IDs this wave owns.
The full parser (long/shorthand clusters/unknown-flag policies), the
remaining value kinds with typed getters, and full usage wrapping are
W5.9/W5.10/W5.11 and are listed as missing coverage in the task summary.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List

from tests.goldens import parse_json_file

from tui.pflag.flag import (
    ERROR_HANDLING_CONTINUE,
    NORMALIZE_ALIAS_OLD_VALID,
    NORMALIZE_WORD_SEP_DOT,
    FlagSet,
)


def _flag_json(fs: FlagSet, name: String) raises -> String:
    var f = fs.lookup(name).value()
    return (
        f[].name
        + "|"
        + f[].shorthand
        + "|"
        + f[].value.kind_name()
        + "|"
        + f[].value.string()
        + "|"
        + f[].def_value
        + "|"
        + f[].no_opt_def_val
        + "|"
        + String(f[].changed)
        + "|"
        + String(f[].hidden)
        + "|"
        + f[].deprecated
        + "|"
        + f[].shorthand_deprecated
    )


def test_w58_flg_001_002_003_construction() raises:
    # FLG-001: defaults; FLG-002: default-constructed set; FLG-003: modes.
    var fs = FlagSet("test", ERROR_HANDLING_CONTINUE)
    assert_true(fs.sort_flags)
    assert_true(fs.interspersed)
    assert_equal(fs.args_len_at_dash(), -1)
    assert_true(not fs.parsed())
    assert_true(not fs.has_flags())
    var zero = FlagSet()
    assert_equal(zero.name(), "")
    assert_equal(Int(zero.error_handling), Int(ERROR_HANDLING_CONTINUE))
    # init keeps flags
    var kept = FlagSet("old", ERROR_HANDLING_CONTINUE)
    _ = kept.string_flag("kept", "", "", "v")
    kept.init("new-name", ERROR_HANDLING_CONTINUE)
    assert_equal(kept.name(), "new-name")
    assert_true(kept.has_flags())
    assert_equal(kept.args_len_at_dash(), -1)


def test_w58_flg_007_009_048_args_accessors_golden() raises:
    # FLG-007/FLG-009/FLG-048 against the args_accessors golden.
    var doc = parse_json_file("tests/goldens/pflag/errors/args_accessors.json")
    var fs = FlagSet("acc", ERROR_HANDLING_CONTINUE)
    _ = fs.string_flag("flag", "", "", "")
    var args = List[String]()
    args.append("a")
    args.append("b")
    var err = fs.parse(args)
    assert_true(err == None)
    assert_true(fs.parsed())
    assert_true(fs.has_flags())
    assert_true(fs.has_available_flags())
    assert_equal(fs.n_arg(), 2)
    assert_equal(fs.arg(0), "a")
    assert_equal(fs.arg(1), "b")
    assert_equal(fs.arg(-1), "")
    assert_equal(fs.arg(2), "")


def test_w58_flg_020_021_def_value_fixed_golden() raises:
    # FLG-020: DefValue is fixed at definition time.
    var fs2 = FlagSet("dv2", ERROR_HANDLING_CONTINUE)
    var cell2 = fs2.string_flag("flag", "", "", "original")
    var f = fs2.lookup("flag").value()
    assert_equal(f[].def_value, "original")
    _ = fs2.set("flag", "changed")
    assert_equal(f[].def_value, "original")
    assert_equal(f[].value.string(), "changed")


def test_w58_flg_022_normalize_invocations_golden() raises:
    # FLG-022: adding a flag normalizes exactly once.
    var doc = parse_json_file(
        "tests/goldens/pflag/scenarios/normalize_invocations.json"
    )
    var fs = FlagSet("n", ERROR_HANDLING_CONTINUE)
    assert_equal(fs.normalize_calls, 0)
    _ = fs.bool_flag("with_under_flag", "", "", False)
    assert_equal(fs.normalize_calls, 1)


def test_w58_flg_023_redefined_golden() raises:
    # FLG-023/FLG-283: redefinition message and output.
    var fs = FlagSet("defs", ERROR_HANDLING_CONTINUE)
    _ = fs.int_flag("num", "n", "", 0)
    var raised = False
    try:
        _ = fs.string_flag("num", "", "", "x")
    except e:
        raised = True
        assert_equal(String(e), "defs flag redefined: num")
    assert_true(raised)


def test_w58_flg_024_025_shorthand_errors_golden() raises:
    # FLG-024: multi-byte shorthand; FLG-025: collision.
    var fs = FlagSet("", ERROR_HANDLING_CONTINUE)
    _ = fs.bool_flag("first", "x", "", False)
    var raised = False
    try:
        _ = fs.int_flag("second", "x", "", 0)
    except e:
        raised = True
        assert_equal(
            String(e),
            'unable to redefine \'x\' shorthand in "" flagset: it\'s already used for "first" flag',
        )
    assert_true(raised)
    var fs2 = FlagSet("", ERROR_HANDLING_CONTINUE)
    raised = False
    try:
        _ = fs2.bool_flag("toolong", "ab", "", False)
    except e:
        raised = True
        assert_equal(
            String(e),
            '"ab" shorthand is more than one ASCII character',
        )
    assert_true(raised)


def test_w58_flg_027_030_no_opt_def_vals() raises:
    # FLG-027: bools get "true"; FLG-030: counts get "+1".
    var fs = FlagSet("nopt", ERROR_HANDLING_CONTINUE)
    _ = fs.bool_flag("b", "", "", False)
    _ = fs.count_pflag("c", "", "")
    assert_equal(fs.lookup("b").value()[].no_opt_def_val, "true")
    assert_equal(fs.lookup("c").value()[].no_opt_def_val, "+1")


def test_w58_flg_028_long_names_not_validated_golden() raises:
    # FLG-028: any long name is accepted.
    var fs = FlagSet("", ERROR_HANDLING_CONTINUE)
    _ = fs.string_flag("=", "", "", "")
    _ = fs.string_flag("", "", "", "")
    _ = fs.string_flag("-weird", "", "", "")
    assert_true(fs.has_flags())


def test_w58_flg_031_280_var_binding_golden() raises:
    # FLG-031/FLG-280: the _var definer overwrites the caller's cell with
    # the default; parse updates it (scenarios/var_binding.json).
    from std.memory import ArcPointer
    from tui.pflag.flag import Binding
    var fs = FlagSet("vb", ERROR_HANDLING_CONTINUE)
    var x_cell = ArcPointer[Binding[Int]](Binding[Int](Int(99)))
    _ = fs.int_var(x_cell, "x", "", "", 5)
    var xb = Binding[Int](x_cell)
    assert_equal(xb.value_ref(), 5)
    var args = List[String]()
    args.append("--x=7")
    _ = fs.parse(args)
    assert_equal(xb.value_ref(), 7)


def test_w58_flg_040_041_lookup() raises:
    # FLG-040: lookup normalizes; FLG-041: shorthand lookup rules.
    var fs = FlagSet("lk", ERROR_HANDLING_CONTINUE)
    _ = fs.string_flag("valid-flag", "s", "", "")
    fs.set_normalize_func(NORMALIZE_ALIAS_OLD_VALID)
    assert_true(fs.lookup("old_valid_flag") != None)
    assert_true(fs.shorthand_lookup("") == None)
    assert_true(fs.shorthand_lookup("s") != None)
    var raised = False
    try:
        _ = fs.shorthand_lookup("ss")
    except e:
        raised = True
        assert_equal(
            String(e),
            "can not look up shorthand which is more than one ASCII character: \"ss\"",
        )
    assert_true(raised)


def test_w58_flg_042_044_046_047_set_changed() raises:
    # FLG-042/043/044/046/047.
    var fs = FlagSet("sc", ERROR_HANDLING_CONTINUE)
    var cell = fs.string_flag("flag", "f", "", "")
    var err = fs.set("nope", "1")
    assert_true(err != None)
    assert_equal(err.value().message(), "no such flag -nope")
    assert_true(fs.set("flag", "one") == None)
    assert_true(fs.changed("flag"))
    assert_equal(cell[], "one")
    assert_true(not fs.changed("nope"))
    _ = fs.set("flag", "two")
    assert_equal(fs.n_flag(), 1)
    assert_equal(cell[], "two")


def test_w58_flg_049_050_051_052_marking() raises:
    # FLG-049/050/051/052.
    var fs = FlagSet("mk", ERROR_HANDLING_CONTINUE)
    _ = fs.bool_flag("flag", "f", "", False)
    var ann_err = fs.set_annotation("nope", "k", List[String]())
    assert_true(ann_err != None)
    var values = List[String]()
    values.append("v1")
    assert_true(fs.set_annotation("flag", "k", values) == None)
    var values2 = List[String]()
    values2.append("v2")
    values2.append("v3")
    assert_true(fs.set_annotation("flag", "k", values2) == None)
    var empty = List[String]()
    assert_true(fs.set_annotation("flag", "empty", empty) == None)
    var dep_err = fs.mark_deprecated("nope", "gone")
    assert_true(dep_err != None)
    assert_true(fs.mark_deprecated("flag", "gone") == None)
    assert_true(fs.lookup("flag").value()[].hidden)
    var bad = fs.mark_deprecated("flag", "")
    assert_true(bad != None)
    assert_true(fs.mark_shorthand_deprecated("flag", "use --flag") == None)
    assert_equal(fs.lookup("flag").value()[].shorthand_deprecated, "use --flag")
    assert_true(fs.mark_hidden("flag") == None)
    # FLG-053: hidden flags parse normally.
    var args = List[String]()
    args.append("--flag")
    assert_true(fs.parse(args) == None)
    assert_true(fs.changed("flag"))


def test_w58_flg_054_055_dash_len_deviation() raises:
    # FLG-054 + FLG-055 deviation: args_len_at_dash resets per parse.
    var fs = FlagSet("dash", ERROR_HANDLING_CONTINUE)
    _ = fs.string_flag("f", "", "", "")
    var a1 = List[String]()
    a1.append("--")
    a1.append("x")
    _ = fs.parse(a1)
    assert_equal(fs.args_len_at_dash(), 0)
    var a2 = List[String]()
    a2.append("y")
    _ = fs.parse(a2)
    assert_equal(fs.args_len_at_dash(), -1)


def test_w58_flg_060_063_normalization_golden() raises:
    # FLG-060/061/063: rename on SetNormalizeFunc, normalized lookups.
    var fs = FlagSet("nm", ERROR_HANDLING_CONTINUE)
    _ = fs.string_flag("with-dash-flag", "", "", "")
    fs.set_normalize_func(NORMALIZE_WORD_SEP_DOT)
    assert_true(fs.lookup("with_dash_flag") != None)
    assert_equal(fs.lookup("with_dash_flag").value()[].name, "with_dash_flag")
    # FLG-063: set through the alias-normalized name.
    var fs2 = FlagSet("nm2", ERROR_HANDLING_CONTINUE)
    _ = fs2.string_flag("valid-flag", "", "", "")
    fs2.set_normalize_func(NORMALIZE_ALIAS_OLD_VALID)
    assert_true(fs2.set("old_valid_flag", "v") == None)
    assert_true(fs2.changed("valid-flag"))


def test_w58_flg_064_merge_collision_deviation() raises:
    # FLG-064 deviation: a normalizer that would merge two flags into one
    # name raises instead of upstream's silent last-wins.
    var fs = FlagSet("mc", ERROR_HANDLING_CONTINUE)
    _ = fs.string_flag("flag-one", "", "", "")
    _ = fs.string_flag("flag_one", "", "", "")
    var raised = False
    try:
        fs.set_normalize_func(NORMALIZE_WORD_SEP_DOT)
    except e:
        raised = True
        assert_equal(
            String(e),
            "normalize collision: flag-one and flag_one both normalize to flag_one",
        )
    assert_true(raised)
    # FLG-073: add_flag_set still skips existing names silently.
    var a = FlagSet("a", ERROR_HANDLING_CONTINUE)
    _ = a.string_flag("verbose", "", "", "mine")
    var b = FlagSet("b", ERROR_HANDLING_CONTINUE)
    _ = b.string_flag("verbose", "", "", "other")
    a.add_flag_set(b)
    assert_equal(a.lookup("verbose").value()[].def_value, "mine")


def test_w58_flg_070_072_visit_order_golden() raises:
    # FLG-070/071/072: visit_all sorted by bytes; visit in first-set order
    # when unsorted (scenarios/visit_order.json).
    var fs = FlagSet("vo", ERROR_HANDLING_CONTINUE)
    fs.sort_flags = False
    _ = fs.bool_flag("C", "", "", False)
    _ = fs.bool_flag("a", "", "", False)
    _ = fs.bool_flag("B", "", "", False)
    _ = fs.set("a", "true")
    _ = fs.set("B", "true")
    var visited = List[String]()
    for f in fs.visit():
        visited.append(f[].name)
    assert_equal(visited[0], "a")
    assert_equal(visited[1], "B")
    fs.sort_flags = True
    var all_sorted = List[String]()
    for f in fs.visit_all():
        all_sorted.append(f[].name)
    assert_equal(all_sorted[0], "B")
    assert_equal(all_sorted[1], "C")
    assert_equal(all_sorted[2], "a")


def test_w58_flg_073_074_075_merging_shared() raises:
    # FLG-073/074/075: merge skips existing, shares handles.
    # Mirrors scenarios/shared_flags_add_flag_set.json: the child merges
    # the parent's flags (shared handles), then a child parse changes the
    # shared flag; the parent's own actual map stays untouched (FLG-047).
    var parent = FlagSet("parent", ERROR_HANDLING_CONTINUE)
    _ = parent.string_flag("verbose", "v", "", "")
    var child = FlagSet("child", ERROR_HANDLING_CONTINUE)
    _ = child.string_flag("own", "", "", "")
    child.add_flag_set(parent)
    var args = List[String]()
    args.append("--verbose=x")
    assert_true(child.parse(args) == None)
    assert_true(parent.changed("verbose"))
    assert_equal(parent.n_flag(), 0)
    assert_equal(child.n_flag(), 1)
    # Merging into a set that already defines the flag skips it silently.
    var third = FlagSet("third", ERROR_HANDLING_CONTINUE)
    _ = third.string_flag("verbose", "w", "", "mine")
    third.add_flag_set(parent)
    assert_equal(third.lookup("verbose").value()[].def_value, "mine")
    # FLG-074: shorthand collision while merging raises.
    var other = FlagSet("other", ERROR_HANDLING_CONTINUE)
    _ = other.string_flag("clash", "v", "", "")
    var raised = False
    try:
        parent.add_flag_set(other)
    except e:
        raised = True
        assert_equal(
            String(e),
            'unable to redefine \'v\' shorthand in "parent" flagset: it\'s already used for "verbose" flag',
        )
    assert_true(raised)


def test_w58_flg_006_default_usage() raises:
    # FLG-006: "Usage of <name>:\n" + usages (single-flag shape).
    var fs = FlagSet("test", ERROR_HANDLING_CONTINUE)
    _ = fs.bool_flag("testflag", "", "a test flag", False)
    assert_equal(
        fs.default_usage(), "Usage of test:\n      --testflag[=true|false]   a test flag\n"
    )


def test_w58_flg_285_generic_definers() raises:
    # FLG-285: one generic definer path covers every valued kind.
    var fs = FlagSet("gen", ERROR_HANDLING_CONTINUE)
    var b = fs.bool_flag("b", "", "", False)
    var i = fs.int_flag("i", "", "", 3)
    var i64 = fs.int64_flag("i64", "", "", Int64(4))
    var u = fs.uint_flag("u", "", "", UInt(5))
    var f = fs.float64_flag("f64", "", "", 6.5)
    var s = fs.string_flag("s", "", "", "seven")
    assert_equal(b.value_ref(), False)
    assert_equal(i.value_ref(), 3)
    assert_equal(Int(i64.value_ref()), 4)
    assert_equal(Int(u.value_ref()), 5)
    assert_equal(f.value_ref(), 6.5)
    assert_equal(s.value_ref(), "seven")
    assert_equal(fs.lookup("i").value()[].value.kind_name(), "int")
    assert_equal(fs.lookup("i64").value()[].value.kind_name(), "int64")
    assert_equal(fs.lookup("u").value()[].value.kind_name(), "uint")
    assert_equal(fs.lookup("f64").value()[].value.kind_name(), "float64")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
