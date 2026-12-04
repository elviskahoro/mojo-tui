"""LOG-160: without a fixed clock, timestamps come from the wall clock."""

from std.testing import TestSuite, assert_true

from tui.log import Logger, Options, SINK_BUFFER


def test_log_160_real_clock() raises:
    var o = Options()
    o.report_timestamp = True
    var l = Logger(SINK_BUFFER, o^)
    l.info("now")
    var out = l.output()
    # `YYYY/MM/DD HH:MM:SS INFO  now`: a plausible current year, not 1970.
    assert_true(out.startswith("20"), out)
    assert_true(out.endswith(" INFO  now\n"), out)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
