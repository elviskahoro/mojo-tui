package main

import (
	"bytes"
	"errors"
	"fmt"
	"log/slog"
	"math"
	"time"

	"charm.land/lipgloss/v2"
	"charm.land/log/v2"
)

// rcase is one record scenario rendered for every formatter x profile.
type rcase struct {
	name  string
	reqs  string
	desc  string
	opts  log.Options
	setup func(l *log.Logger)
	run   func(l *log.Logger)
	only  []string // formatter names to restrict to (nil = all)
	dev   []string // formatters whose output is an upstream behaviour the spec marks as a Deviation
}

// textGroupDev marks Text/logfmt renderings of slog groups, which LOG-198/Q7
// replaces with g.b=true in the port.
var textGroupDev = []string{"text", "logfmt"}

func (c rcase) reqsFor(f string) string {
	for _, d := range c.dev {
		if d == f {
			return c.reqs + ",DEVIATION"
		}
	}
	return c.reqs
}

// newLogger builds a logger with deterministic clock, caller formatter and
// a forced colour profile.
func newLogger(buf *bytes.Buffer, o log.Options, p namedProfile) *log.Logger {
	if o.TimeFunction == nil {
		o.TimeFunction = fixedClock
	}
	if o.CallerFormatter == nil {
		o.CallerFormatter = fixedCaller
	}
	l := log.NewWithOptions(buf, o)
	l.SetColorProfile(p.p)
	return l
}

func (c rcase) render(f namedFormatter, p namedProfile) []byte {
	var buf bytes.Buffer
	o := c.opts
	o.Formatter = f.f
	l := newLogger(&buf, o, p)
	if c.setup != nil {
		c.setup(l)
	}
	c.run(l)
	return buf.Bytes()
}

func (c rcase) allows(f string) bool {
	if c.only == nil {
		return true
	}
	for _, o := range c.only {
		if o == f {
			return true
		}
	}
	return false
}

type caseInfo struct {
	Name       string   `json:"name"`
	Reqs       string   `json:"requirement_ids"`
	Desc       string   `json:"description"`
	Formatters []string `json:"formatters"`
	Profiles   []string `json:"profiles"`
}

// emitMatrix writes <area>/<case>/<formatter>.<profile>.golden for every case
// and every profile in profs.
func emitMatrix(area string, cases []rcase, profs []namedProfile) []caseInfo {
	return emit(area, cases, func(rcase, namedFormatter) []namedProfile { return profs })
}

// emitCompact is the spec 5.1 matrix ({plain, ANSI256, TrueColor} for every
// formatter) with byte-identical columns folded. By default JSON and logfmt
// are written for notty only and text for notty and truecolor; any other
// matrix profile whose output differs from the folded representative
// (truecolor) is written as well, so no information is lost. Folding relies
// on JSON/logfmt never carrying ANSI (LOG-128) and default styles using only
// 256-colour indices.
func emitCompact(area string, cases []rcase) []caseInfo {
	return emit(area, cases, func(c rcase, f namedFormatter) []namedProfile {
		profs := []namedProfile{pNoTTY}
		if f.name == "text" {
			profs = append(profs, pTrueColor)
		}
		ref := c.render(f, pTrueColor)
		for _, p := range matrixProfiles {
			if p.name == "notty" || (f.name == "text" && p.name == "truecolor") {
				continue
			}
			if !bytes.Equal(c.render(f, p), ref) {
				profs = append(profs, p)
			}
		}
		return profs
	})
}

func emit(area string, cases []rcase, profsFor func(rcase, namedFormatter) []namedProfile) []caseInfo {
	var infos []caseInfo
	for _, c := range cases {
		info := caseInfo{Name: c.name, Reqs: c.reqs, Desc: c.desc}
		for _, f := range formatters {
			if !c.allows(f.name) {
				continue
			}
			info.Formatters = append(info.Formatters, f.name)
			for _, p := range profsFor(c, f) {
				info.Profiles = append(info.Profiles, f.name+"."+p.name)
				file := fmt.Sprintf("%s/%s/%s.%s.golden", area, c.name, f.name, p.name)
				add(file, c.reqsFor(f.name), c.desc+" ["+f.name+", "+p.name+"]", c.render(f, p))
			}
		}
		infos = append(infos, info)
	}
	return infos
}

// --- value helpers -------------------------------------------------------

type stringer struct{ s string }

func (s stringer) String() string { return "stringer:" + s.s }

type marshaler struct{ A int }

func (m marshaler) MarshalJSON() ([]byte, error) { return []byte(`{"custom":true}`), nil }

type errMarshaler struct{}

func (errMarshaler) Error() string                { return "error message" }
func (errMarshaler) MarshalJSON() ([]byte, error) { return []byte(`{"json":"hook"}`), nil }

type failMarshaler struct{}

func (failMarshaler) MarshalJSON() ([]byte, error) { return nil, errors.New("boom") }

type logValuer struct{ v slog.Value }

func (l logValuer) LogValue() slog.Value { return l.v }

type structFoo struct{ foo string }

type structBar struct {
	Bar string `json:"bar"`
}

type nested struct {
	Name  string
	Inner struct{ A, B int }
}

func ptr[T any](v T) *T { return &v }

type valueCase struct {
	name string
	reqs string
	v    any
	only []string
}

