"""LOG-022, LOG-023, LOG-028, LOG-051: option defaults, base fields, the
discard sink and one newline-terminated write per record."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.log import Logger, Options, SINK_BUFFER, SINK_DISCARD
from tui.log.value import v_str


def test_log_022_defaults_short_caller() raises:
    """LOG-022: a missing caller formatter is the short formatter."""
    var o = Options()
    o.report_caller = True
    o.caller_file = "/home/user/project/main.go"
    o.caller_line = 12
    var l = Logger(SINK_BUFFER, o^)
    l.info("hi")
    assert_true("main.go:12" in l.output())
    assert_true("/home/user/project" not in l.output())


def test_log_023_base_fields_kept_in_order() raises:
    """LOG-023: Options.fields are the logger's base fields, verbatim."""
    var o = Options()
    o.fields.append(v_str("b"))
    o.fields.append(v_str("2"))
    o.fields.append(v_str("a"))
    o.fields.append(v_str("1"))
    var l = Logger(SINK_BUFFER, o^)
    l.info("msg")
    assert_equal(l.output(), "INFO  msg b=2 a=1\n")


def test_log_028_discard_sink_short_circuits() raises:
    """LOG-028: a discard sink formats nothing and never raises."""
    var l = Logger(SINK_DISCARD, Options())
    l.info("dropped")
    assert_equal(l.output(), "")


def test_log_051_one_newline_per_record() raises:
    """LOG-051: every record is one line ending in a single newline."""
    var l = Logger(SINK_BUFFER, Options())
    l.info("one")
    l.warn("two")
    var out = l.output()
    assert_equal(out, "INFO  one\nWARN  two\n")
    assert_true(not out.endswith("\n\n"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
