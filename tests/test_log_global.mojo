"""LOG-170, LOG-171, LOG-172, LOG-173, LOG-174, LOG-008, LOG-009, LOG-030,
LOG-136: the default logger and package-level wrappers, against
tests/goldens/log/global."""

from std.ffi import external_call, c_int
from std.memory import stack_allocation
from std.reflection import call_location
from std.testing import TestSuite, assert_equal

from tui.gocompat import GoTime
from tui.log import (
    CallerFormatter,
    TimeFunction,
    DEBUG,
    FATAL,
    INFO,
    JSON,
    SINK_BUFFER,
    Level,
    Logger,
    Options,
    Value,
    v_int,
    v_str,
)
from tui.log import defaultlog as g
from tui.style.color import PROFILE_NOTTY
from tui.tea.ffi import I64, VoidPtr, join_thread


def fresh(report_ts: Bool) raises:
    var o = Options()
    o.report_timestamp = report_ts
    o.time_fn = TimeFunction.fixed(GoTime(2, 1, 1, 0, 0, 0, 0, 0))
    o.caller_fn = CallerFormatter.fixed(String("file.go:1"))
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    g.set_default(l)


def out() raises -> String:
    return g.default().output()


def kv(k: String, v: Int) -> List[Value]:
    var o = List[Value]()
    o.append(v_str(k))
    o.append(v_int(v))
    return o^


def test_log_global_with() raises:
    """LOG-172, LOG-173."""
    fresh(True)
    var fields = List[Value]()
    fields.append(v_str("foo"))
    fields.append(v_str("bar"))
    var c = g.with_fields(fields)
    c.info("info")
    assert_equal(out(), "0002/01/01 00:00:00 INFO  info foo=bar\n")


def test_log_global_json_formatter() raises:
    """LOG-174."""
    fresh(False)
    g.set_formatter(JSON)
    g.info("info")
    assert_equal(out(), '{"level":"info","msg":"info"}\n')


def test_log_global_package_functions() raises:
    """LOG-172."""
    fresh(False)
    g.set_level(DEBUG)
    g.debug("d", kv("k", 1))
    g.info("i")
    g.warn("w")
    g.error("e")
    g.print("p")
    g.log(INFO, "l")
    assert_equal(out(), "DEBUG d k=1\nINFO  i\nWARN  w\nERROR e\np\nINFO  l\n")


def test_log_global_prefix_and_with_prefix() raises:
    """LOG-030, LOG-136, LOG-172."""
    fresh(False)
    g.set_prefix("a")
    g.info("m")
    var c = g.with_prefix("b")
    c.info("m")
    assert_equal(out(), "INFO  a: m\nINFO  b: m\n")
    assert_equal(g.get_prefix(), "a")
    assert_equal(g.get_level().value, 0)


def test_log_global_levels() raises:
    """LOG-008, LOG-009."""
    fresh(False)
    g.set_level(Level(500))
    g.log(Level(500), "foo")
    assert_equal(out(), "foo\n")
    fresh(False)
    g.set_level(FATAL)
    g.print("p")
    assert_equal(out(), "p\n")


def test_log_global_default_is_created_once() raises:
    """LOG-170, LOG-171: set_default replaces, default() returns the same."""
    fresh(False)
    g.set_prefix("x")
    assert_equal(g.default().get_prefix(), "x")


@always_inline
def here() -> Int:
    return call_location().line()


def test_log_global_caller_is_user_site() raises:
    """LOG-154: package-level wrappers report the user's call site."""
    var o = Options()
    o.report_caller = True
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    g.set_default(l)
    var n = here()
    g.info("hi")
    assert_equal(out(), "INFO  <tests/test_log_global.mojo:" + String(n + 1) + "> hi\n")


def _global_worker(arg: VoidPtr) -> VoidPtr:
    for _ in range(30):
        try:
            g.info("conc")
            g.set_level(INFO)
            _ = g.get_level()
        except:
            pass
    return arg


def test_log_global_concurrent_wrappers() raises:
    """LOG-145: package-level wrappers are safe from several threads."""
    fresh(False)
    var tids = List[I64]()
    var dummy = stack_allocation[1, I64]()
    for _ in range(4):
        var slot = stack_allocation[1, I64]()
        var rc = external_call["pthread_create", c_int](
            slot, Optional[VoidPtr](None), _global_worker, dummy
        )
        assert_equal(Int(rc), 0)
        tids.append(slot[])
    for t in tids:
        join_thread(t)
    var lines = out().split("\n")
    assert_equal(len(lines), 4 * 30 + 1)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
