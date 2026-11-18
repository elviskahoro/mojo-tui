package main

func comp(kind string, directive int, values ...string) *Completion {
	return &Completion{Kind: kind, Values: values, Directive: directive}
}

func cc(name, reqs string, argv ...string) Case { return Case{Name: name, Argv: argv, Reqs: reqs} }

func completionSpecs() []FixtureSpec {
	var specs []FixtureSpec

	root := Cmd{Use: "prog", Short: "Program", Runnable: true,
		Flags: []Flag{
			{Name: "pflag", Shorthand: "p", Type: "string", Usage: "persistent flag", Persistent: true, Completion: comp("prefix", 4, "red\tthe colour red", "green", "blue")},
			{Name: "pbool", Type: "bool", Usage: "persistent bool", Persistent: true},
			{Name: "rlocal", Type: "string", Usage: "root local"},
		},
		Commands: []Cmd{
			{Use: "first", Short: "First command", Aliases: []string{"one"}, Runnable: true,
				ValidArgs: []string{"alpha\tA desc", "beta\tB desc", "gamma"}, ArgAliases: []string{"delta"}},
			{Use: "second", Short: "Second command", Runnable: true,
				ValidArgsFunction: comp("prefix", 4, "apple\tfruit", "banana", "_activeHelp_ pick a fruit"),
				Flags: []Flag{
					{Name: "file", Shorthand: "f", Type: "string", Usage: "input file", FilenameExts: []string{"yaml", "json"}},
					{Name: "anyfile", Type: "string", Usage: "any file", FilenameAny: true},
					{Name: "dir", Type: "string", Usage: "a directory", Dirname: true},
					{Name: "mode", Shorthand: "m", Type: "string", Usage: "the mode", Completion: comp("prefix", 36, "fast\tquick mode", "slow\tslow mode", "_activeHelp_ choose a mode")},
					{Name: "count", Type: "int", Usage: "how many", Required: true},
					{Name: "verbose", Shorthand: "v", Type: "bool", Usage: "verbose"},
					{Name: "level", Shorthand: "l", Type: "count", Usage: "level"},
					{Name: "tags", Type: "stringSlice", Usage: "tags"},
					{Name: "opt", Shorthand: "o", Type: "string", NoOptDefVal: "yes", Usage: "optional value", Completion: comp("fixed", 4, "yes", "no")},
					{Name: "secret", Type: "string", Usage: "hidden", Hidden: true},
					{Name: "old", Type: "string", Usage: "deprecated", Deprecated: "do not use"},
				}},
			{Use: "echo", Short: "Echo args", Runnable: true, ValidArgsFunction: comp("echo", 0),
				Flags: []Flag{{Name: "str", Shorthand: "s", Type: "string", Usage: "a string"}, {Name: "bool", Shorthand: "b", Type: "bool", Usage: "a bool"}}},
			{Use: "hidden", Short: "Hidden", Hidden: true, Runnable: true},
			{Use: "deprecated", Short: "Deprecated", Deprecated: "no", Runnable: true},
			{Use: "nested", Short: "Nested parent", Commands: []Cmd{withShort(run("leaf1"), "Leaf one"), withShort(run("leaf2"), "Leaf two")}},
			{Use: "noparse", Short: "No flag parsing", Runnable: true, DisableFlagParsing: true, ValidArgsFunction: comp("echo", 0)},
			{Use: "fgroups", Short: "Flag groups", Runnable: true,
				Flags:      []Flag{fl("ra", "", "string", "", "ra"), fl("rb", "", "string", "", "rb"), fl("oa", "", "string", "", "oa"), fl("ob", "", "string", "", "ob"), fl("xa", "", "string", "", "xa"), fl("xb", "", "string", "", "xb")},
				FlagGroups: []FlagGroup{{"required_together", []string{"ra", "rb"}}, {"one_required", []string{"oa", "ob"}}, {"mutually_exclusive", []string{"xa", "xb"}}}},
			{Use: "multi", Short: "Shorthand clusters", Runnable: true,
				Flags: []Flag{fl("aaa", "a", "bool", "false", "a"), fl("sss", "s", "bool", "false", "s"), {Name: "ddd", Shorthand: "d", Type: "string", Usage: "d", Completion: comp("fixed", 4, "d1", "d2")}}},
			{Use: "positional", Short: "No subcommands after args", Runnable: true, Commands: []Cmd{withShort(run("inner"), "Inner")},
				Flags: []Flag{fl("loc", "", "bool", "false", "local")}},
		},
	}
	// directive children: each returns one candidate with a fixed directive.
	for _, d := range []int{0, 1, 2, 4, 8, 16, 32, 6, 63, 64} {
		root.Commands = append(root.Commands, Cmd{Use: "d" + itoa(d), Short: "directive " + itoa(d), Runnable: true, ValidArgsFunction: comp("fixed", d, "x\tdesc x")})
	}
	f := Fixture{Name: "complete", Root: root}
	R := "COB-280,COB-281,COB-292"
	completes := []Case{
		cc("empty", R+",COB-289,COB-294", ""),
		cc("f", "COB-289", "f"),
		cc("s", "COB-289", "s"),
		cc("x_no_match", "COB-289", "x"),
		cc("first_empty", "COB-289", "first", ""),
		cc("first_a", "COB-289", "first", "a"),
		cc("first_second_arg", "COB-289", "first", "alpha", ""),
		cc("first_arg_alias", "COB-289", "first", "d"),
		cc("alias_one", "COB-064,COB-289", "one", ""),
		cc("second_empty", "COB-291,COB-320", "second", ""),
		cc("second_a", "COB-291", "second", "a"),
		cc("second_dash", "COB-288,COB-290", "second", "-"),
		cc("second_dashdash", "COB-288,COB-290", "second", "--"),
		cc("second_dash_count_set", "COB-288", "second", "--count", "1", "-"),
		cc("second_dashdash_count_set", "COB-288", "second", "--count", "1", "--"),
		cc("second_flag_prefix_ta", "COB-288", "second", "--count", "1", "--ta"),
		cc("second_tags_repeat", "COB-288", "second", "--count", "1", "--tags", "a", "--t"),
		cc("second_mode_value", "COB-283,COB-291", "second", "--mode", ""),
		cc("second_mode_value_f", "COB-283,COB-291", "second", "--mode", "f"),
		cc("second_mode_equals", "COB-283", "second", "--mode=f"),
		cc("second_mode_short", "COB-283", "second", "-m", ""),
		cc("second_mode_short_equals", "COB-283", "second", "-m=s"),
		cc("second_cluster_mode", "COB-283", "second", "-vm", ""),
		cc("second_cluster_mode_equals", "COB-283", "second", "-vlm=f"),
		cc("second_file", "COB-287", "second", "--file", ""),
		cc("second_anyfile", "COB-287", "second", "--anyfile", ""),
		cc("second_dir", "COB-287", "second", "--dir", ""),
		cc("second_opt_noopt", "COB-283", "second", "--opt", ""),
		cc("second_opt_equals", "COB-283", "second", "--opt="),
		cc("second_short_opt_noopt", "COB-283,D12", "second", "-o", ""),
		cc("second_verbose_then_arg", "COB-283", "second", "-v", ""),
		cc("second_unknown_flag", "COB-283", "second", "--nope", ""),
		cc("second_unknown_flag_equals", "COB-283", "second", "--nope="),
		cc("second_help_set", "COB-285", "second", "--help", ""),
		cc("second_after_dashdash", "COB-284", "second", "--", "--m"),
		cc("second_after_dashdash_value", "COB-284", "second", "--", "--mode", ""),
		cc("echo_args", "COB-286,COB-291", "echo", "a", "b", ""),
		cc("echo_with_flags", "COB-286", "echo", "-s", "x", "-b", "a", "pre"),
		cc("echo_flag_value_no_fn", "COB-283,COB-291", "echo", "-s", ""),
		cc("echo_persistent_value", "COB-283,COB-291", "echo", "--pflag", "g"),
		cc("echo_persistent_short_value", "COB-283", "echo", "-p", ""),
		cc("echo_flags_names", "COB-288", "echo", "-"),
		cc("echo_bad_flag_parse", "COB-284", "echo", "--str"),
		cc("root_flag_value", "COB-283", "--pflag", ""),
		cc("root_flag_names", "COB-288", "-"),
		cc("root_flag_names_dd", "COB-288", "--"),
		cc("root_local_flag_then_empty", "COB-289,COB-295", "--rlocal", "x", ""),
		cc("root_persistent_flag_then_empty", "COB-289", "--pbool", ""),
		cc("unknown_cmd", "COB-281", "nope", ""),
		cc("hidden_still_completes_args", "COB-294", "hidden", ""),
		cc("help_empty", "COB-250", "help", ""),
		cc("help_n", "COB-250", "help", "n"),
		cc("help_nested", "COB-250", "help", "nested", ""),
		cc("help_help", "COB-250", "help", "help", ""),
		cc("help_unknown", "COB-250", "help", "nope", ""),
		cc("completion_empty", "COB-262", "completion", ""),
		cc("completion_bash_empty", "COB-263", "completion", "bash", ""),
		cc("completion_bash_dash", "COB-264", "completion", "bash", "-"),
		cc("nested_empty", "COB-289", "nested", ""),
		cc("nested_leaf", "COB-289", "nested", "leaf1", ""),
		cc("noparse_flags", "COB-283,COB-286", "noparse", "--x", "y", ""),
		cc("noparse_dash", "COB-288", "noparse", "-"),
		cc("fgroups_names", "COB-158,COB-298", "fgroups", "-"),
		cc("fgroups_required_together", "COB-158", "fgroups", "--ra", "x", "-"),
		cc("fgroups_one_required_set", "COB-158", "fgroups", "--oa", "x", "-"),
		cc("fgroups_exclusive", "COB-158", "fgroups", "--xa", "x", "--"),
		cc("multi_cluster_value", "COB-298", "multi", "-asd", ""),
		cc("multi_cluster_equals", "COB-298", "multi", "-asd="),
		cc("multi_names", "COB-298", "multi", "-"),
		cc("positional_after_arg", "COB-295", "positional", "x", ""),
		cc("positional_after_local_flag", "COB-295", "positional", "--loc", ""),
		cc("positional_sub", "COB-289", "positional", ""),
		{Name: "nodesc-empty", Argv: a(""), Reqs: "COB-280,COB-292"},
		{Name: "nodesc-second_dash", Argv: a("second", "-"), Reqs: "COB-292"},
		{Name: "nodesc-first_empty", Argv: a("first", ""), Reqs: "COB-292"},
		{Name: "env_cobra_active_help_0", Argv: a("second", ""), Env: map[string]string{"COBRA_ACTIVE_HELP": "0"}, Reqs: "COB-321,COB-292"},
		{Name: "env_prog_active_help_0", Argv: a("second", ""), Env: map[string]string{"PROG_ACTIVE_HELP": "0"}, Reqs: "COB-321,COB-322"},
		{Name: "env_prog_active_help_1_cobra_0", Argv: a("second", ""), Env: map[string]string{"PROG_ACTIVE_HELP": "1", "COBRA_ACTIVE_HELP": "0"}, Reqs: "COB-321"},
		{Name: "env_prog_descriptions_false", Argv: a("first", ""), Env: map[string]string{"PROG_COMPLETION_DESCRIPTIONS": "false"}, Reqs: "COB-292,COB-322"},
		{Name: "env_cobra_descriptions_0", Argv: a("first", ""), Env: map[string]string{"COBRA_COMPLETION_DESCRIPTIONS": "0"}, Reqs: "COB-292,COB-322"},
		{Name: "env_prog_descriptions_true_cobra_false", Argv: a("first", ""), Env: map[string]string{"PROG_COMPLETION_DESCRIPTIONS": "true", "COBRA_COMPLETION_DESCRIPTIONS": "false"}, Reqs: "COB-322"},
		{Name: "env_descriptions_invalid", Argv: a("first", ""), Env: map[string]string{"PROG_COMPLETION_DESCRIPTIONS": "nah"}, Reqs: "COB-292"},
	}
	for _, d := range []int{0, 1, 2, 4, 8, 16, 32, 6, 63, 64} {
		completes = append(completes, cc("directive_"+itoa(d), "COB-292", "d"+itoa(d), ""))
	}
	cases := []Case{
		cc("completion_bash", "COB-263,COB-265,COB-340", "completion", "bash"),
		cc("completion_bash_nodesc", "COB-264,COB-265,COB-340", "completion", "bash", "--no-descriptions"),
		cc("completion_zsh", "COB-265,COB-345", "completion", "zsh"),
		cc("completion_zsh_nodesc", "COB-265,COB-345", "completion", "zsh", "--no-descriptions"),
		cc("completion_fish", "COB-265,COB-347", "completion", "fish"),
		cc("completion_fish_nodesc", "COB-265,COB-347", "completion", "fish", "--no-descriptions"),
		cc("completion_powershell", "COB-265,COB-348", "completion", "powershell"),
		cc("completion_powershell_nodesc", "COB-265,COB-348", "completion", "powershell", "--no-descriptions"),
		cc("complete_requires_arg", "COB-280", "__complete"),
		cc("help", "COB-174", "--help"),
	}
	specs = append(specs, FixtureSpec{F: f, Reqs: "COB-174,COB-175", Cases: cases, Completes: completes})

	// completion options.
	opts := Fixture{Name: "complete-options", Root: Cmd{Use: "prog", Runnable: true,
		CompletionOptions: &CompletionOptions{DisableDescriptions: true, DefaultShellCompDirective: ptr(4)},
		Commands: []Cmd{withShort(run("sub"), "Sub cmd"),
			{Use: "own", Short: "Own directive", Runnable: true, CompletionOptions: &CompletionOptions{DefaultShellCompDirective: ptr(2)}},
			{Use: "fn", Short: "Has fn", Runnable: true, ValidArgsFunction: comp("fixed", 8, "yaml")}}}}
	specs = append(specs, FixtureSpec{F: opts, Reqs: "COB-264", Cases: []Case{
		cc("completion_bash_help", "COB-264", "completion", "bash", "--help"),
		cc("completion_bash", "COB-265", "completion", "bash"),
	}, Completes: []Case{
		cc("empty", "COB-289,COB-292", ""),
		cc("sub_default_directive", "COB-289", "sub", ""),
		cc("own_directive", "COB-289", "own", ""),
		cc("fn_directive", "COB-289,COB-291", "fn", ""),
	}})
	noDesc := Fixture{Name: "complete-no-desc-flag", Root: Cmd{Use: "prog", Runnable: true,
		CompletionOptions: &CompletionOptions{DisableNoDescFlag: true}, Commands: []Cmd{run("sub")}}}
	specs = append(specs, FixtureSpec{F: noDesc, Reqs: "COB-264", NoDumps: true, Cases: []Case{
		cc("completion_bash_help", "COB-264", "completion", "bash", "--help"),
		cc("completion_bash_nodesc_unknown", "COB-264", "completion", "bash", "--no-descriptions"),
	}})
	hiddenComp := Fixture{Name: "complete-hidden-cmd", Root: Cmd{Use: "prog", Runnable: true,
		CompletionOptions: &CompletionOptions{HiddenDefaultCmd: true}, Commands: []Cmd{withShort(run("sub"), "Sub")}}}
	specs = append(specs, FixtureSpec{F: hiddenComp, Reqs: "COB-262,COB-267", Cases: []Case{cc("help", "COB-267", "--help")},
		Completes: []Case{cc("empty", "COB-267,COB-294", "")}})
	disComp := Fixture{Name: "complete-disabled-cmd", Root: Cmd{Use: "prog", Runnable: true,
		CompletionOptions: &CompletionOptions{DisableDefaultCmd: true}, Commands: []Cmd{withShort(run("sub"), "Sub")}}}
	specs = append(specs, FixtureSpec{F: disComp, Reqs: "COB-260,COB-267", Cases: []Case{cc("help", "COB-267", "--help"), cc("completion_unknown", "COB-260", "completion")},
		Completes: []Case{cc("empty", "COB-260", "")}})
	userComp := Fixture{Name: "complete-user-cmd", Root: Cmd{Use: "prog", Runnable: true,
		Commands: []Cmd{{Use: "gen", Aliases: []string{"completion"}, Short: "User completion", Runnable: true}}}}
	specs = append(specs, FixtureSpec{F: userComp, Reqs: "COB-260", Cases: []Case{cc("help", "COB-260", "--help"), cc("completion_alias", "COB-260", "completion")}})
	lone := Fixture{Name: "complete-lone-root", Root: Cmd{Use: "prog", Runnable: true, ValidArgsFunction: comp("echo", 4)}}
	specs = append(specs, FixtureSpec{F: lone, NoDumps: true, Completes: []Case{
		cc("args", "COB-281", "a", ""), cc("empty", "COB-281", ""),
	}})
	return specs
}

func itoa(n int) string {
	if n == 0 {
		return "0"
	}
	s := ""
	neg := n < 0
	if neg {
		n = -n
	}
	for n > 0 {
		s = string(rune('0'+n%10)) + s
		n /= 10
	}
	if neg {
		s = "-" + s
	}
	return s
}
