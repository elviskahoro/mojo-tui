package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"log/slog"
	"math"
	"os"
	"os/exec"
	"strings"
	"time"

	"charm.land/log/v2"
)

// --- levels ------------------------------------------------------------------

func genLevels() {
	type lvl struct {
		Value  int64  `json:"value"`
		String string `json:"string"`
	}
	var lv []lvl
	for _, v := range []int64{-4, 0, 4, 8, 12, -5, -1, 1, 2, 500, 1234, math.MaxInt32, math.MaxInt64} {
		lv = append(lv, lvl{v, log.Level(v).String()})
	}
	addJSON("level/strings.json", "LOG-001,LOG-003", "Level(v).String() for standard, custom and max-int levels", lv)

	type pl struct {
		Input string `json:"input"`
		Level int64  `json:"level"`
		Err   string `json:"error"`
		IsInv bool   `json:"is_invalid_level"`
	}
	var ps []pl
	for _, s := range []string{"debug", "info", "warn", "error", "fatal", "Info", "WARN", "FATAL", "DeBuG",
		"", "foo", "warning", "err", " info", "info ", "INFO\n", "\u00fcn\u00efcode", `qu"ote`} {
		l, err := log.ParseLevel(s)
		e := ""
		if err != nil {
			e = err.Error()
		}
		ps = append(ps, pl{s, int64(l), e, errors.Is(err, log.ErrInvalidLevel)})
	}
	addJSON("level/parse.json", "LOG-004,LOG-005", "ParseLevel(input): returned level value and exact error text", ps)

	var d bytes.Buffer
	l := log.New(&d)
	addJSON("level/defaults.json", "LOG-002,LOG-020,LOG-021", "defaults of a fresh logger and package constants", map[string]any{
		"default_level":       int64(l.GetLevel()),
		"default_prefix":      l.GetPrefix(),
		"default_time_format": log.DefaultTimeFormat,
		"keys": map[string]string{
			"timestamp": log.TimestampKey, "message": log.MessageKey, "level": log.LevelKey,
			"caller": log.CallerKey, "prefix": log.PrefixKey,
		},
		"formatters": map[string]int{"text": int(log.TextFormatter), "json": int(log.JSONFormatter), "logfmt": int(log.LogfmtFormatter)},
		"levels": map[string]int64{"debug": int64(log.DebugLevel), "info": int64(log.InfoLevel), "warn": int64(log.WarnLevel),
			"error": int64(log.ErrorLevel), "fatal": int64(log.FatalLevel)},
	})
}

// --- callers -----------------------------------------------------------------

func genCallers() {
	type cc struct {
		File  string `json:"file"`
		Line  int    `json:"line"`
		Short string `json:"short"`
		Long  string `json:"long"`
	}
	var cs []cc
	for _, f := range []string{
		"/home/user/go/src/github.com/charmbracelet/log/text_test.go",
		"log/text_test.go", "text_test.go", "a/b", "/a", "/", "", "a//b//c",
		`C:\Users\x\proj\main.go`, `C:/Users/x/proj/main.go`, "dir/", "/dir/sub/",
	} {
		cs = append(cs, cc{f, 52, log.ShortCallerFormatter(f, 52, "pkg.Fn"), log.LongCallerFormatter(f, 52, "pkg.Fn")})
	}
	addJSON("caller/formatters.json", "LOG-150,LOG-151,LOG-152", "ShortCallerFormatter / LongCallerFormatter outputs for fixed paths (line 52)", cs)

	// Real caller capture with a fixed long path is location dependent, so the
	// short formatter is exercised through a formatter that receives a fixed
	// path instead.
	cases := []rcase{
		{name: "short_formatter_fixed_path", reqs: "LOG-066,LOG-150", desc: `ReportCaller with CallerFormatter = Short applied to "/x/log/text_test.go":52`,
			opts: log.Options{ReportCaller: true, CallerFormatter: func(_ string, _ int, fn string) string {
				return log.ShortCallerFormatter("/x/log/text_test.go", 52, fn)
			}},
			run: func(l *log.Logger) { l.Info("info") }},
		{name: "caller_with_prefix_and_ts", reqs: "LOG-040,LOG-066", desc: `ReportCaller+ReportTimestamp+prefix; Info("m")`,
			opts: log.Options{ReportCaller: true, ReportTimestamp: true, Prefix: "p"},
			run:  func(l *log.Logger) { l.Info("m") }},
		{name: "caller_toggle", reqs: "LOG-043", desc: `SetReportCaller(true) Info("a"); SetReportCaller(false) Info("b")`,
			run: func(l *log.Logger) {
				l.SetReportCaller(true)
				l.Info("a")
				l.SetReportCaller(false)
				l.Info("b")
			}},
	}
	emitCompact("caller", cases)
}

