package main

import (
	"fmt"
	"strings"
)

// FixtureSpec bundles a fixture with what to dump for it.
type FixtureSpec struct {
	F         Fixture
	Reqs      string // requirement ids for help/usage dumps
	Cases     []Case // exec/<fixture>/<case>.json
	Finds     []FindCase
	Completes []Case // complete/<fixture>/<case>.json; Argv is passed after "__complete" (or Name prefix "nodesc-" uses __completeNoDesc)
	NoDumps   bool   // skip help/usage dumps
	DumpReqs  string // extra requirement ids for help/usage dumps (e.g. DEVIATION)
}

// FindCase is one Find/Traverse call on a fresh tree.
type FindCase struct {
	Method string // find | traverse
	Argv   []string
	Reqs   string
}

func run(use string) Cmd { return Cmd{Use: use, Runnable: true} }

func withShort(c Cmd, s string) Cmd { c.Short = s; return c }

func a(s ...string) []string { return s }

func cs(name string, reqs string, argv ...string) Case {
	return Case{Name: name, Argv: argv, Reqs: reqs}
}

func fl(name, sh, typ, def, usage string) Flag {
	return Flag{Name: name, Shorthand: sh, Type: typ, Default: def, Usage: usage}
}

func pfl(name, sh, typ, def, usage string) Flag {
	f := fl(name, sh, typ, def, usage)
	f.Persistent = true
	return f
}

