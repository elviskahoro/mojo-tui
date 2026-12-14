"""LOG-001..LOG-012, LOG-020..LOG-032, LOG-040..LOG-128: levels, options,
record assembly and the three formatters, byte-compared against the goldens
in tests/goldens/log (generated from charmbracelet/log@394fd9b, D16)."""

from std.collections import Dict
from std.testing import TestSuite, assert_equal, assert_true

from tui.gocompat import GoTime
from tui.log import (
    CallerFormatter,
    TimeFunction,
    DEBUG,
    ERROR,
    FATAL,
    INFO,
    JSON,
    LOGFMT,
    NO_LEVEL,
    TEXT,
    SINK_BUFFER,
    WARN,
    Logger,
    Options,
    now_utc,
    parse_level,
    v_float,
    v_int,
    v_bool,
    v_bytes,
    v_duration,
    v_err,
    v_invalid_json,
    v_level,
    v_list,
    v_map,
    v_none,
    v_opaque,
    v_str,
    v_time,
    v_uint,
    Value,
    Level,
)
from tui.style.color import PROFILE_NOTTY, PROFILE_TRUECOLOR, Profile

from tests.log_golden_data import goldens_record


def new_logger(fmt: Int, p: Profile, var opts: Options) raises -> Logger:
    opts.formatter = fmt
    if not opts.time_fn.has_fixed:
        opts.time_fn = TimeFunction.fixed(GoTime(2023, 9, 14, 13, 45, 30, 123456789, 0))
    if not opts.caller_fn.is_fixed():
        opts.caller_fn = CallerFormatter.fixed(String("file.go:1"))
    var l = Logger(SINK_BUFFER, opts)
    l.set_color_profile(p)
    return l^


def l1(a: Value) -> List[Value]:
    var o = List[Value]()
    o.append(a)
    return o^


def l2(a: Value, b: Value) -> List[Value]:
    var o = List[Value]()
    o.append(a)
    o.append(b)
    return o^


def l3(a: Value, b: Value, c: Value) -> List[Value]:
    var o = l2(a, b)
    o.append(c)
    return o^


def l4(a: Value, b: Value, c: Value, d: Value) -> List[Value]:
    var o = l3(a, b, c)
    o.append(d)
    return o^


def s(x: String) -> Value:
    return v_str(x)


def none() -> List[Value]:
    return List[Value]()


