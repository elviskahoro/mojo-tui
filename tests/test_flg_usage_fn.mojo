"""FLG-006, FLG-131: the storable usage callback kinds."""

from std.testing import TestSuite, assert_equal

from tui.pflag import (
    ErrorHandling,
    FlagSet,
    OutputBuffer,
    UsageFn,
    USAGE_DEFAULTS_ONLY,
    USAGE_SILENT,
    USAGE_TEXT,
)


def _set(buf: OutputBuffer) raises -> FlagSet:
    var fs = FlagSet("prog", ErrorHandling.CONTINUE_ON_ERROR)
    _ = fs.bool("verbose", False, "be loud")
    fs.set_output(buf)
    return fs^


def test_flg_131_default_and_kinds() raises:
    """FLG-131: no callback prints the default; kinds replace it."""
    var b1 = OutputBuffer()
    var fs = _set(b1)
    fs.usage()
    assert_equal(b1.text().startswith("Usage of prog:\n"), True)
    var b2 = OutputBuffer()
    var fs2 = _set(b2)
    fs2.set_usage(UsageFn(USAGE_TEXT, "custom usage\n"))
    fs2.usage()
    assert_equal(b2.text(), "custom usage\n")
    var b3 = OutputBuffer()
    var fs3 = _set(b3)
    fs3.set_usage(UsageFn(USAGE_DEFAULTS_ONLY))
    fs3.usage()
    assert_equal(b3.text(), fs3.flag_usages())
    var b4 = OutputBuffer()
    var fs4 = _set(b4)
    fs4.set_usage(UsageFn(USAGE_SILENT))
    fs4.usage()
    assert_equal(b4.text(), "")


def test_flg_131_help_request_uses_callback() raises:
    """FLG-131: a `--help` request invokes the installed callback."""
    var b = OutputBuffer()
    var fs = _set(b)
    fs.set_usage(UsageFn(USAGE_TEXT, "USAGE-HOOK\n"))
    var err = fs.parse([String("--help")])
    assert_equal(err != None, True)
    assert_equal("USAGE-HOOK" in b.text(), True)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