func valueCases() []valueCase {
	return []valueCase{
		{"string", "LOG-074", "hello", nil},
		{"string_space", "LOG-074,LOG-077", "hello world", nil},
		{"empty_string", "LOG-073,LOG-127", "", nil},
		{"bool_true", "LOG-074", true, nil},
		{"bool_false", "LOG-074,LOG-112", false, nil},
		{"int", "LOG-074", 42, nil},
		{"int_negative", "LOG-074", -7, nil},
		{"int64_min", "LOG-074", int64(math.MinInt64), nil},
		{"uint64_max", "LOG-074", uint64(math.MaxUint64), nil},
		{"float_0_1", "LOG-074", 0.1, nil},
		{"float_0_5", "LOG-074", 0.5, nil},
		{"float_123", "LOG-074,LOG-112", 123.0, nil},
		{"float_1e6", "LOG-074", 1e6, nil},
		{"float_1e20", "LOG-074", 1e20, nil},
		{"float_1e21", "LOG-074", 1e21, nil},
		{"float_1e-7", "LOG-074", 1e-7, nil},
		{"float_neg_zero", "LOG-074", math.Copysign(0, -1), nil},
		{"float_nan", "LOG-074,LOG-117", math.NaN(), nil},
		{"float_inf", "LOG-074,LOG-117", math.Inf(1), nil},
		{"float_neg_inf", "LOG-074,LOG-117", math.Inf(-1), nil},
		{"float32", "LOG-074", float32(0.1), nil},
		{"nil", "LOG-127", nil, nil},
		{"error", "LOG-074,LOG-103", errors.New("error value"), nil},
		{"error_wrapped", "LOG-074,LOG-122", fmt.Errorf("foo: %w", errors.New("bar")), nil},
		{"error_with_json_hook", "LOG-113", errMarshaler{}, nil},
		{"stringer", "LOG-103", stringer{"x"}, nil},
		{"json_marshaler", "LOG-109", marshaler{1}, nil},
		{"json_marshaler_fails", "LOG-107", failMarshaler{}, []string{"json"}},
		{"slice_strings", "LOG-075,LOG-104,LOG-124", []string{"foo", "bar"}, nil},
		{"slice_ints", "LOG-075,LOG-104", []int{1, 2, 3}, nil},
		{"slice_empty", "LOG-075,LOG-104", []string{}, nil},
		{"slice_errors", "LOG-116,LOG-124", []error{errors.New("error1"), errors.New("error2")}, nil},
		{"map_sorted", "LOG-075,LOG-104", map[string]string{"foo": "bar", "baz": "qux"}, nil},
		{"map_one", "LOG-075,LOG-124", map[string]string{"bar": "baz"}, nil},
		{"map_nested", "LOG-075,LOG-109", map[string]map[string]int{"a": {"b": 123}}, nil},
		{"map_int_keys", "LOG-075,LOG-104", map[int]string{2: "b", 1: "a", 10: "j"}, nil},
		{"map_struct_keys", "LOG-107", map[structBar]int{{"x"}: 1}, []string{"json"}},
		{"struct_unexported", "LOG-076,LOG-116,LOG-124", structFoo{"bar"}, nil},
		{"struct_unexported_space", "LOG-076,LOG-124", structFoo{"bar baz"}, nil},
		{"struct_exported", "LOG-076,LOG-124", structBar{"baz"}, nil},
		{"struct_nested", "LOG-076", nested{Name: "n", Inner: struct{ A, B int }{1, 2}}, nil},
		{"bytes", "LOG-105", []byte{0, 1}, nil},
		{"bytes_text", "LOG-105", []byte("hi"), nil},
		{"duration", "LOG-112", 3 * time.Hour, nil},
		{"duration_fraction", "LOG-112", 1500 * time.Millisecond, nil},
		{"time", "LOG-112", time.Unix(0, 0).UTC(), nil},
		{"pointer_pointer", "LOG-109", ptr(ptr("pointer")), []string{"json"}},
		{"chan", "LOG-107", make(chan int), []string{"json"}},
		{"func", "LOG-107", func() {}, []string{"json"}},
		{"slog_any", "LOG-112", slog.AnyValue(42), nil},
		{"slog_bool", "LOG-112", slog.BoolValue(false), nil},
		{"slog_duration", "LOG-112", slog.DurationValue(3 * time.Hour), nil},
		{"slog_float64", "LOG-112", slog.Float64Value(123), nil},
		{"slog_string", "LOG-112", slog.StringValue("hello"), nil},
		{"slog_time", "LOG-112", slog.TimeValue(time.Unix(0, 0).UTC()), nil},
		{"slog_uint64", "LOG-112", slog.Uint64Value(42), nil},
		{"slog_error_with_json_hook", "LOG-113", slog.AnyValue(errMarshaler{}), nil},
		{"slog_error", "LOG-113", slog.AnyValue(errors.New("error message")), nil},
		{"slog_group_value", "LOG-110", slog.GroupValue(slog.Bool("b", true), slog.Int("n", 1)), nil},
		{"slog_group_empty", "LOG-110", slog.GroupValue(), nil},
		{"log_valuer_int", "LOG-111", logValuer{slog.AnyValue(42)}, nil},
		{"log_valuer_group", "LOG-111", logValuer{slog.GroupValue(slog.String("first", "hello"), slog.String("last", "world"))}, []string{"json"}}, // %+v of a group Value prints a pointer
	}
}

