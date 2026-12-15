"""LOG-054, 111, 114, 135, 137, 143, 144, 157, 187 (issue #53 coverage gaps).

LOG-137 and LOG-143 are covered by construction (see the docstrings).
LOG-013 and LOG-175 (fatal exits with status 1, also when the record is
filtered) are asserted as subprocess goldens by scripts/run_log_process_goldens.py
against tests/goldens/log/fatal/*.json (run from scripts/test.sh)."""

from std.reflection import call_location
from std.testing import TestSuite, assert_equal, assert_true

from tui.log import (
    DEBUG,
    INFO,
    JSON,
    SINK_BUFFER,
    Logger,
    Options,
    StdLogWriter,
    Value,
    v_bool,
    v_int,
    v_str,
)
from tui.log.value import v_map
from tui.style import Style, color
from tui.style.color import PROFILE_NOTTY, PROFILE_TRUECOLOR
from tui.log import default_styles


def _json() raises -> Logger:
    var o = Options()
    o.formatter = JSON
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    return l^


def test_log_054_preformatted_message_no_fields() raises:
    """LOG-054: a formatted message is the msg with no fields, and is
    filtered by level (the Mojo port has no printf; callers format first)."""
    var l = _json()
    l.debug("n=" + String(3))
    assert_equal(l.output(), "")
    l.info("n=" + String(3))
    assert_equal(l.output(), '{"level":"info","msg":"n=3"}\n')


def test_log_054_logf() raises:
    """LOG-054: logf formats then logs with no fields; filtered by level."""
    var l = _json()
    var a = List[String]()
    a.append("x")
    a.append("3")
    l.logf(DEBUG, "dropped %s", a)
    assert_equal(l.output(), "")
    l.logf(INFO, "k=%s n=%d 100%% é", a)
    assert_equal(l.output(), '{"level":"info","msg":"k=x n=3 100% é"}\n')


def test_log_111_resolved_values() raises:
    """LOG-111: resolved LogValuer values encode as the plain value / group."""
    var l = _json()
    var kv = List[Value]()
    kv.append(v_str("key"))
    kv.append(v_int(42))
    l.info("msg", kv)
    var ks = List[String]()
    ks.append("first")
    ks.append("last")
    var vs = List[Value]()
    vs.append(v_str("hello"))
    vs.append(v_str("world"))
    var kv2 = List[Value]()
    kv2.append(v_str("key"))
    kv2.append(v_map(ks, vs))
    l.info("msg", kv2)
    assert_equal(
        l.output(),
        '{"level":"info","msg":"msg","key":42}\n'
        + '{"level":"info","msg":"msg","key":{"first":"hello","last":"world"}}\n',
    )


def test_log_114_keys_stringified() raises:
    """LOG-114: non-string keys are stringified then JSON-encoded."""
    var l = _json()
    var kv = List[Value]()
    kv.append(v_int(1))
    kv.append(v_str("a"))
    kv.append(v_bool(True))
    kv.append(v_str("b"))
    l.info("m", kv)
    assert_equal(l.output(), '{"level":"info","msg":"m","1":"a","true":"b"}\n')


def test_log_135_styles_deep_copied() raises:
    """LOG-135 (deviation): a sub-logger snapshots styles by value, so later
    changes to the parent's style maps do not reach it."""
    var o = Options()
    var p = Logger(SINK_BUFFER, o^)
    p.set_color_profile(PROFILE_TRUECOLOR)
    var kv = List[Value]()
    kv.append(v_str("k"))
    kv.append(v_str("v"))
    var child = p.with_fields(kv)
    var st = default_styles()
    st.set_key_style("k", Style().foreground(color("1")))
    p.set_styles(st)
    child.info("m")
    var co = child.output()
    var child_all = String(co)
    var c2 = p.with_fields(kv)
    c2.info("m")
    var po = c2.output()
    assert_true(po.count("\x1b[") > child_all.count("\x1b["))


def test_log_137_helpers_not_inherited() raises:
    """LOG-137: N/A; no helper registry exists, so a sub-logger inherits
    nothing but configuration (LOG-133)."""
    var l = _json()
    var kv = List[Value]()
    kv.append(v_str("a"))
    kv.append(v_int(1))
    var c = l.with_fields(kv)
    assert_equal(len(l.fields), 0)
    assert_equal(len(c.fields), 2)


def test_log_143_level_setters_per_handle() raises:
    """LOG-143: configuration is by value per handle; the shared sink is
    mutex-guarded (tests/test_log_concurrency.mojo), so setters cannot race
    a record being written."""
    var l = _json()
    var c = l.with_fields(List[Value]())
    c.set_level(DEBUG)
    assert_equal(c.get_level().value, DEBUG.value)
    assert_equal(l.get_level().value, INFO.value)
    l.set_prefix("p")
    assert_equal(l.get_prefix(), "p")
    assert_equal(c.get_prefix(), "")


def test_log_144_filter_does_not_take_lock() raises:
    """LOG-144: a filtered record returns without touching the sink lock."""
    var l = _json()
    l.sink[].lock()
    l.debug("filtered")  # would deadlock if the lock were taken
    l.sink[].unlock()
    assert_equal(l.output(), "")


def test_log_157_caller_offset() raises:
    """LOG-157: an outer frame is reported by passing its location."""
    var o = Options()
    o.report_caller = True
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    l.log_at(INFO, v_str("x"), List[Value](), "a/b/outer.mojo", 12)
    assert_equal(l.output(), "INFO  <b/outer.mojo:12> x\n")


def test_log_187_stdlog_caller() raises:
    """LOG-187: the adapter reports the user's write call."""
    var o = Options()
    o.report_caller = True
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    var w = StdLogWriter(l^)
    var n = call_location().line()
    _ = w.write("hello\n")
    assert_equal(
        w.logger.output(),
        "INFO  <tests/test_log_gaps_w52.mojo:" + String(n + 1) + "> hello\n",
    )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
