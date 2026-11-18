package main

import (
	"encoding/base64"
	"encoding/csv"
	"encoding/hex"
	"fmt"
	"math"
	"math/rand"
	"net"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/spf13/pflag"
)

// Go stdlib behaviour tables for the shared gocompat module (§3.8, §5.1 step 6).
// Strings that may hold invalid UTF-8 are given both as text and as hex
// ("*_hex") so JSON round-trips stay exact.

func errStr(err error) *string {
	if err == nil {
		return nil
	}
	return s(err.Error())
}

func hexOf(x string) string { return hex.EncodeToString([]byte(x)) }

func quoteInputs() []string {
	var in []string
	for b := 0; b < 256; b++ {
		in = append(in, string([]byte{byte(b)}))
	}
	special := []string{"", "hello", "a\"b", "a\\b", "a'b", "tab\tnl\ncr\r", "\a\b\f\v", "é", "日本語", "😀", "é", "́",
		" ", "­", " ", " ", "\ufeff", "​", "‍", "\U0001F1FA\U0001F1F8", "\U000E0001", "\U0010FFFF", "�",
		"\xc3", "\xc3\x28", "\xe2\x82", "\xed\xa0\x80", "\xf4\x90\x80\x80", "a\x00b", "\x7f", "\u0080", "\u009f", "؜", "⁦", "\U0001D11E",
		"--flag", "-é", "Ã", "　", " ", "\U000F0000", ""}
	in = append(in, special...)
	pool := []string{"a", "Z", " ", "\"", "\\", "'", "\n", "\t", "\x00", "\x1b", "\x7f", "\x80", "\xff", "é", "ß", "日", "😀", "́", " ", " ", "\ufeff", "\xe2\x82"}
	rng := rand.New(rand.NewSource(42))
	for len(in) < 500 {
		n := 1 + rng.Intn(5)
		var b strings.Builder
		for i := 0; i < n; i++ {
			b.WriteString(pool[rng.Intn(len(pool))])
		}
		in = append(in, b.String())
	}
	return in
}

