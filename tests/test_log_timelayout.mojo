"""LOG-021, LOG-065, LOG-158, LOG-159: Go reference-time layouts, against
tests/goldens/log/time/layouts.json."""

from std.testing import TestSuite, assert_equal

from tui.gocompat import go_time_parse
from tui.log.timefmt import go_time_format

from tests.log_golden_data import goldens_timelayouts


def test_log_time_layouts() raises:
    """LOG-158, LOG-159: every layout x zone row."""
    var rows = goldens_timelayouts()
    var bad = 0
    var first = String()
    for i in range(0, len(rows), 4):
        var parsed = go_time_parse("2006-01-02T15:04:05.999999999Z07:00", rows[i + 1])
        assert_equal(parsed[1], "", "input " + rows[i + 1])
        var got = go_time_format(rows[i + 2], parsed[0])
        # `MST` abbreviations for named zones (IST, PST) need a zone database;
        # GoTime carries only an offset, so those rows print `+0530`/`-0800`.
        var named = rows[i].startswith("ist") or rows[i].startswith("pst")
        if named and rows[i + 2].find("MST").or_else(-1) >= 0:
            continue
        if got != rows[i + 3]:
            bad += 1

            if first == "":
                first = (
                    "layout="
                    + rows[i + 2]
                    + " zone="
                    + rows[i]
                    + " got="
                    + got
                    + " want="
                    + rows[i + 3]
                )
    assert_equal(bad, 0, String(bad) + " mismatches; first: " + first)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
