"""FLG-080, 081, 084, 090, 095, 100, 103, 108, 120: every differential fuzz
row of tests/goldens/pflag/fuzz (spf13/pflag@d77ebfa) replayed on a fresh set,
comparing the error, its kind, the positional args, the dash index, the
changed flags and the printed output."""

from std.testing import TestSuite, assert_equal

from tui.pflag import (
    ErrorHandling,
    FlagErrorKind,
    FlagSet,
    OutputBuffer,
    ParseErrorsAllowlist,
    UnknownFlagsHandling,
)
from tui.pflag.values import (
    KDuration,
    KFloat64,
    KInt,
    KStringSlice,
    KBool,
    KCount,
    KString,
    fv_string,
)

from tests.pflag_fuzz_data import FUZZ_FILES, fuzz_file


def _kind_label(k: FlagErrorKind) -> String:
    if k == FlagErrorKind.UNKNOWN_FLAG:
        return "UNKNOWN_FLAG"
    if k == FlagErrorKind.UNKNOWN_SHORTHAND:
        return "UNKNOWN_SHORTHAND"
    if k == FlagErrorKind.VALUE_REQUIRED:
        return "VALUE_REQUIRED"
    if k == FlagErrorKind.INVALID_VALUE:
        return "INVALID_VALUE"
    if k == FlagErrorKind.INVALID_SYNTAX:
        return "INVALID_SYNTAX"
    if k == FlagErrorKind.HELP:
        return "HELP"
    return "OTHER"


def _fuzz_set(unknown: String, interspersed: Bool) raises -> FlagSet:
    var fs = FlagSet("test", ErrorHandling.CONTINUE_ON_ERROR)
    fs.sort_flags = True
    if not interspersed:
        fs.set_interspersed(False)
    if unknown == "ignore":
        fs.parse_errors_allowlist = ParseErrorsAllowlist(
            False, UnknownFlagsHandling.IGNORE_UNKNOWN_FLAG
        )
    elif unknown == "pass":
        fs.parse_errors_allowlist = ParseErrorsAllowlist(
            False, UnknownFlagsHandling.PASS_UNKNOWN_FLAG_TO_ARGS
        )
    _ = fs.bool("alpha", False, "alpha usage", "a")
    _ = fs.bool("beta", False, "beta usage", "b")
    _ = fs.int("num", 0, "num usage", "n")
    _ = fs.string("name", "", "name usage")
    _ = fs.count("verbose", "verbose usage", "v")
    _ = fs.string("opt", "", "opt usage", "o")
    fs.lookup("opt")[][].no_opt_def_val = "dflt"
    _ = fs.add[KStringSlice]("list", KStringSlice.zero(), "list usage", "s")
    _ = fs.add[KDuration]("dur", KDuration.zero(), "dur usage", "d")
    _ = fs.float64("ratio", 0.0, "ratio usage", "r")
    _ = fs.int("level", 0, "level usage", "x")
    fs.lookup("level")[][].no_opt_def_val = "9"
    var tri: List[String] = ["true", "false", "maybe"]
    _ = fs.custom(
        "tri",
        "false",
        "tri usage",
        "t",
        tri,
        True,
        "strconv.ParseBool: parsing {q}: invalid syntax",
        "tristate",
    )
    _ = fs.bool("old", False, "old usage", "q")
    _ = fs.mark_deprecated("old", "use --alpha")
    _ = fs.mark_shorthand_deprecated("old", "use -a")
    return fs^


def _names() -> List[String]:
    # Sorted, the order the generator writes the changed map in.
    return [
        "alpha",
        "beta",
        "dur",
        "level",
        "list",
        "name",
        "num",
        "old",
        "opt",
        "ratio",
        "tri",
        "verbose",
    ]


def test_flg_fuzz_rows_match_upstream() raises:
    """Every row of every fuzz file: fresh set, parse, compare."""
    var rows = 0
    var bad = String()
    var nbad = 0
    for fi in range(FUZZ_FILES):
        var o = fuzz_file(fi)
        var i = 0
        while i < len(o):
            var file = o[i]
            var unknown = o[i + 1]
            var interspersed = o[i + 2] == "1"
            var nrows = Int(o[i + 3])
            i += 4
            for r in range(nrows):
                var argc = Int(o[i])
                var argv = List[String]()
                for k in range(argc):
                    argv.append(o[i + 1 + k])
                i += 1 + argc
                var want_err = o[i]
                var want_kind = o[i + 1]
                var nargs = Int(o[i + 2])
                i += 3
                var want_args = String()
                for k in range(nargs):
                    want_args += o[i + k] + "\x1f"
                i += nargs
                var want_dash = o[i]
                var nchanged = Int(o[i + 1])
                i += 2
                var want_changed = String()
                for k in range(nchanged):
                    want_changed += o[i + 2 * k] + "=" + o[i + 2 * k + 1] + "\x1f"
                i += 2 * nchanged
                var want_out = o[i]
                i += 1

                var fs = _fuzz_set(unknown, interspersed)
                var buf = OutputBuffer()
                fs.set_output(Optional[OutputBuffer](buf))
                var err = fs.parse(argv)
                var got_err = String()
                var got_kind = String()
                if err != None:
                    got_err = err[].message()
                    got_kind = _kind_label(err[].kind)
                var got_args = String()
                for a in fs.args():
                    got_args += a + "\x1f"
                var got_changed = String()
                var names = _names()
                for n in names:
                    var fr = fs.lookup(n)[]
                    if fr[].changed:
                        got_changed += n + "=" + fv_string(fr[].value) + "\x1f"
                var ok = (
                    got_err == want_err
                    and got_kind == want_kind
                    and got_args == want_args
                    and String(fs.args_len_at_dash()) == want_dash
                    and got_changed == want_changed
                    and fs._output[].text() == want_out
                )
                rows += 1
                if not ok:
                    nbad += 1
                    if nbad <= 5:
                        bad += (
                            "\n"
                            + file
                            + "#"
                            + String(r)
                            + " argv="
                            + String(argc)
                            + " err got=["
                            + got_err
                            + "] want=["
                            + want_err
                            + "]"
                            + " kind got="
                            + got_kind
                            + " want="
                            + want_kind
                            + " args got="
                            + got_args
                            + " want="
                            + want_args
                            + " changed got="
                            + got_changed
                            + " want="
                            + want_changed
                        )
    assert_equal(rows > 4000, True)
    assert_equal(nbad, 0, String(nbad) + " of " + String(rows) + " rows differ:" + bad)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