// quoteCases exercise needs_quoting (LOG-078) and escaping (LOG-080) with
// one value each.
func quoteCases() []valueCase {
	return []valueCase{
		{"plain_ascii", "LOG-077,LOG-081", "abc-_.:/123", nil},
		{"dquote", "LOG-078,LOG-080,LOG-102,LOG-122", `say "hi"`, nil},
		{"dquote_only", "LOG-078,LOG-080", `"`, nil},
		{"equals", "LOG-078,LOG-122", "a=b", nil},
		{"space", "LOG-078,LOG-122", "a b", nil},
		{"leading_space", "LOG-078", " a", nil},
		{"tab", "LOG-078,LOG-080", "a\tb", nil},
		{"cr", "LOG-078,LOG-080", "a\rb", nil},
		{"vt", "LOG-078,LOG-080", "a\vb", nil},
		{"ff", "LOG-078,LOG-080", "a\fb", nil},
		{"bell", "LOG-078,LOG-080", "a\ab", nil},
		{"backspace", "LOG-078,LOG-080", "a\bb", nil},
		{"nul", "LOG-078,LOG-080", "a\x00b", nil},
		{"ctrl_01", "LOG-078,LOG-080", "a\x01b", nil},
		{"ctrl_1f", "LOG-078,LOG-080", "a\x1fb", nil},
		{"esc_raw_ansi", "LOG-078,LOG-080,LOG-128", "\x1b[31mred\x1b[0m", nil},
		{"del", "LOG-078,LOG-080", "a\x7fb", nil},
		{"backslash", "LOG-080,LOG-081", `a\b`, nil},
		{"backslash_space", "LOG-080", `a\ b`, nil},
		{"nbsp", "LOG-078,LOG-080", "a\u00a0b", nil},
		{"em_space", "LOG-078,LOG-080", "a\u2003b", nil},
		{"line_separator", "LOG-078,LOG-080,LOG-102", "a\u2028b", nil},
		{"paragraph_separator", "LOG-078,LOG-102", "a\u2029b", nil},
		{"nel_0085", "LOG-078,LOG-080", "a\u0085b", nil},
		{"zwsp_200b", "LOG-078,LOG-080", "a\u200bb", nil},
		{"bom_feff", "LOG-078,LOG-080", "a\ufeffb", nil},
		{"private_use_e000", "LOG-078,LOG-080", "a\ue000b", nil},
		{"private_use_f0000", "LOG-078,LOG-080", "a\U000f0000b", nil},
		{"invalid_utf8", "LOG-078,LOG-080,LOG-102", "a\xffb", nil},
		{"invalid_utf8_truncated", "LOG-078,LOG-080", "a\xe2\x82", nil},
		{"invalid_utf8_with_tab", "LOG-078,LOG-080", "a\xff\tb", nil},
		{"emoji", "LOG-079", "👍🐱", nil},
		{"emoji_zwj", "LOG-079", "👩\u200d💻", nil},
		{"cjk", "LOG-079", "日本語", nil},
		{"combining", "LOG-079", "e\u0301", nil},
		{"html", "LOG-102", "<a&b>", nil},
		{"unicode_letters", "LOG-079", "ключ", nil},
		{"dquote_and_tab", "LOG-080", "\"\t\"", nil},
	}
}

func multilineCases() []rcase {
	return []rcase{
		{name: "multiline_last", reqs: "LOG-082,LOG-083", desc: `Error("info","key1","val1\nval2")`,
			run: func(l *log.Logger) { l.Error("info", "key1", "val1\nval2") }},
		{name: "multiline_middle", reqs: "LOG-082,LOG-085", desc: `Info("m","k1","a\nb","k2","v")`,
			run: func(l *log.Logger) { l.Info("m", "k1", "a\nb", "k2", "v") }},
		{name: "multiline_two_blocks", reqs: "LOG-082,LOG-085", desc: `Info("m","k1","a\nb","k2","c\nd","k3","e")`,
			run: func(l *log.Logger) { l.Info("m", "k1", "a\nb", "k2", "c\nd", "k3", "e") }},
		{name: "multiline_trailing_newline", reqs: "LOG-084", desc: `Info("m","k","a\nb\n")`,
			run: func(l *log.Logger) { l.Info("m", "k", "a\nb\n") }},
		{name: "multiline_trailing_newline_more", reqs: "LOG-084,LOG-085", desc: `Info("m","k","a\nb\n","k2","v")`,
			run: func(l *log.Logger) { l.Info("m", "k", "a\nb\n", "k2", "v") }},
		{name: "multiline_empty_middle", reqs: "LOG-084", desc: `Info("m","k","a\n\nb")`,
			run: func(l *log.Logger) { l.Info("m", "k", "a\n\nb") }},
		{name: "multiline_only_newline", reqs: "LOG-084", desc: `Info("m","k","\n")`,
			run: func(l *log.Logger) { l.Info("m", "k", "\n") }},
		{name: "multiline_quotes_and_tabs", reqs: "LOG-082", desc: `Info("m","k","say \"a\"\n\tb\x01")`,
			run: func(l *log.Logger) { l.Info("m", "k", "say \"a\"\n\tb\x01") }},
		{name: "multiline_first_field", reqs: "LOG-082", desc: `Print("", "k","a\nb") (block form as first element)`,
			run: func(l *log.Logger) { l.Print("", "k", "a\nb") }},
		{name: "multiline_message", reqs: "LOG-068,LOG-122", desc: `Info("line1\nline2","k","v")`,
			run: func(l *log.Logger) { l.Info("line1\nline2", "k", "v") }},
		{name: "multiline_odd_missing", reqs: "LOG-082,LOG-086", desc: `Info("m","k","a\nb","dangling")`,
			run: func(l *log.Logger) { l.Info("m", "k", "a\nb", "dangling") }},
	}
}

