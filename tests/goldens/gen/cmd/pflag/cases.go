package main

import (
	"fmt"
	"strings"
)

// ---- tiny builders

func s(x string) *string { return &x }

func F(kind, name, short string) FlagDef {
	return FlagDef{Kind: kind, Name: name, Short: short, Usage: name + " usage"}
}
func (f FlagDef) def(d string) FlagDef     { f.Default = &d; return f }
func (f FlagDef) noopt(v string) FlagDef   { f.NoOptDefVal = &v; return f }
func (f FlagDef) use(u string) FlagDef     { f.Usage = u; return f }
func (f FlagDef) hidden() FlagDef          { f.Hidden = true; return f }
func (f FlagDef) depr(m string) FlagDef    { f.Deprecated = m; return f }
func (f FlagDef) shdepr(m string) FlagDef  { f.ShorthandDeprecated = m; return f }
func (f FlagDef) fmts(l ...string) FlagDef { f.Formats = l; return f }

func C(name string, flags []FlagDef, args ...string) *Case {
	if args == nil {
		args = []string{}
	}
	return &Case{Name: name, Set: defaultSet(), Flags: flags, Args: args}
}
func (c *Case) r(reqs ...string) *Case { c.reqs = append(c.reqs, reqs...); return c }
func (c *Case) d(desc string) *Case    { c.desc = desc; return c }
func (c *Case) named(n string) *Case   { c.Set.Name = n; return c }
func (c *Case) nointer() *Case         { c.Set.Interspersed = false; return c }
func (c *Case) unsorted() *Case        { c.Set.SortFlags = false; return c }
func (c *Case) policy(p string) *Case  { c.Set.UnknownFlags = p; return c }
func (c *Case) norm(n string, after int) *Case {
	c.Set.Normalizer = n
	c.Set.NormalizerAfter = after
	return c
}
func (c *Case) all() *Case            { c.Mode = "parse_all"; return c }
func (c *Case) pre(a ...string) *Case { c.PreParses = append(c.PreParses, a); return c }
func (c *Case) withUsages() *Case     { c.usages = true; return c }
func (c *Case) dev() *Case            { c.devTags = true; return c }
func (c *Case) set(n, v string) *Case { c.SetCalls = append(c.SetCalls, [2]string{n, v}); return c }

// ---- upstream test scenarios rewritten as data (§5.1 step 4, §5.2)

func testParseFlags() []FlagDef {
	return []FlagDef{
		F("bool", "bool", "").use("bool value"),
		F("bool", "bool2", "").use("bool2 value"),
		F("bool", "bool3", "").use("bool3 value"),
		F("int", "int", "").use("int value"),
		F("int8", "int8", "").use("int value"),
		F("int16", "int16", "").use("int value"),
		F("int32", "int32", "").use("int value"),
		F("int64", "int64", "").use("int64 value"),
		F("uint", "uint", "").use("uint value"),
		F("uint8", "uint8", "").use("uint value"),
		F("uint16", "uint16", "").use("uint value"),
		F("uint32", "uint32", "").use("uint value"),
		F("uint64", "uint64", "").use("uint64 value"),
		F("string", "string", "").def("0").use("string value"),
		F("float32", "float32", "").use("float32 value"),
		F("float64", "float64", "").use("float64 value"),
		F("ip", "ip", "").def("127.0.0.1").use("ip value"),
		F("ipMask", "mask", "").def("0.0.0.0").use("mask value"),
		F("duration", "duration", "").def("5s").use("time.Duration value"),
		F("int", "optional-int-no-value", "").noopt("9").use("int value"),
		F("int", "optional-int-with-value", "").use("int value"),
	}
}

func shortFlags() []FlagDef {
	return []FlagDef{
		F("bool", "boola", "a").use("bool value"),
		F("bool", "boolb", "b").use("bool2 value"),
		F("bool", "boolc", "c").use("bool3 value"),
		F("bool", "boold", "d").use("bool4 value"),
		F("string", "stringa", "s").def("0").use("string value"),
		F("string", "stringz", "z").def("0").use("string value"),
	}
}

func unknownFlagsSet() []FlagDef {
	return []FlagDef{
		F("bool", "boola", "a").use("bool value"),
		F("bool", "boolb", "b").use("bool2 value"),
		F("bool", "boolc", "c").use("bool3 value"),
		F("bool", "boold", "d").use("bool4 value"),
		F("bool", "boole", "e").use("bool4 value"),
		F("string", "stringa", "s").def("0").use("string value"),
		F("string", "stringz", "z").def("0").use("string value"),
		F("string", "stringx", "x").def("0").noopt("1").use("string value"),
		F("string", "stringy", "y").def("0").use("string value"),
		F("string", "stringo", "o").def("0").use("string value"),
	}
}

