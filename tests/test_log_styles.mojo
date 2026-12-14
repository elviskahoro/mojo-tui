"""LOG-010, LOG-012, LOG-025, LOG-026, LOG-029, LOG-061, LOG-065..LOG-071,
LOG-088..LOG-090, LOG-128: text styles and colour profiles, byte-compared
against tests/goldens/log/{styles,profiles} (charmbracelet/log@394fd9b)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.gocompat import GoTime
from tui.log import (
    CallerFormatter,
    TimeFunction,
    DEBUG,
    INFO,
    JSON,
    LOGFMT,
    TEXT,
    SINK_BUFFER,
    Level,
    Logger,
    Options,
    default_styles,
    now_utc,
    parse_level,
    v_int,
    v_str,
    Value,
)
from tui.style import Style, color
from tui.style.color import (
    PROFILE_ANSI,
    PROFILE_ANSI256,
    PROFILE_ASCII,
    PROFILE_NOTTY,
    PROFILE_TRUECOLOR,
    Profile,
)

from tests.log_golden_data import goldens_profiles, goldens_styles


def l1(a: Value) -> List[Value]:
    var o = List[Value]()
    o.append(a)
    return o^


def l2(a: Value, b: Value) -> List[Value]:
    var o = l1(a)
    o.append(b)
    return o^


def l4(a: Value, b: Value, c: Value, d: Value) -> List[Value]:
    var o = l2(a, b)
    o.append(c)
    o.append(d)
    return o^


def s(x: String) -> Value:
    return v_str(x)


def none() -> List[Value]:
    return List[Value]()


def new_logger(fmt: Int, p: Profile, var opts: Options) raises -> Logger:
    opts.formatter = fmt
    opts.time_fn = TimeFunction.fixed(GoTime(2023, 9, 14, 13, 45, 30, 123456789, 0))
    opts.caller_fn = CallerFormatter.fixed(String("file.go:1"))
    var l = Logger(SINK_BUFFER, opts)
    l.set_color_profile(p)
    return l^


def value_styled(mut l: Logger) raises:
    var st = default_styles()
    st.value = Style().bold(True)
    st.set_value_style("key3", Style().bold(True).underline(True))
    l.set_styles(st)


def c_value_styles_fields(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    value_styled(l)
    l.info("info", l4(s("key1"), s("val1"), s("key2"), s("val2")))
    return l.output()


def c_value_styles_multiline(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    value_styled(l)
    l.error("info", l2(s("key1"), s("val1\nval2")))
    return l.output()


def c_value_styles_multiline_values_key(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    value_styled(l)
    l.info("m", l2(s("key3"), s("a\nb\nc")))
    return l.output()


def c_value_styles_odd(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    value_styled(l)
    var kv = l2(s("key1"), s("val1"))
    kv.append(s("key3"))
    l.info("info", kv)
    return l.output()


def c_value_styles_quoted(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    value_styled(l)
    l.info("m", l4(s("key1"), s("a b"), s("key3"), s("x=y")))
    return l.output()


def c_value_styles_empty(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    value_styled(l)
    l.info("m", l4(s("key1"), s(""), s("key3"), s("")))
    return l.output()


def c_keys_style(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    var st = default_styles()
    st.set_key_style("k", Style().foreground(color("#ff0000")))
    st.key = Style().italic(True)
    st.separator = Style().foreground(color("4"))
    l.set_styles(st)
    l.info("m", l4(s("k"), s("v"), s("other"), s("w")))
    return l.output()


def c_custom_level_funky(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    var st = default_styles()
    st.set_level_style(1234, Style().bold(True).set_string("FUNKY"))
    l.set_styles(st)
    l.set_level(Level(1234))
    l.log(Level(1234), s("foobar"), none())
    return l.output()


def c_custom_level_styled_name_empty(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    var st = default_styles()
    st.set_level_style(2, Style().set_string("TWO"))
    l.set_styles(st)
    l.log(Level(2), s("m"), none())
    return l.output()


def c_level_style_empty_string(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    var st = default_styles()
    st.set_level_style(0, Style())
    l.set_styles(st)
    l.info("m")
    return l.output()


def c_level_style_removed(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    var st = default_styles()
    st.remove_level_style(0)
    l.set_styles(st)
    l.info("m", l2(s("k"), s("v")))
    return l.output()


def c_level_badge_wide(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    var st = default_styles()
    st.set_level_style(0, Style().bold(True).width(5).set_string("INFORMATION"))
    l.set_styles(st)
    l.info("m")
    return l.output()


def c_element_styles(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.report_caller = True
    o.prefix = "p"
    var l = new_logger(fmt, p, o^)
    var st = default_styles()
    st.timestamp = Style().foreground(color("1"))
    st.caller = Style().foreground(color("2"))
    st.prefix = Style().foreground(color("3"))
    st.message = Style().foreground(color("#123456"))
    l.set_styles(st)
    l.info("msg", l2(s("k"), s("v")))
    return l.output()


def c_set_styles_nil(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    var st = default_styles()
    st.key = Style().foreground(color("1"))
    l.set_styles(st)
    l.reset_styles()
    l.info("m", l2(s("k"), s("v")))
    return l.output()


def c_levels_all(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.level = DEBUG
    var l = new_logger(fmt, p, o^)
    l.debug("debug", l2(s("k"), s("v")))
    l.info("info", l2(s("k"), s("v")))
    l.warn("warn", l2(s("k"), s("v")))
    l.error("error", l2(s("k"), s("v")))
    l.print("print", l2(s("k"), s("v")))
    return l.output()


def c_all_elements(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.report_caller = True
    o.prefix = "pre"
    var l = new_logger(fmt, p, o^)
    var kv = l4(s("a"), v_int(1), s("q"), s("x y"))
    kv.append(s("m"))
    kv.append(s("l1\nl2"))
    kv.append(s("z"))
    kv.append(s(""))
    l.info("msg", kv)
    return l.output()


def c_raw_ansi_in_value(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    l.info("\x1b[1mbold\x1b[0m", l2(s("k"), s("\x1b[31mred\x1b[0m")))
    return l.output()


def run_case(name: String, fmt: Int, p: Profile) raises -> String:
    if name == "value_styles_fields":
        return c_value_styles_fields(fmt, p)
    if name == "value_styles_multiline":
        return c_value_styles_multiline(fmt, p)
    if name == "value_styles_multiline_values_key":
        return c_value_styles_multiline_values_key(fmt, p)
    if name == "value_styles_odd":
        return c_value_styles_odd(fmt, p)
    if name == "value_styles_quoted":
        return c_value_styles_quoted(fmt, p)
    if name == "value_styles_empty":
        return c_value_styles_empty(fmt, p)
    if name == "keys_style":
        return c_keys_style(fmt, p)
    if name == "custom_level_funky":
        return c_custom_level_funky(fmt, p)
    if name == "custom_level_styled_name_empty":
        return c_custom_level_styled_name_empty(fmt, p)
    if name == "level_style_empty_string":
        return c_level_style_empty_string(fmt, p)
    if name == "level_style_removed":
        return c_level_style_removed(fmt, p)
    if name == "level_badge_wide":
        return c_level_badge_wide(fmt, p)
    if name == "element_styles":
        return c_element_styles(fmt, p)
    if name == "set_styles_nil":
        return c_set_styles_nil(fmt, p)
    if name == "levels_all":
        return c_levels_all(fmt, p)
    if name == "all_elements":
        return c_all_elements(fmt, p)
    if name == "raw_ansi_in_value":
        return c_raw_ansi_in_value(fmt, p)
    raise Error("unknown case " + name)


def load(area: String) -> Dict[String, String]:
    var gs: List[String]
    if area == "styles":
        gs = goldens_styles()
    else:
        gs = goldens_profiles()
    var d = Dict[String, String]()
    for i in range(0, len(gs), 2):
        d[gs[i]] = gs[i + 1]
    return d^


def check(area: String, name: String, gs: Dict[String, String]) raises:
    var fmts = List[String]()
    fmts.append("text")
    fmts.append("json")
    fmts.append("logfmt")
    var profs = List[String]()
    profs.append("notty")
    profs.append("ascii")
    profs.append("ansi")
    profs.append("ansi256")
    profs.append("truecolor")
    var seen = 0
    for f in fmts:
        for pn in profs:
            var key = area + "/" + name + "/" + f + "." + pn
            if key not in gs:
                continue
            var fmt = TEXT
            if f == "json":
                fmt = JSON
            elif f == "logfmt":
                fmt = LOGFMT
            var prof = PROFILE_NOTTY
            if pn == "ascii":
                prof = PROFILE_ASCII
            elif pn == "ansi":
                prof = PROFILE_ANSI
            elif pn == "ansi256":
                prof = PROFILE_ANSI256
            elif pn == "truecolor":
                prof = PROFILE_TRUECOLOR
            assert_equal(run_case(name, fmt, prof), gs[key], key)
            seen += 1
    assert_true(seen > 0, "no golden for " + name)


def test_log_styles_goldens() raises:
    """LOG-010, LOG-012, LOG-029, LOG-065..LOG-071, LOG-073, LOG-082,
    LOG-083, LOG-086, LOG-088, LOG-090: styled text records."""
    var gs = load("styles")
    check("styles", "value_styles_fields", gs)
    check("styles", "value_styles_multiline", gs)
    check("styles", "value_styles_multiline_values_key", gs)
    check("styles", "value_styles_odd", gs)
    check("styles", "value_styles_quoted", gs)
    check("styles", "value_styles_empty", gs)
    check("styles", "keys_style", gs)
    check("styles", "custom_level_funky", gs)
    check("styles", "custom_level_styled_name_empty", gs)
    check("styles", "level_style_empty_string", gs)
    check("styles", "level_style_removed", gs)
    check("styles", "level_badge_wide", gs)
    check("styles", "element_styles", gs)
    check("styles", "set_styles_nil", gs)


def test_log_profiles_goldens() raises:
    """LOG-025, LOG-026, LOG-061, LOG-089, LOG-128: the profile writer."""
    var gs = load("profiles")
    check("profiles", "levels_all", gs)
    check("profiles", "all_elements", gs)
    check("profiles", "raw_ansi_in_value", gs)


def test_log_levels() raises:
    """LOG-001, LOG-002, LOG-003, LOG-004, LOG-005: level values, names and
    `parse_level`."""
    assert_equal(DEBUG.value, -4)
    assert_equal(INFO.value, 0)
    assert_equal(Level(4).name(), "warn")
    assert_equal(Level(8).name(), "error")
    assert_equal(Level(12).name(), "fatal")
    assert_equal(Level(7).name(), "")
    assert_equal(parse_level("DeBuG").value, -4)
    assert_equal(parse_level("Info").value, 0)
    assert_equal(parse_level("WARN").value, 4)
    assert_equal(parse_level("FATAL").value, 12)
    var raised = False
    try:
        _ = parse_level("Bogus")
    except e:
        raised = True
        assert_equal(String(e), 'invalid level: "Bogus"')
    assert_true(raised)
    raised = False
    try:
        _ = parse_level("")
    except e:
        raised = True
        assert_equal(String(e), 'invalid level: ""')
    assert_true(raised)


def test_log_options_and_getters() raises:
    """LOG-020, LOG-021, LOG-024, LOG-030, LOG-006, LOG-007, LOG-032."""
    var o = Options()
    assert_equal(o.level.value, 0)  # LOG-002 / LOG-020
    assert_equal(o.prefix, "")
    assert_true(not o.report_timestamp)
    assert_true(not o.report_caller)
    assert_equal(o.formatter, TEXT)
    assert_equal(len(o.fields), 0)
    var l = Logger(SINK_BUFFER, Options())
    assert_equal(l.time_format, "2006/01/02 15:04:05")  # LOG-021
    l.set_level(Level(999))
    assert_equal(l.get_level().value, 999)  # LOG-030
    l.set_prefix("pfx")
    assert_equal(l.get_prefix(), "pfx")
    assert_true(not l.enabled(INFO))  # LOG-006
    l.set_level(Level(-999))
    assert_true(l.enabled(INFO))
    # LOG-032: now_utc folds the zone offset into the civil date.
    var t = now_utc(GoTime(2023, 9, 14, 1, 30, 0, 5, 19800))
    assert_equal(t.year, 2023)
    assert_equal(t.month, 9)
    assert_equal(t.day, 13)
    assert_equal(t.hour, 20)
    assert_equal(t.minute, 0)
    assert_equal(t.offset, 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