func baseCases() []rcase {
	return []rcase{
		{name: "message_only", reqs: "LOG-060,LOG-062,LOG-100,LOG-120", desc: `Info("info")`,
			run: func(l *log.Logger) { l.Info("info") }},
		{name: "levels_all", reqs: "LOG-001,LOG-003,LOG-061,LOG-062,LOG-009", desc: `level Debug; Debug/Info/Warn/Error/Print("msg")`,
			opts: log.Options{Level: log.DebugLevel},
			run: func(l *log.Logger) {
				l.Debug("debug")
				l.Info("info")
				l.Warn("warn")
				l.Error("error")
				l.Print("print")
			}},
		{name: "level_filter_default", reqs: "LOG-002,LOG-006", desc: `default level: Debug("d") filtered, Info("i") shown`,
			run: func(l *log.Logger) { l.Debug("d"); l.Info("i") }},
		{name: "level_999", reqs: "LOG-007", desc: `SetLevel(999); Info("x") suppressed, Print("p") shown`,
			setup: func(l *log.Logger) { l.SetLevel(999) },
			run:   func(l *log.Logger) { l.Info("x"); l.Print("p") }},
		{name: "level_minus_999", reqs: "LOG-007", desc: `SetLevel(-999); Info("x"); Log(-500,"low")`,
			setup: func(l *log.Logger) { l.SetLevel(-999) },
			run:   func(l *log.Logger) { l.Info("x"); l.Log(-500, "low") }},
		{name: "custom_level_unstyled", reqs: "LOG-008,LOG-010,LOG-011", desc: `SetLevel(500); Logf(500,"foo"); Log(500,"bar","k","v")`,
			setup: func(l *log.Logger) { l.SetLevel(500) },
			run:   func(l *log.Logger) { l.Logf(500, "foo"); l.Log(500, "bar", "k", "v") }},
		{name: "print_passes_fatal_filter", reqs: "LOG-009", desc: `SetLevel(Fatal); Print("msg","k","v"); Printf("n=%d",3)`,
			setup: func(l *log.Logger) { l.SetLevel(log.FatalLevel) },
			run:   func(l *log.Logger) { l.Print("msg", "k", "v"); l.Printf("n=%d", 3) }},
		{name: "logf_variants", reqs: "LOG-054", desc: `level Debug; Debugf/Infof/Warnf/Errorf/Logf with %s/%d/%v`,
			opts: log.Options{Level: log.DebugLevel},
			run: func(l *log.Logger) {
				l.Debugf("d %s", "x")
				l.Infof("i %d", 1)
				l.Warnf("w %v", []int{1})
				l.Errorf("e %q", "q")
				l.Logf(log.InfoLevel, "%s=%d", "a", 2)
			}},
		{name: "empty_message", reqs: "LOG-045,LOG-063,LOG-108", desc: `Info("")`,
			run: func(l *log.Logger) { l.Info("") }},
		{name: "empty_message_fields", reqs: "LOG-045,LOG-064", desc: `Info("","foo","bar")`,
			run: func(l *log.Logger) { l.Info("", "foo", "bar") }},
		{name: "nil_message", reqs: "LOG-045", desc: `Info(nil); Info(nil,"k","v")`,
			run: func(l *log.Logger) { l.Info(nil); l.Info(nil, "k", "v") }},
		{name: "non_string_message", reqs: "LOG-045", desc: `Info(42); Info(errors.New("boom")); Info([]int{1,2})`,
			run: func(l *log.Logger) { l.Info(42); l.Info(errors.New("boom")); l.Info([]int{1, 2}) }},
		{name: "print_empty", reqs: "LOG-009,LOG-108", desc: `Print("") (no elements at all)`,
			run: func(l *log.Logger) { l.Print("") }},
		{name: "message_emoji", reqs: "LOG-079,LOG-068", desc: `Info("👍 🐱")`,
			run: func(l *log.Logger) { l.Info("👍 🐱") }},
		{name: "message_controls", reqs: "LOG-068,LOG-102,LOG-122", desc: `Info("a\tb \"q\" \x01 \x1b[1mB\x1b[0m")`,
			run: func(l *log.Logger) { l.Info("a\tb \"q\" \x01 \x1b[1mB\x1b[0m") }},
		{name: "prefix", reqs: "LOG-044,LOG-067,LOG-101", desc: `SetPrefix("prefix"); Info("info")`,
			setup: func(l *log.Logger) { l.SetPrefix("prefix") },
			run:   func(l *log.Logger) { l.Info("info") }},
		{name: "prefix_needs_quoting", reqs: "LOG-067,LOG-122", desc: `SetPrefix("my app"); Info("m")`,
			setup: func(l *log.Logger) { l.SetPrefix("my app") },
			run:   func(l *log.Logger) { l.Info("m") }},
		{name: "timestamp_default_format", reqs: "LOG-021,LOG-041,LOG-065,LOG-101,LOG-121", desc: `ReportTimestamp, fixed clock 2023-09-14T13:45:30.123456789Z; Info("info")`,
			opts: log.Options{ReportTimestamp: true},
			run:  func(l *log.Logger) { l.Info("info") }},
		{name: "timestamp_year2", reqs: "LOG-065,LOG-158", desc: `ReportTimestamp, clock = time.Time{}.AddDate(1,0,0); Info("info")`,
			opts: log.Options{ReportTimestamp: true, TimeFunction: zeroTime},
			run:  func(l *log.Logger) { l.Info("info") }},
		{name: "timestamp_kitchen", reqs: "LOG-065,LOG-158", desc: `ReportTimestamp, TimeFormat time.Kitchen, year-2 clock; Error("error","foo")`,
			opts: log.Options{ReportTimestamp: true, TimeFunction: zeroTime, TimeFormat: time.Kitchen},
			run:  func(l *log.Logger) { l.Error("error", "foo") }},
		{name: "timestamp_rfc3339nano", reqs: "LOG-159", desc: `ReportTimestamp, TimeFormat time.RFC3339Nano; Info("m")`,
			opts: log.Options{ReportTimestamp: true, TimeFormat: time.RFC3339Nano},
			run:  func(l *log.Logger) { l.Info("m") }},
		{name: "timestamp_zero_omitted", reqs: "LOG-041", desc: `ReportTimestamp, clock returns time.Time{} (zero): no timestamp element`,
			opts: log.Options{ReportTimestamp: true, TimeFunction: func(time.Time) time.Time { return time.Time{} }},
			run:  func(l *log.Logger) { l.Info("m") }},
		{name: "timestamp_utc_conversion", reqs: "LOG-032,LOG-042", desc: `clock 13:45:30 +05:30 then log.NowUTC; ReportTimestamp; Info("m")`,
			opts: log.Options{ReportTimestamp: true, TimeFunction: func(time.Time) time.Time {
				return log.NowUTC(time.Date(2023, 9, 14, 13, 45, 30, 0, time.FixedZone("IST", 5*3600+1800)))
			}},
			run: func(l *log.Logger) { l.Info("m") }},
		{name: "caller", reqs: "LOG-043,LOG-066,LOG-101,LOG-153", desc: `ReportCaller, CallerFormatter returns "file.go:1"; Info("info")`,
			opts: log.Options{ReportCaller: true},
			run:  func(l *log.Logger) { l.Info("info") }},
		{name: "caller_custom_formatter", reqs: "LOG-153", desc: `ReportCaller, CallerFormatter returns "foo"; Info("hi")`,
			opts: log.Options{ReportCaller: true, CallerFormatter: func(string, int, string) string { return "foo" }},
			run:  func(l *log.Logger) { l.Info("hi") }},
		{name: "caller_empty_formatter", reqs: "LOG-043,LOG-066", desc: `ReportCaller, CallerFormatter returns ""; Info("hi")`,
			opts: log.Options{ReportCaller: true, CallerFormatter: func(string, int, string) string { return "" }},
			run:  func(l *log.Logger) { l.Info("hi") }},
		{name: "all_elements_order", reqs: "LOG-040,LOG-060,LOG-100,LOG-120", desc: `timestamp+caller+prefix+With("a",1)+Warn("msg","b",2)`,
			opts: log.Options{ReportTimestamp: true, ReportCaller: true, Prefix: "pre", Fields: []any{"a", 1}},
			run:  func(l *log.Logger) { l.Warn("msg", "b", 2) }},
		{name: "odd_kvs", reqs: "LOG-047,LOG-086,LOG-106,LOG-123", desc: `Info("info","key1","val1","key2")`,
			run: func(l *log.Logger) { l.Info("info", "key1", "val1", "key2") }},
		{name: "odd_kvs_single", reqs: "LOG-047,LOG-106,LOG-123", desc: `Info("info","baz")`,
			run: func(l *log.Logger) { l.Info("info", "baz") }},
		{name: "odd_logger_fields", reqs: "LOG-046", desc: `Options.Fields {"a"} (odd); Info("m","b","c")`,
			opts: log.Options{Fields: []any{"a"}},
			run:  func(l *log.Logger) { l.Info("m", "b", "c") }},
		{name: "fields_order", reqs: "LOG-023,LOG-040,LOG-130,LOG-132", desc: `Options.Fields {"x",1}; With("y",2); Info("m","z",3)`,
			opts: log.Options{Fields: []any{"x", 1}},
			run:  func(l *log.Logger) { l.With("y", 2).Info("m", "z", 3) }},
		{name: "duplicate_keys", reqs: "LOG-115", desc: `With("k",1); Info("m","k",2,"k",3)`,
			run: func(l *log.Logger) { l.With("k", 1).Info("m", "k", 2, "k", 3) }},
		{name: "empty_key", reqs: "LOG-072,LOG-125", desc: `Info("m","","v","k","w")`,
			run: func(l *log.Logger) { l.Info("m", "", "v", "k", "w") }},
		{name: "empty_value", reqs: "LOG-073,LOG-127", desc: `Info("m","k","","k2","v")`,
			run: func(l *log.Logger) { l.Info("m", "k", "", "k2", "v") }},
		{name: "key_special_chars", reqs: "LOG-087,LOG-126", desc: `keys "a b", "a=b", "q\"", "t\tab", "ключ", each with value "v"`,
			run: func(l *log.Logger) {
				l.Info("m", "a b", "v")
				l.Info("m", "a=b", "v")
				l.Info("m", "q\"", "v")
				l.Info("m", "t\tab", "v")
				l.Info("m", "ключ", "v")
			}},
		{name: "key_types", reqs: "LOG-087,LOG-114,LOG-125", desc: `non-string keys: 1, true, error, Stringer, nil, 1.5`,
			run: func(l *log.Logger) {
				l.Info("m", 1, "a", true, "b", errors.New("ekey"), "c", stringer{"k"}, "d", nil, "e", 1.5, "f")
			}},
		{name: "reserved_key_msg", reqs: "LOG-048", desc: `Info("m","msg","x")`,
			run: func(l *log.Logger) { l.Info("m", "msg", "x") }},
		{name: "reserved_key_level_string", reqs: "LOG-048", desc: `Info("m","level","x") (non-Level value)`,
			run: func(l *log.Logger) { l.Info("m", "level", "x") }},
		{name: "reserved_key_level_value", reqs: "LOG-048", desc: `Info("m","level",log.ErrorLevel)`,
			run: func(l *log.Logger) { l.Info("m", "level", log.ErrorLevel) }},
		{name: "reserved_key_time", reqs: "LOG-048", desc: `Info("m","time","x"); Info("m","time",fixedTime)`,
			run: func(l *log.Logger) { l.Info("m", "time", "x"); l.Info("m", "time", fixedTime) }},
		{name: "reserved_key_caller_prefix", reqs: "LOG-048", desc: `Info("m","caller","c.go:9","prefix","p"); Info("m","caller",7,"prefix",8)`,
			run: func(l *log.Logger) {
				l.Info("m", "caller", "c.go:9", "prefix", "p")
				l.Info("m", "caller", 7, "prefix", 8)
			}},
		{name: "formatter_unknown_falls_back_to_text", reqs: "LOG-031", desc: `SetFormatter(Formatter(99)); Info("m","k","v") (all formatter columns render as text)`,
			setup: func(l *log.Logger) { l.SetFormatter(log.Formatter(99)) },
			run:   func(l *log.Logger) { l.Info("m", "k", "v") }},
		{name: "slog_group_top_level", reqs: "LOG-110,LOG-198", dev: textGroupDev, desc: `Info("m", slog.Group("g", slog.Bool("b",true)), "k","v") (top-level Group consumes one slot; Text/logfmt quirk is a Deviation)`,
			run: func(l *log.Logger) { l.Info("m", slog.Group("g", slog.Bool("b", true)), "k", "v") }},
		{name: "slog_attr_top_level", reqs: "LOG-110,LOG-198", dev: textGroupDev, desc: `Info("m", slog.String("a","b"), slog.Int("n",1)) (attrs as keyvals)`,
			run: func(l *log.Logger) { l.Info("m", slog.String("a", "b"), slog.Int("n", 1)) }},
		{name: "slog_nested_group_then_field", reqs: "LOG-109,LOG-110,LOG-198", dev: textGroupDev, desc: `Info("m","g",slog.GroupValue(slog.Group("h",slog.Int("x",1))),"after",2)`,
			run: func(l *log.Logger) {
				l.Info("m", "g", slog.GroupValue(slog.Group("h", slog.Int("x", 1))), "after", 2)
			}},
		{name: "slog_empty_group_then_field", reqs: "LOG-108,LOG-110,LOG-198", dev: textGroupDev, desc: `Info("m","g",slog.GroupValue(),"after",2) (upstream JSON omits the comma after an empty group: invalid JSON; spec silent)`,
			run: func(l *log.Logger) { l.Info("m", "g", slog.GroupValue(), "after", 2) }},
	}
}

