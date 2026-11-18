package main

import (
	"bytes"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"

	"github.com/spf13/cobra"
	"github.com/spf13/cobra/doc"
)

func docFixture() Fixture {
	return Fixture{Name: "doctree", Root: Cmd{Use: "root", Short: "Root short description", Long: "Root long description", Runnable: true,
		Flags: []Flag{pfl("rootflag", "r", "string", "two", ""), pfl("strtwo", "t", "string", "two", "help message for parent flag strtwo")},
		Commands: []Cmd{
			{Use: "print [string to print]", Short: "Print anything to the screen", Long: "an absolutely utterly useless command for testing.",
				Flags: []Flag{pfl("strthree", "s", "string", "three", "help message for flag strthree"), fl("intthree", "i", "int", "345", "help message for flag intthree"), fl("boolthree", "b", "bool", "true", "help message for flag boolthree")}},
			{Use: "echo [string to echo]", Aliases: []string{"say"}, Short: "Echo anything to the screen", Long: "an utterly useless command for testing",
				Example: "Just run cobra-test echo",
				Flags: []Flag{pfl("strone", "s", "string", "one", "help message for flag strone"), pfl("persistentbool", "p", "bool", "false", "help message for flag persistentbool"),
					fl("intone", "i", "int", "123", "help message for flag intone"), fl("boolone", "b", "bool", "true", "help message for flag boolone")},
				Commands: []Cmd{
					{Use: "times [# times] [string to echo]", SuggestFor: []string{"counts"}, Short: "Echo anything to the screen more times", Long: "a slightly useless command for testing.", Runnable: true,
						Flags: []Flag{pfl("strtwo", "t", "string", "2", "help message for child flag strtwo"), fl("inttwo", "j", "int", "234", "help message for flag inttwo"), fl("booltwo", "c", "bool", "false", "help message for flag booltwo")}},
					{Use: "echosub [string to print]", Short: "second sub command for echo", Long: "an absolutely utterly useless command for testing gendocs!.", Runnable: true},
					{Use: "deprecated [can't do anything here]", Short: "A command which is deprecated", Long: "an absolutely utterly useless command for testing deprecation!.", Deprecated: "Please use echo instead"},
				}},
			{Use: "dummy [action]", Short: "Performs a dummy action"},
			{Use: "rich", Short: "Rich formatting <tags> & *stars* `ticks`", Runnable: true,
				Long:    "First paragraph with **bold**, _under_, a \\backslash and a - dash.\n\nSecond paragraph:\n  indented line\n- bullet one\n- bullet two\n.dot at line start\n'quote at line start",
				Example: "  rich --mode=fast file.txt\n  rich -l 3 # comment",
				Flags: []Flag{
					{Name: "mode", Shorthand: "m", Type: "string", Default: "auto", Usage: "the `mode` to use"},
					{Name: "color", Type: "string", Default: "auto", NoOptDefVal: "always", Usage: "colour mode"},
					{Name: "level", Shorthand: "l", Type: "count", Usage: "verbosity level"},
					{Name: "tags", Type: "stringSlice", Default: "a,b", Usage: "tags to apply"},
					{Name: "sd", Shorthand: "x", Type: "bool", Usage: "shorthand deprecated", ShorthandDeprecated: "use --sd"},
					{Name: "hid", Type: "string", Usage: "hidden flag", Hidden: true},
					{Name: "long-usage", Type: "string", Usage: "a very long usage string that goes on and on and on to exceed sixty bytes for yaml"},
				}},
			{Use: "secret", Short: "Hidden command", Hidden: true, Runnable: true, Commands: []Cmd{withShort(run("inner"), "Inner of hidden")}},
		}}}
}

// docDateReplacer replaces the current date that md/rest footers embed via
// time.Now() with the fixed 1-Jan-1970 (they ignore SOURCE_DATE_EPOCH).
func docDateFix(s string, before, after time.Time) string {
	for _, t := range []time.Time{before, after} {
		s = strings.ReplaceAll(s, " on "+t.Format("2-Jan-2006"), " on 1-Jan-1970")
	}
	return s
}