def c_message_only(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    l.info("info")
    return l.output()


def c_levels_all(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.level = DEBUG
    var l = new_logger(fmt, p, o^)
    l.debug("debug")
    l.info("info")
    l.warn("warn")
    l.error("error")
    l.print("print")
    return l.output()


def c_level_filter_default(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    l.debug("d")
    l.info("i")
    return l.output()


def c_odd_kvs(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    l.info("info", l3(s("key1"), s("val1"), s("key2")))
    return l.output()


def c_multiline_last(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    l.error("info", l2(s("key1"), s("val1\nval2")))
    return l.output()


def c_multiline_middle(fmt: Int, p: Profile) raises -> String:
    var l = new_logger(fmt, p, Options())
    l.info("m", l4(s("k1"), s("a\nb"), s("k2"), s("v")))
    return l.output()


def c_timestamp_default_format(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    var l = new_logger(fmt, p, o^)
    l.info("info")
    return l.output()


def c_all_elements_order(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.report_caller = True
    o.prefix = "pre"
    o.fields = l2(s("a"), v_int(1))
    var l = new_logger(fmt, p, o^)
    l.warn("msg", l2(s("b"), v_int(2)))
    return l.output()


def mk(fmt: Int, p: Profile) raises -> Logger:
    return new_logger(fmt, p, Options())


def c_multiline_two_blocks(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    var kv = l4(s("k1"), s("a\nb"), s("k2"), s("c\nd"))
    kv.append(s("k3"))
    kv.append(s("e"))
    l.info("m", kv)
    return l.output()


def c_multiline_trailing_newline(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l2(s("k"), s("a\nb\n")))


def c_multiline_trailing_newline_more(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l4(s("k"), s("a\nb\n"), s("k2"), s("v")))


def c_multiline_empty_middle(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l2(s("k"), s("a\n\nb")))


def c_multiline_only_newline(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l2(s("k"), s("\n")))


def c_multiline_quotes_and_tabs(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l2(s("k"), s('say "a"\n\tb\x01')))


def c_multiline_first_field(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.print("", l2(s("k"), s("a\nb")))
    return l.output()


def c_multiline_message(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "line1\nline2", l2(s("k"), s("v")))


def c_multiline_odd_missing(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l3(s("k"), s("a\nb"), s("dangling")))


def c_empty_message(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "", none())


def c_empty_message_fields(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "", l2(s("foo"), s("bar")))


def c_nil_message(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.log(INFO, v_none(), none())
    l.log(INFO, v_none(), l2(s("k"), s("v")))
    return l.output()


def c_non_string_message(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.log(INFO, v_int(42), none())
    l.log(INFO, v_err("boom"), none())
    l.log(INFO, v_list(l2(v_int(1), v_int(2))), none())
    return l.output()


def c_print_empty(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.print("")
    return l.output()


def c_message_emoji(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "\U0001F44D \U0001F431", none())


def c_message_controls(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), 'a\tb "q" \x01 \x1b[1mB\x1b[0m', none())


def c_prefix(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.prefix = "prefix"
    return one(fmt, p, o^, "info", none())


def c_prefix_needs_quoting(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.prefix = "my app"
    return one(fmt, p, o^, "m", none())


def c_timestamp_year2(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.time_fn = TimeFunction.fixed(GoTime(2, 1, 1, 0, 0, 0, 0, 0))
    return one(fmt, p, o^, "info", none())


def c_timestamp_kitchen(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.time_fn = TimeFunction.fixed(GoTime(2, 1, 1, 0, 0, 0, 0, 0))
    o.time_format = "3:04PM"
    var l = new_logger(fmt, p, o^)
    l.error("error", l1(s("foo")))
    return l.output()


def c_timestamp_rfc3339nano(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.time_format = "2006-01-02T15:04:05.999999999Z07:00"
    return one(fmt, p, o^, "m", none())


def c_timestamp_zero_omitted(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.time_fn = TimeFunction.fixed(GoTime(1, 1, 1, 0, 0, 0, 0, 0))
    return one(fmt, p, o^, "m", none())


def c_timestamp_utc_conversion(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_timestamp = True
    o.time_fn = TimeFunction.fixed(GoTime(2023, 9, 14, 13, 45, 30, 0, 19800))
    o.time_fn = o.time_fn.as_utc()
    return one(fmt, p, o^, "m", none())


def c_caller(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_caller = True
    return one(fmt, p, o^, "info", none())


def c_caller_custom_formatter(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_caller = True
    o.caller_fn = CallerFormatter.fixed(String("foo"))
    return one(fmt, p, o^, "hi", none())


def c_caller_empty_formatter(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.report_caller = True
    o.caller_fn = CallerFormatter.fixed(String(""))
    return one(fmt, p, o^, "hi", none())


def c_odd_kvs_single(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "info", l1(s("baz")))


def c_odd_logger_fields(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.fields = l1(s("a"))
    return one(fmt, p, o^, "m", l2(s("b"), s("c")))


def c_fields_order(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.fields = l2(s("x"), v_int(1))
    var l = new_logger(fmt, p, o^)
    var c = l.with_fields(l2(s("y"), v_int(2)))
    c.info("m", l2(s("z"), v_int(3)))
    return c.output()


def c_duplicate_keys(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    var c = l.with_fields(l2(s("k"), v_int(1)))
    var kv = l4(s("k"), v_int(2), s("k"), v_int(3))
    c.info("m", kv)
    return c.output()


def c_empty_key(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l4(s(""), s("v"), s("k"), s("w")))


def c_empty_value(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l4(s("k"), s(""), s("k2"), s("v")))


def c_key_special_chars(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.info("m", l2(s("a b"), s("v")))
    l.info("m", l2(s("a=b"), s("v")))
    l.info("m", l2(s('q"'), s("v")))
    l.info("m", l2(s("t\tab"), s("v")))
    l.info("m", l2(s("\u043a\u043b\u044e\u0447"), s("v")))
    return l.output()


def c_key_types(fmt: Int, p: Profile) raises -> String:
    var kv = l4(v_int(1), s("a"), v_bool(True), s("b"))
    kv.append(v_err("ekey"))
    kv.append(s("c"))
    kv.append(s("stringer:k"))
    kv.append(s("d"))
    kv.append(v_none())
    kv.append(s("e"))
    kv.append(v_float(1.5))
    kv.append(s("f"))
    return one(fmt, p, Options(), "m", kv)


def c_reserved_key_msg(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l2(s("msg"), s("x")))


def c_reserved_key_level_string(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l2(s("level"), s("x")))


def c_reserved_key_level_value(fmt: Int, p: Profile) raises -> String:
    return one(fmt, p, Options(), "m", l2(s("level"), v_level(ERROR)))


def c_reserved_key_time(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.info("m", l2(s("time"), s("x")))
    l.info("m", l2(s("time"), v_time(GoTime(2023, 9, 14, 13, 45, 30, 123456789, 0))))
    return l.output()


def c_reserved_key_caller_prefix(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.info("m", l4(s("caller"), s("c.go:9"), s("prefix"), s("p")))
    l.info("m", l4(s("caller"), v_int(7), s("prefix"), v_int(8)))
    return l.output()


def c_level_999(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.set_level(Level(999))
    l.info("x")
    l.print("p")
    return l.output()


def c_level_minus_999(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.set_level(Level(-999))
    l.info("x")
    l.log(Level(-500), s("low"), none())
    return l.output()


def c_custom_level_unstyled(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.set_level(Level(500))
    l.log(Level(500), s("foo"), none())
    l.log(Level(500), s("bar"), l2(s("k"), s("v")))
    return l.output()


def c_print_passes_fatal_filter(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.set_level(FATAL)
    l.print("msg", l2(s("k"), s("v")))
    l.print("n=3")
    return l.output()


def c_logf_variants(fmt: Int, p: Profile) raises -> String:
    var o = Options()
    o.level = DEBUG
    var l = new_logger(fmt, p, o^)
    l.debug("d x")
    l.info("i 1")
    l.warn("w [1]")
    l.error('e "q"')
    l.log(INFO, s("a=2"), none())
    return l.output()


def c_formatter_unknown_falls_back_to_text(fmt: Int, p: Profile) raises -> String:
    var l = mk(fmt, p)
    l.set_formatter(99)
    l.info("m", l2(s("k"), s("v")))
    return l.output()


def one(
    fmt: Int, p: Profile, opts: Options, msg: String, kvs: List[Value]
) raises -> String:
    var l = new_logger(fmt, p, opts.copy())
    l.info(msg, kvs)
    return l.output()


def key_val(v: Value) -> List[Value]:
    return l2(s("key"), v)


def value_for(name: String) raises -> Value:
    if name == "string":
        return s("hello")
    if name == "string_space":
        return s("hello world")
    if name == "empty_string":
        return s("")
    if name == "bool_true":
        return v_bool(True)
    if name == "bool_false":
        return v_bool(False)
    if name == "int":
        return v_int(42)
    if name == "int_negative":
        return v_int(-7)
    if name == "int64_min":
        return v_int(-9223372036854775807 - 1)
    if name == "uint64_max":
        return v_uint(UInt64(18446744073709551615))
    if name == "float_0_1":
        return v_float(0.1)
    if name == "float_0_5":
        return v_float(0.5)
    if name == "float_123":
        return v_float(123.0)
    if name == "float_1e6":
        return v_float(1e6)
    if name == "float_1e20":
        return v_float(1e20)
    if name == "float_1e21":
        return v_float(1e21)
    if name == "float_1e-7":
        return v_float(1e-7)
    if name == "float_neg_zero":
        return v_float(-0.0)
    if name == "float_nan":
        return v_float(
            Float64.MAX - Float64.MAX + (Float64.MAX * 2.0) - (Float64.MAX * 2.0)
        )
    if name == "float_inf":
        return v_float(Float64.MAX * 2.0)
    if name == "float_neg_inf":
        return v_float(-Float64.MAX * 2.0)
    if name == "float32":
        return v_float(Float64(Float32(0.1)), 32)
    if name == "nil":
        return v_none()
    if name == "error":
        return v_err("error value")
    if name == "error_wrapped":
        return v_err("foo: bar")
    if name == "error_with_json_hook":
        return v_err("error message")
    if name == "stringer":
        return s("stringer:x")
    if name == "json_marshaler":
        return v_opaque("{A:1}", '{"custom":true}')
    if name == "slice_strings":
        return v_list(l2(s("foo"), s("bar")))
    if name == "slice_ints":
        return v_list(l3(v_int(1), v_int(2), v_int(3)))
    if name == "slice_empty":
        return v_list(List[Value]())
    if name == "slice_errors":
        return v_opaque("[error1 error2]", "[{},{}]")
    if name == "map_sorted":
        return v_map(
            _keys2("baz", "foo"),
            l2(s("qux"), s("bar")),
        )
    if name == "map_one":
        return v_map(_keys1("bar"), l1(s("baz")))
    if name == "map_nested":
        return v_map(_keys1("a"), l1(v_map(_keys1("b"), l1(v_int(123)))))
    if name == "map_int_keys":
        var k = _keys2("1", "2")
        k.append("10")
        return v_map(k, l3(s("a"), s("b"), s("j")))
    if name == "struct_unexported":
        return v_opaque("{foo:bar}", "{}")
    if name == "struct_unexported_space":
        return v_opaque("{foo:bar baz}", "{}")
    if name == "struct_exported":
        return v_opaque("{Bar:baz}", '{"bar":"baz"}')
    if name == "struct_nested":
        return v_opaque(
            "{Name:n Inner:{A:1 B:2}}", '{"Name":"n","Inner":{"A":1,"B":2}}'
        )
    if name == "bytes":
        var b = List[UInt8]()
        b.append(0)
        b.append(1)
        return v_bytes(b)
    if name == "bytes_text":
        var b = List[UInt8]()
        b.append(104)
        b.append(105)
        return v_bytes(b)
    if name == "duration":
        return v_duration(10800000000000)
    if name == "duration_fraction":
        return v_duration(1500000000)
    if name == "time":
        return v_time(GoTime(1970, 1, 1, 0, 0, 0, 0, 0))
    if name == "pointer_pointer":
        return s("pointer")
    if name == "chan" or name == "func" or name == "json_marshaler_fails":
        return v_invalid_json("x")
    if name == "map_struct_keys":
        return v_invalid_json("x")
    if name == "slog_any":
        return v_int(42)
    if name == "slog_bool":
        return v_bool(False)
    if name == "slog_duration":
        return v_duration(10800000000000, True)
    if name == "slog_float64":
        return v_float(123.0)
    if name == "slog_string":
        return s("hello")
    if name == "slog_time":
        return v_time(GoTime(1970, 1, 1, 0, 0, 0, 0, 0), True)
    if name == "slog_uint64":
        return v_uint(42)
    if name == "slog_error":
        return v_err("error message")
    if name == "slog_error_with_json_hook":
        return v_opaque("error message", '{"json":"hook"}')
    if name == "log_valuer_int":
        return v_opaque("{v:{_:[] num:42 any:4}}", "42")
    raise Error("unknown value case " + name)


def _keys1(a: String) -> List[String]:
    var o = List[String]()
    o.append(a)
    return o^


def _keys2(a: String, b: String) -> List[String]:
    var o = _keys1(a)
    o.append(b)
    return o^


def raw(*bs: Int) -> String:
    """A string holding exactly these bytes (may be invalid UTF-8)."""
    var b = List[UInt8]()
    for x in bs:
        b.append(UInt8(x))
    return String(unsafe_from_utf8=Span(b))


def quote_for(name: String) raises -> String:
    if name == "invalid_utf8":
        return raw(0x61, 0xFF, 0x62)
    if name == "invalid_utf8_truncated":
        return raw(0x61, 0xE2, 0x82)
    if name == "invalid_utf8_with_tab":
        return raw(0x61, 0xFF, 0x09, 0x62)
    if name == "plain_ascii":
        return "abc-_.:/123"
    if name == "dquote":
        return 'say "hi"'
    if name == "dquote_only":
        return '"'
    if name == "equals":
        return "a=b"
    if name == "space":
        return "a b"
    if name == "leading_space":
        return " a"
    if name == "tab":
        return "a\tb"
    if name == "cr":
        return "a\rb"
    if name == "vt":
        return "a\x0bb"
    if name == "ff":
        return "a\x0cb"
    if name == "bell":
        return "a\x07b"
    if name == "backspace":
        return "a\x08b"
    if name == "nul":
        return "a\x00b"
    if name == "ctrl_01":
        return "a\x01b"
    if name == "ctrl_1f":
        return "a\x1fb"
    if name == "esc_raw_ansi":
        return "\x1b[31mred\x1b[0m"
    if name == "del":
        return "a\x7fb"
    if name == "backslash":
        return "a\\b"
    if name == "backslash_space":
        return "a\\ b"
    if name == "nbsp":
        return "a\u00a0b"
    if name == "em_space":
        return "a\u2003b"
    if name == "line_separator":
        return "a\u2028b"
    if name == "paragraph_separator":
        return "a\u2029b"
    if name == "nel_0085":
        return "a\u0085b"
    if name == "zwsp_200b":
        return "a\u200bb"
    if name == "bom_feff":
        return "a\ufeffb"
    if name == "private_use_e000":
        return "a\ue000b"
    if name == "private_use_f0000":
        return "a\U000f0000b"
    if name == "emoji":
        return "\U0001F44D\U0001F431"
    if name == "emoji_zwj":
        return "\U0001F469\u200d\U0001F4BB"
    if name == "cjk":
        return "\u65e5\u672c\u8a9e"
    if name == "combining":
        return "e\u0301"
    if name == "html":
        return "<a&b>"
    if name == "unicode_letters":
        return "\u043a\u043b\u044e\u0447"
    if name == "dquote_and_tab":
        return '"\t"'
    raise Error("unknown quote case " + name)


def run_case(name: String, fmt: Int, p: Profile) raises -> String:
    if name == "message_only":
        return c_message_only(fmt, p)
    if name == "levels_all":
        return c_levels_all(fmt, p)
    if name == "level_filter_default":
        return c_level_filter_default(fmt, p)
    if name == "odd_kvs":
        return c_odd_kvs(fmt, p)
    if name == "multiline_last":
        return c_multiline_last(fmt, p)
    if name == "multiline_middle":
        return c_multiline_middle(fmt, p)
    if name == "timestamp_default_format":
        return c_timestamp_default_format(fmt, p)
    if name == "all_elements_order":
        return c_all_elements_order(fmt, p)
    if name == "multiline_two_blocks":
        return c_multiline_two_blocks(fmt, p)
    if name == "multiline_trailing_newline":
        return c_multiline_trailing_newline(fmt, p)
    if name == "multiline_trailing_newline_more":
        return c_multiline_trailing_newline_more(fmt, p)
    if name == "multiline_empty_middle":
        return c_multiline_empty_middle(fmt, p)
    if name == "multiline_only_newline":
        return c_multiline_only_newline(fmt, p)
    if name == "multiline_quotes_and_tabs":
        return c_multiline_quotes_and_tabs(fmt, p)
    if name == "multiline_first_field":
        return c_multiline_first_field(fmt, p)
    if name == "multiline_message":
        return c_multiline_message(fmt, p)
    if name == "multiline_odd_missing":
        return c_multiline_odd_missing(fmt, p)
    if name == "empty_message":
        return c_empty_message(fmt, p)
    if name == "empty_message_fields":
        return c_empty_message_fields(fmt, p)
    if name == "nil_message":
        return c_nil_message(fmt, p)
    if name == "non_string_message":
        return c_non_string_message(fmt, p)
    if name == "print_empty":
        return c_print_empty(fmt, p)
    if name == "message_emoji":
        return c_message_emoji(fmt, p)
    if name == "message_controls":
        return c_message_controls(fmt, p)
    if name == "prefix":
        return c_prefix(fmt, p)
    if name == "prefix_needs_quoting":
        return c_prefix_needs_quoting(fmt, p)
    if name == "timestamp_year2":
        return c_timestamp_year2(fmt, p)
    if name == "timestamp_kitchen":
        return c_timestamp_kitchen(fmt, p)
    if name == "timestamp_rfc3339nano":
        return c_timestamp_rfc3339nano(fmt, p)
    if name == "timestamp_zero_omitted":
        return c_timestamp_zero_omitted(fmt, p)
    if name == "timestamp_utc_conversion":
        return c_timestamp_utc_conversion(fmt, p)
    if name == "caller":
        return c_caller(fmt, p)
    if name == "caller_custom_formatter":
        return c_caller_custom_formatter(fmt, p)
    if name == "caller_empty_formatter":
        return c_caller_empty_formatter(fmt, p)
    if name == "odd_kvs_single":
        return c_odd_kvs_single(fmt, p)
    if name == "odd_logger_fields":
        return c_odd_logger_fields(fmt, p)
    if name == "fields_order":
        return c_fields_order(fmt, p)
    if name == "duplicate_keys":
        return c_duplicate_keys(fmt, p)
    if name == "empty_key":
        return c_empty_key(fmt, p)
    if name == "empty_value":
        return c_empty_value(fmt, p)
    if name == "key_special_chars":
        return c_key_special_chars(fmt, p)
    if name == "key_types":
        return c_key_types(fmt, p)
    if name == "reserved_key_msg":
        return c_reserved_key_msg(fmt, p)
    if name == "reserved_key_level_string":
        return c_reserved_key_level_string(fmt, p)
    if name == "reserved_key_level_value":
        return c_reserved_key_level_value(fmt, p)
    if name == "reserved_key_time":
        return c_reserved_key_time(fmt, p)
    if name == "reserved_key_caller_prefix":
        return c_reserved_key_caller_prefix(fmt, p)
    if name == "level_999":
        return c_level_999(fmt, p)
    if name == "level_minus_999":
        return c_level_minus_999(fmt, p)
    if name == "custom_level_unstyled":
        return c_custom_level_unstyled(fmt, p)
    if name == "print_passes_fatal_filter":
        return c_print_passes_fatal_filter(fmt, p)
    if name == "logf_variants":
        return c_logf_variants(fmt, p)
    if name == "formatter_unknown_falls_back_to_text":
        return c_formatter_unknown_falls_back_to_text(fmt, p)
    if name.startswith("value_"):
        return one(
            fmt,
            p,
            Options(),
            "msg",
            key_val(value_for(String(name[byte = 6 : name.byte_length()]))),
        )
    if name.startswith("quote_"):
        return one(
            fmt,
            p,
            Options(),
            "msg",
            key_val(s(quote_for(String(name[byte = 6 : name.byte_length()])))),
        )
    raise Error("unknown case " + name)


def load_goldens() -> Dict[String, String]:
    var gs = goldens_record()
    var d = Dict[String, String]()
    for i in range(0, len(gs), 2):
        d[gs[i]] = gs[i + 1]
    return d^


def check(name: String, gs: Dict[String, String]) raises:
    """Compare every golden that exists for `name` byte for byte."""
    var variants = List[String]()
    variants.append("text.notty")
    variants.append("text.truecolor")
    variants.append("json.notty")
    variants.append("logfmt.notty")
    var seen = 0
    for v in variants:
        var key = "record/" + name + "/" + v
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


def test_log_record_basics() raises:
    """LOG-002, LOG-006, LOG-009, LOG-040, LOG-047, LOG-060, LOG-062,
    LOG-082, LOG-100, LOG-120: base records in all three formatters."""
    var gs = load_goldens()
    check("message_only", gs)
    check("levels_all", gs)
    check("level_filter_default", gs)
    check("odd_kvs", gs)
    check("multiline_last", gs)
    check("multiline_middle", gs)
    check("timestamp_default_format", gs)
    check("all_elements_order", gs)


def test_log_record_values() raises:
    """LOG-073, LOG-074, LOG-075, LOG-076, LOG-103, LOG-104, LOG-105,
    LOG-107, LOG-109, LOG-112, LOG-113, LOG-117, LOG-124, LOG-127: one
    value per record in every formatter."""
    var gs = load_goldens()
    var names = List[String]()
    names.append("string")
    names.append("string_space")
    names.append("empty_string")
    names.append("bool_true")
    names.append("bool_false")
    names.append("int")
    names.append("int_negative")
    names.append("int64_min")
    names.append("uint64_max")
    names.append("float_0_1")
    names.append("float_0_5")
    names.append("float_123")
    names.append("float_1e6")
    names.append("float_1e20")
    names.append("float_1e21")
    names.append("float_1e-7")
    names.append("float_neg_zero")
    names.append("float_nan")
    names.append("float_inf")
    names.append("float_neg_inf")
    names.append("float32")
    names.append("nil")
    names.append("error")
    names.append("error_wrapped")
    names.append("error_with_json_hook")
    names.append("stringer")
    names.append("json_marshaler")
    names.append("slice_strings")
    names.append("slice_ints")
    names.append("slice_empty")
    names.append("slice_errors")
    names.append("map_sorted")
    names.append("map_one")
    names.append("map_nested")
    names.append("map_int_keys")
    names.append("struct_unexported")
    names.append("struct_unexported_space")
    names.append("struct_exported")
    names.append("struct_nested")
    names.append("bytes")
    names.append("bytes_text")
    names.append("duration")
    names.append("duration_fraction")
    names.append("time")
    names.append("pointer_pointer")
    names.append("chan")
    names.append("func")
    names.append("json_marshaler_fails")
    names.append("map_struct_keys")
    names.append("slog_any")
    names.append("slog_bool")
    names.append("slog_duration")
    names.append("slog_float64")
    names.append("slog_string")
    names.append("slog_time")
    names.append("slog_uint64")
    names.append("slog_error")
    names.append("slog_error_with_json_hook")
    names.append("log_valuer_int")
    for n in names:
        check("value_" + n, gs)


def test_log_record_quoting() raises:
    """LOG-077, LOG-078, LOG-079, LOG-080, LOG-081, LOG-102, LOG-122: the
    quoting and escaping tables, including invalid UTF-8."""
    var gs = load_goldens()
    var names = List[String]()
    names.append("invalid_utf8")
    names.append("invalid_utf8_truncated")
    names.append("invalid_utf8_with_tab")
    names.append("plain_ascii")
    names.append("dquote")
    names.append("dquote_only")
    names.append("equals")
    names.append("space")
    names.append("leading_space")
    names.append("tab")
    names.append("cr")
    names.append("vt")
    names.append("ff")
    names.append("bell")
    names.append("backspace")
    names.append("nul")
    names.append("ctrl_01")
    names.append("ctrl_1f")
    names.append("esc_raw_ansi")
    names.append("del")
    names.append("backslash")
    names.append("backslash_space")
    names.append("nbsp")
    names.append("em_space")
    names.append("line_separator")
    names.append("paragraph_separator")
    names.append("nel_0085")
    names.append("zwsp_200b")
    names.append("bom_feff")
    names.append("private_use_e000")
    names.append("private_use_f0000")
    names.append("emoji")
    names.append("emoji_zwj")
    names.append("cjk")
    names.append("combining")
    names.append("html")
    names.append("unicode_letters")
    names.append("dquote_and_tab")
    for n in names:
        check("quote_" + n, gs)


def test_log_record_structure() raises:
    """LOG-008, LOG-010, LOG-011, LOG-031, LOG-041, LOG-043, LOG-044,
    LOG-045, LOG-046, LOG-048, LOG-063, LOG-064, LOG-065, LOG-066, LOG-067,
    LOG-068, LOG-072, LOG-084, LOG-085, LOG-086, LOG-087, LOG-106, LOG-115,
    LOG-123, LOG-125, LOG-126: record assembly and element rules."""
    var gs = load_goldens()
    check("multiline_two_blocks", gs)
    check("multiline_trailing_newline", gs)
    check("multiline_trailing_newline_more", gs)
    check("multiline_empty_middle", gs)
    check("multiline_only_newline", gs)
    check("multiline_quotes_and_tabs", gs)
    check("multiline_first_field", gs)
    check("multiline_message", gs)
    check("multiline_odd_missing", gs)
    check("empty_message", gs)
    check("empty_message_fields", gs)
    check("nil_message", gs)
    check("non_string_message", gs)
    check("print_empty", gs)
    check("message_emoji", gs)
    check("message_controls", gs)
    check("prefix", gs)
    check("prefix_needs_quoting", gs)
    check("timestamp_year2", gs)
    check("timestamp_kitchen", gs)
    check("timestamp_rfc3339nano", gs)
    check("timestamp_zero_omitted", gs)
    check("timestamp_utc_conversion", gs)
    check("caller", gs)
    check("caller_custom_formatter", gs)
    check("caller_empty_formatter", gs)
    check("odd_kvs_single", gs)
    check("odd_logger_fields", gs)
    check("fields_order", gs)
    check("duplicate_keys", gs)
    check("empty_key", gs)
    check("empty_value", gs)
    check("key_special_chars", gs)
    check("key_types", gs)
    check("reserved_key_msg", gs)
    check("reserved_key_level_string", gs)
    check("reserved_key_level_value", gs)
    check("reserved_key_time", gs)
    check("reserved_key_caller_prefix", gs)
    check("level_999", gs)
    check("level_minus_999", gs)
    check("custom_level_unstyled", gs)
    check("print_passes_fatal_filter", gs)
    check("logf_variants", gs)
    check("formatter_unknown_falls_back_to_text", gs)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
