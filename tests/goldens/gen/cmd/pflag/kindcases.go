package main

import (
	"bytes"
	"fmt"
	"io"
	"strings"

	"github.com/spf13/pflag"
)

// kindTable lists inputs per kind for the value × {valid, invalid, empty,
// whitespace, boundary} families (§5.1 step 4) and the values tables.
type kindTable struct {
	def        *string // non-zero default used in parse cases (nil: none/zero)
	valid      []string
	invalid    []string
	whitespace []string
	boundary   []string
	defaults   []string // extra default texts for DefValue / usage formatting
	reqs       []string
}

var intValid = []string{"42", "-42", "+5", "0x1F", "0X1f", "0o17", "0O17", "017", "0b101", "0B11", "1_000", "0x_1F", "0", "-0"}
var intInvalid = []string{"abc", "1.5", "0x", "_1", "1__0", "1_", "0b2", "08", "", "--1", "1e3"}
var uintValid = []string{"42", "0x1F", "0o17", "017", "0b101", "1_000", "0"}
var uintInvalid = []string{"-1", "+1", "abc", "", "1.0", "-0"}
var floatValid = []string{"2.7", "10", "1e6", "1000000", "100000", "2718e28", "-172e12", "0x1p-2", "0x1.8p1", "inf", "-Inf", "+infinity", "NaN", "1_000.5", ".5", "5.", "1e-7", "0.0001", "0.00001", "123456789", "1.234567e+06", "-0", "1E3"}
var floatInvalid = []string{"abc", "1e", "0x1", "", "1..2", "_1", "infinit", "1_", "0x1p"}