// --- time layouts --------------------------------------------------------------

func genTimeLayouts() {
	layouts := []string{
		log.DefaultTimeFormat,
		time.Layout, time.ANSIC, time.UnixDate, time.RubyDate, time.RFC822, time.RFC822Z,
		time.RFC850, time.RFC1123, time.RFC1123Z, time.RFC3339, time.RFC3339Nano,
		time.Kitchen, time.Stamp, time.StampMilli, time.StampMicro, time.StampNano,
		time.DateTime, time.DateOnly, time.TimeOnly,
		"2006 01 02 15 04 05", "06 1 2 3 4 5", "Jan January Mon Monday", "_2 __2 002",
		"3:04:05PM pm", "15:04:05.000", "15:04:05.999", "15:04:05.000000", "15:04:05.999999999",
		"15:04:05,000", "Z07:00 Z0700 Z07 -07:00 -0700 -07 -07:00:00 Z07:00:00", "MST",
		"literal text 2006", "", "2006-01-02T15:04:05Z07:00 [MST]",
	}
	times := map[string]time.Time{
		"utc_fixed":    fixedTime,
		"year2_zero":   time.Time{}.AddDate(1, 0, 0),
		"ist_+0530":    time.Date(2024, time.February, 29, 0, 5, 9, 1000, time.FixedZone("IST", 5*3600+1800)),
		"pst_-0800":    time.Date(1999, time.December, 31, 23, 59, 59, 999999999, time.FixedZone("PST", -8*3600)),
		"unnamed_zone": time.Date(2001, time.July, 4, 12, 0, 0, 500000000, time.FixedZone("", -3*3600-30*60)),
		"noon_utc":     time.Date(2010, time.January, 1, 12, 0, 0, 0, time.UTC),
	}
	type tl struct {
		Layout string            `json:"layout"`
		Out    map[string]string `json:"formatted"`
	}
	var rows []tl
	for _, ly := range layouts {
		m := map[string]string{}
		for name, t := range times {
			m[name] = t.Format(ly)
		}
		rows = append(rows, tl{ly, m})
	}
	inputs := map[string]string{}
	for name, t := range times {
		inputs[name] = t.Format(time.RFC3339Nano)
	}
	addJSON("time/layouts.json", "LOG-158,LOG-159", "Go reference-layout formatting: layout x fixed instant (inputs given as RFC3339Nano)", map[string]any{
		"inputs": inputs, "cases": rows,
	})
}

// --- std-lib adapter --------------------------------------------------------------

