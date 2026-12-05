"""FLG-003, 007, 008, 030, 051, 055, 072: error-handling modes, has_flags,
interspersed default, definer no-option values, shorthand deprecation,
`args_len_at_dash` reset and visit coverage."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from std.collections import Dict

from tui.binding import Binding
from tui.pflag import ErrorHandling, Flag, FlagRef, FlagSet, NormalizerKind
from tui.pflag.values import (
    BoolValue,
    FlagValue,
    KBool,
    KCount,
    KDuration,
    KFloat64,
    KInt,
    KIntSlice,
    KIP,
    KIPMask,
    KIPNet,
    KString,
    KStringArray,
    KStringSlice,
)


def _set() -> FlagSet:
    return FlagSet("t", ErrorHandling.CONTINUE_ON_ERROR)


def test_flg_003_modes_in_order() raises:
    """FLG-003: ContinueOnError, ExitOnError, PanicOnError."""
    assert_true(ErrorHandling.CONTINUE_ON_ERROR == ErrorHandling(0))
    assert_true(ErrorHandling.EXIT_ON_ERROR == ErrorHandling(1))
    assert_true(ErrorHandling.PANIC_ON_ERROR == ErrorHandling(2))


def test_flg_007_has_flags_vs_available() raises:
    """FLG-007: hidden flags count for has_flags but not has_available_flags."""
    var fs = _set()
    assert_false(fs.has_flags())
    assert_false(fs.has_available_flags())
    _ = fs.bool("secret", False, "hidden")
    fs.lookup("secret").value()[].hidden = True
    assert_true(fs.has_flags())
    assert_false(fs.has_available_flags())
    _ = fs.bool("shown", False, "shown")
    assert_true(fs.has_available_flags())


def test_flg_008_interspersed_default_and_toggle() raises:
    """FLG-008: default True; set_interspersed(False) stops at the first arg."""
    var fs = _set()
    _ = fs.bool("v", False, "verbose")
    assert_true(fs.interspersed())
    fs.set_interspersed(False)
    assert_false(fs.interspersed())
    _ = fs.parse(["a", "--v"])
    assert_false(fs.lookup("v").value()[].changed)
    assert_equal(len(fs.args()), 2)


def test_flg_030_no_opt_values() raises:
    """FLG-030: bool definers carry no_opt_def_val "true"; count "+1"."""
    var fs = _set()
    _ = fs.bool("b", False, "b")
    _ = fs.count("c", "c")
    assert_equal(fs.lookup("b").value()[].no_opt_def_val, "true")
    assert_equal(fs.lookup("c").value()[].no_opt_def_val, "+1")


def test_flg_051_shorthand_deprecated() raises:
    """FLG-051: sets only shorthand_deprecated; unknown flag errors."""
    var fs = _set()
    _ = fs.bool("flag", False, "f", "f")
    assert_true(fs.mark_shorthand_deprecated("flag", "use --flag") == None)
    var fr = fs.lookup("flag").value()
    assert_equal(fr[].shorthand_deprecated, "use --flag")
    assert_equal(fr[].deprecated, "")
    assert_false(fr[].hidden)
    assert_true(fs.mark_shorthand_deprecated("nope", "x") != None)


def test_flg_055_args_len_at_dash_reset() raises:
    """FLG-055 (deviation): each parse starts with args_len_at_dash = -1."""
    var fs = _set()
    _ = fs.parse(["a", "--", "b"])
    assert_equal(fs.args_len_at_dash(), 1)
    _ = fs.parse(["c"])
    assert_equal(fs.args_len_at_dash(), -1)


def test_flg_072_visit_covers_changed_only() raises:
    """FLG-072: visit sees changed flags; visit_all sees all, hidden too."""
    var fs = _set()
    _ = fs.bool("a", False, "a")
    _ = fs.bool("b", False, "b")
    fs.lookup("b").value()[].hidden = True
    _ = fs.parse(["--a"])
    var seen = List[String]()
    var all_seen = List[String]()

    @parameter
    def on_changed(f: FlagRef) raises:
        seen.append(f[].name)

    @parameter
    def on_all(f: FlagRef) raises:
        all_seen.append(f[].name)

    fs.visit[on_changed]()
    fs.visit_all[on_all]()
    assert_equal(len(seen), 1)
    assert_equal(seen[0], "a")
    assert_equal(len(all_seen), 2)


def test_flg_032_193_194_callback_flags() raises:
    """FLG-032, FLG-193, FLG-194: func records every occurrence's value;
    boolfunc takes `--flag` as "true"; both stringify to ""."""
    var fs = _set()
    var f = fs.func("flag1", "usage message", "f")
    var b = fs.bool_func("flag2", "bool usage", "b")
    var err = fs.parse(
        ["--flag1", "a", "-f", "b", "--flag1=c", "--flag2", "-b", "--flag2=x"]
    )
    assert_true(err == None)
    assert_equal(len(f[]), 3)
    assert_equal(f[][0], "a")
    assert_equal(f[][1], "b")
    assert_equal(f[][2], "c")
    assert_equal(len(b[]), 3)
    assert_equal(b[][0], "true")
    assert_equal(b[][1], "true")
    assert_equal(b[][2], "x")
    assert_equal(fs.lookup("flag1").value()[].def_value, "")
    var usage = fs.flag_usages()
    assert_true("-f, --flag1 value   usage message" in usage)
    assert_true("-b, --flag2         bool usage" in usage)


def test_flg_240_backquoted_placeholder() raises:
    """FLG-240: the first backquote pair names the placeholder and is removed
    from the usage; a single backquote leaves usage alone."""
    var fs = _set()
    _ = fs.string("file", "", "read from `path` or `other`", "")
    _ = fs.string("lone", "", "a ` b", "")
    var u = fs.flag_usages()
    assert_true("--file path     read from path or `other`" in u)
    assert_true("--lone string   a ` b" in u)


def test_flg_245_no_opt_def_val_suffix() raises:
    """FLG-245: string shows [="v"]; bool shows [=v] only when not true;
    count shows [=v] only when not +1."""
    var fs = _set()
    _ = fs.string("s", "", "str flag", "")
    fs.lookup("s").value()[].no_opt_def_val = "x"
    _ = fs.bool("b", False, "bool flag", "")
    fs.lookup("b").value()[].no_opt_def_val = "false"
    _ = fs.count("c", "count flag", "")
    var u = fs.flag_usages()
    assert_true('--s string[="x"]' in u)
    assert_true("--b[=true|false][=false]" in u)
    assert_false("--c[=" in u)


def test_flg_062_shared_flag_two_sets() raises:
    """FLG-062: a flag shared by two sets is looked up consistently in both
    once both get the same normalizer."""
    var a = _set()
    var b = _set()
    _ = a.string("my-flag", "", "shared")
    var fr = a.lookup("my-flag").value()
    b.add_flag_ref(fr)
    a.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    b.set_normalize_func(NormalizerKind.WORD_SEP_DOT)
    assert_true(a.lookup("my_flag") != None)
    assert_true(b.lookup("my_flag") != None)
    assert_true(a.lookup("my.flag") != None)
    assert_true(b.lookup("my-flag") != None)


def test_flg_029_add_flag_keeps_caller_fields() raises:
    """FLG-029: add_flag registers a pre-built Flag and keeps its
    no_opt_def_val and hidden fields."""
    var fs = _set()
    var cell = Binding[Bool](False)
    var flag = Flag(
        "pre",
        "p",
        "pre-built",
        FlagValue(BoolValue(cell.copy())),
        "false",
        False,
        "true",
        "",
        True,
        "",
        Dict[String, List[String]](),
    )
    var fr = fs.add_flag(flag^)
    assert_equal(fr[].no_opt_def_val, "true")
    assert_true(fr[].hidden)
    assert_true(fs.lookup("pre") != None)
    assert_true(fs.shorthand_lookup("p") != None)


def test_flg_162_165_custom_value() raises:
    """FLG-162: every `--v=1 -v2 -v 3` occurrence is a set call; FLG-163: a
    bool-like custom value never takes the next token; FLG-164: a rejected
    value's error text is kept verbatim; FLG-165: the tri-state example."""
    var fs = _set()
    var many = fs.custom("v", "", "list value", "v")
    var err = fs.parse(["--v=1", "-v2", "-v", "3"])
    assert_true(err == None)
    assert_equal(len(many[1][]), 3)
    assert_equal(many[1][][2], "3")

    var tri = _set()
    var allowed: List[String] = ["true", "false", "maybe"]
    var t = tri.custom(
        "tristate",
        "false",
        "tri-state",
        "t",
        allowed,
        True,
        "invalid tri-state",
        "tristate",
    )
    assert_true(tri.parse(["--tristate=maybe"]) == None)
    assert_equal(t[0][], "maybe")
    var tri2 = _set()
    var t2 = tri2.custom(
        "tristate",
        "false",
        "tri-state",
        "t",
        allowed,
        True,
        "invalid tri-state",
        "tristate",
    )
    assert_true(
        tri2.parse(["--tristate", "x"]) == None
    )  # bool-like: `x` is a positional
    assert_equal(t2[0][], "true")
    assert_equal(len(tri2.args()), 1)
    var tri3 = _set()
    var t3 = tri3.custom(
        "tristate",
        "false",
        "tri-state",
        "t",
        allowed,
        True,
        "invalid tri-state",
        "tristate",
    )
    assert_true(tri3.parse(["-t"]) == None)
    assert_equal(t3[0][], "true")
    var tri4 = _set()
    var t4 = tri4.custom(
        "tristate",
        "false",
        "tri-state",
        "t",
        allowed,
        True,
        "invalid tri-state",
        "tristate",
    )
    assert_true(tri4.parse(["--tristate=false"]) == None)
    assert_equal(t4[0][], "false")
    var tri5 = _set()
    _ = tri5.custom(
        "tristate",
        "false",
        "tri-state",
        "t",
        allowed,
        True,
        "invalid tri-state",
        "tristate",
    )
    var bad = tri5.parse(["--tristate=nope"])
    assert_true(bad != None)
    assert_true("invalid tri-state" in bad.value().message())


