package main

import (
	"bytes"
	"fmt"
	"strings"

	"github.com/spf13/pflag"
)

// usageCase renders FlagUsagesWrapped(w) for each width after running the case's
// parse; writes usage/<name>.input.json and usage/<name>.w<W>.golden.
func usageCase(e *emitter, c *Case, widths []int, reqs []string, desc string, extra func(fs *pflag.FlagSet)) {
	var buf bytes.Buffer
	fs, perr := buildSet(c, &buf, &callbackLog{})
	if perr != nil {
		panic(*perr)
	}
	if extra != nil {
		extra(fs)
	}
	if len(c.Args) > 0 {
		if err := fs.Parse(c.Args); err != nil {
			panic(err)
		}
	}
	in := map[string]any{"input": c, "widths": widths}
	if extra != nil {
		in["note"] = "flag fields were adjusted after definition; see the description in MANIFEST.tsv"
	}
	e.json("usage/"+c.Name+".input.json", in, reqs, "flag set for usage/"+c.Name+".w*.golden: "+desc)
	for _, w := range widths {
		e.add(fmt.Sprintf("usage/%s.w%d.golden", c.Name, w), []byte(fs.FlagUsagesWrapped(w)), reqs,
			fmt.Sprintf("FlagUsagesWrapped(%d): %s", w, desc))
	}
}

var allWidths = []int{0, 10, 20, 30, 40, 50, 60, 80, 120}