var kindTables = map[string]kindTable{
	"bool": {nil, []string{"true", "1", "t", "T", "TRUE", "True", "0", "f", "F", "FALSE", "False", "false"},
		[]string{"yes", "tRUE", "2", "", "on"}, []string{" true", "true "}, nil, []string{"true", "false"}, []string{"FLG-170"}},
	"int": {s("7"), intValid, intInvalid, []string{" 1", "1 "},
		[]string{"-9223372036854775808", "9223372036854775807", "9223372036854775808", "-9223372036854775809"},
		[]string{"0", "27", "-1"}, []string{"FLG-171"}},
	"int8": {s("7"), intValid[:6], intInvalid[:4], []string{" 1"}, []string{"-128", "127", "128", "-129", "0x7f", "0x80"},
		[]string{"0", "-8"}, []string{"FLG-172"}},
	"int16": {s("7"), intValid[:6], intInvalid[:4], []string{" 1"}, []string{"-32768", "32767", "32768", "-32769"},
		[]string{"0", "16"}, []string{"FLG-172"}},
	"int32": {s("7"), intValid[:6], intInvalid[:4], []string{" 1"}, []string{"-2147483648", "2147483647", "2147483648", "-2147483649"},
		[]string{"0", "32"}, []string{"FLG-172"}},
	"int64": {s("7"), intValid, intInvalid[:6], []string{" 1"}, []string{"-9223372036854775808", "9223372036854775807", "9223372036854775808", "-9223372036854775809"},
		[]string{"0", "64"}, []string{"FLG-172"}},
	"uint": {s("7"), uintValid, uintInvalid, []string{" 1"}, []string{"18446744073709551615", "18446744073709551616"},
		[]string{"0", "24"}, []string{"FLG-173"}},
	"uint8":  {s("7"), uintValid[:4], uintInvalid[:3], []string{" 1"}, []string{"255", "256", "0xff", "0x100"}, []string{"0", "8"}, []string{"FLG-173"}},
	"uint16": {s("7"), uintValid[:4], uintInvalid[:3], []string{" 1"}, []string{"65535", "65536"}, []string{"0", "16"}, []string{"FLG-173"}},
	"uint32": {s("7"), uintValid[:4], uintInvalid[:3], []string{" 1"}, []string{"4294967295", "4294967296"}, []string{"0", "32"}, []string{"FLG-173"}},
	"uint64": {s("7"), uintValid, uintInvalid, []string{" 1"}, []string{"18446744073709551615", "18446744073709551616"}, []string{"0", "64"}, []string{"FLG-173"}},
	"float32": {s("2.5"), floatValid, floatInvalid, []string{" 1", "1 "},
		[]string{"3.4028235e38", "3.5e38", "-3.5e38", "1e-46", "1.4e-45", "16777217", "0.1"},
		[]string{"0", "2.7", "1e+06", "-1.72e+14", "0.1"}, []string{"FLG-174"}},
	"float64": {s("2.5"), floatValid, floatInvalid, []string{" 1", "1 "},
		[]string{"1.7976931348623157e308", "1.8e308", "-1.8e308", "5e-324", "1e-400", "0.1", "9007199254740993"},
		[]string{"0", "2.7", "2.718e+31", "1e+21", "1e+20", "0.000001", "1e-07"}, []string{"FLG-174"}},
	"string": {s("init"), []string{"hello", "a b", "--x", "=", "é", "tab\there", "quote\"d", "back\\slash", "nl\nx", "\x01ctl"},
		nil, []string{"  padded  "}, nil, []string{"", "foo", "a\"b", "é", "\x00", "line\nbreak"}, []string{"FLG-175", "FLG-247", "FLG-146"}},
	"count": {nil, []string{"+1", "3", "0", "0x10", "-2", "017"}, []string{"a", "9223372036854775808", "1.5", "", "++1"},
		[]string{" 1"}, []string{"9223372036854775807"}, nil, []string{"FLG-176"}},
	"duration": {s("5s"), []string{"2m", "1h2m3.5s", "1.5us", "1.5µs", "1.5μs", "-3ms", "0", "300ns", "1h", "+5s", ".5s", "1.s", "1h1h", "0.000000001s", "1.0000000005s", "90m", "36h"},
		[]string{"5", "x", "1x", "", "-", "1m-1s", "s", ".s", "1.2.3s"}, []string{" 5s", "5s "},
		[]string{"2562047h47m16.854775807s", "2562047h47m16.854775808s", "9223372036854775807ns", "9223372036854775808ns", "-9223372036854775808ns"},
		[]string{"0", "0s", "2m", "1h2m3.5s", "1.5us", "-1ns"}, []string{"FLG-177"}},
	"ip": {s("127.0.0.1"), []string{"10.11.12.13", "::1", "2001:db8::1", "2001:0db8:0000:0000:0000:0000:0000:0001", "::ffff:1.2.3.4", "::", "1::", "fe80::1:2:3:4"},
		[]string{"0", "localhost", "0.0.0", "0.0.0.", "0.0.0.0.", "0.0.0.256", "0 . 0 . 0 . 0", "01.2.3.4", "fe80::1%eth0", "1.2.3.4/8", "::g"},
		[]string{" 0.0.0.0 ", "\t1.2.3.4\n"}, []string{"0.0.0.0", "255.255.255.255", ""},
		[]string{"127.0.0.1", "::1", "::ffff:10.0.0.1"}, []string{"FLG-180", "FLG-181"}},
	"ipMask": {s("255.255.0.0"), []string{"255.255.255.0", "ffffff00", "FFFF0000", "::ffff:255.255.0.0", "255.0.255.0", "0.0.0.0"},
		[]string{"::", "2001:db8::1", "ffffff", "fffffg00", "256.0.0.0", "ffffff000"}, []string{" 255.255.255.0"}, []string{""},
		[]string{"255.255.255.0", "0.0.0.0"}, []string{"FLG-182"}},
	"ipNet": {s("10.0.0.0/8"), []string{"1.2.3.4/8", "0.0.0.0/0", "2001:db8::1/64", "::/0", "192.168.1.1/32", "::ffff:1.2.3.4/120"},
		[]string{"/0", "0", "0/0", "0.0.0.0/33", "::/129", "0.0.0.0/ 24", "0.0.0.0 /20", "1.2.3.4/-1", "1.2.3.4/08"},
		[]string{" 1.2.3.4/24 "}, []string{""}, []string{"10.0.0.0/8", "2001:db8::/32"}, []string{"FLG-183"}},
	"bytesHex": {s("ff"), []string{"01", "0aFF", "DEADbeef", "00"}, []string{"1", "0q", "zz", "0 1"},
		[]string{" 01 ", "  01"}, []string{""}, []string{"0102", "ab"}, []string{"FLG-185"}},
	"bytesBase64": {s("AQ=="), []string{"AQID", "aGVsbG8=", "/+8=", "AA=="}, []string{"AQI", "!!!!", "aGVsbG8", "A===", "AQ==AQ=="},
		[]string{" AQID ", "\tAQID"}, []string{""}, []string{"AQID", "aGk="}, []string{"FLG-186"}},
	"time": {s("2020-02-02T02:02:02Z"), []string{"2022-01-01T01:01:01.01+02:00", "Sat, 01 Jan 2022 01:01:01 +0200", "2022-01-01T00:00:00Z", "2022-01-01T00:00:00.123456789Z", "2022-01-01T00:00:00.100Z"},
		[]string{"2022-01-01 01:01:01", "Sat, 01 Jan 2022 01:01:01", "x", "", "2022-13-01T00:00:00Z"},
		[]string{" 2022-01-01T00:00:00Z ", "\n2022-01-01T00:00:00Z"}, []string{"0001-01-01T00:00:00Z"},
		[]string{"2022-01-01T01:01:01.01+02:00", "0001-01-01T00:00:00Z"}, []string{"FLG-190", "FLG-191"}},
	"func":     {nil, []string{"x", "a b", ""}, []string{"bad"}, []string{" x "}, nil, nil, []string{"FLG-193"}},
	"boolfunc": {nil, []string{"true", "x", ""}, []string{"bad"}, nil, nil, nil, []string{"FLG-194"}},
	"boolSlice": {s("true"), []string{"true,false", "\"true,false,false,1,0,     T\", false ", "t,F,1", "'true'", "`false`", "TRUE"},
		[]string{"maybe", "true,,false", "true,x"}, []string{" true , false "}, []string{""},
		[]string{"true,false", "", "true"}, []string{"FLG-209"}},
	"intSlice": {s("1,2"), []string{"1,2,3", "-1", "007", "+4"}, []string{"1,,2", "0x1", "1 ,2", "a", ","},
		[]string{" 1"}, []string{"9223372036854775807", "9223372036854775808", ""}, []string{"1,2", ""}, []string{"FLG-204"}},
	"int32Slice": {s("1"), []string{"1,0x10", "-5,0o7", "0b11"}, []string{"a", "1,,2"}, []string{" 1"},
		[]string{"-2147483648", "2147483648", ""}, []string{"1,2", ""}, []string{"FLG-205"}},
	"int64Slice": {s("1"), []string{"1,0x10", "-5,0o7"}, []string{"a", "1,,2"}, []string{" 1"},
		[]string{"9223372036854775807", "9223372036854775808", ""}, []string{"1,2", ""}, []string{"FLG-205"}},
	"uintSlice": {s("1"), []string{"0x1,0x2,0x10", "1,2", "0b1,0o7,07"}, []string{"-1", "a", "1,,2"}, []string{" 1"},
		[]string{"18446744073709551615", "18446744073709551616", ""}, []string{"1,2", ""}, []string{"FLG-206"}},
	"float32Slice": {s("1.5"), []string{"1.5,2", "3.14159265", "1e3,-0.5", "inf,NaN"}, []string{"a", "1,,2"}, []string{" 1"},
		[]string{"3.5e38", ""}, []string{"1.5,2", "", "0.1"}, []string{"FLG-207"}},
	"float64Slice": {s("1.5"), []string{"1.5,2", "3.14159265", "1e3,-0.5", "inf,NaN", "0.0000005"}, []string{"a", "1,,2"}, []string{" 1"},
		[]string{"1.8e308", ""}, []string{"1.5,2", "", "0.1"}, []string{"FLG-207"}},
	"durationSlice": {s("1s"), []string{"1s,2m", "1h2m3.5s", "-1ns,0"}, []string{"1", "x", "1x", "1s,,2s"}, []string{" 1s"},
		[]string{""}, []string{"1s,2m", "", "0s"}, []string{"FLG-208"}},
	"ipSlice": {s("10.0.0.1"), []string{"1.2.3.4,::1", " 1.2.3.4 , 5.6.7.8", "\"1.2.3.4\"", "'::1'"},
		[]string{"1.2.3,4.5.6.7", "x", "1.2.3.4, x "}, []string{" 1.2.3.4 "}, []string{""},
		[]string{"1.2.3.4,::1", ""}, []string{"FLG-210"}},
	"ipNetSlice": {s("10.0.0.0/8"), []string{"1.2.3.4/8,::1/64", " 1.2.3.4/24 , 5.6.7.8/16"}, []string{"1.2.3.4", "x/8", "1.2.3.4/8, x "},
		[]string{" 1.2.3.4/8 "}, []string{""}, []string{"1.0.0.0/8,::/0", ""}, []string{"FLG-211"}},
	"stringSlice": {s("a,b"), []string{"one,two", "\"one,two\",three", "\"a-z\"", "a,\"b\"\"c\",d", " lead,space", "a,b\nc,d", "\"a\r\nb\"", "x"},
		[]string{"a\"b", "\"unterminated", "\"a\"b"}, []string{" padded "}, []string{""},
		[]string{"a,b", "", "x y", "\"a\"\"b\"", " lead", "\"comma,in\"", "\\.", "\"\\.\""}, []string{"FLG-201", "FLG-202", "FLG-213"}},
	"stringArray": {s("a"), []string{"one,two", "x", "\"q\""}, nil, []string{" padded "}, []string{""},
		[]string{"a", "", "comma,in", "q\"t"}, []string{"FLG-203", "FLG-202"}},
	"stringToString": {s("k=v"), []string{"a=1", "a=1,2", "a=1,b=2", "\"a=1\"", "=,=,=", "\"a=1,2\",b=3", "k=a b ", "\"key=a,b \"", "a==b", "a=1,a=2"},
		[]string{"a", "a=1,b", "a=1,b=2\nc=3", "a=1,\"b=2"}, []string{" a=1 "}, []string{""},
		[]string{"k=v", "", "b=2,a=1", "x=a b ", "q=\"", "c=1,2"}, []string{"FLG-220", "FLG-221", "FLG-223"}},
	"stringToInt": {s("a=1"), []string{"b=2", "b=-3", "a=0x1"}, []string{"a", "a=x", "a=1,b", "a=", "a=1.5"}, []string{" a=1"},
		[]string{"a=9223372036854775807", "a=9223372036854775808", ""}, []string{"a=1", ""}, []string{"FLG-224", "FLG-225"}},
	"stringToInt64": {s("a=1"), []string{"b=2", "b=-3"}, []string{"a", "a=x", "a=1,b"}, []string{" a=1"},
		[]string{"a=9223372036854775807", "a=9223372036854775808", ""}, []string{"a=1", ""}, []string{"FLG-224", "FLG-225"}},
}

