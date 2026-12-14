"""LOG-130..LOG-136: fields, sub-loggers and prefixes, byte-compared against
tests/goldens/log/sublogger (charmbracelet/log@394fd9b, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.gocompat import GoTime
from tui.log import (
    CallerFormatter,
    TimeFunction,
    ERROR,
    JSON,
    LOGFMT,
    SINK_BUFFER,
    TEXT,
    Logger,
    Options,
    Value,
    v_bool,
    v_int,
    v_str,
)
from tui.style.color import PROFILE_NOTTY, PROFILE_TRUECOLOR, Profile

from tests.log_golden_data import goldens_sublogger


def l1(a: Value) -> List[Value]:
    var o = List[Value]()
    o.append(a)
    return o^


def l2(a: Value, b: Value) -> List[Value]:
    var o = l1(a)
    o.append(b)
    return o^


def s(x: String) -> Value:
    return v_str(x)


def none() -> List[Value]:
    return List[Value]()


def mk(fmt: Int, p: Profile) raises -> Logger:
    var o = Options()
    o.formatter = fmt
    o.time_fn = TimeFunction.fixed(GoTime(2023, 9, 14, 13, 45, 30, 123456789, 0))
    o.caller_fn = CallerFormatter.fixed(String("file.go:1"))
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(p)
    return l^


def run_case(name: String, fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    if name == "with_no_args":
        var c = l.with_fields(none())
        c.info("info")
    elif name == "with_fields":
        var c = l.with_fields(l2(s("foo"), s("bar")))
        c.info("info", l2(s("foobar"), s("baz")))
    elif name == "with_nested":
        var c = l.with_fields(l2(s("a"), v_int(1)))
        var d = c.with_fields(l2(s("b"), v_int(2)))
        d.info("m")
        l.info("p")
    elif name == "with_odd":
        var c = l.with_fields(l1(s("a")))
        c.info("m", l2(s("b"), s("c")))
        var c2 = l.with_fields(l1(s("a")))
        c2.info("m", l1(s("b")))
    elif name == "with_prefix_replaces":
        l.set_prefix("a")
        var c = l.with_prefix("b")
        c.info("m")
        l.info("p")
    elif name == "with_prefix_empty":
        l.set_prefix("a")
        var c = l.with_prefix("")
        c.info("m")
    elif name == "snapshot_config":
        var child = l.with_fields(l2(s("c"), v_int(1)))
        l.set_prefix("P")
        l.set_level(ERROR)
        l.set_report_timestamp(True)
        child.info("child")
        l.info("parent-filtered")
        l.error("parent")
    elif name == "child_setters_isolated":
        var child = l.with_fields(none())
        child.set_prefix("C")
        child.set_formatter(JSON)
        child.info("child")
        l.info("parent")
    elif name == "shared_sink":
        var child = l.with_fields(l2(s("child"), v_bool(True)))
        l.info("1")
        child.info("2")
        l.info("3")
    else:
        raise Error("unknown case " + name)
    return l.output()


def check(name: String, gs: Dict[String, String]) raises:
    var variants = List[String]()
    variants.append("text.notty")
    variants.append("text.truecolor")
    variants.append("json.notty")
    variants.append("logfmt.notty")
    var seen = 0
    for v in variants:
        var key = "sublogger/" + name + "/" + v
        if key in gs:
            var fmt = TEXT
            if v.startswith("json"):
                fmt = JSON
            elif v.startswith("logfmt"):
                fmt = LOGFMT
            var prof = PROFILE_NOTTY
            if v.endswith("truecolor"):
                prof = PROFILE_TRUECOLOR
            assert_equal(run_case(name, fmt, prof), gs[key], key)
            seen += 1
    assert_true(seen > 0, "no golden for " + name)


def test_log_sublogger_goldens() raises:
    """LOG-130, LOG-131, LOG-132, LOG-133, LOG-134, LOG-136, LOG-046."""
    var raw = goldens_sublogger()
    var gs = Dict[String, String]()
    for i in range(0, len(raw), 2):
        gs[raw[i]] = raw[i + 1]
    check("with_no_args", gs)
    check("with_fields", gs)
    check("with_nested", gs)
    check("with_odd", gs)
    check("with_prefix_replaces", gs)
    check("with_prefix_empty", gs)
    check("snapshot_config", gs)
    check("child_setters_isolated", gs)
    check("shared_sink", gs)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
