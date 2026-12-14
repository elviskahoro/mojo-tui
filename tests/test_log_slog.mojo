"""LOG-190..LOG-197: the slog handler surface (`Logger.handle`, `enabled`,
`with_attrs`, `with_group`), against tests/goldens/log/slog. Group attrs
(LOG-110, LOG-198) are not covered here: the port renders them differently
from upstream (deviation, spec Q7)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.gocompat import GoTime
from tui.log import (
    CallerFormatter,
    TimeFunction,
    DEBUG,
    ERROR,
    INFO,
    JSON,
    LOGFMT,
    SINK_BUFFER,
    TEXT,
    WARN,
    Level,
    Logger,
    Options,
    Record,
    Value,
    v_bool,
    v_duration,
    v_float,
    v_int,
    v_opaque,
    v_str,
    v_time,
    v_uint,
)
from tui.style.color import PROFILE_NOTTY, PROFILE_TRUECOLOR, Profile

from tests.log_golden_data import goldens_slog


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


def fixed() -> GoTime:
    return GoTime(2023, 9, 14, 13, 45, 30, 123456789, 0)


def rec(level: Level, msg: String, attrs: List[Value]) -> Record:
    return Record(fixed(), level, msg, attrs.copy())


def mk(fmt: Int, p: Profile, var o: Options) raises -> Logger:
    o.formatter = fmt
    o.time_fn = TimeFunction.fixed(fixed())
    o.caller_fn = CallerFormatter.fixed(String("file.go:1"))
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(p)
    return l^


def attr_case(name: String, v: Value, key: String, mut l: Logger) raises:
    l.handle(rec(INFO, "message", l2(s(key), v)))


def run_case(name: String, fmt: Int, p: Profile) raises -> String:
    var o = Options()
    if name == "simple_levels":
        o.level = DEBUG
        var l = mk(fmt, p, o^)
        l.handle(rec(DEBUG, "slog debug", none()))
        l.handle(rec(INFO, "slog info", none()))
        l.handle(rec(WARN, "slog warn", l2(s("foo"), s("bar"))))
        l.handle(rec(ERROR, "slog error", l2(s("foo"), s("bar"))))
        return l.output()
    if name == "enabled_filter":
        var l = mk(fmt, p, o^)
        l.handle(rec(DEBUG, "dropped", none()))
        l.handle(rec(INFO, "kept", none()))
        return l.output()
    if name == "record_time":
        o.report_timestamp = True
        var l = mk(fmt, p, o^)
        l.handle(rec(INFO, "timed", none()))
        l.handle(Record(GoTime(1, 1, 1, 0, 0, 0, 0, 0), INFO, "untimed", none()))
        return l.output()
    if name == "no_pc_no_caller":
        o.report_caller = True
        var l = mk(fmt, p, o^)
        l.handle(rec(INFO, "m", none()))
        return l.output()
    if name == "with_attrs":
        var l = mk(fmt, p, o^)
        var c = l.with_attrs(l2(s("a"), s("b")))
        c.handle(rec(INFO, "message", l2(s("foo"), s("bar"))))
        return c.output()
    if name == "with_attrs_chain":
        var l = mk(fmt, p, o^)
        var c = l.with_attrs(l2(s("a"), v_int(1))).with_attrs(l2(s("b"), v_int(2)))
        c.handle(rec(INFO, "m", l2(s("c"), v_int(3))))
        return c.output()
    if name == "with_group":
        var l = mk(fmt, p, o^)
        var c = l.with_group("charm").with_group("bracelet")
        c.handle(rec(INFO, "message", l2(s("k"), s("v"))))
        return c.output()
    if name == "with_group_empty_message":
        var l = mk(fmt, p, o^)
        var c = l.with_group("charm").with_group("bracelet")
        c.handle(rec(INFO, "", none()))
        return c.output()
    if name == "with_group_existing_prefix":
        o.prefix = "app"
        var l = mk(fmt, p, o^)
        var c = l.with_group("db")
        c.handle(rec(INFO, "m", none()))
        return c.output()
    if name == "custom_level_500_at_600":
        o.level = Level(600)
        var l = mk(fmt, p, o^)
        l.handle(rec(Level(500), "foo", none()))
        return l.output()
    if name == "custom_level_500_at_100":
        o.level = Level(100)
        var l = mk(fmt, p, o^)
        l.handle(rec(Level(500), "foo", none()))
        return l.output()
    if name == "group_attr_empty":
        var l = mk(fmt, p, o^)
        l.handle(rec(INFO, "message", l2(s("k"), s("v"))))
        return l.output()
    if name == "logger_frontend":
        var l = mk(fmt, p, o^)
        var kv = l2(s("n"), v_int(1))
        kv.append(s("s"))
        kv.append(s("x"))
        l.handle(rec(INFO, "message", kv))
        return l.output()
    var l = mk(fmt, p, o^)
    if name == "attr_any":
        attr_case(name, v_int(42), "any", l)
    elif name == "attr_bool":
        attr_case(name, v_bool(False), "bool", l)
    elif name == "attr_duration":
        attr_case(name, v_duration(10800000000000, True), "duration", l)
    elif name == "attr_float64":
        attr_case(name, v_float(123.0), "float64", l)
    elif name == "attr_string":
        attr_case(name, s("hello"), "string", l)
    elif name == "attr_time":
        attr_case(name, v_time(GoTime(1970, 1, 1, 0, 0, 0, 0, 0), True), "_time", l)
    elif name == "attr_uint64":
        attr_case(name, v_uint(42), "uint64", l)
    elif name == "attr_log_valuer_int":
        attr_case(name, v_opaque("{{[] 42 4}}", "42"), "lv", l)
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
        var key = "slog/" + name + "/" + v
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


def test_log_slog_handler() raises:
    """LOG-190, LOG-191, LOG-192, LOG-193, LOG-194, LOG-195, LOG-196,
    LOG-197, LOG-042: handler records match direct-call output."""
    var raw = goldens_slog()
    var gs = Dict[String, String]()
    for i in range(0, len(raw), 2):
        gs[raw[i]] = raw[i + 1]
    var names = List[String]()
    names.append("simple_levels")
    names.append("enabled_filter")
    names.append("record_time")
    names.append("no_pc_no_caller")
    names.append("with_attrs")
    names.append("with_attrs_chain")
    names.append("with_group")
    names.append("with_group_empty_message")
    names.append("with_group_existing_prefix")
    names.append("custom_level_500_at_600")
    names.append("custom_level_500_at_100")
    names.append("group_attr_empty")
    names.append("logger_frontend")
    names.append("attr_any")
    names.append("attr_bool")
    names.append("attr_duration")
    names.append("attr_float64")
    names.append("attr_string")
    names.append("attr_time")
    names.append("attr_uint64")
    names.append("attr_log_valuer_int")
    for n in names:
        check(n, gs)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
