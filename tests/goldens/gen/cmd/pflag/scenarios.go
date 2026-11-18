package main

import (
	"bytes"
	"strings"

	"github.com/spf13/pflag"
)

// Multi-set and stateful scenarios that don't fit the single-case format.
// Each file lists the steps in "steps" and the observations in "observations".

type obs struct {
	Step  string `json:"step"`
	Value any    `json:"value"`
}

func setSnapshot(fs *pflag.FlagSet) map[string]any {
	var all, visit []string
	var flags []FlagState
	fs.VisitAll(func(f *pflag.Flag) {
		all = append(all, f.Name)
		st, _ := flagState(fs, f)
		flags = append(flags, st)
	})
	fs.Visit(func(f *pflag.Flag) { visit = append(visit, f.Name) })
	if all == nil {
		all = []string{}
	}
	if visit == nil {
		visit = []string{}
	}
	return map[string]any{"visit_all_order": all, "visit_order": visit, "flags": flags, "args": nonNil(fs.Args())}
}

func nonNil(a []string) []string {
	if a == nil {
		return []string{}
	}
	return a
}

func genScenarios(e *emitter) {
	emit := func(name string, steps []string, o []obs, reqs []string, desc string) {
		e.json("scenarios/"+name+".json", map[string]any{"steps": steps, "observations": o}, reqs, desc)
	}

	{ // shared flag through AddFlagSet; child parse updates parent (FLG-075)
		parent := pflag.NewFlagSet("parent", pflag.ContinueOnError)
		child := pflag.NewFlagSet("child", pflag.ContinueOnError)
		parent.StringP("config", "c", "default.yaml", "config file")
		parent.Bool("debug", false, "debug")
		child.Int("port", 80, "port")
		child.AddFlagSet(parent)
		err := child.Parse([]string{"-c", "x.yaml", "--port=8080", "--debug"})
		child.Lookup("debug").Hidden = true
		emit("shared_flags_add_flag_set",
			[]string{
				"parent: StringP config/c default default.yaml; Bool debug",
				"child: Int port default 80; child.AddFlagSet(parent)",
				"child.Parse(-c x.yaml --port=8080 --debug)",
				"child.Lookup(debug).Hidden = true",
			},
			[]obs{
				{"parse error", errInfo(err)},
				{"child", setSnapshot(child)},
				{"parent", setSnapshot(parent)},
				{"parent.Changed(config)", parent.Changed("config")},
				{"parent.NFlag()", parent.NFlag()},
				{"parent.FlagUsages()", parent.FlagUsages()},
			}, []string{"FLG-073", "FLG-075", "FLG-282"}, "child parse changes the shared parent flag; parent's own actual map is untouched")
	}
	{ // TestAddFlagSet
		oldSet := pflag.NewFlagSet("old", pflag.ContinueOnError)
		newSet := pflag.NewFlagSet("new", pflag.ContinueOnError)
		oldSet.String("flag1", "flag1", "flag1")
		oldSet.String("flag2", "flag2", "flag2")
		newSet.String("flag2", "flag2", "flag2")
		newSet.String("flag3", "flag3", "flag3")
		oldSet.AddFlagSet(newSet)
		emit("add_flag_set", []string{"old: flag1, flag2; new: flag2, flag3; old.AddFlagSet(new)"},
			[]obs{{"old", setSnapshot(oldSet)}}, []string{"FLG-073"}, "flag_test.go TestAddFlagSet")
	}
	{ // TestNormalizationSharedFlags
		f := pflag.NewFlagSet("set f", pflag.ContinueOnError)
		g := pflag.NewFlagSet("set g", pflag.ContinueOnError)
		f.Bool("valid_flag", false, "bool value")
		g.AddFlagSet(f)
		f.SetNormalizeFunc(normalizerFor("word_sep_dot"))
		g.SetNormalizeFunc(normalizerFor("word_sep_dot"))
		emit("normalization_shared_flags",
			[]string{"f: Bool valid_flag; g.AddFlagSet(f)", "f.SetNormalizeFunc(word_sep_dot)", "g.SetNormalizeFunc(word_sep_dot)"},
			[]obs{{"f", setSnapshot(f)}, {"g", setSnapshot(g)}, {"g.Lookup(valid-flag) name", lookupName(g.Lookup("valid-flag"))}},
			[]string{"FLG-061", "FLG-062"}, "flag_test.go TestNormalizationSharedFlags")
	}
	{ // TestNormalizationSetFlags
		f := pflag.NewFlagSet("normalized", pflag.ContinueOnError)
		f.Bool("valid_flag", false, "bool value")
		err := f.Set("valid_flag", "true")
		f.SetNormalizeFunc(normalizerFor("word_sep_dot"))
		emit("normalization_set_flags",
			[]string{"Bool valid_flag", "Set(valid_flag, true)", "SetNormalizeFunc(word_sep_dot)"},
			[]obs{{"set error", errInfo(err)}, {"f", setSnapshot(f)}, {"Changed(valid-flag)", f.Changed("valid-flag")}, {"NFlag", f.NFlag()}},
			[]string{"FLG-061"}, "flag_test.go TestNormalizationSetFlags: actual map re-keyed")
	}
	{ // TestNormalizationFuncShouldChangeFlagName
		f := pflag.NewFlagSet("normalized", pflag.ContinueOnError)
		f.Bool("valid_flag", false, "bool value")
		f.SetNormalizeFunc(normalizerFor("word_sep_dot"))
		g := pflag.NewFlagSet("normalized", pflag.ContinueOnError)
		g.SetNormalizeFunc(normalizerFor("word_sep_dot"))
		g.Bool("valid_flag", false, "bool value")
		emit("normalization_changes_flag_name",
			[]string{"f: Bool valid_flag then SetNormalizeFunc(word_sep_dot)", "g: SetNormalizeFunc(word_sep_dot) then Bool valid_flag"},
			[]obs{{"f", setSnapshot(f)}, {"g", setSnapshot(g)}}, []string{"FLG-021", "FLG-061"}, "flag_test.go TestNormalizationFuncShouldChangeFlagName")
	}
	{ // TestMultipleNormalizeFlagNameInvocations (FLG-022)
		calls := 0
		f := pflag.NewFlagSet("normalized", pflag.ContinueOnError)
		f.SetNormalizeFunc(func(_ *pflag.FlagSet, n string) pflag.NormalizedName { calls++; return pflag.NormalizedName(n) })
		before := calls
		f.Bool("with_under_flag", false, "bool value")
		emit("normalize_invocations",
			[]string{"SetNormalizeFunc(counting identity)", "Bool with_under_flag"},
			[]obs{{"calls during SetNormalizeFunc", before}, {"calls during Bool", calls - before}},
			[]string{"FLG-022"}, "TestMultipleNormalizeFlagNameInvocations: adding a flag normalizes once")
	}
	{ // TestVisitAllFlagOrder / TestVisitFlagOrder
		fs := pflag.NewFlagSet("TestVisitAllFlagOrder", pflag.ContinueOnError)
		fs.SortFlags = false
		fs.SetNormalizeFunc(func(_ *pflag.FlagSet, n string) pflag.NormalizedName { return pflag.NormalizedName(n) })
		for _, n := range []string{"C", "B", "A", "D"} {
			fs.Bool(n, false, "")
		}
		g := pflag.NewFlagSet("TestVisitFlagOrder", pflag.ContinueOnError)
		g.SortFlags = false
		for _, n := range []string{"C", "B", "A", "D"} {
			g.Bool(n, false, "")
			_ = g.Set(n, "true")
		}
		emit("visit_order",
			[]string{"set 1: sort off, identity normalizer, Bool C B A D", "set 2: sort off, Bool+Set C B A D"},
			[]obs{{"set 1", setSnapshot(fs)}, {"set 2", setSnapshot(g)}}, []string{"FLG-071"}, "TestVisitAllFlagOrder and TestVisitFlagOrder")
	}
	{ // default usage on NewFlagSet / Init (FLG-002, FLG-006)
		var b1, b2, b3 bytes.Buffer
		f := pflag.NewFlagSet("test", pflag.ContinueOnError)
		f.SetOutput(&b1)
		f.Bool("testflag", false, "a test flag")
		f.Usage()
		var g pflag.FlagSet
		g.Init("test-init", pflag.ContinueOnError)
		g.SetOutput(&b2)
		g.Bool("testflag", false, "a test flag")
		g.Usage()
		var z pflag.FlagSet
		z.SetOutput(&b3)
		z.Bool("x", false, "x")
		zerr := z.Parse([]string{"--nope"})
		emit("default_usage",
			[]string{"NewFlagSet(test) + Bool testflag; Usage()", "var FlagSet; Init(test-init); Bool testflag; Usage()", "zero FlagSet; Bool x; Parse(--nope)"},
			[]obs{{"NewFlagSet usage output", b1.String()}, {"Init usage output", b2.String()},
				{"zero-value set parse error", errInfo(zerr)}, {"zero-value set output", b3.String()}, {"zero-value set name", z.Name()}},
			[]string{"FLG-001", "FLG-002", "FLG-006"}, "TestNewFlagSetDefaultUsage, TestFlagSetInitDefaultUsage, zero-value FlagSet")
	}
	{ // Output() default and SetOutput(nil) (FLG-005, FLG-136)
		var buf bytes.Buffer
		f := pflag.NewFlagSet("out", pflag.ContinueOnError)
		f.SetOutput(&buf)
		f.Bool("b", false, "b")
		_ = f.MarkDeprecated("b", "gone")
		_ = f.Parse([]string{"--b"})
		f.PrintDefaults()
		emit("set_output", []string{"SetOutput(buf); Bool b; MarkDeprecated(b, gone); Parse(--b); PrintDefaults()"},
			[]obs{{"buffer", buf.String()}}, []string{"FLG-005", "FLG-136", "FLG-137"}, "everything goes to Output()")
	}
	{ // annotations shared and lookups (FLG-049, FLG-282)
		f := pflag.NewFlagSet("ann", pflag.ContinueOnError)
		f.String("s", "", "s")
		_ = f.SetAnnotation("s", "cobra_annotation_bash_completion_filename_extensions", []string{"yaml", "yml"})
		f.Lookup("s").NoOptDefVal = "x"
		err := f.Parse([]string{"--s"})
		emit("lookup_mutation", []string{"String s", "SetAnnotation(s, cobra_annotation..., [yaml yml])", "Lookup(s).NoOptDefVal = x", "Parse(--s)"},
			[]obs{{"parse error", errInfo(err)}, {"set", setSnapshot(f)}}, []string{"FLG-049", "FLG-282"}, "mutating a flag through Lookup")
	}
	{ // getters before parse and string-to-string empty (FLG-226, FLG-231, FLG-234)
		f := pflag.NewFlagSet("g", pflag.ContinueOnError)
		f.StringToString("m", nil, "")
		f.StringArray("sa", nil, "")
		f.StringSlice("ss", []string{"x"}, "")
		m0, _ := f.GetStringToString("m")
		_ = f.Parse([]string{"--sa="})
		sa, _ := f.GetStringArray("sa")
		ss, _ := f.GetStringSlice("ss")
		emit("getter_edge_cases", []string{"StringToString m nil default; GetStringToString before parse", "StringArray sa; Parse(--sa=); GetStringArray", "StringSlice ss default [x]; GetStringSlice without parse"},
			[]obs{{"GetStringToString(m)", encodeNative(m0)}, {"sa String()", f.Lookup("sa").Value.String()}, {"GetStringArray(sa)", encodeNative(sa)}, {"GetStringSlice(ss)", encodeNative(ss)}},
			[]string{"FLG-226", "FLG-231", "FLG-234"}, "getter corner cases: --sa= stores one empty element but the getter returns an empty list")
	}
	{ // _var definers write the default into the caller's variable (FLG-280)
		f := pflag.NewFlagSet("vars", pflag.ContinueOnError)
		x := 99
		f.IntVar(&x, "x", 5, "x")
		afterDef := x
		_ = f.Parse([]string{"--x=7"})
		emit("var_binding", []string{"x := 99; IntVar(&x, x, 5)", "Parse(--x=7)"},
			[]obs{{"x after IntVar", afterDef}, {"x after Parse", x}}, []string{"FLG-031", "FLG-280"}, "the _var definer overwrites the caller's cell with the default")
	}
	{ // def_value captured at definition (FLG-020)
		f := pflag.NewFlagSet("dv", pflag.ContinueOnError)
		p := f.String("s", "a", "s")
		*p = "changed"
		emit("def_value_fixed", []string{"String s default a", "*p = changed (direct write)"},
			[]obs{{"set", setSnapshot(f)}, {"usages", f.FlagUsages()}}, []string{"FLG-020", "FLG-248"}, "DefValue is fixed at definition time")
	}
	{ // set_normalize_func merging two flags (FLG-064 Deviation; upstream keeps one by map order)
		f := pflag.NewFlagSet("merge", pflag.ContinueOnError)
		f.Bool("a-b", false, "1")
		f.Bool("a_b", false, "2")
		f.SetNormalizeFunc(normalizerFor("word_sep_dot"))
		var names []string
		f.VisitAll(func(fl *pflag.Flag) { names = append(names, fl.Name) })
		emit("normalize_merge_collision", []string{"Bool a-b; Bool a_b", "SetNormalizeFunc(word_sep_dot)"},
			[]obs{{"visit_all names (sorted)", names}, {"n names", len(names)}},
			[]string{"FLG-064", "DEVIATION"}, "upstream silently merges two flags into one name (port raises)")
	}
	_ = strings.TrimSpace
}