func genStdLog() {
	inputs := []string{
		"DEBUG debug message", "INFO info message", "WARN  warn   message  ", "ERROR error message",
		"ERR err message", "ERRORS plural", "INFORMATION word", "no prefix here", "info lowercase",
		"WARNING long", "trailing\n\n", "", "DEBUG", "  INFO leading space",
	}
	type cfg struct {
		name, reqs, desc string
		level            log.Level
		opts             []log.StandardLogOptions
	}
	cfgs := []cfg{
		{"detect", "LOG-180,LOG-181,LOG-182,LOG-186", "no options: prefix detection", log.InfoLevel, nil},
		{"detect_debug_level", "LOG-181,LOG-183", "no options, logger level Debug", log.DebugLevel, nil},
		{"force_zero_value", "LOG-185", "StandardLogOptions{} (zero value forces Info)", log.DebugLevel, []log.StandardLogOptions{{}}},
		{"force_debug_filtered", "LOG-183", "ForceLevel Debug at logger level Info: all filtered", log.InfoLevel, []log.StandardLogOptions{{ForceLevel: log.DebugLevel}}},
		{"force_debug", "LOG-183", "ForceLevel Debug at logger level Debug", log.DebugLevel, []log.StandardLogOptions{{ForceLevel: log.DebugLevel}}},
		{"force_warn", "LOG-183", "ForceLevel Warn", log.InfoLevel, []log.StandardLogOptions{{ForceLevel: log.WarnLevel}}},
		{"force_error", "LOG-183", "ForceLevel Error", log.InfoLevel, []log.StandardLogOptions{{ForceLevel: log.ErrorLevel}}},
		{"force_fatal_dropped", "LOG-184,DEVIATION", "ForceLevel Fatal: Go drops every line (port logs instead)", log.InfoLevel, []log.StandardLogOptions{{ForceLevel: log.FatalLevel}}},
		{"force_custom_dropped", "LOG-184,DEVIATION", "ForceLevel 6 (custom): Go drops every line (port logs instead)", log.InfoLevel, []log.StandardLogOptions{{ForceLevel: 6}}},
	}
	type res struct {
		Input   string `json:"input"`
		N       int    `json:"n"`
		Err     string `json:"err"`
		Output  string `json:"output"`
		Printed string `json:"via_print_output"`
	}
	for _, c := range cfgs {
		for _, f := range formatters {
			var rows []res
			for _, in := range inputs {
				var buf bytes.Buffer
				l := newLogger(&buf, log.Options{Level: c.level, Formatter: f.f}, pNoTTY)
				sl := l.StandardLog(c.opts...)
				// Direct Write on the adapter's writer.
				n, err := sl.Writer().Write([]byte(in))
				e := ""
				if err != nil {
					e = err.Error()
				}
				direct := buf.String()
				buf.Reset()
				sl.Print(in)
				rows = append(rows, res{in, n, e, direct, buf.String()})
			}
			addJSON(fmt.Sprintf("stdlog/%s.%s.json", c.name, f.name), c.reqs,
				"StandardLog adapter, "+c.desc+": Writer().Write(input) and Print(input) outputs ["+f.name+", notty]", rows)
		}
	}
	// Styled view of detection.
	var buf bytes.Buffer
	l := newLogger(&buf, log.Options{Level: log.DebugLevel}, pTrueColor)
	sl := l.StandardLog()
	for _, in := range inputs {
		sl.Print(in)
	}
	add("stdlog/detect_all.text.truecolor.golden", "LOG-181", "StandardLog().Print of every stdlog input at level Debug, text, truecolor", buf.Bytes())
}

// --- slog handler -------------------------------------------------------------------

