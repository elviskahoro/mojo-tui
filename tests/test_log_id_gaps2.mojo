"""LOG-050, 069, 070, 101, 108, 114, 121: key names, level styles, JSON shape."""

from std.testing import TestSuite, assert_equal

from tui.gocompat import GoTime
from tui.style import Style
from tui.style.color import PROFILE_TRUECOLOR
from tui.log import (
    CallerFormatter,
    TimeFunction,
    Level,
    INFO,
    Logger,
    default_styles,
    Options,
    SINK_BUFFER,
    SINK_STDERR,
    JSON,
    LOGFMT,
    TEXT,
)
from tui.log.value import Value, v_str


def _kv(a: String, b: String) -> List[Value]:
    var l = List[Value]()
    l.append(v_str(a))
    l.append(v_str(b))
    return l^


def _ts(fmt: Int) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.time_fn = TimeFunction.fixed(GoTime(2, 1, 1, 0, 0, 0, 0, 0))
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


def _json(prefix: String = "") raises -> Logger:
    var o = Options()
    o.formatter = JSON
    o.prefix = prefix
    return Logger(SINK_BUFFER, o^)


def test_log_101_json_prefix_field() raises:
    """LOG-101: JSON carries level, prefix and msg keys in order."""
    var l = _json("prefix")
    l.info("info")
    assert_equal(l.output(), '{"level":"info","prefix":"prefix","msg":"info"}\n')


def test_log_108_json_empty_message() raises:
    """LOG-108: an empty message is omitted from JSON."""
    var l = _json()
    l.info("")
    assert_equal(l.output(), '{"level":"info"}\n')


def test_log_121_logfmt_timestamp_default() raises:
    """LOG-121: logfmt timestamp uses the default layout, quoted."""
    var o = Options()
    o.formatter = LOGFMT
    o.report_timestamp = True
    o.time_fn = TimeFunction.fixed(GoTime(2023, 9, 14, 13, 45, 30, 123456789, 0))
    var l = Logger(SINK_BUFFER, o^)
    l.info("info")
    assert_equal(l.output(), 'time="2023/09/14 13:45:30" level=info msg=info\n')


def test_log_069_level_style_removed() raises:
    """LOG-069: removing a level style drops the level badge."""
    var l = Logger(SINK_BUFFER, Options())
    var st = default_styles()
    st.remove_level_style(INFO.value)
    l.set_styles(st)
    l.info("m", _kv("k", "v"))
    assert_equal(l.output(), "m k=v\n")


def test_log_070_custom_level_style() raises:
    """LOG-070: a styled custom level renders its style (Bold FUNKY)."""
    var o = Options()
    o.level = Level(1234)
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_TRUECOLOR)
    var st = default_styles()
    st.set_level_style(1234, Style().bold(True).set_string("FUNKY"))
    l.set_styles(st)
    l.log(Level(1234), v_str("foobar"), List[Value]())
    assert_equal(l.output(), "\x1b[1mFUNKY\x1b[m foobar\n")


def test_log_027_reset_output_goes_to_stderr() raises:
    """LOG-027: resetting the output leaves the capture buffer and uses stderr."""
    var l = Logger(SINK_BUFFER, Options())
    l.info("one", List[Value]())
    assert_equal(l.output(), "INFO  one\n")
    l.reset_output()
    assert_equal(l.sink[].kind, SINK_STDERR)
    l.info("two", List[Value]())
    assert_equal(l.output(), "INFO  one\n")


def test_log_138_sub_logger_keeps_fields() raises:
    """LOG-138: a sub-logger built with fields logs them on every record."""
    var o = Options()
    o.level = Level(-4)
    var l = Logger(SINK_BUFFER, o^)
    var sub = l.with_fields(_kv("foo", "bar"))
    sub.debug("test", List[Value]())
    assert_equal(sub.output(), "DEBUG test foo=bar\n")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