func genUpstreamScenarios(e *emitter) {
	dir := "parse/upstream"
	cs := []*Case{
		C("test_parse", testParseFlags(),
			"--bool", "--bool2=true", "--bool3=false", "--int=22", "--int8=-8", "--int16=-16",
			"--int32=-32", "--int64=0x23", "--uint", "24", "--uint8=8", "--uint16=16", "--uint32=32",
			"--uint64=25", "--string=hello", "--float32=-172e12", "--float64=2718e28",
			"--ip=10.11.12.13", "--mask=255.255.255.0", "--duration=2m",
			"--optional-int-no-value", "--optional-int-with-value=42", "one-extra-argument").
			r("FLG-091", "FLG-092", "FLG-093", "FLG-171", "FLG-172", "FLG-173", "FLG-174", "FLG-177", "FLG-180", "FLG-182").
			d("flag_test.go testParse: every scalar kind through long flags").withUsages(),
		C("test_parse_required_missing", testParseFlags(), "--int").
			r("FLG-094", "FLG-141").d("testParse: --int as the last token needs an argument"),
		C("test_parse_all", []FlagDef{
			F("bool", "boola", "a").use("bool value"), F("bool", "boolb", "b").use("bool2 value"),
			F("bool", "boolc", "c").use("bool3 value"), F("bool", "boold", "d").use("bool4 value"),
			F("string", "stringa", "s").def("0").use("string value"), F("string", "stringz", "z").def("0").use("string value"),
			F("string", "stringx", "x").def("0").noopt("1").use("string value"), F("string", "stringy", "y").def("0").use("string value"),
		}, "-ab", "-cs=xx", "--stringz=something", "-d=true", "-x", "-y", "ee").all().
			r("FLG-150", "FLG-151").d("testParseAll: callback pairs; nothing marked changed"),
		C("test_parse_all_callback_error", []FlagDef{
			F("bool", "boola", "a"), F("string", "stringa", "s"),
		}, "-a", "-s", "bad", "--stringa=later").all().
			r("FLG-152").d("parse_all: a callback error ends parsing and is returned unchanged"),
		C("ignore_unknown_flags", unknownFlagsSet(),
			"-ab", "-cs=xx", "--stringz=something", "--unknown1", "unknown1Value", "-d=true", "-x",
			"--unknown2=unknown2Value", "-u=unknown3Value", "-p", "unknown4Value", "-q", "-y", "ee",
			"--unknown7=unknown7value", "--stringo=ovalue", "--unknown8=unknown8value", "--boole",
			"--unknown6", "", "-uuuuu", "", "--unknown10", "--unknown11").all().policy("ignore_bool").
			r("FLG-120", "FLG-122", "FLG-123").d("TestIgnoreUnknownFlags (deprecated UnknownFlags=true) via ParseAll"),
		C("ignore_unknown_flags_handling", unknownFlagsSet(),
			"-ab", "-cs=xx", "--stringz=something", "--unknown1", "unknown1Value", "-d=true", "-x",
			"--unknown2=unknown2Value", "-u=unknown3Value", "-p", "unknown4Value", "-q", "-y", "ee",
			"--unknown7=unknown7value", "--stringo=ovalue", "--unknown8=unknown8value", "--boole",
			"--unknown6", "", "-uuuuu", "", "--unknown10", "--unknown11").policy("ignore").
			r("FLG-120", "FLG-122", "FLG-123").d("same scenario with UnknownFlagsHandling=IgnoreUnknownFlag via Parse"),
		C("pass_unknown_flags_to_args", unknownFlagsSet(),
			"-ab", "-fcgs=xx", "--stringz=something", "--unknown1", "unknown1Value", "-d=true", "-x",
			"--unknown2=unknown2Value", "-u=unknown3Value", "-p", "unknown4Value", "-q", "-y", "ee",
			"--unknown7=unknown7value", "--stringo=ovalue", "--unknown8=unknown8value", "--boole",
			"--unknown6", "", "-uuuuu", "", "--unknown10", "--unknown11", "arg0", "arg1").all().policy("pass").
			r("FLG-124", "FLG-125").d("TestIgnoreUnknownFlagsAndPassToArgs via ParseAll"),
		C("shorthand", shortFlags(), "-ab", "interspersed-argument", "-cs", "hello", "-z=something", "-d=true", "--", "--i-look-like-a-flag").
			named("shorthand").r("FLG-084", "FLG-101", "FLG-102", "FLG-103", "FLG-104", "FLG-054").d("TestShorthand main parse"),
		C("shorthand_unknown", shortFlags(), "-ukn").named("shorthand").r("FLG-109", "FLG-140").d("TestShorthand: unknown shorthand -ukn"),
		C("shorthand_required", shortFlags(), "-as").named("shorthand").r("FLG-106", "FLG-141").d("TestShorthand: -as needs an argument for s"),
		C("no_interspersed", []FlagDef{F("bool", "true", "").def("true").use("always true"), F("bool", "false", "").use("always false")},
			"--true", "break", "--false").nointer().r("FLG-083").d("TestNoInterspersed"),
		C("termination", []FlagDef{F("bool", "bool", "l").use("bool value")}, "--", "ls", "-l").named("termination").
			r("FLG-084", "FLG-054").d("TestTermination"),
		C("help_long_undefined", []FlagDef{F("bool", "flag", "").use("regular flag")}, "--help").named("help test").
			r("FLG-095", "FLG-130", "FLG-006", "FLG-131").d("TestHelp: --help with no help flag prints default usage and returns ErrHelp"),
		C("help_long_defined", []FlagDef{F("bool", "flag", "").use("regular flag"), F("bool", "help", "").use("help flag")}, "--help").named("help test").
			r("FLG-095").d("TestHelp: a defined help flag disables help handling"),
		C("help_regular_flag", []FlagDef{F("bool", "flag", "").use("regular flag")}, "--flag=true").named("help test").
			r("FLG-091").d("TestHelp: regular flag"),
		C("short_noopt_explicit_value", []FlagDef{F("string", "value", "v").def("initial").noopt("default").use("value")}, "-v", "explicit").
			r("FLG-103").d("TestShortFlagNoOptDefValWithExplicitValue (README D12)"),
		C("short_noopt_in_cluster", []FlagDef{F("string", "value", "v").def("initial").noopt("default").use("value"), F("bool", "bool", "b").use("bool")}, "-vb").
			r("FLG-104").d("TestShortFlagNoOptDefValInClusterKeepsCurrentSemantics"),
		C("short_required_negative_int", []FlagDef{F("int", "number", "n").use("number")}, "-n", "-1").
			r("FLG-103").d("TestShortRequiredFlagAcceptsDashPrefixedValue: -n -1"),
		C("short_required_dash_string", []FlagDef{F("string", "string", "s").use("string")}, "-s", "-pattern").
			r("FLG-103").d("TestShortRequiredFlagAcceptsDashPrefixedValue: -s -pattern"),
		C("pass_nointer_long", []FlagDef{F("bool", "known", "").use("")}, "--unknown", "--known").named("wrapper").nointer().policy("pass").
			r("FLG-126").d("TestPassUnknownFlagToArgsWithNonInterspersed: long"),
		C("pass_nointer_short", []FlagDef{F("bool", "known", "k").use("")}, "-u", "-k").named("wrapper-short").nointer().policy("pass").
			r("FLG-126").d("TestPassUnknownFlagToArgsWithNonInterspersed: -u -k"),
		C("pass_nointer_cluster_unknown_first", []FlagDef{F("bool", "known", "k").use("")}, "-uk", "--known").named("wrapper-cluster").nointer().policy("pass").
			r("FLG-126").d("TestPassUnknownFlagToArgsWithNonInterspersed: -uk keeps the rest of the cluster"),
		C("pass_nointer_cluster_known_first", []FlagDef{F("bool", "known", "k").use(""), F("bool", "after", "").use("")}, "-ku", "--after").named("wrapper-known-first").nointer().policy("pass").
			r("FLG-126").d("TestPassUnknownFlagToArgsWithNonInterspersed: -ku applies k"),
		C("pass_nointer_parse_all", []FlagDef{F("bool", "known", "").use("")}, "--unknown", "--known").named("wrapper-parseall").nointer().policy("pass").all().
			r("FLG-128").d("TestPassUnknownFlagToArgsWithNonInterspersed: parse_all stops at the first unknown"),
		C("word_sep_normalized_dash", wordSepFlags(), "--with-dash-flag", "--with-under-flag", "--with-both-flag").named("normalized").norm("word_sep_dot", 1).
			r("FLG-061", "FLG-063").d("TestWordSepNormalizedNames: dashes"),
		C("word_sep_normalized_under", wordSepFlags(), "--with_dash_flag", "--with_under_flag", "--with_both_flag").named("normalized").norm("word_sep_dot", 1).
			r("FLG-061", "FLG-063").d("TestWordSepNormalizedNames: underscores"),
		C("word_sep_normalized_mixed", wordSepFlags(), "--with-dash_flag", "--with-under_flag", "--with-both_flag").named("normalized").norm("word_sep_dot", 1).
			r("FLG-061", "FLG-063").d("TestWordSepNormalizedNames: mixed"),
		C("custom_normalized_names", []FlagDef{F("bool", "valid-flag", "").use("bool value"), F("bool", "some-other-flag", "").use("bool value")},
			"--old_valid_flag", "--some-other_flag").named("normalized").norm("alias_old_valid", 2).
			r("FLG-063").d("TestCustomNormalizedNames"),
		C("user_defined_custom_list", []FlagDef{F("flagvar", "v", "v").use("usage")}, "--v=1", "-v2", "-v", "3").named("test").
			r("FLG-162").d("TestUserDefined: custom list value gets three Set calls"),
		C("changed_helper", []FlagDef{F("bool", "changed", "").use("changed bool"), F("bool", "settrue", "").def("true").use("true to true"),
			F("bool", "setfalse", "").use("false to false"), F("bool", "unchanged", "").use("unchanged bool")},
			"--changed", "--settrue", "--setfalse=false").named("changedtest").
			r("FLG-046", "FLG-044").d("TestChangedHelper: changed is set even when the value equals the default"),
		C("changed_after_dash", []FlagDef{F("bool", "changed", "").use("changed bool")}, "--", "--changed").named("changedtest").
			r("FLG-046", "FLG-084").d("TestChangedHelper: a flag after -- is not changed"),
		C("deprecated_flag_usage", []FlagDef{F("bool", "badflag", "").def("true").use("always true").depr("use --good-flag instead")}, "--badflag").named("bob").
			r("FLG-045").d("TestDeprecatedFlagUsage"),
		C("deprecated_shorthand_usage", []FlagDef{F("bool", "noshorthandflag", "n").def("true").use("always true").shdepr("use --noshorthandflag instead")}, "-n").named("bob").
			r("FLG-110").d("TestDeprecatedFlagShorthandUsage"),
		C("deprecated_usage_normalized", []FlagDef{F("bool", "bad-double_flag", "").def("true").use("always true").depr("use --good-flag instead")}, "--bad_double_flag").named("bob").norm("word_sep_dot", 0).
			r("FLG-045", "FLG-096").d("TestDeprecatedFlagUsageNormalized: the warning names the flag as typed"),
		C("deprecated_usage_alias", []FlagDef{F("string", "src", "").use("src directory or file").depr("use --dest")}, "--dir=x").named("bob").norm("alias_dir_src", 1).
			r("FLG-045", "FLG-096").d("TestDeprecatedFlagUsageAlias: --dir alias names --dir in the warning"),
		C("hidden_flag_usage", []FlagDef{F("bool", "secretFlag", "").def("true").use("shhh").hidden()}, "--secretFlag").named("bob").
			r("FLG-053").d("TestHiddenFlagUsage: hidden flags parse and print nothing"),
		C("parse_repeated", []FlagDef{F("string", "s", "").use("string"), F("bool", "b", "").use("bool")}, "--s=second").pre("--s=first", "--b", "x", "y").
			r("FLG-080").d("TestParseRepeated: Parse resets Args() but keeps values and changed"),
		C("parse_repeated_empty", []FlagDef{F("string", "s", "").use("string")}).pre("--s=first", "x").
			r("FLG-080").d("Parse([]) after an earlier parse resets Args() to empty"),
		C("tristate_explicit_true", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}, "--tristate=true").
			r("FLG-165").d("bool_test.go TestExplicitTrue"),
		C("tristate_implicit_true", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}, "--tristate").
			r("FLG-165", "FLG-027").d("bool_test.go TestImplicitTrue"),
		C("tristate_short_flag", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}, "-t").
			r("FLG-165").d("bool_test.go TestShortFlag"),
		C("tristate_short_extra_argument", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}, "-t", "maybe").
			r("FLG-105", "FLG-163").d("bool_test.go TestShortFlagExtraArgument: maybe stays positional"),
		C("tristate_explicit_maybe", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}, "--tristate=maybe").
			r("FLG-165").d("bool_test.go TestExplicitMaybe"),
		C("tristate_explicit_nonsense", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}, "--tristate=junk").
			r("FLG-164").d("bool_test.go TestExplicitNonsense: custom Set error is the cause verbatim"),
		C("tristate_explicit_false", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}, "--tristate=false").
			r("FLG-165").d("bool_test.go TestExplicitFalse"),
		C("tristate_implicit_false", []FlagDef{F("tristate", "tristate", "t").use("tristate value (true, maybe or false)")}).
			r("FLG-165").d("bool_test.go TestImplicitFalse"),
		C("bool_invalid", []FlagDef{F("bool", "bool", "b")}, "--bool=maybe").r("FLG-170").d("bool_test.go TestInvalidValue"),
		C("bool_short_extra_argument", []FlagDef{F("bool", "bool", "b")}, "-b", "maybe").r("FLG-105").d("bool -b maybe: maybe stays positional"),
		C("count_cases", []FlagDef{F("count", "verbose", "v").use("a counter")}, "-v=3", "-v").r("FLG-176").d("count_test.go: -v=3 -v gives 4"),
		C("count_zero", []FlagDef{F("count", "verbose", "v").use("a counter")}, "--verbose=0").r("FLG-176").d("count_test.go: --verbose=0"),
		C("count_mixed", []FlagDef{F("count", "verbose", "v").use("a counter")}, "-v", "--verbose", "-v").r("FLG-176").d("count_test.go: -v --verbose -v gives 3"),
		C("count_vvv", []FlagDef{F("count", "verbose", "v").use("a counter")}, "-vvv").r("FLG-104", "FLG-176").d("count_test.go: -vvv gives 3"),
		C("count_invalid", []FlagDef{F("count", "verbose", "v").use("a counter")}, "-vv", "--verbose=a").r("FLG-176", "FLG-178").d("count_test.go TestCountPreservesValueOnError"),
		C("count_consumes_next_arg", []FlagDef{F("count", "verbose", "v").use("a counter")}, "-v", "file.txt").r("FLG-103", "FLG-176").d("README D12: -v file.txt passes file.txt as the count's value and fails"),
		C("count_next_dash_arg", []FlagDef{F("count", "verbose", "v").use("a counter")}, "-v", "-v").r("FLG-103", "FLG-104").d("-v -v: next token starts with - so the count increments twice"),
		C("count_next_number", []FlagDef{F("count", "verbose", "v").use("a counter")}, "-v", "5").r("FLG-103", "FLG-176").d("README D12: -v 5 sets the count to 5"),
	}
	for _, kind := range []string{"bool", "int", "uint", "float64", "duration"} {
		raw := map[string]string{"bool": "x", "int": "x", "uint": "-1", "float64": "x", "duration": "soon"}[kind]
		cs = append(cs, C("invalid_argument_message_"+kind, []FlagDef{F(kind, kind, "").use("")}, "--"+kind+"="+raw).
			r("FLG-142", "FLG-170", "FLG-171", "FLG-173", "FLG-174", "FLG-177").d("TestInvalidArgumentMessages: "+kind))
	}
	for _, c := range cs {
		e.caseFile(dir, c)
	}
}