func genDocs(o *outDir) {
	f := docFixture()
	o.json("fixtures/"+f.Name+".json", f, "COB-001", "fixture tree for doc generators (mirrors cobra doc/cmd_test.go plus rich/hidden commands)")
	root := f.Build()
	var paths [][]string
	walk(root, func(c *cobra.Command) { paths = append(paths, pathWords(c)) })
	resetConfig()

	const dateNote = "; footer date fixed to 1-Jan-1970 (generator rewrites time.Now(); port should take the date from SOURCE_DATE_EPOCH=0)"
	type kind struct {
		dir, ext, reqs string
		fn             func(*cobra.Command, *bytes.Buffer) error
	}
	kinds := []kind{
		{"markdown", "md", "COB-390,COB-391", func(c *cobra.Command, b *bytes.Buffer) error { return doc.GenMarkdown(c, b) }},
		{"rest", "rst", "COB-390,COB-392", func(c *cobra.Command, b *bytes.Buffer) error { return doc.GenReST(c, b) }},
		{"man", "1", "COB-390,COB-393", func(c *cobra.Command, b *bytes.Buffer) error {
			d := fixedDate
			return doc.GenMan(c, &doc.GenManHeader{Section: "1", Date: &d}, b)
		}},
		{"yaml", "yaml", "COB-390,COB-394", func(c *cobra.Command, b *bytes.Buffer) error { return doc.GenYaml(c, b) }},
		{"markdown-custom-link", "md", "COB-391", func(c *cobra.Command, b *bytes.Buffer) error {
			return doc.GenMarkdownCustom(c, b, func(s string) string { return "/docs/" + strings.TrimSuffix(s, ".md") + "/" })
		}},
		{"rest-custom-link", "rst", "COB-392", func(c *cobra.Command, b *bytes.Buffer) error {
			return doc.GenReSTCustom(c, b, func(name, ref string) string { return fmt.Sprintf(":ref:`%s <%s>`", name, ref) })
		}},
	}
	for _, k := range kinds {
		for _, tag := range []bool{true, false} {
			for _, p := range paths {
				fr := f.Build()
				fr.DisableAutoGenTag = !tag
				c := findByPath(fr, p)
				var b bytes.Buffer
				before := time.Now()
				must(k.fn(c, &b))
				s := docDateFix(b.String(), before, time.Now())
				sub := "tag"
				if !tag {
					sub = "notag"
				}
				name := "root"
				if len(p) > 0 {
					name = "root_" + strings.Join(p, "_")
				}
				desc := fmt.Sprintf("doc %s for '%s', root DisableAutoGenTag=%v", k.dir, strings.Join(append([]string{"root"}, p...), " "), !tag)
				if tag && k.dir != "man" && k.dir != "yaml" {
					desc += dateNote
				}
				if k.dir == "man" {
					desc += "; GenManHeader{Section:\"1\", Date: 1970-01-01T00:00:00Z}"
				}
				o.write(fmt.Sprintf("docs/%s/%s/%s.%s", k.dir, sub, name, k.ext), []byte(s), joinReqs(k.reqs, "COB-395"), desc)
				resetConfig()
			}
		}
	}

	// Man header variants on the root.
	manVariants := []struct {
		name, reqs, desc string
		env              map[string]string
		header           *doc.GenManHeader
	}{
		{"epoch0", "COB-393", "GenMan(root, &GenManHeader{}) with SOURCE_DATE_EPOCH=0 (no Date)", map[string]string{"SOURCE_DATE_EPOCH": "0"}, &doc.GenManHeader{}},
		{"epoch_1700000000", "COB-393", "GenMan(root, &GenManHeader{Title:\"MINE\", Section:\"3\", Source:\"Src\", Manual:\"Man\"}) with SOURCE_DATE_EPOCH=1700000000", map[string]string{"SOURCE_DATE_EPOCH": "1700000000"}, &doc.GenManHeader{Title: "MINE", Section: "3", Source: "Src", Manual: "Man"}},
		{"epoch_invalid", "COB-393", "GenMan with SOURCE_DATE_EPOCH=abc: error text", map[string]string{"SOURCE_DATE_EPOCH": "abc"}, &doc.GenManHeader{}},
	}
	for _, v := range manVariants {
		withEnv(v.env, func() {
			fr := f.Build()
			var b bytes.Buffer
			err := doc.GenMan(fr, v.header, &b)
			out := b.String()
			if err != nil {
				out = "ERROR: " + err.Error() + "\n"
			}
			o.write("docs/man-header/"+v.name+".1", []byte(out), v.reqs, v.desc)
			resetConfig()
		})
	}

	// Tree variants: one file per command.
	trees := []struct {
		dir  string
		reqs string
		fn   func(*cobra.Command, string) error
	}{
		{"markdown-tree", "COB-390,COB-391", doc.GenMarkdownTree},
		{"rest-tree", "COB-390,COB-392", doc.GenReSTTree},
		{"yaml-tree", "COB-390,COB-394", doc.GenYamlTree},
		{"man-tree", "COB-390,COB-393", func(c *cobra.Command, dir string) error {
			d := fixedDate
			return doc.GenManTree(c, &doc.GenManHeader{Section: "1", Date: &d}, dir)
		}},
		{"man-tree-opts", "COB-390,COB-393", func(c *cobra.Command, dir string) error {
			d := fixedDate
			return doc.GenManTreeFromOpts(c, doc.GenManTreeOptions{Header: &doc.GenManHeader{Section: "8", Date: &d}, Path: dir, CommandSeparator: "_"})
		}},
		{"markdown-tree-custom", "COB-391", func(c *cobra.Command, dir string) error {
			return doc.GenMarkdownTreeCustom(c, dir, func(fn string) string { return "---\ntitle: " + filepath.Base(fn) + "\n---\n" }, func(s string) string { return "/" + s })
		}},
	}
	for _, t := range trees {
		dir, err := os.MkdirTemp("", "cobradoc")
		must(err)
		fr := f.Build()
		fr.DisableAutoGenTag = true
		must(t.fn(fr, dir))
		resetConfig()
		entries, err := os.ReadDir(dir)
		must(err)
		var names []string
		for _, e := range entries {
			names = append(names, e.Name())
		}
		sort.Strings(names)
		for _, n := range names {
			data, err := os.ReadFile(filepath.Join(dir, n))
			must(err)
			// markdown-tree-custom prepender sees the full path; it uses only the base name.
			o.write("docs/"+t.dir+"/"+n, data, joinReqs(t.reqs, "COB-395"), "file "+n+" written by doc."+t.dir+" with root DisableAutoGenTag=true")
		}
		must(os.RemoveAll(dir))
	}
}
