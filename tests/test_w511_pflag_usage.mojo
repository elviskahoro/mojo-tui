"""FLG-242 .. FLG-252: usage formatting incl. column wrapping, against
tests/goldens/pflag/usage (spf13/pflag@d77ebfa, D16). The cases embedded are
every usage case but print_defaults (its own test in test_flg_id_gaps.mojo,
FLG-253), across all value kinds."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal

from tui.pflag import ErrorHandling, FlagSet, command_line
from tui.pflag.values import (
    KBool,
    KBoolSlice,
    KBytesBase64,
    KBytesHex,
    KCount,
    KDuration,
    KDurationSlice,
    KFloat32,
    KFloat32Slice,
    KFloat64,
    KFloat64Slice,
    KIP,
    KIPMask,
    KIPNet,
    KIPNetSlice,
    KIPSlice,
    KInt,
    KInt16,
    KInt32,
    KInt32Slice,
    KInt64,
    KInt64Slice,
    KInt8,
    KIntSlice,
    KString,
    KStringArray,
    KStringSlice,
    KStringToInt,
    KStringToInt64,
    KStringToString,
    KTime,
    KUint,
    KUint16,
    KUint32,
    KUint64,
    KUint8,
    KUintSlice,
    fv_set,
    fv_string,
)


from tests.pflag_usage_data import usage_cases


def build(
    rows: List[String], start: Int, n: Int, sort: Bool, unhide: Bool
) raises -> FlagSet:
    var fs = FlagSet("test", ErrorHandling.CONTINUE_ON_ERROR)
    fs.sort_flags = sort
    for k in range(n):
        var b = start + k * 10
        var kind = rows[b]
        var name = rows[b + 1]
        var short = rows[b + 2]
        var default = rows[b + 3]
        var usage = rows[b + 4]
        if kind == "count":
            _ = fs.count(name, usage, short)
        elif kind == "func":
            _ = fs.func(name, usage, short)
        elif kind == "boolfunc":
            _ = fs.bool_func(name, usage, short)
        elif kind == "custom":
            _ = fs.custom(name, default, usage, short)
        elif kind == "custom_bool":
            _ = fs.custom(
                name, default, usage, short, List[String](), True, "", "custom_bool"
            )
        elif kind == "tristate":
            _ = fs.custom(
                name, default, usage, short, List[String](), True, "", "tristate"
            )
        elif kind == "bool":
            _ = fs.add[KBool](name, KBool.zero(), usage, short)
        elif kind == "int":
            _ = fs.add[KInt](name, KInt.zero(), usage, short)
        elif kind == "int8":
            _ = fs.add[KInt8](name, KInt8.zero(), usage, short)
        elif kind == "int16":
            _ = fs.add[KInt16](name, KInt16.zero(), usage, short)
        elif kind == "int32":
            _ = fs.add[KInt32](name, KInt32.zero(), usage, short)
        elif kind == "int64":
            _ = fs.add[KInt64](name, KInt64.zero(), usage, short)
        elif kind == "uint":
            _ = fs.add[KUint](name, KUint.zero(), usage, short)
        elif kind == "uint8":
            _ = fs.add[KUint8](name, KUint8.zero(), usage, short)
        elif kind == "uint16":
            _ = fs.add[KUint16](name, KUint16.zero(), usage, short)
        elif kind == "uint32":
            _ = fs.add[KUint32](name, KUint32.zero(), usage, short)
        elif kind == "uint64":
            _ = fs.add[KUint64](name, KUint64.zero(), usage, short)
        elif kind == "float32":
            _ = fs.add[KFloat32](name, KFloat32.zero(), usage, short)
        elif kind == "float64":
            _ = fs.add[KFloat64](name, KFloat64.zero(), usage, short)
        elif kind == "string":
            _ = fs.add[KString](name, KString.zero(), usage, short)
        elif kind == "duration":
            _ = fs.add[KDuration](name, KDuration.zero(), usage, short)
        elif kind == "ip":
            _ = fs.add[KIP](name, KIP.zero(), usage, short)
        elif kind == "ipMask":
            _ = fs.add[KIPMask](name, KIPMask.zero(), usage, short)
        elif kind == "ipNet":
            _ = fs.add[KIPNet](name, KIPNet.zero(), usage, short)
        elif kind == "bytesHex":
            _ = fs.add[KBytesHex](name, KBytesHex.zero(), usage, short)
        elif kind == "bytesBase64":
            _ = fs.add[KBytesBase64](name, KBytesBase64.zero(), usage, short)
        elif kind == "time":
            _ = fs.add[KTime](name, KTime.zero(), usage, short)
        elif kind == "boolSlice":
            _ = fs.add[KBoolSlice](name, KBoolSlice.zero(), usage, short)
        elif kind == "intSlice":
            _ = fs.add[KIntSlice](name, KIntSlice.zero(), usage, short)
        elif kind == "int32Slice":
            _ = fs.add[KInt32Slice](name, KInt32Slice.zero(), usage, short)
        elif kind == "int64Slice":
            _ = fs.add[KInt64Slice](name, KInt64Slice.zero(), usage, short)
        elif kind == "uintSlice":
            _ = fs.add[KUintSlice](name, KUintSlice.zero(), usage, short)
        elif kind == "float32Slice":
            _ = fs.add[KFloat32Slice](name, KFloat32Slice.zero(), usage, short)
        elif kind == "float64Slice":
            _ = fs.add[KFloat64Slice](name, KFloat64Slice.zero(), usage, short)
        elif kind == "durationSlice":
            _ = fs.add[KDurationSlice](name, KDurationSlice.zero(), usage, short)
        elif kind == "ipSlice":
            _ = fs.add[KIPSlice](name, KIPSlice.zero(), usage, short)
        elif kind == "ipNetSlice":
            _ = fs.add[KIPNetSlice](name, KIPNetSlice.zero(), usage, short)
        elif kind == "stringSlice":
            _ = fs.add[KStringSlice](name, KStringSlice.zero(), usage, short)
        elif kind == "stringArray":
            _ = fs.add[KStringArray](name, KStringArray.zero(), usage, short)
        elif kind == "stringToString":
            _ = fs.add[KStringToString](name, KStringToString.zero(), usage, short)
        elif kind == "stringToInt":
            _ = fs.add[KStringToInt](name, KStringToInt.zero(), usage, short)
        elif kind == "stringToInt64":
            _ = fs.add[KStringToInt64](name, KStringToInt64.zero(), usage, short)
        else:
            raise Error("usage test: unknown kind " + kind)
        var fr = fs.lookup(name)[]
        # A typed default is applied through the value, then DefValue is
        # re-read (FLG-020: captured at definition).
        if (
            default != ""
            and kind != "custom"
            and kind != "custom_bool"
            and kind != "tristate"
        ):
            fv_set(fr[].value, default)
            fr[].def_value = fv_string(fr[].value)
        if rows[b + 8] == "1":
            fr[].no_opt_def_val = rows[b + 9]
        if rows[b + 5] == "1":
            fr[].hidden = True
        if rows[b + 6] != "":
            # MarkDeprecated also hides the flag from usage.
            fr[].deprecated = rows[b + 6]
            fr[].hidden = not unhide
        if rows[b + 7] != "":
            fr[].shorthand_deprecated = rows[b + 7]
    return fs^


def test_flg_242_252_usage_goldens() raises:
    """FLG-242, FLG-243, FLG-244, FLG-246, FLG-247, FLG-249, FLG-250,
    FLG-251, FLG-252: every embedded case at every width."""
    var rows = usage_cases()
    var i = 0
    var total = len(rows)
    var checked = 0
    while i < total:
        var name = rows[i]
        var sort = rows[i + 1] == "1"
        var n = Int(rows[i + 2])
        var flags_at = i + 3
        var j = flags_at + n * 10
        var widths = Int(rows[j])
        j += 1
        for _ in range(widths):
            var cols = Int(rows[j])
            var want = rows[j + 1]
            var fs = build(
                rows, flags_at, n, sort, name == "unhidden_deprecated_in_docs"
            )
            if name == "zero_value_def_text":
                # MANIFEST: DefValue overwritten after definition (FLG-248).
                fs.lookup("s1")[][].def_value = "0"
                fs.lookup("s2")[][].def_value = "false"
                fs.lookup("c1")[][].def_value = "<nil>"
                fs.lookup("i1")[][].def_value = "00"
            assert_equal(fs.flag_usages_wrapped(cols), want, name + " @ " + rows[j])
            checked += 1
            j += 2
        i = j
    assert_equal(checked > 40, True)


def test_flg_260_command_line_is_one_shared_set() raises:
    """FLG-260: `command_line()` is created once and shared by every caller."""
    var a = command_line()
    _ = a[].bool("shared-flag", False, "shared across handles")
    var b = command_line()
    assert_equal(b[].lookup("shared-flag") != None, True)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