func wordSepFlags() []FlagDef {
	return []FlagDef{
		F("bool", "with-dash-flag", "").use("bool value"),
		F("bool", "with_under_flag", "").use("bool value"),
		F("bool", "with-both_flag", "").use("bool value"),
	}
}

// ---- shorthand rules × flag kinds (§5.1 step 4)

func genShort(e *emitter) {
	type fk struct {
		tag string
		def FlagDef
	}
	kindsUnder := []fk{
		{"bool", F("bool", "flag", "f")},
		{"count", F("count", "flag", "f")},
		{"string_noopt", F("string", "flag", "f").def("init").noopt("dflt")},
		{"int_noopt", F("int", "flag", "f").def("1").noopt("9")},
		{"int_required", F("int", "flag", "f").def("1")},
		{"string_required", F("string", "flag", "f").def("init")},
		{"tristate", F("tristate", "flag", "f")},
		{"boolfunc", F("boolfunc", "flag", "f")},
	}
	others := []FlagDef{F("bool", "alpha", "a"), F("bool", "beta", "b")}
	type rule struct {
		tag  string
		args []string
		reqs []string
		desc string
	}
	rules := []rule{
		{"alone_last", []string{"-f"}, []string{"FLG-104", "FLG-106"}, "-f as the last token"},
		{"eq_value", []string{"-f=5"}, []string{"FLG-101"}, "-f=5"},
		{"eq_empty", []string{"-f="}, []string{"FLG-107"}, "-f= (letter then only =)"},
		{"eq_eq", []string{"-f=="}, []string{"FLG-101"}, "-f== (value is =)"},
		{"attached", []string{"-f5"}, []string{"FLG-102", "FLG-104"}, "-f5 (attached value or cluster)"},
		{"attached_text", []string{"-fab"}, []string{"FLG-102", "FLG-104"}, "-fab"},
		{"next_value", []string{"-f", "5"}, []string{"FLG-103", "FLG-105"}, "-f 5"},
		{"next_text", []string{"-f", "word"}, []string{"FLG-103", "FLG-105"}, "-f word"},
		{"next_dash_number", []string{"-f", "-1"}, []string{"FLG-103"}, "-f -1"},
		{"next_flag", []string{"-f", "-a"}, []string{"FLG-103"}, "-f -a"},
		{"next_long_flag", []string{"-f", "--beta"}, []string{"FLG-103"}, "-f --beta"},
		{"next_terminator", []string{"-f", "--", "x"}, []string{"FLG-103", "FLG-084"}, "-f -- x"},
		{"next_empty", []string{"-f", ""}, []string{"FLG-103", "FLG-081"}, "-f \"\""},
		{"next_lone_dash", []string{"-f", "-"}, []string{"FLG-103", "FLG-081"}, "-f -"},
		{"cluster_last", []string{"-abf", "7"}, []string{"FLG-100", "FLG-103"}, "-abf 7 (flag last in cluster)"},
		{"cluster_middle", []string{"-afb", "7"}, []string{"FLG-100", "FLG-102", "FLG-104"}, "-afb 7 (flag mid cluster)"},
		{"cluster_first_eq", []string{"-af=3b"}, []string{"FLG-101"}, "-af=3b"},
		{"cluster_last_alone", []string{"-abf"}, []string{"FLG-104", "FLG-106"}, "-abf at end of args"},
		{"repeated", []string{"-ff"}, []string{"FLG-102", "FLG-104"}, "-ff"},
		{"repeated_tokens", []string{"-f", "-f"}, []string{"FLG-103", "FLG-104"}, "-f -f"},
		{"long_noarg", []string{"--flag"}, []string{"FLG-092", "FLG-094"}, "--flag"},
		{"long_next", []string{"--flag", "6"}, []string{"FLG-092", "FLG-093"}, "--flag 6"},
		{"long_eq", []string{"--flag=6"}, []string{"FLG-091"}, "--flag=6"},
		{"long_eq_empty", []string{"--flag="}, []string{"FLG-091"}, "--flag="},
		{"long_next_dash", []string{"--flag", "-a"}, []string{"FLG-093"}, "--flag -a"},
	}
	for _, k := range kindsUnder {
		for _, r := range rules {
			flags := append([]FlagDef{k.def}, others...)
			c := C(r.tag, flags, r.args...).r(r.reqs...).d(fmt.Sprintf("shorthand rule %s with a %s flag: %s", r.tag, k.tag, r.desc))
			e.caseFile("parse/short/"+k.tag, c)
		}
	}
	// Specific clusters from the spec text.
	extra := []*Case{
		C("abcn1234", []FlagDef{F("bool", "a", "a"), F("bool", "b", "b"), F("bool", "c", "c"), F("int", "n", "n")}, "-abcn1234").r("FLG-102").d("-abcn1234"),
		C("abcs_hello", []FlagDef{F("bool", "a", "a"), F("bool", "b", "b"), F("bool", "c", "c"), F("string", "s", "s")}, "-abcs", "hello").r("FLG-102", "FLG-103").d("-abcs hello"),
		C("Ifile", []FlagDef{F("stringSlice", "include", "I")}, "-Ifile", "-I", "dir2", "-I=dir3").r("FLG-101", "FLG-102", "FLG-103").d("-Ifile -I dir2 -I=dir3"),
		C("vb_noopt", []FlagDef{F("string", "v", "v").noopt("x"), F("bool", "b", "b")}, "-vb").r("FLG-104").d("-vb with v optional"),
		C("as_error", []FlagDef{F("bool", "a", "a"), F("string", "s", "s")}, "-as").r("FLG-106").d("-as: 's' in -s"),
		C("unknown_mid_cluster", []FlagDef{F("bool", "a", "a"), F("bool", "b", "b")}, "-abz").r("FLG-109").d("-abz: 'z' in -z"),
		C("utf8_letter_known", []FlagDef{F("bool", "a", "a")}, "-aé").r("FLG-113").dev().d("-aé: upstream quotes the first byte as 'Ã' (FLG-113 Deviation: quote 'é')"),
		C("eq_letter_noopt", []FlagDef{F("bool", "a", "a")}, "-a=").r("FLG-107").d("-a= on a bool: = parsed as the next shorthand"),
		C("eq_letter_required", []FlagDef{F("string", "s", "s")}, "-s=").r("FLG-107").d("-s= on a string: value is ="),
		C("single_dash", []FlagDef{F("bool", "a", "a")}, "-", "-a").r("FLG-081").d("lone - is positional"),
		C("empty_token", []FlagDef{F("bool", "a", "a")}, "", "-a", "").r("FLG-081").d("empty tokens are positional"),
		C("negative_number_as_shorthand", []FlagDef{F("int", "n", "n")}, "-1").r("FLG-109").d("-1 is shorthand '1'"),
		C("digit_shorthand", []FlagDef{F("bool", "one", "1"), F("int", "n", "n")}, "-1n", "5").r("FLG-103").d("digit shorthand -1n 5"),
	}
	for _, c := range extra {
		e.caseFile("parse/short/misc", c)
	}
}