func genRecords() {
	var cases []rcase
	cases = append(cases, baseCases()...)
	cases = append(cases, multilineCases()...)
	for _, v := range valueCases() {
		v := v
		cases = append(cases, rcase{
			name: "value_" + v.name, reqs: v.reqs, only: v.only, dev: groupDev(v.name),
			desc: fmt.Sprintf(`Info("msg","key",<%s>)`, v.name),
			run:  func(l *log.Logger) { l.Info("msg", "key", v.v) },
		})
	}
	for _, v := range quoteCases() {
		v := v
		cases = append(cases, rcase{
			name: "quote_" + v.name, reqs: v.reqs, only: v.only,
			desc: fmt.Sprintf(`Info("msg","key",%q)`, v.v),
			run:  func(l *log.Logger) { l.Info("msg", "key", v.v) },
		})
	}
	infos := emitCompact("record", cases)
	addJSON("record/cases.json", "-", "index of record/ cases: name, requirement IDs, call description, formatter.profile files (columns identical to the truecolor/notty representative are folded; see emitCompact)", infos)
}

// genProfiles renders a few styled text cases under all five profiles.
func genProfiles() {
	cases := []rcase{
		{name: "levels_all", reqs: "LOG-025,LOG-026,LOG-061,LOG-089", desc: `level Debug; Debug/Info/Warn/Error/Print with field k=v`,
			opts: log.Options{Level: log.DebugLevel},
			run: func(l *log.Logger) {
				l.Debug("debug", "k", "v")
				l.Info("info", "k", "v")
				l.Warn("warn", "k", "v")
				l.Error("error", "k", "v")
				l.Print("print", "k", "v")
			}},
		{name: "all_elements", reqs: "LOG-026,LOG-089", desc: `timestamp+caller+prefix+fields+quoted+multiline values`,
			opts: log.Options{ReportTimestamp: true, ReportCaller: true, Prefix: "pre"},
			run:  func(l *log.Logger) { l.Info("msg", "a", 1, "q", "x y", "m", "l1\nl2", "z", "") }},
		{name: "raw_ansi_in_value", reqs: "LOG-026,LOG-128", desc: `Info("\x1b[1mbold\x1b[0m","k","\x1b[31mred\x1b[0m")`,
			run: func(l *log.Logger) { l.Info("\x1b[1mbold\x1b[0m", "k", "\x1b[31mred\x1b[0m") }},
	}
	var only []rcase
	for _, c := range cases {
		c.only = []string{"text"}
		only = append(only, c)
	}
	emitMatrix("profiles", only, allProfiles)
}