func genSlog() {
	ctx := context.Background()
	rec := func(level slog.Level, msg string, attrs ...slog.Attr) slog.Record {
		r := slog.NewRecord(fixedTime, level, msg, 0)
		r.AddAttrs(attrs...)
		return r
	}
	handle := func(h slog.Handler, r slog.Record) {
		if h.Enabled(ctx, r.Level) {
			if err := h.Handle(ctx, r); err != nil {
				panic(err)
			}
		}
	}
	cases := []rcase{
		{name: "simple_levels", reqs: "LOG-190,LOG-192", desc: `level Debug; slog records debug/info/warn/error with foo=bar`,
			opts: log.Options{Level: log.DebugLevel},
			run: func(l *log.Logger) {
				handle(l, rec(slog.LevelDebug, "slog debug"))
				handle(l, rec(slog.LevelInfo, "slog info"))
				handle(l, rec(slog.LevelWarn, "slog warn", slog.String("foo", "bar")))
				handle(l, rec(slog.LevelError, "slog error", slog.String("foo", "bar")))
			}},
		{name: "enabled_filter", reqs: "LOG-190,LOG-191", desc: `level Info; Handle called directly on a debug record (re-check drops it), then info`,
			run: func(l *log.Logger) {
				_ = l.Handle(ctx, rec(slog.LevelDebug, "dropped"))
				_ = l.Handle(ctx, rec(slog.LevelInfo, "kept"))
			}},
		{name: "record_time", reqs: "LOG-042,LOG-191", desc: `ReportTimestamp, identity TimeFunction; record.Time = fixed instant, then a zero-time record`,
			opts: log.Options{ReportTimestamp: true, TimeFunction: func(t time.Time) time.Time { return t }},
			run: func(l *log.Logger) {
				handle(l, rec(slog.LevelInfo, "timed"))
				handle(l, slog.NewRecord(time.Time{}, slog.LevelInfo, "untimed", 0))
			}},
		{name: "no_pc_no_caller", reqs: "LOG-191", desc: `ReportCaller; record with PC 0 -> no caller element`,
			opts: log.Options{ReportCaller: true},
			run:  func(l *log.Logger) { handle(l, rec(slog.LevelInfo, "m")) }},
		{name: "with_attrs", reqs: "LOG-193", desc: `WithAttrs([a=b]).Handle(info "message", foo=bar)`,
			run: func(l *log.Logger) {
				handle(l.WithAttrs([]slog.Attr{slog.String("a", "b")}), rec(slog.LevelInfo, "message", slog.String("foo", "bar")))
			}},
		{name: "with_attrs_chain", reqs: "LOG-193", desc: `WithAttrs([a=1]).WithAttrs([b=2]).Handle(info "m", c=3)`,
			run: func(l *log.Logger) {
				h := l.WithAttrs([]slog.Attr{slog.Int("a", 1)}).WithAttrs([]slog.Attr{slog.Int("b", 2)})
				handle(h, rec(slog.LevelInfo, "m", slog.Int("c", 3)))
			}},
		{name: "with_group", reqs: "LOG-194,LOG-195", desc: `WithGroup("charm").WithGroup("bracelet").Handle(info "message", k=v)`,
			run: func(l *log.Logger) {
				handle(l.WithGroup("charm").WithGroup("bracelet"), rec(slog.LevelInfo, "message", slog.String("k", "v")))
			}},
		{name: "with_group_empty_message", reqs: "LOG-194", desc: `WithGroup("charm").WithGroup("bracelet").Handle(info "")`,
			run: func(l *log.Logger) {
				handle(l.WithGroup("charm").WithGroup("bracelet"), rec(slog.LevelInfo, ""))
			}},
		{name: "with_group_existing_prefix", reqs: "LOG-194", desc: `SetPrefix("app"); WithGroup("db").Handle(info "m")`,
			setup: func(l *log.Logger) { l.SetPrefix("app") },
			run:   func(l *log.Logger) { handle(l.WithGroup("db"), rec(slog.LevelInfo, "m")) }},
		{name: "custom_level_500_at_600", reqs: "LOG-196", desc: `SetLevel(600); record level 500 "foo" dropped`,
			setup: func(l *log.Logger) { l.SetLevel(600) },
			run:   func(l *log.Logger) { handle(l, rec(500, "foo")) }},
		{name: "custom_level_500_at_100", reqs: "LOG-196", desc: `SetLevel(100); record level 500 "foo" printed`,
			setup: func(l *log.Logger) { l.SetLevel(100) },
			run:   func(l *log.Logger) { handle(l, rec(500, "foo")) }},
		{name: "group_attr", reqs: "LOG-110,LOG-198", dev: textGroupDev, desc: `record attr slog.Group("g", slog.Bool("b",true)) then k=v`,
			run: func(l *log.Logger) {
				handle(l, rec(slog.LevelInfo, "message", slog.Group("g", slog.Bool("b", true)), slog.String("k", "v")))
			}},
		{name: "group_attr_empty", reqs: "LOG-110", desc: `record attr slog.Group("g") (empty, dropped by slog) then k=v`,
			run: func(l *log.Logger) {
				handle(l, rec(slog.LevelInfo, "message", slog.Group("g"), slog.String("k", "v")))
			}},
		{name: "logger_frontend", reqs: "LOG-192,LOG-197", desc: `slog.New(l).Info("message","n",1,"s","x") via the slog front end`,
			run: func(l *log.Logger) { slog.New(l).Info("message", "n", 1, "s", "x") }},
	}
	// TestSlogAttr: the same attrs through the slog front end.
	attrs := []struct {
		name string
		kvs  []any
	}{
		{"any", []any{"any", slog.AnyValue(42)}},
		{"bool", []any{"bool", slog.BoolValue(false)}},
		{"duration", []any{"duration", slog.DurationValue(3 * time.Hour)}},
		{"float64", []any{"float64", slog.Float64Value(123)}},
		{"string", []any{"string", slog.StringValue("hello")}},
		{"time", []any{"_time", slog.TimeValue(time.Unix(0, 0).UTC())}},
		{"uint64", []any{"uint64", slog.Uint64Value(42)}},
		{"group", []any{slog.Group("g", slog.Bool("b", true))}},
		{"log_valuer_int", []any{"lv", logValuer{slog.AnyValue(42)}}},
		{"log_valuer_group", []any{"lv", logValuer{slog.GroupValue(slog.String("first", "hello"), slog.String("last", "world"))}}},
	}
	for _, a := range attrs {
		a := a
		reqs := "LOG-112,LOG-197"
		var dev []string
		if a.name == "group" {
			reqs = "LOG-110,LOG-197,LOG-198"
			dev = textGroupDev
		}
		var only []string
		if a.name == "log_valuer_group" {
			only = []string{"json"} // %+v of a group Value prints a pointer
		}
		cases = append(cases, rcase{name: "attr_" + a.name, reqs: reqs, only: only, dev: dev,
			desc: fmt.Sprintf("slog.New(l).Info(\"message\", %s attr) (TestSlogAttr)", a.name),
			run:  func(l *log.Logger) { slog.New(l).Info("message", a.kvs...) }})
	}
	emitCompact("slog", cases)
}