func genGoCompat(e *emitter) {
	// strconv.Quote / QuoteRune (FLG-146, FLG-270)
	{
		type row struct {
			InputHex string `json:"input_hex"`
			Input    string `json:"input"`
			Quote    string `json:"quote"`
			ValidUTF bool   `json:"valid_utf8"`
		}
		var rows []row
		for _, x := range quoteInputs() {
			rows = append(rows, row{hexOf(x), strings.ToValidUTF8(x, "�"), strconv.Quote(x), utf8.ValidString(x)})
		}
		type rrow struct {
			Rune  int32  `json:"rune"`
			Quote string `json:"quote_rune"`
		}
		var rr []rrow
		runes := []rune{0x110000, -1, 0xD800, 0xDFFF, 0xFFFD, 0x1F600, 0x301, 0xA0, 0x2028, 0xFEFF, 0x10FFFF, 0xE9, 0x65E5}
		for b := 0; b < 256; b++ {
			runes = append(runes, rune(b))
		}
		for _, r := range runes {
			rr = append(rr, rrow{r, strconv.QuoteRune(r)})
		}
		e.json("gocompat/quote.json", map[string]any{"quote": rows, "quote_rune": rr}, []string{"FLG-146", "FLG-270"},
			"strconv.Quote on 500 strings (input as hex) and QuoteRune on all bytes-as-runes and special runes")
	}
	// strconv parsing (FLG-271)
	{
		inputs := []string{"0", "1", "-1", "+1", "007", "08", "0x1F", "0X1f", "0x", "0o17", "0O7", "0o", "0b101", "0B1", "0b2", "0b", "1_000", "_1", "1_", "1__0",
			"0x_1F", "0_7", "0b_1", "9223372036854775807", "9223372036854775808", "-9223372036854775808", "-9223372036854775809",
			"18446744073709551615", "18446744073709551616", "127", "128", "-128", "-129", "255", "256", "32767", "32768", "-32768", "-32769",
			"2147483647", "2147483648", "-2147483648", "-2147483649", "4294967295", "4294967296", "", " ", " 1", "1 ", "abc", "1.5", "1e3",
			"--1", "+-1", "-", "+", "１", "true", "false", "t", "T", "TRUE", "True", "tRUE", "f", "F", "FALSE", "False", "fALSE", "yes", "no",
			"2.7", "10", "1e6", "1E6", "1e+06", "1e-07", ".5", "5.", "-.5", "0x1p-2", "0x1.8p1", "0X1P+3", "0x1", "0x1p", "inf", "Inf", "-Inf", "+inf",
			"infinity", "-Infinity", "INFINITY", "infinit", "nan", "NaN", "NAN", "-nan", "1_000.5", "1_000.5_0", "1..2", "1e", "1e+", "e1",
			"3.4028235e38", "3.4028236e38", "3.5e38", "1e-45", "1e-46", "1.7976931348623157e308", "1.7976931348623159e308", "1.8e308", "5e-324",
			"2e-324", "1e-400", "0.1", "0.2", "0.3", "123456789012345678901234567890", "4e-320", "0x1.fffffffffffffp1023", "0x1p1024", "1e309",
			"00", "0.", "-0", "+0", "0e0", "0x0p0", "0b11111111", "0o777", "0777", "0xffffffff", "0xFFFFFFFFFFFFFFFF", "0x10000000000000000",
			"1\x00", "\xff", "é", "1é", "٣", "0x1g", "12_34", "1_2_3", "0x_", "0_", "_", "1e1_0", "1_e10", "0x1p-1_0"}
		rng := rand.New(rand.NewSource(7))
		digits := "0123456789abcdefxXoObBpPeE+-._"
		for len(inputs) < 300 {
			n := 1 + rng.Intn(8)
			var b strings.Builder
			for i := 0; i < n; i++ {
				b.WriteByte(digits[rng.Intn(len(digits))])
			}
			inputs = append(inputs, b.String())
		}
		type res struct {
			Value string  `json:"value,omitempty"`
			Error *string `json:"error,omitempty"`
		}
		var rows []map[string]any
		for _, in := range inputs {
			row := map[string]any{"input": strings.ToValidUTF8(in, "�"), "input_hex": hexOf(in)}
			for _, bits := range []int{8, 16, 32, 64} {
				v, err := strconv.ParseInt(in, 0, bits)
				row[fmt.Sprintf("ParseInt_0_%d", bits)] = res{strconv.FormatInt(v, 10), errStr(err)}
				u, err := strconv.ParseUint(in, 0, bits)
				row[fmt.Sprintf("ParseUint_0_%d", bits)] = res{strconv.FormatUint(u, 10), errStr(err)}
			}
			v, err := strconv.ParseInt(in, 10, 64)
			row["ParseInt_10_64"] = res{strconv.FormatInt(v, 10), errStr(err)}
			a, err := strconv.Atoi(in)
			row["Atoi"] = res{strconv.Itoa(a), errStr(err)}
			b, err := strconv.ParseBool(in)
			row["ParseBool"] = res{strconv.FormatBool(b), errStr(err)}
			for _, bits := range []int{32, 64} {
				f, err := strconv.ParseFloat(in, bits)
				row[fmt.Sprintf("ParseFloat_%d", bits)] = res{fmt.Sprintf("%s bits=0x%016x", strconv.FormatFloat(f, 'g', -1, bits), math.Float64bits(f)), errStr(err)}
			}
			rows = append(rows, row)
		}
		e.json("gocompat/strconv_parse.json", rows, []string{"FLG-171", "FLG-172", "FLG-173", "FLG-174", "FLG-176", "FLG-271"},
			"ParseInt/ParseUint (base 0, all bit sizes), ParseInt base 10, Atoi, ParseBool, ParseFloat on 300 inputs: value (even on error) and error text")
	}
	// FormatFloat 'g' -1 and %f (FLG-275)
	{
		fl := []float64{0, math.Copysign(0, -1), 1, -1, 0.1, 0.2, 0.3, 2.7, 10, 100000, 1e6, 1e5, 1e21, 1e20, 1.234567e6, 0.0001, 1e-5, 1e-7, 2.718e31, -1.72e14,
			math.MaxFloat64, math.SmallestNonzeroFloat64, math.MaxFloat32, math.SmallestNonzeroFloat32, math.Inf(1), math.Inf(-1), math.NaN(),
			123456789, 1.5, 2.5, 0.5, 0.125, 1.0 / 3, 2.0 / 3, 1e-320, 5e-324, 4.35, 0.000001, 0.0000005, 0.0000015, 9007199254740993, 1e15, 1e16, 1e17, 123456.789}
		rng := rand.New(rand.NewSource(9))
		for len(fl) < 220 {
			fl = append(fl, math.Float64frombits(rng.Uint64()))
		}
		for len(fl) < 300 {
			fl = append(fl, (rng.Float64()-0.5)*math.Pow(10, float64(rng.Intn(40)-20)))
		}
		var rows []map[string]any
		for _, f := range fl {
			f32 := float32(f)
			rows = append(rows, map[string]any{
				"bits64": fmt.Sprintf("0x%016x", math.Float64bits(f)), "g64": strconv.FormatFloat(f, 'g', -1, 64), "f64": fmt.Sprintf("%f", f),
				"bits32": fmt.Sprintf("0x%08x", math.Float32bits(f32)), "g32": strconv.FormatFloat(float64(f32), 'g', -1, 32), "f32": fmt.Sprintf("%f", f32),
			})
		}
		e.json("gocompat/format_float.json", rows, []string{"FLG-174", "FLG-207", "FLG-275"},
			"FormatFloat(x,'g',-1,64|32) and %f for 300 floats given as IEEE bits (float32 = float32(x))")
	}
	// ParseDuration / Duration.String (FLG-177, FLG-208, FLG-272)
	{
		ins := []string{"0", "0s", "1s", "-1s", "+1s", "1.5s", ".5s", "1.s", "1h2m3.5s", "1us", "1µs", "1μs", "1ns", "1ms", "1m", "1h", "1h1h", "90m",
			"2562047h47m16.854775807s", "2562047h47m16.854775808s", "9223372036854775807ns", "9223372036854775808ns", "-9223372036854775808ns",
			"-9223372036854775809ns", "1", "x", "1x", "1d", "", "-", "+", "s", ".s", "1.2.3s", "1s1", "1e3s", " 1s", "1s ", "1S", "1H", "0.000000001s",
			"0.0000000001s", "1.0000000005s", "1.9999999999s", "-0", "5", "soon", "1\xffs", "1é", "\x00", "1.5us2ns", "10000000000000000000s"}
		var rows []map[string]any
		for _, in := range ins {
			d, err := time.ParseDuration(in)
			rows = append(rows, map[string]any{"input": strings.ToValidUTF8(in, "�"), "input_hex": hexOf(in), "ns": strconv.FormatInt(int64(d), 10), "string": d.String(), "error": errStr(err)})
		}
		var strs []map[string]string
		for _, ns := range []int64{0, 1, -1, 999, 1000, 1500, 999999, 1000000, 1500000, 1e9, 1500000000, 60e9, 3723500000000, 36e11, 1<<63 - 1, -1 << 63, 59999999999, 86400e9} {
			strs = append(strs, map[string]string{"ns": strconv.FormatInt(ns, 10), "string": time.Duration(ns).String()})
		}
		e.json("gocompat/duration.json", map[string]any{"parse": rows, "string": strs}, []string{"FLG-177", "FLG-208", "FLG-272"},
			"time.ParseDuration results/errors and Duration.String")
	}
	// encoding/csv (FLG-201, FLG-202, FLG-273)
	{
		reads := []string{"", "a", "a,b", "a,b\n", "a,b\nc,d", "\"a,b\",c", "\"a\"\"b\"", "a\"b", "\"unterminated", "\"a\"b", " a, b ", "a,,b", ",",
			"\"\"", "\"a\r\nb\"", "a\r\nb", "\"x\"y", "a,\"b", "\n", "\n\na", "\"a\nb\",c\nd", "\t", "a\x00b", "é,ü", "\"é\"", "\"a\" ", " \"a\"",
			"a\"", "\"\"\"", "\"a,b,c", "a,b,\"c\nd", "#comment", "a\rb", "\"a\rb\"", "1,2,3,4,5", "x=1,\"y=2\"", "=,=,=", "\"k=a,b \"", "a=1\nc=3"}
		var rrows []map[string]any
		for _, in := range reads {
			r := csv.NewReader(strings.NewReader(in))
			rec, err := r.Read()
			row := map[string]any{"input": in, "error": errStr(err), "record": rec}
			if rec != nil {
				rec2, err2 := r.Read()
				row["second_record"] = rec2
				row["second_error"] = errStr(err2)
			}
			rrows = append(rrows, row)
		}
		writes := [][]string{{}, {""}, {"a"}, {"a", "b"}, {"a,b"}, {"a\"b"}, {" lead"}, {"\tlead"}, {"trail "}, {"\\."}, {"a\nb"}, {"a\rb"},
			{"", ""}, {"é"}, {" x"}, {"　x"}, {"x "}, {"k=v", "a=1,2"}, {"#c"}, {"a\r\nb"}, {"\"", "\"\""}, {"\\.", "\\.x"}}
		var wrows []map[string]any
		for _, rec := range writes {
			var b strings.Builder
			w := csv.NewWriter(&b)
			_ = w.Write(rec)
			w.Flush()
			wrows = append(wrows, map[string]any{"record": rec, "output": b.String()})
		}
		e.json("gocompat/csv.json", map[string]any{"read": rrows, "write": wrows}, []string{"FLG-201", "FLG-202", "FLG-209", "FLG-220", "FLG-223", "FLG-273"},
			"encoding/csv Reader.Read (first and second record) and Writer.Write+Flush with default settings")
	}
	// net (FLG-180..FLG-183, FLG-274)
	{
		ips := []string{"0.0.0.0", "255.255.255.255", "1.2.3.4", "01.2.3.4", "1.2.3", "1.2.3.4.", "256.1.1.1", "::", "::1", "1::", "2001:db8::1",
			"2001:0db8:0000:0000:0000:0000:0000:0001", "2001:db8:0:0:1:0:0:1", "2001:db8::1:0:0:1", "::ffff:1.2.3.4", "::ffff:0102:0304", "::1.2.3.4",
			"fe80::1%eth0", "FE80::ABCD", "1:2:3:4:5:6:7:8", "1:2:3:4:5:6:7:8:9", "1:2:3:4:5:6:1.2.3.4", ":::", "", " 1.2.3.4", "localhost", "0", "x::y",
			"::ffff:255.255.255.0", "64:ff9b::1.2.3.4", "0:0:0:0:0:ffff:7f00:1"}
		var iprows []map[string]any
		for _, in := range ips {
			ip := net.ParseIP(in)
			row := map[string]any{"input": in, "ok": ip != nil, "string": ip.String()}
			if ip != nil {
				row["is_v4"] = ip.To4() != nil
			}
			iprows = append(iprows, row)
		}
		cidrs := []string{"1.2.3.4/8", "0.0.0.0/0", "0.0.0.0/32", "0.0.0.0/33", "::/0", "::/128", "::/129", "2001:db8::1/64", "::ffff:1.2.3.4/120",
			"::ffff:1.2.3.4/96", "1.2.3.4/-1", "1.2.3.4/08", "1.2.3.4/", "/8", "1.2.3.4", "1.2.3.4 /8", "1.2.3.4/ 8", "", "x/8", "10.0.0.0/8"}
		var crow []map[string]any
		for _, in := range cidrs {
			ip, n, err := net.ParseCIDR(in)
			row := map[string]any{"input": in, "error": errStr(err)}
			if err == nil {
				row["ip"] = ip.String()
				row["net"] = n.String()
				ones, bits := n.Mask.Size()
				row["ones"], row["bits"] = ones, bits
			}
			crow = append(crow, row)
		}
		masks := []string{"255.255.255.0", "ffffff00", "FFFF0000", "0.0.0.0", "255.0.255.0", "::ffff:255.255.0.0", "::", "ffffff", "fffffg00", "256.0.0.0", "", " 255.0.0.0"}
		var mrow []map[string]any
		for _, in := range masks {
			m := pflag.ParseIPv4Mask(in)
			mrow = append(mrow, map[string]any{"input": in, "ok": m != nil, "string": m.String()})
		}
		e.json("gocompat/net.json", map[string]any{"parse_ip": iprows, "parse_cidr": crow, "parse_ipv4_mask": mrow}, []string{"FLG-180", "FLG-182", "FLG-183", "FLG-274"},
			"net.ParseIP + String, net.ParseCIDR (ip, network, errors), pflag.ParseIPv4Mask + IPMask.String")
	}
	// hex / base64 (FLG-185, FLG-186)
	{
		var hrows, brows []map[string]any
		for _, in := range []string{"", "01", "0aFF", "1", "0q", "zz", "0 1", "q0", "abc", "ABCDEF", "é0"} {
			b, err := hex.DecodeString(in)
			hrows = append(hrows, map[string]any{"input": in, "bytes_hex_upper": strings.ToUpper(hex.EncodeToString(b)), "error": errStr(err)})
		}
		for _, in := range []string{"", "AQID", "aGVsbG8=", "aGVsbG8", "A===", "AQ==AQ==", "!!!!", "/+8=", "AQ=", "A", "AB", "ABC", "AQID\n", "-_8="} {
			b, err := base64.StdEncoding.DecodeString(in)
			brows = append(brows, map[string]any{"input": in, "decoded_hex": hex.EncodeToString(b), "reencoded": base64.StdEncoding.EncodeToString(b), "error": errStr(err)})
		}
		e.json("gocompat/hex_base64.json", map[string]any{"hex_decode": hrows, "base64_std_decode": brows}, []string{"FLG-185", "FLG-186"},
			"encoding/hex DecodeString and base64.StdEncoding DecodeString results and errors")
	}
	// time layouts (FLG-190, FLG-276)
	{
		layouts := []string{time.RFC3339Nano, time.RFC1123Z, time.RFC3339, time.DateTime, time.DateOnly, time.Kitchen}
		ins := []string{"2022-01-01T01:01:01.01+02:00", "2022-01-01T00:00:00Z", "2022-01-01T00:00:00.123456789Z", "2022-01-01T00:00:00.100Z",
			"Sat, 01 Jan 2022 01:01:01 +0200", "Sat, 01 Jan 2022 01:01:01", "2022-01-01 01:01:01", "2022-01-01", "3:04PM", "2022-13-01T00:00:00Z",
			"2022-02-30T00:00:00Z", "0001-01-01T00:00:00Z", "x", ""}
		var rows []map[string]any
		for _, in := range ins {
			for _, l := range layouts {
				t, err := time.Parse(l, in)
				row := map[string]any{"input": in, "layout": l, "error": errStr(err)}
				if err == nil {
					row["rfc3339nano"] = t.Format(time.RFC3339Nano)
					row["is_zero"] = t.IsZero()
				}
				rows = append(rows, row)
			}
		}
		e.json("gocompat/time_parse.json", rows, []string{"FLG-190", "FLG-276"}, "time.Parse with Go layouts (UTC local zone) and RFC3339Nano formatting")
	}
}