// genKinds: one parse case per kind × input category (--flag=<text>), plus
// "repeated" and "default_only" cases.
func genKinds(e *emitter) {
	for _, kind := range kindOrder {
		t, ok := kindTables[kind]
		if !ok {
			panic("no table for " + kind)
		}
		fd := F(kind, "flag", "f").use("the flag")
		if t.def != nil {
			fd = fd.def(*t.def)
		}
		dir := "parse/kinds/" + kind
		add := func(name string, reqs []string, desc string, args ...string) {
			c := C(name, []FlagDef{fd}, args...).r(t.reqs...).r(reqs...).d(desc)
			e.caseFile(dir, c)
		}
		form := func(v string) []string {
			if kind == "boolfunc" && v == "" {
				return []string{"--flag"}
			}
			return []string{"--flag=" + v}
		}
		for i, v := range t.valid {
			add(fmt.Sprintf("valid_%02d", i), nil, fmt.Sprintf("%s: valid %q", kind, v), form(v)...)
		}
		for i, v := range t.invalid {
			add(fmt.Sprintf("invalid_%02d", i), []string{"FLG-142", "FLG-178"}, fmt.Sprintf("%s: invalid %q", kind, v), form(v)...)
		}
		if kind != "boolfunc" {
			add("empty", nil, kind+": empty value --flag=", "--flag=")
		}
		for i, v := range t.whitespace {
			add(fmt.Sprintf("whitespace_%02d", i), nil, fmt.Sprintf("%s: whitespace %q", kind, v), form(v)...)
		}
		for i, v := range t.boundary {
			add(fmt.Sprintf("boundary_%02d", i), nil, fmt.Sprintf("%s: boundary %q", kind, v), form(v)...)
		}
		add("default_only", []string{"FLG-020", "FLG-234"}, kind+": no arguments (default value, getter before change)")
		if len(t.valid) >= 2 {
			a, b := t.valid[0], t.valid[1]
			if kind == "boolfunc" {
				add("repeated", []string{"FLG-200", "FLG-221"}, kind+": repeated", "--flag", "-f", "--flag=x")
			} else {
				add("repeated", []string{"FLG-200", "FLG-221", "FLG-224"}, fmt.Sprintf("%s: repeated %q then %q (slices: first replaces default then appends)", kind, a, b),
					"--flag="+a, "-f", b)
			}
		}
		if len(t.valid) >= 1 && len(t.invalid) >= 1 && kind != "func" && kind != "boolfunc" {
			add("valid_then_invalid", []string{"FLG-178", "FLG-086"}, kind+": a failed set keeps the previous value", "--flag="+t.valid[0], "--flag="+t.invalid[0], "pos")
		}
		if kind != "func" && kind != "boolfunc" && kind != "count" {
			add("usage_with_default", []string{"FLG-241", "FLG-247", "FLG-248"}, kind+": usage line with a default")
		}
	}
}