// --- global default logger ----------------------------------------------------------

func genGlobal() {
	type step struct {
		name, reqs, desc string
		run              func()
	}
	var buf bytes.Buffer
	reset := func(o log.Options) {
		buf.Reset()
		o.TimeFunction = zeroTime
		o.CallerFormatter = fixedCaller
		l := log.NewWithOptions(&buf, o)
		l.SetColorProfile(pNoTTY.p)
		log.SetDefault(l)
	}
	steps := []step{
		{"with", "LOG-172,LOG-173", `default(ReportTimestamp, year-2 clock); log.With("foo","bar").Info("info")`, func() {
			reset(log.Options{ReportTimestamp: true})
			log.With("foo", "bar").Info("info")
		}},
		{"json_formatter", "LOG-174", `log.SetFormatter(JSON); log.Info("info")`, func() {
			reset(log.Options{})
			log.SetFormatter(log.JSONFormatter)
			log.Info("info")
		}},
		{"package_functions", "LOG-172", `log.SetLevel(Debug); Debug/Info/Warn/Error/Print and f-variants; log.Log(Info,"l")`, func() {
			reset(log.Options{})
			log.SetLevel(log.DebugLevel)
			log.Debug("d", "k", 1)
			log.Info("i")
			log.Warn("w")
			log.Error("e")
			log.Print("p")
			log.Debugf("df %d", 1)
			log.Infof("if %d", 2)
			log.Warnf("wf %d", 3)
			log.Errorf("ef %d", 4)
			log.Printf("pf %d", 5)
			log.Log(log.InfoLevel, "l")
			log.Logf(log.WarnLevel, "lf %s", "x")
		}},
		{"prefix_and_with_prefix", "LOG-030,LOG-136,LOG-172", `log.SetPrefix("a"); Info; log.WithPrefix("b").Info; log.GetPrefix() appended`, func() {
			reset(log.Options{})
			log.SetPrefix("a")
			log.Info("m")
			log.WithPrefix("b").Info("m")
			fmt.Fprintf(&buf, "GetPrefix=%q GetLevel=%d\n", log.GetPrefix(), log.GetLevel())
		}},
		{"custom_level", "LOG-008,LOG-172", `log.SetLevel(500); log.Logf(500,"foo")`, func() {
			reset(log.Options{})
			log.SetLevel(500)
			log.Logf(500, "foo")
		}},
		{"print_at_fatal_level", "LOG-009", `log.SetLevel(Fatal); log.Print("p"); log.Printf("%s","pf")`, func() {
			reset(log.Options{})
			log.SetLevel(log.FatalLevel)
			log.Print("p")
			log.Printf("%s", "pf")
		}},
		{"set_output_discard", "LOG-028", `log.SetOutput(io.Discard); Info dropped; SetOutput(buf); Info shown`, func() {
			reset(log.Options{})
			log.SetOutput(discard{})
			log.Info("not shown (custom discard writer is not io.Discard; written nowhere)")
			log.SetOutput(&buf)
			log.Info("shown")
		}},
	}
	for _, s := range steps {
		s.run()
		add("global/"+s.name+".text.notty.golden", s.reqs, s.desc, append([]byte(nil), buf.Bytes()...))
	}

	// LOG-050: reserved key names are mutable package variables.
	saved := log.TimestampKey
	log.TimestampKey = "other-time"
	for _, f := range formatters {
		var b bytes.Buffer
		l := newLogger(&b, log.Options{ReportTimestamp: true, TimeFunction: zeroTime, Formatter: f.f}, pNoTTY)
		l.Info("info")
		add("record_custom_key/timestamp_key_other_time."+f.name+".notty.golden", "LOG-050",
			`log.TimestampKey = "other-time"; ReportTimestamp, year-2 clock; Info("info") [`+f.name+`]`, b.Bytes())
	}
	log.TimestampKey = saved
	saved = log.MessageKey
	log.MessageKey = "message"
	for _, f := range formatters {
		var b bytes.Buffer
		l := newLogger(&b, log.Options{Formatter: f.f}, pNoTTY)
		l.Info("info", "msg", "user")
		add("record_custom_key/message_key_message."+f.name+".notty.golden", "LOG-050,LOG-048",
			`log.MessageKey = "message"; Info("info","msg","user") [`+f.name+`]`, b.Bytes())
	}
	log.MessageKey = saved
	log.SetDefault(newLogger(&bytes.Buffer{}, log.Options{}, pNoTTY))
}

