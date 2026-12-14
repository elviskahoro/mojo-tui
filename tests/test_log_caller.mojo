"""LOG-043, LOG-066, LOG-150, LOG-151, LOG-152, LOG-153, LOG-040: caller
formatters and caller rendering, against tests/goldens/log/caller."""

from std.reflection import call_location
from std.testing import TestSuite, assert_equal

from tui.gocompat import GoTime
from tui.log import (
    CallerFormatter,
    TimeFunction,
    JSON,
    LOGFMT,
    SINK_BUFFER,
    TEXT,
    Logger,
    Options,
    INFO,
    Value,
    long_caller_formatter,
    v_str,
    short_caller_formatter,
    trim_caller_path,
)
from tui.style.color import PROFILE_NOTTY


def check_fmt(file: String, short: String, long: String) raises:
    assert_equal(short_caller_formatter(file, 52, ""), short)
    assert_equal(long_caller_formatter(file, 52, ""), long)


def test_log_caller_formatters() raises:
    """LOG-150, LOG-151, LOG-152 (caller/formatters.json)."""
    var base = "/home/user/go/src/github.com/charmbracelet/log/text_test.go"
    check_fmt(base, "log/text_test.go:52", base + ":52")
    check_fmt("log/text_test.go", "log/text_test.go:52", "log/text_test.go:52")
    check_fmt("text_test.go", "text_test.go:52", "text_test.go:52")
    check_fmt("a/b", "a/b:52", "a/b:52")
    check_fmt("/a", "/a:52", "/a:52")
    check_fmt("/", "/:52", "/:52")
    check_fmt("", ":52", ":52")
    check_fmt("a//b//c", "/c:52", "a//b//c:52")
    check_fmt(
        "C:\\Users\\x\\proj\\main.go",
        "C:\\Users\\x\\proj\\main.go:52",
        "C:\\Users\\x\\proj\\main.go:52",
    )
    check_fmt(
        "C:/Users/x/proj/main.go", "proj/main.go:52", "C:/Users/x/proj/main.go:52"
    )
    check_fmt("dir/", "dir/:52", "dir/:52")
    check_fmt("/dir/sub/", "sub/:52", "/dir/sub/:52")
    assert_equal(trim_caller_path("a/b/c", 0), "a/b/c")
    assert_equal(trim_caller_path("a/b/c", 1), "c")


def mk(fmt: Int) raises -> Logger:
    var o = Options()
    o.formatter = fmt
    o.report_caller = True
    o.caller_file = "/x/log/text_test.go"
    o.caller_line = 52
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    return l^


def test_log_caller_rendering() raises:
    """LOG-043, LOG-066, LOG-150 (caller/short_formatter_fixed_path), LOG-152."""
    var t = mk(TEXT)
    t.info("info")
    assert_equal(t.output(), "INFO  <log/text_test.go:52> info\n")
    var j = mk(JSON)
    j.info("info")
    assert_equal(
        j.output(), '{"level":"info","caller":"log/text_test.go:52","msg":"info"}\n'
    )
    var f = mk(LOGFMT)
    f.info("info")
    assert_equal(f.output(), "level=info caller=log/text_test.go:52 msg=info\n")
    var lg = mk(TEXT)
    lg.caller_fn = CallerFormatter.long()
    lg.info("info")
    assert_equal(lg.output(), "INFO  </x/log/text_test.go:52> info\n")
    var off = mk(TEXT)
    off.set_report_caller(False)
    off.info("b")
    assert_equal(off.output(), "INFO  b\n")


@always_inline
def here() -> Int:
    return call_location().line()


def capture_logger() raises -> Logger:
    var o = Options()
    o.report_caller = True
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    return l^


def test_log_caller_capture() raises:
    """LOG-154: the reported location is the user's call site."""
    var l = capture_logger()
    var n = here()
    l.info("hi")
    assert_equal(
        l.output(), "INFO  <tests/test_log_caller.mojo:" + String(n + 1) + "> hi\n"
    )
    var m = here()
    l.debug("filtered")
    l.error("boom")
    assert_equal(
        l.output(),
        "INFO  <tests/test_log_caller.mojo:"
        + String(n + 1)
        + "> hi\n"
        + "ERROR <tests/test_log_caller.mojo:"
        + String(m + 2)
        + "> boom\n",
    )


def test_log_caller_log_at_and_none() raises:
    """LOG-155, LOG-156: helpers pass their own caller via `log_at`; an empty
    file means no caller element."""
    var l = capture_logger()
    l.log_at(INFO, v_str("a"), List[Value](), "x/y/z.mojo", 7)
    l.log_at(INFO, v_str("b"), List[Value](), "", 0)
    assert_equal(l.output(), "INFO  <y/z.mojo:7> a\nINFO  b\n")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