// ---- values/<kind>.json: String()/Type()/DefValue/usage per default, and slice ops.

type defaultRow struct {
	Default   *string       `json:"default"`
	Type      string        `json:"type"`
	DefValue  string        `json:"def_value"`
	NoOpt     string        `json:"no_opt_def_val"`
	Usage     string        `json:"usage_line"`
	Getter    *GetterResult `json:"getter,omitempty"`
	IsBool    bool          `json:"is_bool_flag"`
	Deviation bool          `json:"deviation,omitempty"`
}

type setRow struct {
	Input  string        `json:"input"`
	Error  *string       `json:"error"`
	Value  string        `json:"value"`
	Getter *GetterResult `json:"getter,omitempty"`
}

type sliceOpRow struct {
	Op     string        `json:"op"`
	Arg    any           `json:"arg"`
	Error  *string       `json:"error"`
	Value  string        `json:"value"`
	Slice  []string      `json:"get_slice"`
	Getter *GetterResult `json:"getter,omitempty"`
}

func genValues(e *emitter) {
	for _, kind := range kindOrder {
		t := kindTables[kind]
		out := map[string]any{"kind": kind}
		// defaults
		var rows []defaultRow
		defs := []*string{nil}
		for _, d := range t.defaults {
			defs = append(defs, s(d))
		}
		dev := false
		for _, d := range defs {
			if (kind == "func" || kind == "boolfunc" || kind == "count") && d != nil {
				continue
			}
			fd := F(kind, "flag", "").use("usage text")
			fd.Default = d
			var buf bytes.Buffer
			log := &callbackLog{}
			c := &Case{Set: defaultSet(), Flags: []FlagDef{fd}}
			fs, perr := buildSet(c, &buf, log)
			if perr != nil {
				panic(*perr)
			}
			f := fs.Lookup("flag")
			st, d2 := flagState(fs, f)
			dev = dev || d2 || strings.Count(f.DefValue, "=") > 1 && (kind == "stringToInt" || kind == "stringToInt64")
			_, isb := f.Value.(interface{ IsBoolFlag() bool })
			rows = append(rows, defaultRow{Default: d, Type: f.Value.Type(), DefValue: f.DefValue, NoOpt: f.NoOptDefVal,
				Usage: fs.FlagUsages(), Getter: st.Getter, IsBool: isb})
		}
		out["defaults"] = rows
		// sequential Set calls on one fresh value with the table's default
		if kind != "func" && kind != "boolfunc" {
			fd := F(kind, "flag", "").use("u")
			if t.def != nil {
				fd = fd.def(*t.def)
			}
			c := &Case{Set: defaultSet(), Flags: []FlagDef{fd}}
			fs, _ := buildSet(c, &bytes.Buffer{}, &callbackLog{})
			var seq []setRow
			inputs := append(append(append(append([]string{}, t.valid...), t.invalid...), t.whitespace...), t.boundary...)
			for _, in := range inputs {
				err := fs.Lookup("flag").Value.Set(in)
				st, d2 := flagState(fs, fs.Lookup("flag"))
				dev = dev || d2
				r := setRow{Input: in, Value: st.Value, Getter: st.Getter}
				if err != nil {
					r.Error = s(err.Error())
				}
				seq = append(seq, r)
			}
			out["sequential_value_set"] = seq
			// independent Set on fresh values (zero default): String() per input
			var indep []setRow
			for _, in := range inputs {
				c := &Case{Set: defaultSet(), Flags: []FlagDef{F(kind, "flag", "").use("u")}}
				fs, _ := buildSet(c, &bytes.Buffer{}, &callbackLog{})
				err := fs.Lookup("flag").Value.Set(in)
				st, d2 := flagState(fs, fs.Lookup("flag"))
				dev = dev || d2
				r := setRow{Input: in, Value: st.Value, Getter: st.Getter}
				if err != nil {
					r.Error = s(err.Error())
				}
				indep = append(indep, r)
			}
			out["fresh_value_set"] = indep
		}
		if ops := sliceOps(kind, t); ops != nil {
			out["slice_ops"] = ops
		}
		reqs := append([]string{"FLG-020", "FLG-160", "FLG-241", "FLG-247", "FLG-248"}, t.reqs...)
		if strings.HasSuffix(kind, "Slice") || kind == "stringArray" {
			reqs = append(reqs, "FLG-161", "FLG-212", "FLG-231")
		}
		if kind == "float32Slice" || kind == "float64Slice" {
			reqs = append(reqs, "FLG-232")
			dev = true
		}
		if dev {
			reqs = append(reqs, "DEVIATION")
		}
		e.json("values/"+kind+".json", out, reqs,
			kind+": DefValue/usage per default; Value.Set sequences (String, getter, error); slice append/replace/get_slice")
	}
}