// ---- unknown-flag policies × interspersed × form (§5.1 step 4)

func genUnknown(e *emitter) {
	flags := []FlagDef{F("bool", "known", "k"), F("string", "str", "s"), F("bool", "help-me", "")}
	forms := []struct {
		tag  string
		args []string
	}{
		{"long", []string{"--x", "val", "pos"}},
		{"long_eq", []string{"--x=v", "pos"}},
		{"long_last", []string{"--x"}},
		{"long_next_flag", []string{"--x", "--known", "pos"}},
		{"long_next_empty", []string{"--x", "", "pos"}},
		{"short", []string{"-x", "val", "pos"}},
		{"short_eq", []string{"-x=v", "pos"}},
		{"short_eq_empty", []string{"-x=", "pos"}},
		{"short_last", []string{"-x"}},
		{"cluster_mixed", []string{"-kxy", "val", "pos"}},
		{"cluster_unknown_first", []string{"-xk", "val", "pos"}},
		{"cluster_unknown_eq", []string{"-kx=v", "pos"}},
		{"cluster_with_value", []string{"-xks", "sv", "pos"}},
		{"cluster_known_value_rest", []string{"-ksxy", "pos"}},
		{"many_unknown", []string{"-xyz", "--a", "--b=1", "-k", "pos"}},
		{"after_terminator", []string{"--", "--x", "-y"}},
		{"help_long", []string{"--help", "pos"}},
		{"help_long_eq", []string{"--help=x", "pos"}},
		{"help_short", []string{"-h", "pos"}},
		{"help_in_cluster", []string{"-kh", "pos"}},
		{"bad_syntax", []string{"---x"}},
		{"bad_syntax_eq", []string{"--=x"}},
		{"bad_syntax_eq_only", []string{"--="}},
	}
	for _, pol := range []string{"error", "ignore", "pass"} {
		for _, inter := range []bool{true, false} {
			dir := fmt.Sprintf("parse/unknown/%s_%s", pol, map[bool]string{true: "interspersed", false: "nointerspersed"}[inter])
			for _, f := range forms {
				c := C(f.tag, flags, f.args...).policy(pol)
				if !inter {
					c.nointer()
				}
				reqs := map[string][]string{
					"error":  {"FLG-121", "FLG-109"},
					"ignore": {"FLG-122", "FLG-123"},
					"pass":   {"FLG-124", "FLG-125"},
				}[pol]
				if !inter {
					reqs = append(reqs, "FLG-083")
					if pol == "pass" {
						reqs = append(reqs, "FLG-126")
					}
				}
				if strings.HasPrefix(f.tag, "help") {
					reqs = []string{"FLG-095", "FLG-108", "FLG-127"}
				}
				if strings.HasPrefix(f.tag, "bad_syntax") {
					reqs = []string{"FLG-090", "FLG-143"}
				}
				c.r(reqs...).d(fmt.Sprintf("unknown-flag policy %s, interspersed=%v: %s", pol, inter, strings.Join(f.args, " ")))
				e.caseFile(dir, c)
			}
			// the same forms through parse_all
			c := C("parse_all_mixed", flags, "-kxy", "val", "--z=1", "--str", "v", "pos", "--w").policy(pol).all()
			if !inter {
				c.nointer()
			}
			c.r("FLG-150", "FLG-128").d(fmt.Sprintf("parse_all under policy %s, interspersed=%v", pol, inter))
			e.caseFile(dir, c)
		}
	}
}

