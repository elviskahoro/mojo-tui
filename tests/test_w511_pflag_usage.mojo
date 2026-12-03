"""FLG-242 .. FLG-252: usage formatting incl. column wrapping, against
tests/goldens/pflag/usage (spf13/pflag@d77ebfa, D16). The cases embedded are
those whose flag kinds are bool, int, string or stringToString; the rest of
the usage corpus is covered by the value-kind work (W5.10)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal

from tui.pflag import ErrorHandling, FlagSet, command_line

from tests.pflag_usage_data import usage_cases


def build(
    rows: List[String], start: Int, n: Int, sort: Bool, unhide: Bool
) raises -> FlagSet:
    var fs = FlagSet("test", ErrorHandling.CONTINUE_ON_ERROR)
    fs.sort_flags = sort
    for k in range(n):
        var b = start + k * 8
        var kind = rows[b]
        var name = rows[b + 1]
        var short = rows[b + 2]
        var default = rows[b + 3]
        var usage = rows[b + 4]
        if kind == "bool":
            _ = fs.bool(name, default == "true", usage, short)
        elif kind == "int":
            _ = fs.int(name, Int(default) if default != "" else 0, usage, short)
        elif kind == "string":
            _ = fs.string(name, default, usage, short)
        else:
            _ = fs.string_to_string(name, Dict[String, String](), usage, short)
        var fr = fs.lookup(name)[]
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
        var j = flags_at + n * 8
        var widths = Int(rows[j])
        j += 1
        for _ in range(widths):
            var cols = Int(rows[j])
            var want = rows[j + 1]
            var fs = build(
                rows, flags_at, n, sort, name == "unhidden_deprecated_in_docs"
            )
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
