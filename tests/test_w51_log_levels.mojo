"""LOG-001, LOG-002, LOG-003, LOG-004, LOG-005: severity names and parsing."""

from std.testing import TestSuite, assert_equal
from tui.log import Level, parse_level


def test_LOG_001_002_003_levels() raises:
    assert_equal(Level().value, 0)
    assert_equal(String(Level(-4)), "debug")
    assert_equal(String(Level(0)), "info")
    assert_equal(String(Level(4)), "warn")
    assert_equal(String(Level(8)), "error")
    assert_equal(String(Level(12)), "fatal")
    assert_equal(String(Level(500)), "")


def test_LOG_004_005_parse() raises:
    assert_equal(parse_level("DeBuG").value, -4)
    assert_equal(parse_level("INFO").value, 0)
    assert_equal(parse_level("Warn").value, 4)
    assert_equal(parse_level("ERROR").value, 8)
    assert_equal(parse_level("fatal").value, 12)
    try:
        _ = parse_level("Bad")
        raise Error("expected invalid level")
    except e:
        assert_equal(String(e), 'invalid level: "Bad"')


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