// --- styles ----------------------------------------------------------------

func genStyles() {
	textOnly := []string{"text"}
	withStyles := func(mod func(st *log.Styles)) func(l *log.Logger) {
		return func(l *log.Logger) {
			st := log.DefaultStyles()
			mod(st)
			l.SetStyles(st)
		}
	}
	valueStyles := withStyles(func(st *log.Styles) {
		// TestTextValueStyles setup.
		st.Value = lipgloss.NewStyle().Bold(true)
		st.Values["key3"] = st.Value.Underline(true)
	})
	cases := []rcase{
		{name: "value_styles_fields", reqs: "LOG-071,LOG-088", desc: `Value bold, Values[key3] bold+underline; Info("info","key1","val1","key2","val2")`,
			setup: valueStyles, run: func(l *log.Logger) { l.Info("info", "key1", "val1", "key2", "val2") }},
		{name: "value_styles_multiline", reqs: "LOG-082,LOG-083,LOG-088", desc: `as above; Error("info","key1","val1\nval2")`,
			setup: valueStyles, run: func(l *log.Logger) { l.Error("info", "key1", "val1\nval2") }},
		{name: "value_styles_multiline_values_key", reqs: "LOG-083", desc: `as above; Info("m","key3","a\nb\nc") (last line uses Values[key3])`,
			setup: valueStyles, run: func(l *log.Logger) { l.Info("m", "key3", "a\nb\nc") }},
		{name: "value_styles_odd", reqs: "LOG-086", desc: `as above; Info("info","key1","val1","key3")`,
			setup: valueStyles, run: func(l *log.Logger) { l.Info("info", "key1", "val1", "key3") }},
		{name: "value_styles_quoted", reqs: "LOG-088", desc: `as above; Info("m","key1","a b","key3","x=y")`,
			setup: valueStyles, run: func(l *log.Logger) { l.Info("m", "key1", "a b", "key3", "x=y") }},
		{name: "value_styles_empty", reqs: "LOG-073,LOG-088", desc: `as above; Info("m","key1","","key3","")`,
			setup: valueStyles, run: func(l *log.Logger) { l.Info("m", "key1", "", "key3", "") }},
		{name: "keys_style", reqs: "LOG-071", desc: `Keys[k] red fg, Key italic, Separator blue; Info("m","k","v","other","w")`,
			setup: withStyles(func(st *log.Styles) {
				st.Keys["k"] = lipgloss.NewStyle().Foreground(lipgloss.Color("#ff0000"))
				st.Key = lipgloss.NewStyle().Italic(true)
				st.Separator = lipgloss.NewStyle().Foreground(lipgloss.Color("4"))
			}), run: func(l *log.Logger) { l.Info("m", "k", "v", "other", "w") }},
		{name: "custom_level_funky", reqs: "LOG-070", desc: `Levels[1234] = Bold.SetString("FUNKY"); SetLevel(1234); Log(1234,"foobar")`,
			setup: withStyles(func(st *log.Styles) { st.Levels[1234] = lipgloss.NewStyle().Bold(true).SetString("FUNKY") }),
			run:   func(l *log.Logger) { l.SetLevel(1234); l.Log(1234, "foobar") }},
		{name: "custom_level_styled_name_empty", reqs: "LOG-010,LOG-012", desc: `Levels[2] = SetString("TWO"); Log(2,"m") (JSON/logfmt level name is "")`,
			setup: withStyles(func(st *log.Styles) { st.Levels[2] = lipgloss.NewStyle().SetString("TWO") }),
			run:   func(l *log.Logger) { l.Log(2, "m") }},
		{name: "level_style_empty_string", reqs: "LOG-069", desc: `Levels[Info] = NewStyle() (renders ""); Info("m")`,
			setup: withStyles(func(st *log.Styles) { st.Levels[log.InfoLevel] = lipgloss.NewStyle() }),
			run:   func(l *log.Logger) { l.Info("m") }},
		{name: "level_style_removed", reqs: "LOG-010,LOG-069", desc: `delete(Levels, Info); Info("m","k","v")`,
			setup: withStyles(func(st *log.Styles) { delete(st.Levels, log.InfoLevel) }),
			run:   func(l *log.Logger) { l.Info("m", "k", "v") }},
		{name: "level_badge_wide", reqs: "LOG-090", desc: `Levels[Info] = Bold.Width(5).SetString("INFORMATION"); Info("m")`,
			setup: withStyles(func(st *log.Styles) {
				st.Levels[log.InfoLevel] = lipgloss.NewStyle().Bold(true).Width(5).SetString("INFORMATION")
			}),
			run: func(l *log.Logger) { l.Info("m") }},
		{name: "element_styles", reqs: "LOG-065,LOG-066,LOG-067,LOG-068", desc: `Timestamp/Caller/Prefix/Message styles coloured; all elements`,
			opts: log.Options{ReportTimestamp: true, ReportCaller: true, Prefix: "p"},
			setup: withStyles(func(st *log.Styles) {
				st.Timestamp = lipgloss.NewStyle().Foreground(lipgloss.Color("1"))
				st.Caller = lipgloss.NewStyle().Foreground(lipgloss.Color("2"))
				st.Prefix = lipgloss.NewStyle().Foreground(lipgloss.Color("3"))
				st.Message = lipgloss.NewStyle().Foreground(lipgloss.Color("#123456"))
			}),
			run: func(l *log.Logger) { l.Info("msg", "k", "v") }},
		{name: "set_styles_nil", reqs: "LOG-029", desc: `custom styles then SetStyles(nil) restores defaults; Info("m","k","v")`,
			setup: func(l *log.Logger) {
				st := log.DefaultStyles()
				st.Key = lipgloss.NewStyle().Foreground(lipgloss.Color("1"))
				l.SetStyles(st)
				l.SetStyles(nil)
			},
			run: func(l *log.Logger) { l.Info("m", "k", "v") }},
	}
	for i := range cases {
		cases[i].only = textOnly
	}
	// custom_level_styled_name_empty is interesting for all formatters.
	for i := range cases {
		if cases[i].name == "custom_level_styled_name_empty" || cases[i].name == "level_style_removed" {
			cases[i].only = nil
		}
	}
	emitMatrix("styles", cases, allProfiles)
}