// ---- help, deprecation, normalization, misc parse rules

func genHelpDeprecation(e *emitter) {
	cs := []*Case{
		C("help_short_undefined", []FlagDef{F("bool", "flag", "f")}, "-h").r("FLG-108", "FLG-006").d("-h with no h shorthand prints default usage"),
		C("help_short_defined", []FlagDef{F("bool", "host", "h")}, "-h").r("FLG-108").d("-h defined as a shorthand"),
		C("help_long_defined_as_short_h", []FlagDef{F("bool", "host", "h")}, "--help").r("FLG-095").d("--help still triggers help when only -h is defined"),
		C("help_cluster", []FlagDef{F("bool", "flag", "f")}, "-fh", "x").r("FLG-108").d("-fh: help in cluster after f was applied"),
		C("help_eq_value", []FlagDef{F("bool", "flag", "f")}, "--help=false").r("FLG-095").d("--help=false still requests help"),
		C("help_after_terminator", []FlagDef{F("bool", "flag", "f")}, "--", "--help").r("FLG-084").d("--help after -- is positional"),
		C("help_usage_lists_flags", []FlagDef{F("bool", "flag", "f").use("a flag"), F("string", "name", "n").def("x").use("a name"), F("int", "hidden", "").hidden()}, "--help").named("app").
			r("FLG-006", "FLG-131", "FLG-242").d("default usage: Usage of app: plus flag usages"),
		C("help_empty_set_name", []FlagDef{F("bool", "flag", "f")}, "--help").named("").r("FLG-006").d("default usage with an empty set name"),
		C("deprecated_via_shorthand", []FlagDef{F("bool", "old", "o").depr("use --new")}, "-o").r("FLG-111", "FLG-045").d("deprecated flag set through its shorthand names --old"),
		C("deprecated_shorthand_and_flag", []FlagDef{F("int", "num", "n").depr("gone").shdepr("use --num")}, "-n", "3", "--num=4").r("FLG-110", "FLG-111", "FLG-045").d("both deprecations"),
		C("deprecated_shorthand_cluster", []FlagDef{F("bool", "aa", "a").shdepr("no -a"), F("bool", "bb", "b").shdepr("no -b")}, "-ab", "-a").r("FLG-110").d("warning printed each time the shorthand is reached"),
		C("deprecated_normalized_alias_typed", []FlagDef{F("string", "valid-flag", "").depr("stop")}, "--old_valid_flag=1", "--valid_flag=2", "--valid-flag=3").norm("alias_old_valid", 0).r("FLG-045", "FLG-063", "FLG-096").d("warning names each spelling as typed"),
		C("deprecated_parse_all_no_warning", []FlagDef{F("bool", "old", "o").depr("use --new").shdepr("use --old")}, "--old", "-o").all().r("FLG-150").d("parse_all: no FLG-045 warning, FLG-110 still printed"),
		C("hidden_and_deprecated_usage", []FlagDef{F("bool", "visible", ""), F("bool", "secret", "").hidden(), F("bool", "old", "").depr("use --visible")}).withUsages().r("FLG-242").d("hidden and deprecated flags are not listed"),
		C("normalize_after_definition", []FlagDef{F("bool", "a-b", ""), F("bool", "c_d", ""), F("bool", "e.f", "")}, "--a_b", "--c-d", "--e-f").norm("word_sep_dot", 3).r("FLG-061", "FLG-063").d("SetNormalizeFunc after all definitions renames flags"),
		C("normalize_unsorted_order", []FlagDef{F("bool", "z-z", ""), F("bool", "a_a", ""), F("bool", "m-m", "")}, "--m_m", "--z.z").norm("word_sep_dot", 1).unsorted().r("FLG-061", "FLG-071").d("renaming keeps definition order"),
		C("sorted_visit", []FlagDef{F("bool", "b", ""), F("bool", "B", ""), F("bool", "a", ""), F("bool", "A", "")}, "--b", "--A", "--a").r("FLG-070").d("sorted by bytes: uppercase first"),
		C("unsorted_visit", []FlagDef{F("bool", "b", ""), F("bool", "B", ""), F("bool", "a", ""), F("bool", "A", "")}, "--b", "--A", "--a", "--b").unsorted().r("FLG-071").d("definition order and first-set order"),
		C("long_value_with_eq", []FlagDef{F("string", "s", "")}, "--s=a=b=c").r("FLG-091").d("--s=a=b=c"),
		C("long_value_dash", []FlagDef{F("string", "s", "")}, "--s", "-x").r("FLG-093").d("--s -x consumes -x"),
		C("long_value_terminator", []FlagDef{F("string", "s", "")}, "--s", "--", "x").r("FLG-093").d("--s -- consumes --"),
		C("long_value_empty", []FlagDef{F("string", "s", "")}, "--s", "").r("FLG-093").d("--s \"\" consumes the empty token"),
		C("long_negative_int", []FlagDef{F("int", "n", "")}, "--n", "-1").r("FLG-093").d("--n -1"),
		C("long_bool_next_positional", []FlagDef{F("bool", "b", "")}, "--b", "false").r("FLG-092").d("--b false leaves false positional"),
		C("long_noopt_empty_override", []FlagDef{F("bool", "b", "").noopt("")}, "--b", "false").r("FLG-093").d("a bool with no_opt_def_val cleared consumes the next token"),
		C("args_len_at_dash_middle", []FlagDef{F("bool", "b", "")}, "x", "--b", "y", "--", "z", "--b").r("FLG-054", "FLG-084").d("args_len_at_dash is 2"),
		C("double_terminator", []FlagDef{F("bool", "b", "")}, "--", "--").r("FLG-084").d("second -- is positional"),
		C("set_before_parse", []FlagDef{F("string", "s", ""), F("int", "n", "")}).set("s", "early").set("missing", "x").set("n", "abc").set("n", "0x10").
			r("FLG-042", "FLG-043", "FLG-044").d("FlagSet.Set: success, unknown name and invalid value"),
		C("set_deprecated_name_as_given", []FlagDef{F("string", "valid-flag", "").depr("stop")}).norm("word_sep_dot", 0).set("valid_flag", "1").
			r("FLG-045").d("Set prints the deprecation warning with the name as given"),
		C("func_flag_calls", []FlagDef{F("func", "flag1", "").use("usage message"), F("boolfunc", "bf", "b").use("bool func")}, "--flag1", "a", "--flag1=b", "-b", "--bf=x", "-bb").
			r("FLG-193", "FLG-194").d("func and boolfunc callbacks"),
		C("func_flag_error", []FlagDef{F("func", "flag1", "f")}, "-f", "bad").r("FLG-193", "FLG-142").d("func callback error becomes an invalid-argument cause"),
		C("custom_bool_value", []FlagDef{F("custom_bool", "cb", "c"), F("bool", "x", "x")}, "-c", "word", "--cb=false", "-cx").r("FLG-163").d("custom IsBoolFlag value parses like a bool"),
		C("custom_value_default", []FlagDef{F("custom", "cv", "c").def("10")}, "-c", "0x10").r("FLG-162").d("custom value with a default"),
	}
	for _, c := range cs {
		e.caseFile("parse/misc", c)
	}
}