func fixtures() []FixtureSpec {
	var specs []FixtureSpec

	// --- simple: fang-like root with many flag types and a hidden child.
	simple := Fixture{Name: "simple", Root: Cmd{
		Use: "simple", Short: "A simple command", Long: "A simple command.\n\nIt has a long description.", Runnable: true,
		Example: "  simple --string1 x\n  simple -b=false",
		Flags: []Flag{
			fl("string1", "", "string", "default-value", "a string flag"),
			fl("string2", "", "string", "", "a string flag"),
			fl("string3", "s", "string", "", "a string flag"),
			fl("int1", "", "int", "0", "an int flag"),
			fl("int2", "", "int", "10", "an int flag"),
			fl("int3", "i", "int", "10", "an int flag"),
			fl("float1", "", "float64", "0", "a float flag"),
			fl("float3", "f", "float64", "10", "a float flag"),
			fl("bool1", "", "bool", "false", "a bool flag"),
			fl("bool2", "", "bool", "true", "a bool flag"),
			fl("bool3", "b", "bool", "true", "a bool flag"),
			{Name: "hidden", Shorthand: "z", Type: "bool", Default: "true", Usage: "a bool flag", Hidden: true},
			fl("dur", "d", "duration", "1m30s", "a duration flag"),
			fl("tags", "t", "stringSlice", "a,b", "a string slice flag"),
			fl("arr", "", "stringArray", "", "a string array flag"),
			fl("ints", "", "intSlice", "1,2", "an int slice flag"),
			fl("labels", "", "stringToString", "", "a map flag"),
			fl("verbose", "v", "count", "", "a count flag"),
			{Name: "color", Type: "string", Default: "auto", NoOptDefVal: "always", Usage: "when to use `color`"},
		},
		Commands: []Cmd{{Use: "man", Short: "Generates manpages", Hidden: true, Runnable: true, Args: &ArgsRule{Kind: "no_args"}}},
	}}
	specs = append(specs, FixtureSpec{F: simple, Reqs: "COB-173,COB-174,COB-177,COB-252,COB-261", Cases: []Case{
		cs("no_args", "COB-045,COB-087"),
		cs("help_flag", "COB-083,COB-173,COB-174", "--help"),
		cs("help_short", "COB-083", "-h"),
		cs("help_cmd", "COB-247,COB-252", "help"),
		cs("help_unknown_topic", "COB-247", "help", "nope"),
		cs("help_unknown_topic_backquote", "COB-247", "help", "a`b", "c d"),
		cs("flags_all", "COB-065,COB-087", "--string1=x", "-s", "y", "--int1", "3", "-i5", "--float1=1.5", "-f", "2", "--bool1", "-b=false", "-d", "2s", "-t", "x,y", "--tags=z", "--arr", "a,b", "--arr", "c", "--ints=3,4", "--labels", "k=v", "-vvv", "pos1", "pos2"),
		cs("noopt_color_alone", "COB-087", "--color"),
		cs("noopt_color_value", "COB-087", "--color=never", "file"),
		cs("noopt_color_space", "COB-087", "--color", "never"),
		cs("unknown_flag", "COB-047,COB-206", "--nope"),
		cs("unknown_shorthand", "COB-047,COB-206", "-x"),
		cs("bad_int", "COB-047,COB-206", "--int1", "abc"),
		cs("missing_value", "COB-047,COB-206", "--string1"),
		cs("bad_bool", "COB-047,COB-206", "--bool1=maybe"),
		cs("version_no_version", "COB-111", "--version"),
		cs("man_hidden_runs", "COB-028", "man"),
		cs("man_extra_arg", "COB-132", "man", "x"),
		cs("double_dash", "COB-087,COB-115", "--", "--bool1", "x"),
		cs("empty_arg", "COB-068", ""),
		{Name: "repeat_help", Argv: a("--help"), Repeat: 3, Reqs: "COB-049", Desc: "same tree executed three times"},
		{Name: "default_writers_help", Argv: a("--help"), DefaultWriters: true, Reqs: "COB-200,COB-203", Desc: "no SetOut/SetErr: help goes to process stdout"},
		{Name: "default_writers_error", Argv: a("--nope"), DefaultWriters: true, Reqs: "COB-047,COB-203", Desc: "no SetOut/SetErr: error and usage go to process stderr"},
		cs("completion_help", "COB-262,COB-263", "completion", "--help"),
		cs("completion_bash_help", "COB-263", "completion", "bash", "--help"),
		cs("completion_zsh_help", "COB-263", "completion", "zsh", "--help"),
		cs("completion_fish_help", "COB-263", "completion", "fish", "--help"),
		cs("completion_powershell_help", "COB-263", "completion", "powershell", "--help"),
		cs("completion_extra_arg", "COB-262", "completion", "bash", "extra"),
		cs("completion_noargs", "COB-262", "completion"),
	}})

	// --- minimal: root with no children (no help command, no completion command).
	minimal := Fixture{Name: "minimal", Root: run("min")}
	specs = append(specs, FixtureSpec{F: minimal, Reqs: "COB-174,COB-245,COB-261", Cases: []Case{
		cs("help", "COB-245", "--help"),
		cs("args", "COB-131", "a", "b"),
		cs("help_word_is_arg", "COB-245", "help"),
		cs("completion_word_is_arg", "COB-261", "completion"),
		cs("completion_bash_explicit", "COB-261", "completion", "bash"),
	}, Completes: []Case{
		cs("empty", "COB-261,COB-281", ""),
		cs("completion_sub", "COB-261", "completion", ""),
	}})

	// --- nested: persistent/local flags, shadowing.
	nested := Fixture{Name: "nested", Root: Cmd{
		Use: "root", Short: "Root command", Runnable: true,
		Flags: []Flag{
			pfl("verbose", "v", "bool", "false", "verbose output"),
			pfl("config", "c", "string", "", "config `file`"),
			pfl("bar", "", "bool", "false", "parent bar usage"),
			fl("local", "l", "string", "", "root-only local flag"),
		},
		Commands: []Cmd{
			{Use: "parent", Short: "Parent command", Runnable: true,
				Flags: []Flag{pfl("pflag", "p", "int", "1", "parent persistent"), fl("foo", "", "bool", "false", "parent foo usage")},
				Commands: []Cmd{
					{Use: "child [file]", Short: "Child command", Runnable: true,
						Flags: []Flag{fl("baz", "", "bool", "false", "child baz usage"), fl("foo", "", "bool", "false", "child foo usage"), fl("config", "", "string", "child.yaml", "shadows root config")}},
				}},
			{Use: "other", Short: "Other command", Runnable: true, Aliases: []string{"oth", "o"}},
		},
	}}
	specs = append(specs, FixtureSpec{F: nested, Reqs: "COB-101,COB-102,COB-103,COB-174,COB-177", Cases: []Case{
		cs("child_flags", "COB-065,COB-116", "-v", "parent", "-p", "3", "child", "--baz", "f1"),
		cs("flags_before_command", "COB-065", "--config", "x.yaml", "parent", "child"),
		cs("persistent_after_positional", "COB-116", "parent", "child", "f1", "--verbose"),
		cs("shadowed_config", "COB-101,COB-103", "parent", "child", "--config", "y"),
		cs("parent_local_unknown_to_child", "COB-066", "parent", "child", "--foo", "--local", "x"),
		cs("root_local_unknown_to_child", "COB-066", "-l", "x", "parent", "child"),
		cs("alias", "COB-064,COB-074", "oth", "x"),
		cs("alias_short", "COB-064", "o"),
		cs("help_child", "COB-247,COB-251", "help", "parent", "child"),
		cs("help_child_flag", "COB-177", "parent", "child", "--help"),
		cs("help_nested_unknown", "COB-248", "help", "parent", "nope"),
		cs("unknown_root_word", "COB-044,COB-131", "nope"),
		cs("child_arg_accepted", "COB-131", "parent", "child", "a", "b"),
		cs("parent_unknown_word", "COB-131", "parent", "nope"),
		cs("double_dash", "COB-087,COB-115", "parent", "child", "--", "-v", "x"),
	}, Finds: []FindCase{
		{"find", a("parent", "child"), "COB-062"},
		{"find", a("-c", "x", "parent", "child", "y"), "COB-060,COB-062"},
		{"find", a("--config", "parent", "child"), "COB-060,COB-062"},
		{"find", a("-v", "parent", "child"), "COB-060,COB-062"},
		{"find", a("parent", "--", "child"), "COB-060,COB-062"},
		{"find", a("nope"), "COB-062,COB-063,COB-131"},
		{"find", a("parent", "nope"), "COB-062,COB-131"},
		{"find", a("o", "parent"), "COB-064"},
		{"find", a("", "parent"), "COB-068"},
		{"find", a("--unknown", "parent", "child"), "COB-060,COB-075"},
		{"traverse", a("-v", "parent", "-p", "2", "child", "x"), "COB-069"},
		{"traverse", a("--config", "f", "parent", "child"), "COB-069"},
		{"traverse", a("--nope", "parent"), "COB-069,COB-070"},
		{"traverse", a("parent", "--foo", "child"), "COB-069"},
		{"traverse", a("parent", "child", "--zzz"), "COB-070"},
		{"traverse", a("nope", "x"), "COB-069"},
	}})

	// --- find: the TestFind tree.
	findF := Fixture{Name: "find", Root: Cmd{Use: "root",
		Flags:    []Flag{pfl("foo", "f", "string", "", ""), pfl("bar", "b", "string", "something", "")},
		Commands: []Cmd{{Use: "child"}}}}
	var finds []FindCase
	for _, argv := range [][]string{
		{"child"}, {"child", "child"}, {"child", "foo", "child", "bar", "child", "baz", "child"},
		{"-f", "child", "child"}, {"child", "-f", "child"}, {"-b", "child", "child"}, {"child", "-b", "child"},
		{"child", "-b"}, {"-b", "-f", "child", "child"}, {"-f", "child", "-b", "something", "child"},
		{"-f", "child", "child", "-b"}, {"-f=child", "-b=something", "child"}, {"--foo", "child", "--bar", "something", "child"},
	} {
		finds = append(finds, FindCase{"find", argv, "COB-062"})
	}
	specs = append(specs, FixtureSpec{F: findF, Finds: finds, NoDumps: true})

	// --- stripflags: the TestStripFlags command; Find exposes strip_flags via
	// the args left after lookup (root has one child "echo" and "bar").
	strip := Fixture{Name: "stripflags", Root: Cmd{Use: "c", Runnable: true,
		Flags:    []Flag{pfl("persist", "p", "bool", "false", ""), fl("int", "i", "int", "-1", ""), fl("str", "s", "string", "", ""), fl("bool", "b", "bool", "false", "")},
		Commands: []Cmd{run("echo"), run("bar"), run("baz"), run("blah"), run("foo")},
	}}
	var sfinds []FindCase
	for _, argv := range [][]string{
		{"foo", "bar"}, {"foo", "--str", "-s"}, {"-s", "foo", "--str", "bar"}, {"-i10", "echo"}, {"-i=10", "echo"},
		{"--int=100", "echo"}, {"-ib", "echo", "-sfoo", "baz"}, {"-i=baz", "bar", "-i", "foo", "blah"},
		{"--int=baz", "-sbar", "-i", "foo", "blah"}, {"--bool", "bar", "-i", "foo", "blah"}, {"-b", "bar", "-i", "foo", "blah"},
		{"--persist", "bar"}, {"-p", "bar"}, {"-s", "echo"}, {"-s"}, {"--str", "echo", "bar"},
	} {
		sfinds = append(sfinds, FindCase{"find", argv, "COB-060,COB-061,COB-062"})
	}
	specs = append(specs, FixtureSpec{F: strip, Finds: sfinds, NoDumps: true})

	// --- noopt: D12 short flag with NoOptDefVal before a subcommand name.
	noopt := Fixture{Name: "noopt", Root: Cmd{Use: "root", Runnable: true,
		Flags: []Flag{
			{Name: "color", Shorthand: "c", Type: "string", Default: "auto", NoOptDefVal: "always", Usage: "colour mode", Persistent: true},
			pfl("quiet", "q", "bool", "false", "quiet"),
		},
		Commands: []Cmd{run("sub"), run("always")},
	}}
	specs = append(specs, FixtureSpec{F: noopt, NoDumps: true, Cases: []Case{
		cs("short_noopt_then_word", "COB-060,COB-075,D12,DEVIATION", "-c", "sub"),
		cs("short_noopt_then_word_x", "COB-060,COB-075,D12,DEVIATION", "-c", "sub", "x"),
		cs("long_noopt_then_word", "COB-060", "--color", "sub"),
		cs("short_noopt_equals", "COB-060", "-c=never", "sub"),
		cs("short_bool_then_word", "COB-060", "-q", "sub"),
		cs("short_noopt_last", "COB-060", "sub", "-c"),
	}, Finds: []FindCase{
		{"find", a("-c", "sub"), "COB-060,COB-075,D12,DEVIATION"},
		{"find", a("-c", "sub", "x"), "COB-060,COB-075,D12,DEVIATION"},
		{"find", a("--color", "sub"), "COB-060"},
		{"find", a("-q", "sub"), "COB-060"},
		{"traverse", a("-c", "sub"), "COB-069,D12"},
		{"traverse", a("--color", "sub"), "COB-069"},
	}})

	// --- unknownflag: TestUnknownFlagShouldReturnSameErrorRegardlessOfArgPosition.
	unk := Fixture{Name: "unknownflag", Root: Cmd{Use: "root", Runnable: true,
		Flags:    []Flag{pfl("namespace", "", "string", "", "a string flag")},
		Commands: []Cmd{{Use: "child", Runnable: true, Flags: []Flag{fl("bar", "", "bool", "false", "a boolean flag")}}}}}
	ucases := []Case{{Name: "known_failure", Argv: a("--unknown", "--namespace", "foo", "child", "--bar"), Reqs: "COB-075,DEVIATION", Desc: "upstream FIXME case: upstream reports unknown command \"foo\"; the port must report unknown flag: --unknown"}}
	for i, argv := range [][]string{
		{"--namespace", "foo", "--unknown", "child", "--bar"}, {"--namespace", "foo", "child", "--unknown", "--bar"},
		{"--namespace", "foo", "child", "--bar", "--unknown"}, {"--unknown", "--namespace=foo", "child", "--bar"},
		{"--namespace=foo", "--unknown", "child", "--bar"}, {"--namespace=foo", "child", "--unknown", "--bar"},
		{"--namespace=foo", "child", "--bar", "--unknown"}, {"--unknown", "--namespace=foo", "child", "--bar=true"},
		{"--namespace=foo", "--unknown", "child", "--bar=true"}, {"--namespace=foo", "child", "--unknown", "--bar=true"},
		{"--namespace=foo", "child", "--bar=true", "--unknown"},
	} {
		ucases = append(ucases, Case{Name: fmt.Sprintf("case%02d", i+1), Argv: argv, Reqs: "COB-075"})
	}
	ucases = append(ucases,
		cs("version_before_sub_no_version", "COB-111", "--version", "child"),
	)
	specs = append(specs, FixtureSpec{F: unk, NoDumps: true, Cases: ucases})

	// --- version: version flag and renderer.
	ver := Fixture{Name: "version", Root: Cmd{Use: "root", Version: "1.0.0", Runnable: true,
		Commands: []Cmd{run("sub"), {Use: "vsub", Version: "2.0", Runnable: true}}}}
	specs = append(specs, FixtureSpec{F: ver, Reqs: "COB-109,COB-188", Cases: []Case{
		cs("long", "COB-084,COB-190", "--version"),
		cs("short", "COB-084,COB-109", "-v"),
		cs("with_arg", "COB-084", "--version", "arg1"),
		cs("help", "COB-188", "--help"),
		cs("help_cmd", "COB-188", "help"),
		cs("sub_version_unknown", "COB-110", "sub", "--version"),
		cs("sub_short_version_unknown", "COB-110", "sub", "-v"),
		cs("version_before_sub", "COB-075,DEVIATION", "--version", "sub"),
		cs("short_version_before_sub", "COB-075", "-v", "sub"),
		cs("vsub_version", "COB-109", "vsub", "--version"),
		cs("vsub_help", "COB-109", "vsub", "--help"),
	}})
	// version flag shorthand taken; user-defined version flag; empty name.
	verShort := Fixture{Name: "version-short-taken", Root: Cmd{Use: "root", Version: "1.0.0", Runnable: true,
		Flags: []Flag{fl("verbose", "v", "bool", "false", "verbose")}}}
	specs = append(specs, FixtureSpec{F: verShort, Reqs: "COB-109", Cases: []Case{
		cs("help", "COB-109", "--help"), cs("long", "COB-109", "--version"), cs("short_is_verbose", "COB-109", "-v"),
	}})
	verUser := Fixture{Name: "version-user-flag", Root: Cmd{Use: "root", Version: "1.0.0", Runnable: true,
		Flags: []Flag{fl("version", "", "bool", "false", "user version flag")}}}
	specs = append(specs, FixtureSpec{F: verUser, Reqs: "COB-109", Cases: []Case{cs("help", "COB-109", "--help"), cs("short", "COB-109", "-v"), cs("long", "COB-084", "--version")}})
	verNonBool := Fixture{Name: "version-nonbool", Root: Cmd{Use: "root", Version: "1.0.0", Runnable: true,
		Flags: []Flag{fl("version", "", "string", "", "string version flag"), fl("help", "", "string", "", "string help flag")}}}
	specs = append(specs, FixtureSpec{F: verNonBool, NoDumps: true, Cases: []Case{
		cs("version", "COB-084", "--version", "x"), cs("help", "COB-083", "--help", "x"), cs("run", "COB-083", "a"),
	}})
	verEmpty := Fixture{Name: "version-empty-name", Root: Cmd{Use: "", Version: "1.0.0", Runnable: true}}
	specs = append(specs, FixtureSpec{F: verEmpty, Reqs: "COB-021,COB-107,COB-109", Cases: []Case{
		cs("version", "COB-179,DEVIATION", "--version"),
		cs("help", "COB-107,COB-109", "--help"),
	}})
	verTmpl := Fixture{Name: "version-template", Root: Cmd{Use: "root", Version: "1.0.0", Runnable: true, VersionTemplate: "customized version: {{.Version}}"}}
	specs = append(specs, FixtureSpec{F: verTmpl, NoDumps: true, Cases: []Case{cs("long", "COB-184,COB-186", "--version"), cs("short", "COB-184,COB-186", "-v")}})

	// --- plugin: display name annotation.
	plugin := Fixture{Name: "plugin", Root: Cmd{Use: "kubectl-plugin", Version: "1.0.0", DisplayName: ptr("kubectl plugin"), Runnable: true,
		Args:     &ArgsRule{Kind: "no_args"},
		Commands: []Cmd{{Use: "sub [arg]", Short: "Sub command", Runnable: true}}}}
	specs = append(specs, FixtureSpec{F: plugin, Reqs: "COB-031,COB-032,COB-033,COB-034", Cases: []Case{
		cs("help", "COB-034", "--help"), cs("version", "COB-181", "--version"), cs("sub_help", "COB-034", "sub", "--help"),
		cs("help_help", "COB-034,COB-246", "help", "help"), cs("unknown", "COB-044", "nope"),
	}})
	pluginEmpty := Fixture{Name: "plugin-empty-display", Root: Cmd{Use: "root", DisplayName: ptr(""), Version: "1.0.0", Runnable: true}}
	specs = append(specs, FixtureSpec{F: pluginEmpty, Reqs: "COB-031,COB-107", Cases: []Case{
		cs("help", "COB-031,COB-107", "--help"), cs("version", "COB-179,DEVIATION", "--version"),
	}})

	// --- groups.
	groups := Fixture{Name: "groups", Root: Cmd{Use: "root", Short: "Root", Runnable: true,
		Groups:             []Group{{"core", "Core Commands:"}, {"extra", "Extra Commands:"}, {"help", "Help Commands:"}},
		HelpCommandGroupID: "help", CompletionCommandGroupID: "help",
		Commands: []Cmd{
			withShort(Cmd{Use: "start", GroupID: "core", Runnable: true}, "Start it"),
			withShort(Cmd{Use: "stop", GroupID: "core", Runnable: true}, "Stop it"),
			withShort(Cmd{Use: "plug", GroupID: "extra", Runnable: true}, "Plug it"),
			withShort(run("loose"), "No group"),
			{Use: "hidden", GroupID: "core", Hidden: true, Runnable: true},
		}}}
	specs = append(specs, FixtureSpec{F: groups, Reqs: "COB-026,COB-027,COB-175,COB-266", Cases: []Case{cs("help", "COB-175", "--help")}})
	groupsAll := Fixture{Name: "groups-all-grouped", Root: Cmd{Use: "root", Runnable: true,
		Groups: []Group{{"g1", "Group 1:"}}, HelpCommandGroupID: "g1", CompletionCommandGroupID: "g1",
		Commands: []Cmd{{Use: "a", GroupID: "g1", Short: "A", Runnable: true}}}}
	specs = append(specs, FixtureSpec{F: groupsAll, Reqs: "COB-027,COB-175", Cases: []Case{cs("help", "COB-175", "--help")}})
	groupsUngroupedHelp := Fixture{Name: "groups-ungrouped-help", Root: Cmd{Use: "root", Runnable: true,
		Groups: []Group{{"g1", "Group 1:"}}, Commands: []Cmd{{Use: "a", GroupID: "g1", Short: "A", Runnable: true}}}}
	specs = append(specs, FixtureSpec{F: groupsUngroupedHelp, Reqs: "COB-027,COB-175", Cases: []Case{cs("help", "COB-175", "--help")}})
	wrong := Fixture{Name: "groups-wrong", Root: Cmd{Use: "root", Runnable: true,
		Groups: []Group{{"g1", "G1"}}, Commands: []Cmd{{Use: "a", GroupID: "nope", Runnable: true}}}}
	specs = append(specs, FixtureSpec{F: wrong, NoDumps: true, Cases: []Case{cs("exec", "COB-050", "a")}})
	wrongNested := Fixture{Name: "groups-wrong-nested", Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{{Use: "a", Runnable: true, Groups: []Group{{"g1", "G1"}}, Commands: []Cmd{{Use: "b", GroupID: "g2", Runnable: true}}}}}}
	specs = append(specs, FixtureSpec{F: wrongNested, NoDumps: true, Cases: []Case{cs("exec", "COB-050", "a")}})
	wrongHelp := Fixture{Name: "groups-wrong-help", Root: Cmd{Use: "root", Runnable: true, HelpCommandGroupID: "nope",
		Commands: []Cmd{run("a")}}}
	specs = append(specs, FixtureSpec{F: wrongHelp, NoDumps: true, Cases: []Case{cs("exec", "COB-050", "a")}})
	wrongComp := Fixture{Name: "groups-wrong-completion", Root: Cmd{Use: "root", Runnable: true, CompletionCommandGroupID: "nope",
		Commands: []Cmd{run("a")}}}
	specs = append(specs, FixtureSpec{F: wrongComp, NoDumps: true, Cases: []Case{cs("exec", "COB-050", "a")}})

	// --- sorting.
	sorting := Fixture{Name: "sorting", Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{withShort(run("middle"), "m"), withShort(run("Zeta"), "Z"), withShort(run("alpha"), "a"), withShort(run("beta"), "b")}}}
	specs = append(specs, FixtureSpec{F: sorting, Reqs: "COB-024", Cases: []Case{cs("help", "COB-024", "--help")}})
	sortingOff := sorting
	sortingOff.Name = "sorting-disabled"
	sortingOff.Config.DisableCommandSorting = true
	specs = append(specs, FixtureSpec{F: sortingOff, Reqs: "COB-024", Cases: []Case{cs("help", "COB-024", "--help")}})

	// --- hooks (default and traverse mode).
	hooks := Fixture{Name: "hooks", Root: Cmd{Use: "root", Runnable: true, Hooks: true,
		Commands: []Cmd{
			{Use: "child", Runnable: true, Hooks: true, Commands: []Cmd{run("grandchild")}},
			{Use: "fail", Runnable: true, Hooks: true, HookErrors: map[string]string{"pre_run": "pre-run failed"}},
			{Use: "runfail", Runnable: true, Hooks: true, RunError: "run failed"},
			{Use: "args", Runnable: true, Hooks: true, Args: &ArgsRule{Kind: "exact", N: 1}},
		}}}
	hookCases := []Case{
		cs("root", "COB-089,COB-091,COB-093,COB-094,COB-095", "one", "two"),
		cs("child", "COB-089,COB-094,COB-095", "child", "one", "two"),
		cs("grandchild_inherits", "COB-089,COB-094", "child", "grandchild", "x"),
		cs("pre_run_error", "COB-093,COB-047", "fail"),
		cs("run_error", "COB-093,COB-047", "runfail"),
		cs("args_error_no_hooks", "COB-088,COB-137", "args"),
	}
	specs = append(specs, FixtureSpec{F: hooks, NoDumps: true, Cases: hookCases})
	hooksT := hooks
	hooksT.Name = "hooks-traverse"
	hooksT.Config.EnableTraverseRunHooks = true
	specs = append(specs, FixtureSpec{F: hooksT, NoDumps: true, Cases: []Case{
		cs("child", "COB-090,COB-094", "child", "one", "two"),
		cs("grandchild", "COB-090,COB-094", "child", "grandchild", "x"),
	}})

	// --- validators.
	va := []string{"one", "two", "three"}
	vcmd := func(use string, r *ArgsRule, valid []string) Cmd {
		return Cmd{Use: use, Runnable: true, Args: r, ValidArgs: valid}
	}
	validators := Fixture{Name: "validators", Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{
			vcmd("noargs", &ArgsRule{Kind: "no_args"}, nil),
			vcmd("noargs-valid", &ArgsRule{Kind: "no_args"}, va),
			vcmd("arbitrary", &ArgsRule{Kind: "arbitrary"}, va),
			vcmd("onlyvalid", &ArgsRule{Kind: "only_valid"}, []string{"one\tthe first", "two", "three"}),
			vcmd("onlyvalid-empty", &ArgsRule{Kind: "only_valid"}, nil),
			vcmd("nodup", &ArgsRule{Kind: "no_duplicates"}, nil),
			vcmd("min2", &ArgsRule{Kind: "minimum_n", N: 2}, nil),
			vcmd("min1", &ArgsRule{Kind: "minimum_n", N: 1}, nil),
			vcmd("max2", &ArgsRule{Kind: "maximum_n", N: 2}, nil),
			vcmd("exact2", &ArgsRule{Kind: "exact", N: 2}, nil),
			vcmd("exact1", &ArgsRule{Kind: "exact", N: 1}, nil),
			vcmd("range", &ArgsRule{Kind: "range", Min: 1, Max: 2}, nil),
			vcmd("exactvalid", &ArgsRule{Kind: "exact_valid", N: 2}, va),
			vcmd("matchall", &ArgsRule{Kind: "match_all", All: []ArgsRule{{Kind: "range", Min: 2, Max: 3}, {Kind: "only_valid"}, {Kind: "no_duplicates"}}}, va),
			vcmd("legacy", nil, nil),
			{Use: "legacy-parent", Runnable: true, Commands: []Cmd{run("kid")}},
		}}}
	vcases := []Case{
		cs("noargs_ok", "COB-132"+"", "noargs"),
		cs("noargs_err", "COB-132", "noargs", "illegal"),
		cs("noargs_valid_err", "COB-132", "noargs-valid", "one"),
		cs("arbitrary", "COB-130", "arbitrary", "x", "y"),
		cs("onlyvalid_ok", "COB-133", "onlyvalid", "one", "two"),
		cs("onlyvalid_desc_value_err", "COB-003,COB-133", "onlyvalid", "one\tthe first"),
		cs("onlyvalid_err", "COB-133", "onlyvalid", "four"),
		cs("onlyvalid_empty_valid", "COB-133", "onlyvalid-empty", "anything"),
		cs("nodup_ok", "COB-134", "nodup", "a", "b"),
		cs("nodup_err", "COB-134", "nodup", "a", "b", "a", "b"),
		cs("min2_err0", "COB-135", "min2"),
		cs("min2_err1", "COB-135", "min2", "a"),
		cs("min1_err0", "COB-135", "min1"),
		cs("min2_ok", "COB-135", "min2", "a", "b", "c"),
		cs("max2_err", "COB-136", "max2", "a", "b", "c"),
		cs("max2_ok", "COB-136", "max2", "a"),
		cs("exact2_err", "COB-137", "exact2", "a"),
		cs("exact1_err", "COB-137", "exact1", "a", "b"),
		cs("exact2_ok", "COB-137", "exact2", "a", "b"),
		cs("range_err0", "COB-138", "range"),
		cs("range_err3", "COB-138", "range", "a", "b", "c"),
		cs("exactvalid_count_err", "COB-139", "exactvalid", "one"),
		cs("exactvalid_invalid_err", "COB-139", "exactvalid", "one", "four"),
		cs("exactvalid_ok", "COB-139", "exactvalid", "one", "two"),
		cs("matchall_ok", "COB-139", "matchall", "one", "two"),
		cs("matchall_count", "COB-139", "matchall", "one"),
		cs("matchall_invalid", "COB-139", "matchall", "one", "four"),
		cs("matchall_dup", "COB-139", "matchall", "one", "one"),
		cs("legacy_child_accepts", "COB-131", "legacy", "a", "b"),
		cs("legacy_parent_accepts", "COB-131", "legacy-parent", "nope"),
		cs("root_unknown", "COB-131", "nope"),
		cs("child_help_ignores_args", "COB-085", "noargs", "--help", "x"),
	}
	specs = append(specs, FixtureSpec{F: validators, Reqs: "COB-175", Cases: vcases})

	// only_valid suggestions are computed for args[0] (DEVIATION COB-133).
	ovs := Fixture{Name: "onlyvalid-suggest", Root: Cmd{Use: "root", Runnable: true, Args: &ArgsRule{Kind: "only_valid"}, ValidArgs: []string{"times", "start"},
		Commands: []Cmd{withShort(run("times"), "t"), withShort(run("status"), "s"), withShort(run("starts"), "s2")}}}
	specs = append(specs, FixtureSpec{F: ovs, NoDumps: true, Cases: []Case{
		cs("first_invalid", "COB-133,COB-224", "tmes"),
		cs("second_invalid_suggests_first", "COB-133,COB-224,DEVIATION", "start", "statu"),
		cs("first_valid_second_invalid", "COB-133,DEVIATION", "start", "xyz"),
	}})

	// --- required flags and flag groups.
	req := Fixture{Name: "required", Root: Cmd{Use: "root", Runnable: true,
		Flags: []Flag{
			{Name: "foo2", Type: "string", Usage: "", Required: true, Persistent: true},
			{Name: "foo1", Type: "string", Usage: "", Required: true, Persistent: true},
			{Name: "bar2", Type: "string", Usage: "", Required: true},
			{Name: "bar1", Type: "string", Usage: "", Required: true},
		},
		Commands: []Cmd{{Use: "child", Runnable: true}, {Use: "raw", Runnable: true, DisableFlagParsing: true}}}}
	specs = append(specs, FixtureSpec{F: req, Reqs: "COB-150", Cases: []Case{
		cs("missing_all", "COB-150"),
		cs("missing_some", "COB-150", "--foo1", "x", "--bar2=y"),
		cs("all_set", "COB-150", "--foo1", "x", "--foo2", "x", "--bar1", "x", "--bar2", "x"),
		cs("child_missing_persistent", "COB-150", "child"),
		cs("raw_child_skips", "COB-118", "raw", "--x"),
		cs("help_skips_required", "COB-083", "--help"),
	}})

	fgFlags := []Flag{fl("a", "", "string", "", ""), fl("b", "", "string", "", ""), fl("c", "", "string", "", ""), fl("d", "", "string", "", ""),
		pfl("e", "", "string", "", ""), pfl("f", "", "string", "", ""), pfl("g", "", "string", "", "")}
	type fgCase struct {
		name              string
		groups, subGroups []FlagGroup
		args              []string
	}
	G := func(kind string, groups ...string) []FlagGroup {
		var r []FlagGroup
		for _, g := range groups {
			r = append(r, FlagGroup{kind, strings.Fields(g)})
		}
		return r
	}
	cat := func(gs ...[]FlagGroup) []FlagGroup {
		var r []FlagGroup
		for _, g := range gs {
			r = append(r, g...)
		}
		return r
	}
	fgCases := []fgCase{
		{"no_flags", nil, nil, nil},
		{"conflicting_groups_unused", cat(G("required_together", "a b"), G("mutually_exclusive", "a b")), nil, nil},
		{"required_not_satisfied", G("required_together", "a b c"), nil, a("--a=foo")},
		{"one_required_not_satisfied", G("one_required", "a b"), nil, a("--c=foo")},
		{"exclusive_not_satisfied", G("mutually_exclusive", "a b c"), nil, a("--a=foo", "--b=foo")},
		{"multiple_required_first_error", G("required_together", "a b c", "a d"), nil, a("--c=foo", "--d=foo")},
		{"multiple_one_required_first_error", G("one_required", "a b", "d e"), nil, a("--c=foo", "--f=foo")},
		{"multiple_exclusive_first_error", G("mutually_exclusive", "a b c", "a d"), nil, a("--a=foo", "--c=foo", "--d=foo")},
		{"required_sorted_order", G("required_together", "a d", "a b", "a c"), nil, a("--a=foo")},
		{"one_required_sorted_order", G("one_required", "d e", "a b", "f g"), nil, a("--c=foo")},
		{"exclusive_sorted_order", G("mutually_exclusive", "a d", "a b", "a c"), nil, a("--a=foo", "--b=foo", "--c=foo")},
		{"persistent_required_fail", cat(G("required_together", "a e", "e f"), G("mutually_exclusive", "f g")), nil, a("--a=foo", "--f=foo", "--g=foo")},
		{"persistent_one_required_fail", cat(G("one_required", "a b", "e f"), G("mutually_exclusive", "e f")), nil, a("--e=foo")},
		{"persistent_exclusive_fail", cat(G("required_together", "a e", "e f"), G("mutually_exclusive", "f g")), nil, a("--a=foo", "--e=foo", "--f=foo", "--g=foo")},
		{"persistent_one_required_exclusive_fail", cat(G("one_required", "a b", "e f"), G("mutually_exclusive", "e f")), nil, a("--a=foo", "--e=foo", "--f=foo")},
		{"subcmd_inherited_required", G("required_together", "e f"), nil, a("subcmd", "--e=foo")},
		{"subcmd_inherited_one_required", G("one_required", "e f"), nil, a("subcmd")},
		{"subcmd_group_ignored_when_flag_missing", G("required_together", "a b"), nil, a("subcmd", "--e=foo")},
		{"subcmd_own_group", nil, G("required_together", "e subonly"), a("subcmd", "--e=foo")},
		{"subcmd_own_exclusive", nil, G("mutually_exclusive", "e subonly"), a("subcmd", "--e=foo", "--subonly=bar")},
		{"all_set_ok", G("required_together", "a b"), nil, a("--a=x", "--b=y")},
	}
	for _, c := range fgCases {
		f := Fixture{Name: "flaggroups-" + strings.ReplaceAll(c.name, "_", "-"), Root: Cmd{Use: "testcmd", Runnable: true,
			Flags: fgFlags, FlagGroups: c.groups,
			Commands: []Cmd{{Use: "subcmd", Runnable: true, Flags: []Flag{fl("subonly", "", "string", "", "")}, FlagGroups: c.subGroups}}}}
		specs = append(specs, FixtureSpec{F: f, NoDumps: true, Cases: []Case{cs("exec", "COB-152,COB-153,COB-154,COB-155,COB-156,COB-157", c.args...)}})
	}
	fgUnknown := Fixture{Name: "flaggroups-unknown-flag", Root: Cmd{Use: "root", Runnable: true, FlagGroups: []FlagGroup{{"required_together", []string{"nope"}}}}}
	_ = fgUnknown // panics at build time; recorded by genMisc.

	// --- suggestions (TestSuggestions) incl. duplicates.
	sug := Fixture{Name: "suggest", Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{{Use: "times", SuggestFor: []string{"counts"}, Runnable: true}}}}
	var scases []Case
	for _, typo := range []string{"time", "tiems", "tims", "timeS", "rimes", "ti", "t", "timely", "ri", "timezone", "foo", "counts", "TIMES"} {
		scases = append(scases, Case{Name: "typo_" + slug(typo), Argv: a(typo), Reqs: "COB-220,COB-221,COB-222,COB-223"})
	}
	specs = append(specs, FixtureSpec{F: sug, NoDumps: true, Cases: scases})
	sugOff := sug
	sugOff.Name = "suggest-disabled"
	sugOff.Root.DisableSuggestions = true
	specs = append(specs, FixtureSpec{F: sugOff, NoDumps: true, Cases: []Case{cs("typo_time", "COB-222", "time")}})
	sugDist := Fixture{Name: "suggest-distance", Root: Cmd{Use: "root", Runnable: true, SuggestionsMinimumDistance: 4,
		Commands: []Cmd{run("times"), run("status"), {Use: "secret", Runnable: true, Hidden: true}, {Use: "old", Runnable: true, Deprecated: "gone"}, {Use: "topic", Short: "a topic"}}}}
	specs = append(specs, FixtureSpec{F: sugDist, NoDumps: true, Cases: []Case{
		cs("typo_xxxxx", "COB-221,COB-222", "stattimes"),
		cs("typo_s", "COB-221", "s"),
		cs("hidden_not_suggested", "COB-224", "secrt"),
		cs("deprecated_not_suggested", "COB-224", "olf"),
		cs("help_not_suggested", "COB-224", "hepl"),
		cs("topic_suggested", "COB-221", "topik"),
	}})
	sugDup := Fixture{Name: "suggest-duplicate", Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{{Use: "times", SuggestFor: []string{"tiems", "TIEMS"}, Runnable: true}}}}
	specs = append(specs, FixtureSpec{F: sugDup, NoDumps: true, Cases: []Case{
		cs("dup", "COB-221,DEVIATION", "tiems"),
	}})

	// --- prefix matching and case-insensitivity.
	prefix := Fixture{Name: "prefix", Config: TreeConfig{EnablePrefixMatching: true}, Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{run("aCmd"), {Use: "echo", Aliases: []string{"say"}, Runnable: true}, run("status"), run("start")}}}
	specs = append(specs, FixtureSpec{F: prefix, NoDumps: true, Cases: []Case{
		cs("prefix_a", "COB-064,COB-073", "a"),
		cs("alias_prefix", "COB-064,COB-073", "sa"),
		cs("ambiguous", "COB-064", "st"),
		cs("unique_sta_r", "COB-064", "star"),
		cs("case_sensitive_prefix", "COB-072", "ACM"),
	}})
	ci := Fixture{Name: "case-insensitive", Config: TreeConfig{EnableCaseInsensitive: true}, Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{{Use: "child", Aliases: []string{"alternative"}, Runnable: true, Commands: []Cmd{run("GrandChild")}}}}}
	specs = append(specs, FixtureSpec{F: ci, NoDumps: true, Cases: []Case{
		cs("upper", "COB-072", "CHILD"), cs("alias_mixed", "COB-072", "AlTeRnAtIvE"), cs("grand", "COB-072", "child", "grandchild"),
		cs("unicode_fold", "COB-072", "chİld"),
	}})
	cs0 := Fixture{Name: "case-sensitive", Root: ci.Root}
	specs = append(specs, FixtureSpec{F: cs0, NoDumps: true, Cases: []Case{cs("upper", "COB-072", "CHILD"), cs("grand", "COB-072", "child", "grandchild")}})

	// --- deprecated commands and flags.
	dep := Fixture{Name: "deprecated", Root: Cmd{Use: "root", Runnable: true,
		Flags: []Flag{
			{Name: "old", Type: "string", Usage: "old flag", Deprecated: "use --new"},
			{Name: "new", Type: "string", Usage: "new flag"},
			{Name: "both", Shorthand: "b", Type: "bool", Usage: "short deprecated", ShorthandDeprecated: "use --both"},
		},
		Commands: []Cmd{{Use: "olds", Short: "Old sub", Deprecated: "use news instead", Runnable: true}, withShort(run("news"), "New sub")}}}
	specs = append(specs, FixtureSpec{F: dep, Reqs: "COB-028,COB-104,COB-174", Cases: []Case{
		cs("deprecated_cmd", "COB-080", "olds", "x"),
		{Name: "deprecated_cmd_default_writers", Argv: a("olds"), DefaultWriters: true, Reqs: "COB-080,COB-203"},
		cs("deprecated_flag", "COB-106", "--old", "x"),
		cs("deprecated_shorthand", "COB-106", "-b"),
		cs("help", "COB-104", "--help"),
	}})

	// --- help topics (non-runnable leaves) and non-runnable parents.
	topics := Fixture{Name: "help-topics", Root: Cmd{Use: "root", Short: "Root",
		Commands: []Cmd{
			{Use: "topic", Short: "A help topic", Long: "Topic long text."},
			{Use: "group", Short: "Non-runnable parent", Commands: []Cmd{withShort(run("leaf"), "Leaf")}},
			withShort(run("cmd"), "Runnable"),
		}}}
	specs = append(specs, FixtureSpec{F: topics, Reqs: "COB-029,COB-176", Cases: []Case{
		cs("root_no_run", "COB-085,COB-176"),
		cs("root_args_no_run", "COB-085,COB-131", "x"),
		cs("help", "COB-176", "--help"),
		cs("topic", "COB-085", "topic"),
		cs("help_topic", "COB-173", "help", "topic"),
		cs("group", "COB-085", "group"),
		cs("group_args", "COB-085", "group", "x"),
	}})

	// --- valid args with descriptions and arg aliases.
	vargs := Fixture{Name: "valid-args", Root: Cmd{Use: "root", Runnable: true,
		ValidArgs: []string{"pod\tA pod", "service\tA service", "node"}, ArgAliases: []string{"po", "svc"},
		Args: &ArgsRule{Kind: "only_valid"}}}
	specs = append(specs, FixtureSpec{F: vargs, Reqs: "COB-003", Cases: []Case{
		cs("valid", "COB-003,COB-133", "pod"), cs("alias_invalid", "COB-133", "po"),
	}, Completes: []Case{
		cs("empty", "COB-289", ""), cs("p", "COB-289", "p"), cs("alias_only", "COB-289", "sv"), cs("second", "COB-289", "pod", ""),
		{Name: "nodesc-empty", Argv: a(""), Reqs: "COB-292"},
	}})

	// --- unicode names (COB-022/COB-037 padding).
	uni := Fixture{Name: "unicode", Root: Cmd{Use: "héllo", Short: "Greeter", Runnable: true,
		Commands: []Cmd{withShort(run("日本"), "日本語の説明"), withShort(run("ab"), "ascii"), withShort(run("ñandú"), "bird"), withShort(Cmd{Use: "über", Short: "topic"}, "topic")}}}
	specs = append(specs, FixtureSpec{F: uni, Reqs: "COB-022,COB-036", DumpReqs: "COB-037,DEVIATION", Cases: []Case{
		cs("help", "COB-022,COB-037,DEVIATION", "--help"),
	}})

	// --- empty use.
	emptyUse := Fixture{Name: "empty-use", Root: Cmd{Use: "", Runnable: true, Commands: []Cmd{withShort(run("sub"), "Sub")}}}
	specs = append(specs, FixtureSpec{F: emptyUse, Reqs: "COB-021,COB-107", Cases: []Case{
		cs("help", "COB-021,COB-107", "--help"), cs("sub_help", "COB-032", "sub", "--help"), cs("unknown", "COB-131", "x"),
	}})

	// --- error prefix and flag error func.
	ep := Fixture{Name: "errprefix", Root: Cmd{Use: "root", Runnable: true, ErrPrefix: "root error prefix:",
		Commands: []Cmd{{Use: "sub", Runnable: true, ErrPrefix: "sub error prefix:"}, run("plain")}}}
	specs = append(specs, FixtureSpec{F: ep, NoDumps: true, Cases: []Case{
		cs("root", "COB-204", "--unknown-flag"), cs("sub", "COB-204", "sub", "--unknown-flag"), cs("plain", "COB-204", "plain", "--unknown-flag"),
		cs("unknown_cmd", "COB-044,COB-204", "nope"),
	}})
	fe := Fixture{Name: "flagerror", Root: Cmd{Use: "c", Runnable: true, FlagErrorFormat: "This is expected: %w",
		Flags: []Flag{fl("help", "", "bool", "false", "help for c")}}}
	specs = append(specs, FixtureSpec{F: fe, NoDumps: true, Cases: []Case{
		cs("unknown", "COB-082", "--unknown-flag"),
		cs("short_help_undefined", "COB-112", "-h"),
		cs("long_help", "COB-112", "--help"),
	}})

	// --- silence.
	sil := Fixture{Name: "silence", Root: Cmd{Use: "root", Runnable: true, SilenceErrors: true, SilenceUsage: true,
		Commands: []Cmd{{Use: "sub", Runnable: true, RunError: "boom"}}}}
	specs = append(specs, FixtureSpec{F: sil, NoDumps: true, Cases: []Case{cs("unknown", "COB-048", "nope"), cs("run_error", "COB-047", "sub")}})
	silU := Fixture{Name: "silence-usage", Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{{Use: "sub", Runnable: true, RunError: "boom", SilenceUsage: true}, {Use: "quiet", Runnable: true, RunError: "boom", SilenceErrors: true}, {Use: "loud", Runnable: true, RunError: "boom"}}}}
	specs = append(specs, FixtureSpec{F: silU, NoDumps: true, Cases: []Case{
		cs("sub", "COB-047", "sub"), cs("quiet", "COB-047", "quiet"), cs("loud", "COB-047,COB-189", "loud"),
	}})

	// --- traverse children.
	trav := Fixture{Name: "traverse", Root: Cmd{Use: "root", Runnable: true, TraverseChildren: true,
		Flags: []Flag{fl("str", "s", "string", "", ""), fl("flag", "f", "bool", "false", "")},
		Commands: []Cmd{{Use: "child", Runnable: true, Flags: []Flag{fl("int", "i", "int", "0", "")},
			Commands: []Cmd{run("grand")}}}}}
	specs = append(specs, FixtureSpec{F: trav, NoDumps: true, Cases: []Case{
		cs("parent_flags", "COB-069,COB-070", "--str", "ok", "child", "-i", "3"),
		cs("bad_parent_flag", "COB-070", "--nope", "child"),
		cs("bad_child_flag", "COB-070", "child", "--nope"),
		cs("two_subcommands", "COB-070", "-f", "child", "grand"),
		cs("no_parent_flags", "COB-070", "child", "x"),
	}, Completes: []Case{
		cs("child_flags", "COB-281,COB-288", "--str", "x", "child", "-"),
		cs("subcommands", "COB-281,COB-289", "-s", "x", ""),
	}})

	// --- disable flag parsing.
	dfp := Fixture{Name: "disable-flag-parsing", Root: Cmd{Use: "root", Runnable: true,
		Flags:    []Flag{pfl("req", "", "string", "", "required persistent"), pfl("pv", "", "bool", "false", "")},
		Commands: []Cmd{{Use: "raw", Runnable: true, DisableFlagParsing: true}}}}
	dfp.Root.Flags[0].Required = true
	specs = append(specs, FixtureSpec{F: dfp, NoDumps: true, Cases: []Case{
		cs("raw_passthrough", "COB-087,COB-118", "raw", "-v", "-race", "-file", "foo.go"),
		cs("raw_help_passthrough", "COB-087", "raw", "--help"),
		cs("root_missing_required", "COB-150", "x"),
	}})

	// --- allowlist (FParseErrWhitelist).
	al := Fixture{Name: "allowlist", Root: Cmd{Use: "root", Runnable: true,
		Commands: []Cmd{{Use: "child", Runnable: true, AllowUnknownFlags: true}, run("sibling")}}}
	specs = append(specs, FixtureSpec{F: al, NoDumps: true, Cases: []Case{
		cs("child_unknown_ok", "COB-005,COB-006", "child", "--unknown", "x"),
		cs("sibling_unknown_err", "COB-006", "sibling", "--unknown"),
		cs("root_unknown_err", "COB-006", "--unknown"),
	}})

	// --- templates (MAY: template engine; until then TEMPLATE_UNSUPPORTED).
	tmpl := Fixture{Name: "templates", Root: Cmd{Use: "root", Runnable: true, HelpTemplate: "WORKS {{.UseLine}}\n",
		Commands: []Cmd{{Use: "u", Runnable: true, UsageTemplate: "USAGE {{.UseLine}}\n", RunError: "fail"}}}}
	specs = append(specs, FixtureSpec{F: tmpl, NoDumps: true, Cases: []Case{
		cs("help", "COB-184,COB-186", "--help"), cs("usage_on_error", "COB-184,COB-186", "u"), cs("child_help_inherits", "COB-184", "u", "--help"),
	}})

	// --- completion engine fixture.
	specs = append(specs, completionSpecs()...)
	return specs
}
