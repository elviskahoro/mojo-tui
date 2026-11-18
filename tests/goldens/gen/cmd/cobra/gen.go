package main

import (
	"bytes"
	"fmt"
	"strings"

	"github.com/spf13/cobra"
)

func joinReqs(parts ...string) string {
	seen := map[string]bool{}
	var out []string
	for _, p := range parts {
		for _, r := range strings.Split(p, ",") {
			r = strings.TrimSpace(r)
			if r == "" || r == "-" || seen[r] {
				continue
			}
			seen[r] = true
			out = append(out, r)
		}
	}
	if len(out) == 0 {
		return "-"
	}
	return strings.Join(out, ",")
}

func argvDesc(argv []string) string {
	q := make([]string, len(argv))
	for i, s := range argv {
		q[i] = fmt.Sprintf("%q", s)
	}
	return "[" + strings.Join(q, " ") + "]"
}

func genFixtures(o *outDir) {
	for _, sp := range fixtures() {
		f := sp.F
		name := f.Name
		o.json("fixtures/"+name+".json", f, "COB-001", "fixture tree "+name+" (declarative; see cmd/cobra/fixture.go for run/hook/completion semantics)")

		for _, c := range sp.Cases {
			res := runCase(&f, c)
			desc := "ExecuteC argv=" + argvDesc(c.Argv)
			if c.Desc != "" {
				desc += "; " + c.Desc
			}
			if len(c.Env) > 0 {
				desc += fmt.Sprintf("; env=%v", c.Env)
			}
			o.json("exec/"+name+"/"+c.Name+".json", res, joinReqs(c.Reqs), desc+"; "+execDoc)
		}

		for i, fc := range sp.Finds {
			r := runFind(&f, fc.Method, fc.Argv)
			o.json(fmt.Sprintf("find/%s/%s_%02d.json", name, fc.Method, i+1), r, joinReqs(fc.Reqs),
				fmt.Sprintf("root.%s(%s) on a fresh tree (no help/completion commands added)", strings.Title(fc.Method), argvDesc(fc.Argv)))
		}

		for _, c := range sp.Completes {
			cmd := "__complete"
			cname := c.Name
			if strings.HasPrefix(c.Name, "nodesc-") {
				cmd = "__completeNoDesc"
			}
			full := append([]string{cmd}, c.Argv...)
			res := runCase(&f, Case{Argv: full, Env: c.Env})
			desc := "ExecuteC argv=" + argvDesc(full)
			if len(c.Env) > 0 {
				desc += fmt.Sprintf("; env=%v", c.Env)
			}
			o.json("complete/"+name+"/"+cname+".json", res, joinReqs("COB-280,COB-292", c.Reqs),
				desc+"; candidates and :<directive> in out, 'Completion ended with directive' in err, [Debug]/[Error] lines in process_stderr")
		}

		if sp.NoDumps {
			continue
		}
		root := f.Build()
		var cmds []*cobra.Command
		walk(root, func(c *cobra.Command) { cmds = append(cmds, c) })
		for _, c := range cmds {
			s := cmdSlug(c)
			// DumpReqs (e.g. the COB-037 padding DEVIATION) only concern
			// commands whose help lists subcommands.
			dumpReqs := sp.Reqs
			if c.HasAvailableSubCommands() {
				dumpReqs = joinReqs(sp.Reqs, sp.DumpReqs)
			}
			// UsageString on a never-executed tree.
			fresh := f.Build()
			target := findByPath(fresh, pathWords(c))
			var u string
			func() {
				defer func() {
					if p := recover(); p != nil {
						u = fmt.Sprintf("PANIC: %v", p)
					}
				}()
				u = target.UsageString()
			}()
			o.write("usage/"+name+"/"+s+".golden", []byte(u), joinReqs(dumpReqs, "COB-172,COB-174"),
				"UsageString() of '"+c.CommandPath()+"' on a fresh, never-executed tree (no help command/flag added yet)")
			// --help through ExecuteC.
			argv := append(pathWords(c), "--help")
			res := runCase(&f, Case{Argv: argv})
			data := res.Out
			if res.Error != nil || res.Err != "" {
				data += "\n--- err ---\n" + res.Err
				if res.Error != nil {
					data += "\n--- error ---\n" + *res.Error + "\n"
				}
			}
			o.write("help/"+name+"/"+s+".golden", []byte(data), joinReqs(dumpReqs, "COB-170,COB-173,COB-187"),
				"stdout of ExecuteC argv="+argvDesc(argv))
		}
		resetConfig()
	}
}

func findByPath(root *cobra.Command, words []string) *cobra.Command {
	c := root
	for _, w := range words {
		var next *cobra.Command
		for _, ch := range c.Commands() {
			if ch.Name() == w {
				next = ch
				break
			}
		}
		if next == nil {
			panic("no command " + w)
		}
		c = next
	}
	return c
}

// ---- completion scripts ----