// ---- deviations: upstream behaviour the port changes (README D6). Tagged DEVIATION.

func genDeviations(e *emitter) {
	cs := []*Case{
		C("args_len_at_dash_not_reset", []FlagDef{F("bool", "b", "")}, "x").pre("a", "--", "b").r("FLG-055").dev().
			d("upstream keeps args_len_at_dash from an earlier parse with -- (port resets to -1)"),
		C("gotest_shorthand_ignored", []FlagDef{F("bool", "b", "")}, "-test.v", "-test.run=X", "x").r("FLG-112").dev().
			d("upstream silently ignores -test.* tokens (port: unknown shorthand 't')"),
		C("utf8_unknown_shorthand", []FlagDef{F("bool", "b", "")}, "-é").r("FLG-113").dev().
			d("upstream quotes one byte as 'Ã' (port quotes the whole character)"),
		C("utf8_value_required", []FlagDef{F("bool", "b", "b")}, "-bé").r("FLG-113").dev().
			d("unknown multibyte letter after a known one"),
		C("float64_slice_getter_lossy", []FlagDef{F("float64Slice", "fs", "")}, "--fs=1e-7,0.1234567,2").r("FLG-232").dev().
			d("getter goes through %f and loses digits past the 6th decimal (port returns stored values)"),
		C("float32_slice_getter_lossy", []FlagDef{F("float32Slice", "fs", "")}, "--fs=1e-7,3.14159265").r("FLG-232").dev().
			d("float32 slice getter through %f"),
		C("string_to_int_multi_key", []FlagDef{F("stringToInt", "m", "")}, "--m=b=2,a=1,c=3").r("FLG-225").dev().
			d("value rendered with sorted keys (the FLG-225 fixed form; upstream order is random)"),
		C("string_to_int64_multi_key", []FlagDef{F("stringToInt64", "m", "")}, "--m=z=26,y=25", "--m=a=1").r("FLG-225").dev().
			d("stringToInt64 rendered with sorted keys (FLG-225 fixed form)"),
	}
	for _, c := range cs {
		e.caseFile("deviations", c)
	}
}