def test_flg_253_print_defaults_golden() raises:
    """FLG-253: the TestPrintDefaults flag set (22 flags: bool, shorthand,
    backquoted names, NoOptDefVal, IP types, slices, count and custom values,
    one set before rendering) renders byte for byte at width 0."""
    var fs = FlagSet("print defaults test", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.add[KBool]("A", False, "for bootstrapping, allow 'any' type")
    _ = fs.add[KBool]("Alongflagname", False, "disable bounds checking")
    _ = fs.add[KBool]("CCC", True, "a boolean defaulting to true", "C")
    _ = fs.add[KString]("D", "", "set relative `path` for local imports")
    _ = fs.add[KFloat64]("F", 2.7, "a non-zero `number`")
    _ = fs.add[KFloat64]("G", 0.0, "a float that defaults to zero")
    _ = fs.add[KInt]("N", 27, "a non-zero int")
    _ = fs.add[KIntSlice]("Ints", KIntSlice.zero(), "int slice with zero default")
    _ = fs.add[KIP]("IP", KIP.zero(), "IP address with no default")
    _ = fs.add[KIPMask]("IPMask", KIPMask.zero(), "Netmask address with no default")
    _ = fs.add[KIPNet]("IPNet", KIPNet.zero(), "IP network with no default")
    _ = fs.add[KInt]("Z", 0, "an int that defaults to zero")
    _ = fs.add[KDuration]("maxT", KDuration.zero(), "set `timeout` for dial")
    _ = fs.add[KString]("ND1", "foo", "a string with NoOptDefVal")
    fs.lookup("ND1").value()[].no_opt_def_val = "bar"
    _ = fs.add[KInt]("ND2", 1234, "a `num` with NoOptDefVal")
    fs.lookup("ND2").value()[].no_opt_def_val = "4321"
    _ = fs.add[KInt]("EEE", 4321, "a `num` with NoOptDefVal", "E")
    fs.lookup("EEE").value()[].no_opt_def_val = "1234"
    _ = fs.add[KStringSlice](
        "StringSlice", KStringSlice.zero(), "string slice with zero default"
    )
    _ = fs.add[KStringArray](
        "StringArray", KStringArray.zero(), "string array with zero default"
    )
    _ = fs.add[KCount]("verbose", 0, "verbosity", "v")
    fs.lookup("verbose").value()[].no_opt_def_val = "+1"
    _ = fs.custom("custom", "", "custom Value implementation")
    _ = fs.custom("customP", "10", "a VarP with default")
    _ = fs.custom(
        "custom-with-val",
        "",
        "custom value which has been set from command line while help is shown",
    )
    assert_true(fs.parse(["--custom-with-val", "3"]) == None)
    with open("tests/goldens/pflag/usage/print_defaults.w0.golden", "r") as f:
        assert_equal(fs.flag_usages_wrapped(0), f.read())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