func genUsage(e *emitter) {
	// TestPrintDefaults (FLG-253), byte exact.
	pd := C("print_defaults", []FlagDef{
		F("bool", "A", "").use("for bootstrapping, allow 'any' type"),
		F("bool", "Alongflagname", "").use("disable bounds checking"),
		F("bool", "CCC", "C").def("true").use("a boolean defaulting to true"),
		F("string", "D", "").use("set relative `path` for local imports"),
		F("float64", "F", "").def("2.7").use("a non-zero `number`"),
		F("float64", "G", "").use("a float that defaults to zero"),
		F("int", "N", "").def("27").use("a non-zero int"),
		F("intSlice", "Ints", "").def("").use("int slice with zero default"),
		F("ip", "IP", "").use("IP address with no default"),
		F("ipMask", "IPMask", "").use("Netmask address with no default"),
		F("ipNet", "IPNet", "").use("IP network with no default"),
		F("int", "Z", "").use("an int that defaults to zero"),
		F("duration", "maxT", "").use("set `timeout` for dial"),
		F("string", "ND1", "").def("foo").noopt("bar").use("a string with NoOptDefVal"),
		F("int", "ND2", "").def("1234").noopt("4321").use("a `num` with NoOptDefVal"),
		F("int", "EEE", "E").def("4321").noopt("1234").use("a `num` with NoOptDefVal"),
		F("stringSlice", "StringSlice", "").def("").use("string slice with zero default"),
		F("stringArray", "StringArray", "").def("").use("string array with zero default"),
		F("count", "verbose", "v").use("verbosity"),
		F("custom", "custom", "").use("custom Value implementation"),
		F("custom", "customP", "").def("10").use("a VarP with default"),
		F("custom", "custom-with-val", "").use("custom value which has been set from command line while help is shown"),
	}, "--custom-with-val", "3").named("print defaults test")
	usageCase(e, pd, []int{0, 80}, []string{"FLG-253", "FLG-137", "FLG-243", "FLG-244", "FLG-245", "FLG-246", "FLG-247", "FLG-248"},
		"flag_test.go TestPrintDefaults (byte exact at width 0)", nil)
	// The PrintDefaults() call itself, through Output().
	{
		var buf bytes.Buffer
		fs, _ := buildSet(pd, &buf, &callbackLog{})
		_ = fs.Parse(pd.Args)
		fs.PrintDefaults()
		e.add("usage/print_defaults.PrintDefaults.golden", buf.Bytes(), []string{"FLG-137", "FLG-253"}, "PrintDefaults() output of TestPrintDefaults")
	}
	pu := []FlagDef{
		F("bool", "long-form", "").use("Some description"),
		F("bool", "long-form2", "").use("Some description\n  with multiline"),
		F("bool", "long-name", "s").use("Some description"),
		F("bool", "long-name2", "t").use("Some description with\n  multiline"),
	}
	usageCase(e, C("print_usage", pu), allWidths, []string{"FLG-249", "FLG-250", "FLG-251"}, "printusage_test.go TestPrintUsage set", nil)
	pu2 := append(append([]FlagDef{}, pu...),
		F("string", "some-very-long-arg", "l").def("test").use("Some very long description having break the limit"),
		F("string", "other-very-long-arg", "o").def("long-default-value").use("Some very long description having break the limit"),
		F("string", "some-very-long-arg2", "").def("very long default value").use("Some very long description\nwith line break\nmultiple"),
	)
	usageCase(e, C("print_usage_2", pu2), allWidths, []string{"FLG-249", "FLG-250", "FLG-251"}, "printusage_test.go TestPrintUsage_2 set (width 80 is the upstream golden)", nil)
	usageCase(e, C("unbreakable_word", []FlagDef{F("string", "mount", "").use("a mount specification e.g. 'type=bind,source=/opt,destination=/hostopt'. The rest of this description is never wrapped.")}).named("example"),
		allWidths, []string{"FLG-251"}, "TestFlagUsagesWrappedContinuesAfterUnbreakableWord (width 60)", nil)
	usageCase(e, C("too_narrow_multiline", []FlagDef{F("string", "name", "").use("first line\nsecond line")}).named("example"),
		allWidths, []string{"FLG-250"}, "TestFlagUsagesWrappedTooNarrowKeepsMultilineIndent (width 20 equals width 0)", nil)
	usageCase(e, C("custom_bool_omits_default", []FlagDef{F("custom_bool", "custom-bool", "").use("custom bool value implementation")}).named("print defaults custom bool"),
		[]int{0}, []string{"FLG-163", "FLG-245", "FLG-248"}, "TestPrintDefaultsCustomIsBoolFlagOmitsDefault", nil)
	usageCase(e, C("deprecated_in_docs", []FlagDef{F("bool", "badflag", "").def("true").use("always true").depr("use --good-flag instead")}).named("bob"),
		[]int{0}, []string{"FLG-242"}, "TestDeprecatedFlagInDocs: deprecated flags are hidden", nil)
	usageCase(e, C("unhidden_deprecated_in_docs", []FlagDef{F("bool", "badflag", "").def("true").use("always true").depr("use --good-flag instead")}).named("bob"),
		[]int{0}, []string{"FLG-242", "FLG-247"}, "TestUnHiddenDeprecatedFlagInDocs: hidden reset to false shows (DEPRECATED: ...)",
		func(fs *pflag.FlagSet) { fs.Lookup("badflag").Hidden = false })
	usageCase(e, C("deprecated_shorthand_in_docs", []FlagDef{F("bool", "noshorthandflag", "n").def("true").use("always true").shdepr("use --noshorthandflag instead")}).named("bob"),
		[]int{0}, []string{"FLG-243"}, "TestDeprecatedFlagShorthandInDocs: no -n prefix", nil)
	usageCase(e, C("hidden_flag_in_usage", []FlagDef{F("bool", "secretFlag", "").def("true").use("shhh").hidden()}).named("bob"),
		[]int{0}, []string{"FLG-242"}, "TestHiddenFlagInUsage: nothing listed", nil)

	// Every kind with a zero default, and with the table default.
	var zero, withDef []FlagDef
	for _, k := range kindOrder {
		zero = append(zero, F(k, "z-"+k, "").use("zero "+k))
		fd := F(k, "d-"+k, "").use("default " + k)
		if t := kindTables[k]; t.def != nil {
			fd = fd.def(*t.def)
		}
		withDef = append(withDef, fd)
	}
	usageCase(e, C("all_kinds_zero_default", zero).unsorted(), []int{0, 80}, []string{"FLG-241", "FLG-248", "FLG-227"}, "one flag per kind, Go zero default, definition order", nil)
	usageCase(e, C("all_kinds_with_default", withDef), []int{0, 80}, []string{"FLG-241", "FLG-247", "FLG-248"}, "one flag per kind with a non-zero default, sorted", nil)
	var emptyColl []FlagDef
	for _, k := range kindOrder {
		if strings.HasSuffix(k, "Slice") || k == "stringArray" || strings.HasPrefix(k, "stringTo") || k == "bytesHex" || k == "bytesBase64" {
			emptyColl = append(emptyColl, F(k, "e-"+k, "").def("").use("empty "+k))
		}
	}
	usageCase(e, C("empty_collections", emptyColl).unsorted(), []int{0}, []string{"FLG-213", "FLG-227", "FLG-248"}, "empty-default collections: which show (default [])", nil)

	// Zero-value detection by DefValue text for every type (FLG-248).
	var zeroish []FlagDef
	for _, k := range []string{"int16", "float64Slice", "stringToString", "bytesHex", "time", "custom"} {
		zeroish = append(zeroish, F(k, "zv-"+k, "").use("u"))
	}
	usageCase(e, C("zero_value_by_type", zeroish).unsorted(), []int{0}, []string{"FLG-248"}, "kinds that fall to the generic zero test", nil)
	usageCase(e, C("zero_value_def_text", []FlagDef{F("string", "s1", ""), F("string", "s2", ""), F("custom", "c1", ""), F("int", "i1", "")}).unsorted(),
		[]int{0}, []string{"FLG-248"}, "DefValue overwritten after definition: string \"0\", custom \"<nil>\", int \"00\"",
		func(fs *pflag.FlagSet) {
			fs.Lookup("s1").DefValue = "0"
			fs.Lookup("s2").DefValue = "false"
			fs.Lookup("c1").DefValue = "<nil>"
			fs.Lookup("i1").DefValue = "00"
		})

	// NoOptDefVal suffixes (FLG-245) and placeholders (FLG-240, FLG-241, FLG-244).
	usageCase(e, C("noopt_suffixes", []FlagDef{
		F("string", "str", "").noopt("x \"q\""),
		F("bool", "b-false", "").noopt("false"),
		F("bool", "b-true", ""),
		F("bool", "b-empty", "").noopt(""),
		F("count", "cnt", ""),
		F("count", "cnt3", "").noopt("3"),
		F("int", "num", "").noopt("9"),
		F("boolfunc", "bf", ""),
		F("boolfunc", "bf2", "").noopt("no"),
		F("custom_bool", "cb", ""),
		F("tristate", "ts", ""),
		F("func", "fn", ""),
		F("func", "fn2", "").noopt("v"),
		F("stringSlice", "ss", "").noopt("a,b"),
	}).unsorted(), []int{0}, []string{"FLG-244", "FLG-245", "FLG-027"}, "NoOptDefVal suffix per type", nil)
	usageCase(e, C("placeholders", []FlagDef{
		F("string", "p1", "").use("set `path` here"),
		F("string", "p2", "").use("one ` backquote"),
		F("string", "p3", "").use("`a` and `b`"),
		F("bool", "p4", "").use("bool `ignored` placeholder"),
		F("boolfunc", "p5", "").use("boolfunc `name` placeholder"),
		F("func", "p6", "").use("func default placeholder"),
		F("int", "p7", "p").use("``empty placeholder"),
		F("custom_bool", "p8", "").use("custom `bool` placeholder"),
		F("float64", "p9", "").use("float"),
		F("int64", "p10", "").use("int64"),
		F("uint64", "p11", "").use("uint64"),
		F("float32", "p12", "").use("float32"),
		F("custom", "p13", "").use("custom"),
		F("string", "p14", "").use("`é` non-ascii placeholder"),
	}).unsorted(), []int{0, 40}, []string{"FLG-240", "FLG-241", "FLG-244", "FLG-254"}, "backquoted placeholders and type-name fallbacks", nil)

	// Wrapping torture set (FLG-249..FLG-252).
	lorem := "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua."
	usageCase(e, C("wrapping", []FlagDef{
		F("string", "a", "a").use(lorem),
		F("string", "bb", "").def("default with spaces").use(lorem + "\nSecond paragraph line.\n\nAfter blank line."),
		F("bool", "c", "").use("tab\tseparated\twords that go on and on and on and on to wrap"),
		F("string", "d", "").use("averyveryveryveryveryveryverylongwordwithoutanyspacesatallthatexceedseverywidth then short words after it"),
		F("string", "e", "").use(""),
		F("string", "f", "").use("short"),
		F("string", "g", "").use("ends with newline\n"),
		F("string", "h", "").use("ünïcödé wörds äre böth wïdé and narrow at the same time for byte-length wrapping"),
		F("int", "i", "").def("5").use("x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x x"),
		F("string", "j", "").use("word\n   indented continuation that is long enough to need wrapping at narrow widths"),
	}).unsorted(), []int{0, 10, 20, 24, 30, 35, 40, 45, 50, 60, 80, 100, 120}, []string{"FLG-246", "FLG-249", "FLG-250", "FLG-251", "FLG-252", "FLG-254"},
		"wrapping corner cases at many widths", nil)
	longPrefix := []FlagDef{
		F("stringToString", "an-extremely-long-flag-name-for-indent", "x").use(lorem),
		F("bool", "b", "").use(lorem),
	}
	usageCase(e, C("long_prefix", longPrefix), []int{0, 40, 50, 60, 64, 70, 80}, []string{"FLG-250"}, "description column too narrow: fallback to indent 16 and to no wrapping", nil)
	usageCase(e, C("unsorted_order", []FlagDef{F("bool", "zeta", "z"), F("int", "alpha", ""), F("string", "Mid", "m")}).unsorted(), []int{0}, []string{"FLG-071", "FLG-242"}, "sort_flags=false keeps definition order", nil)
	usageCase(e, C("sorted_order", []FlagDef{F("bool", "zeta", "z"), F("int", "alpha", ""), F("string", "Mid", "m")}), []int{0}, []string{"FLG-070", "FLG-242"}, "sorted by byte order", nil)
	usageCase(e, C("string_default_quoting", []FlagDef{
		F("string", "q1", "").def("a\"b"), F("string", "q2", "").def("tab\t"), F("string", "q3", "").def("é"),
		F("string", "q4", "").def("\x01"), F("string", "q6", "").def("line\nbreak"),
		F("string", "q7", "").def(" "), F("string", "q8", "").def("\U0001F600"), F("string", "q9", "").def(" "),
	}).unsorted(), []int{0}, []string{"FLG-247", "FLG-146", "FLG-270"}, "string defaults are Go %q quoted", nil)
}