type discard struct{}

func (discard) Write(p []byte) (int, error) { return len(p), nil }

// --- fatal (subprocess) ---------------------------------------------------------------

var fatalCases = []struct {
	name, reqs, desc string
	run              func(l *log.Logger)
}{
	{"fatal", "LOG-013", `Fatal("bye","k","v") at level Info`, func(l *log.Logger) { l.Fatal("bye", "k", "v") }},
	{"fatalf", "LOG-013", `Fatalf("bye %d", 1)`, func(l *log.Logger) { l.Fatalf("bye %d", 1) }},
	{"fatal_filtered", "LOG-013", `SetLevel(100); Fatal("hidden"): no output but exit 1`, func(l *log.Logger) {
		l.SetLevel(100)
		l.Fatal("hidden")
	}},
	{"fatal_global", "LOG-175", `log.SetDefault(l); log.Fatal("global")`, func(l *log.Logger) {
		log.SetDefault(l)
		log.Fatal("global")
	}},
	{"fatalf_global", "LOG-175", `log.SetDefault(l); log.Fatalf("global %s","f")`, func(l *log.Logger) {
		log.SetDefault(l)
		log.Fatalf("global %s", "f")
	}},
}

func runFatalChild(name string) {
	for _, c := range fatalCases {
		if c.name == name {
			l := log.NewWithOptions(os.Stdout, log.Options{TimeFunction: fixedClock, CallerFormatter: fixedCaller})
			l.SetColorProfile(pNoTTY.p)
			c.run(l)
			return
		}
	}
	fmt.Fprintln(os.Stderr, "unknown fatal case", name)
	os.Exit(4)
}

func genFatal() {
	exe, err := os.Executable()
	if err != nil {
		panic(err)
	}
	type res struct {
		Stdout   string `json:"stdout"`
		ExitCode int    `json:"exit_code"`
	}
	for _, c := range fatalCases {
		cmd := exec.Command(exe, "-fatal-child", c.name)
		cmd.Env = []string{"NO_COLOR=1", "TERM=dumb"}
		var out bytes.Buffer
		cmd.Stdout = &out
		cmd.Stderr = os.Stderr
		err := cmd.Run()
		code := 0
		var ee *exec.ExitError
		if errors.As(err, &ee) {
			code = ee.ExitCode()
		} else if err != nil {
			panic(err)
		}
		addJSON("fatal/"+c.name+".json", c.reqs, c.desc+" (subprocess; stdout + exit code, text, notty)", res{out.String(), code})
	}
	_ = strings.TrimSpace
}
