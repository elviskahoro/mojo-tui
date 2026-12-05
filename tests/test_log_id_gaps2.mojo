"""LOG-050: reserved key names are configurable (goldens record_custom_key)."""

from std.testing import TestSuite, assert_equal

from tui.gocompat import GoTime
from tui.log import Logger, Options, SINK_BUFFER, JSON, LOGFMT, TEXT
from tui.log.value import Value, v_str


def _kv(a: String, b: String) -> List[Value]:
    var l = List[Value]()
    l.append(v_str(a))
    l.append(v_str(b))
    return l^


def _ts(fmt: Int) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.time_fixed = GoTime(2, 1, 1, 0, 0, 0, 0, 0)
    o.formatter = fmt
    o.timestamp_key = "other-time"
    var l = Logger(SINK_BUFFER, o^)
    l.info("info")
    return l.output()


def _msg(fmt: Int) raises -> String:
    var o = Options()
    o.formatter = fmt
    o.message_key = "message"
    var l = Logger(SINK_BUFFER, o^)
    l.info("info", _kv("msg", "user"))
    return l.output()


def test_log_050_timestamp_key_json() raises:
    """LOG-050: timestamp key other-time (JSON)."""
    assert_equal(
        _ts(JSON),
        '{"other-time":"0002/01/01 00:00:00","level":"info","msg":"info"}\n',
    )


def test_log_050_timestamp_key_logfmt_text() raises:
    """LOG-050: timestamp key other-time (logfmt, text)."""
    assert_equal(
        _ts(LOGFMT),
        'other-time="0002/01/01 00:00:00" level=info msg=info\n',
    )
    assert_equal(_ts(TEXT), "0002/01/01 00:00:00 INFO  info\n")


def test_log_050_message_key() raises:
    """LOG-050, LOG-048: message key `message`; user `msg` stays a field."""
    assert_equal(_msg(JSON), '{"level":"info","message":"info","msg":"user"}\n')
    assert_equal(_msg(LOGFMT), "level=info message=info msg=user\n")
    assert_equal(_msg(TEXT), "INFO  info msg=user\n")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
