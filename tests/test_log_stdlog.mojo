"""LOG-180..LOG-186, LOG-188: the std-lib adapter, against
tests/goldens/log/stdlog (charmbracelet/log@394fd9b, D16). LOG-184 is a
documented deviation: Fatal and custom force levels log instead of dropping."""

from std.testing import TestSuite, assert_equal

from tui.log import (
    DEBUG,
    ERROR,
    FATAL,
    INFO,
    JSON,
    LOGFMT,
    SINK_BUFFER,
    TEXT,
    WARN,
    Level,
    Logger,
    Options,
    StdLogWriter,
)
from tui.style.color import PROFILE_NOTTY

from tests.log_golden_data import goldens_stdlog


def fmt_of(name: String) -> Int:
    if name.endswith(".json"):
        return JSON
    if name.endswith(".logfmt"):
        return LOGFMT
    return TEXT


def run(key: String, logger_level: Level, has_force: Bool, force: Level) raises:
    var rows = goldens_stdlog()
    var seen = 0
    for i in range(0, len(rows), 4):
        if rows[i] != key:
            continue
        var o = Options()
        o.formatter = fmt_of(key)
        o.level = logger_level
        var l = Logger(SINK_BUFFER, o^)
        l.set_color_profile(PROFILE_NOTTY)
        var w: StdLogWriter
        if has_force:
            w = StdLogWriter(l^, force)
        else:
            w = StdLogWriter(l^)
        var n = w.write(rows[i + 1])
        assert_equal(String(n), rows[i + 2], key + " n for " + rows[i + 1])
        assert_equal(w.logger.output(), rows[i + 3], key + " for " + rows[i + 1])
        seen += 1
    assert_equal(seen > 0, True, "no rows for " + key)


def test_log_stdlog_detect() raises:
    """LOG-180, LOG-181, LOG-182, LOG-186, LOG-183 (detect at Debug)."""
    run("stdlog/detect.text", INFO, False, INFO)
    run("stdlog/detect.json", INFO, False, INFO)
    run("stdlog/detect.logfmt", INFO, False, INFO)
    run("stdlog/detect_debug_level.text", DEBUG, False, INFO)
    run("stdlog/detect_debug_level.json", DEBUG, False, INFO)
    run("stdlog/detect_debug_level.logfmt", DEBUG, False, INFO)


def test_log_stdlog_force() raises:
    """LOG-183, LOG-185: forced levels (zero value == forcing Info)."""
    run("stdlog/force_debug.text", DEBUG, True, DEBUG)
    run("stdlog/force_debug_filtered.text", INFO, True, DEBUG)
    run("stdlog/force_error.text", INFO, True, ERROR)
    run("stdlog/force_warn.text", INFO, True, WARN)
    run("stdlog/force_zero_value.text", INFO, True, INFO)
    run("stdlog/force_zero_value.json", INFO, True, INFO)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