// --- sub-loggers -------------------------------------------------------------

func genSubLoggers() {
	cases := []rcase{
		{name: "with_no_args", reqs: "LOG-131", desc: `With().Info("info")`,
			run: func(l *log.Logger) { l.With().Info("info") }},
		{name: "with_fields", reqs: "LOG-130,LOG-132", desc: `With("foo","bar").Info("info","foobar","baz")`,
			run: func(l *log.Logger) { l.With("foo", "bar").Info("info", "foobar", "baz") }},
		{name: "with_nested", reqs: "LOG-130", desc: `With("a",1).With("b",2).Info("m"); parent Info("p")`,
			run: func(l *log.Logger) {
				c := l.With("a", 1)
				c.With("b", 2).Info("m")
				l.Info("p")
			}},
		{name: "with_odd", reqs: "LOG-046", desc: `With("a").Info("m","b","c") then With("a").Info("m","b")`,
			run: func(l *log.Logger) { l.With("a").Info("m", "b", "c"); l.With("a").Info("m", "b") }},
		{name: "with_prefix_replaces", reqs: "LOG-136", desc: `SetPrefix("a"); WithPrefix("b").Info("m"); parent Info("p")`,
			setup: func(l *log.Logger) { l.SetPrefix("a") },
			run: func(l *log.Logger) {
				l.WithPrefix("b").Info("m")
				l.Info("p")
			}},
		{name: "with_prefix_empty", reqs: "LOG-136", desc: `SetPrefix("a"); WithPrefix("").Info("m")`,
			setup: func(l *log.Logger) { l.SetPrefix("a") },
			run:   func(l *log.Logger) { l.WithPrefix("").Info("m") }},
		{name: "snapshot_config", reqs: "LOG-133", desc: `child := With("c",1); parent SetPrefix("P"), SetLevel(Error), SetReportTimestamp(true); child Info, parent Error`,
			run: func(l *log.Logger) {
				child := l.With("c", 1)
				l.SetPrefix("P")
				l.SetLevel(log.ErrorLevel)
				l.SetReportTimestamp(true)
				child.Info("child")
				l.Info("parent-filtered")
				l.Error("parent")
			}},
		{name: "child_setters_isolated", reqs: "LOG-133", desc: `child := With(); child.SetPrefix("C"); child.SetFormatter(JSON); child Info; parent Info`,
			run: func(l *log.Logger) {
				child := l.With()
				child.SetPrefix("C")
				child.SetFormatter(log.JSONFormatter)
				child.Info("child")
				l.Info("parent")
			}},
		{name: "shared_sink", reqs: "LOG-134", desc: `parent and With() child interleave writes into the same buffer`,
			run: func(l *log.Logger) {
				child := l.With("child", true)
				l.Info("1")
				child.Info("2")
				l.Info("3")
			}},
		{name: "styles_maps_shared", reqs: "LOG-135", dev: []string{"text"}, desc: `child := With(); then parent's Styles.Keys["k"] set red; child Info("m","k","v") picks it up (Go shares maps; port deep-copies)`,
			only: []string{"text"},
			run: func(l *log.Logger) {
				st := log.DefaultStyles()
				l.SetStyles(st)
				child := l.With()
				st.Keys["k"] = lipgloss.NewStyle().Foreground(lipgloss.Color("#ff0000"))
				child.Info("m", "k", "v")
			}},
	}
	emitCompact("sublogger", cases)
}

// groupDev returns the Deviation formatters for value cases holding slog groups.
func groupDev(name string) []string {
	switch name {
	case "slog_group_value", "slog_group_empty":
		return textGroupDev
	}
	return nil
}