func genScripts(o *outDir) {
	type gen struct {
		file, reqs, desc string
		fn               func(*cobra.Command, *bytes.Buffer) error
	}
	gens := []gen{
		{"bash-v2", "COB-340,COB-341", "GenBashCompletionV2(w, true)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenBashCompletionV2(b, true) }},
		{"bash-v2-nodesc", "COB-340,COB-341", "GenBashCompletionV2(w, false)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenBashCompletionV2(b, false) }},
		{"bash-v1", "COB-342,COB-343,COB-344", "GenBashCompletion(w) (legacy v1)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenBashCompletion(b) }},
		{"zsh", "COB-345", "GenZshCompletion(w)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenZshCompletion(b) }},
		{"zsh-nodesc", "COB-345", "GenZshCompletionNoDesc(w)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenZshCompletionNoDesc(b) }},
		{"fish", "COB-347", "GenFishCompletion(w, true)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenFishCompletion(b, true) }},
		{"fish-nodesc", "COB-347", "GenFishCompletion(w, false)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenFishCompletion(b, false) }},
		{"powershell", "COB-348", "GenPowerShellCompletion(w) (no descriptions)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenPowerShellCompletion(b) }},
		{"powershell-desc", "COB-348", "GenPowerShellCompletionWithDesc(w)", func(c *cobra.Command, b *bytes.Buffer) error { return c.GenPowerShellCompletionWithDesc(b) }},
	}
	for _, name := range []string{"prog", "prog-dash", "prog:colon", "prog.dot", "a-very-long-program-name-over-36-chars"} {
		f := Fixture{Name: "script-" + slug(name), Root: Cmd{Use: name, Short: "Program", Runnable: true,
			Commands: []Cmd{withShort(run("sub"), "Sub command")}}}
		o.json("fixtures/"+f.Name+".json", f, "COB-001", "fixture tree for completion scripts, root name "+name)
		for _, g := range gens {
			root := f.Build()
			var b bytes.Buffer
			must(g.fn(root, &b))
			o.write("scripts/"+g.file+"/"+slug(name)+".golden", b.Bytes(), joinReqs(g.reqs, "COB-349,COB-350"),
				g.desc+" for root name "+fmt.Sprintf("%q", name)+" (fixture "+f.Name+")")
		}
		resetConfig()
	}
	// bash v1 depends on the tree: dump it for richer fixtures.
	for _, f := range []Fixture{completeFixture(), bashV1Fixture(), bashV1Traverse()} {
		root := f.Build()
		var b bytes.Buffer
		must(root.GenBashCompletion(&b))
		o.write("scripts/bash-v1/tree-"+f.Name+".golden", b.Bytes(), "COB-342,COB-343,COB-344,COB-370",
			"GenBashCompletion(w) for fixture "+f.Name)
		resetConfig()
	}
}

func completeFixture() Fixture {
	for _, sp := range completionSpecs() {
		if sp.F.Name == "complete" {
			return sp.F
		}
	}
	panic("no complete fixture")
}

func bashV1Fixture() Fixture {
	return Fixture{Name: "bashv1", Root: Cmd{Use: "root", Short: "Root", Runnable: true, Aliases: []string{"r"},
		BashCompletionFunction: "__root_custom_func() {\n\tCOMPREPLY=( \"hello\" )\n}",
		Flags: []Flag{
			pfl("introot", "i", "int", "-1", "help message for flag introot"),
			{Name: "custom", Type: "string", Usage: "custom bash func", Custom: "__root_custom_func"},
			{Name: "filename", Type: "string", Usage: "Enter a filename", FilenameExts: []string{"json", "yaml", "yml"}},
			{Name: "theme", Type: "string", Usage: "theme to use (located in /themes/THEMENAME/)", Dirname: true},
			{Name: "hiddenflag", Type: "string", Usage: "hidden", Hidden: true},
			{Name: "deprecatedflag", Type: "string", Usage: "dep", Deprecated: "no"},
			{Name: "boolflag", Shorthand: "b", Type: "bool", Usage: "a bool"},
			{Name: "req", Type: "string", Usage: "required", Required: true},
			{Name: "comp", Type: "string", Usage: "with go completion", Completion: comp("fixed", 4, "a", "b")},
		},
		Commands: []Cmd{
			{Use: "echo [string to echo]", Aliases: []string{"say", "ab"}, Short: "Echo anything", Runnable: true,
				ValidArgs: []string{"zulu", "alpha\tfirst", "mike"}, ArgAliases: []string{"z", "a"},
				Flags:    []Flag{pfl("strone", "s", "string", "one", "help message for flag strone"), fl("intone", "", "int", "0", "")},
				Commands: []Cmd{{Use: "times", Short: "times", Runnable: true, ValidArgsFunction: comp("fixed", 4, "x")}}},
			{Use: "print", Short: "print", Runnable: true, Args: &ArgsRule{Kind: "no_args"}},
			{Use: "hidden", Hidden: true, Runnable: true},
			{Use: "deprecated", Deprecated: "no", Runnable: true},
			{Use: "topic", Short: "Help topic"},
		}}}
}

func bashV1Traverse() Fixture {
	f := Fixture{Name: "bashv1-traverse", Root: Cmd{Use: "root", Runnable: true, TraverseChildren: true,
		Flags:    []Flag{fl("bool-flag", "b", "bool", "false", "bool flag"), fl("string-flag", "s", "string", "", "string flag")},
		Commands: []Cmd{run("sub")}}}
	return f
}