func sliceOps(kind string, t kindTable) []sliceOpRow {
	c := &Case{Set: defaultSet(), Flags: []FlagDef{F(kind, "flag", "").use("u")}}
	if t.def != nil {
		c.Flags[0] = c.Flags[0].def(*t.def)
	}
	fs, _ := buildSet(c, &bytes.Buffer{}, &callbackLog{})
	f := fs.Lookup("flag")
	sv, ok := f.Value.(pflag.SliceValue)
	if !ok {
		return nil
	}
	var rows []sliceOpRow
	rec := func(op string, arg any, err error) {
		st, _ := flagState(fs, f)
		r := sliceOpRow{Op: op, Arg: arg, Value: st.Value, Slice: sv.GetSlice(), Getter: st.Getter}
		if r.Slice == nil {
			r.Slice = []string{}
		}
		if err != nil {
			r.Error = s(err.Error())
		}
		rows = append(rows, r)
	}
	rec("initial", nil, nil)
	one := func(v string) string { return strings.Split(v, ",")[0] }
	for _, v := range t.valid {
		rec("append", one(v), sv.Append(one(v)))
	}
	for _, v := range t.invalid {
		rec("append", one(v), sv.Append(one(v)))
	}
	for _, v := range t.whitespace {
		rec("append", v, sv.Append(v))
	}
	// replace with the valid elements, then with one invalid element mixed in
	var good []string
	for _, v := range t.valid {
		good = append(good, one(v))
	}
	rec("replace", good, sv.Replace(good))
	if len(t.invalid) > 0 {
		bad := append(append([]string{}, good...), one(t.invalid[0]))
		rec("replace", bad, sv.Replace(bad))
	}
	rec("replace", []string{}, sv.Replace([]string{}))
	// Set after append/replace: FLG-200 state untouched, so the first Set still replaces.
	if len(t.valid) > 0 {
		err := f.Value.Set(t.valid[0])
		rec("set", t.valid[0], err)
		err = f.Value.Set(t.valid[0])
		rec("set", t.valid[0], err)
	}
	return rows
}

var _ = io.Discard
