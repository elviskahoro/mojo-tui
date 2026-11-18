package main

import (
	"bytes"
	"fmt"
	"os"

	"github.com/spf13/cobra"
)

type apiResult struct {
	Call   string  `json:"call"`
	Result *string `json:"result"`
	Error  *string `json:"error"`
	Panic  *string `json:"panic"`
}

func callAPI(call string, fn func() (string, error)) (r apiResult) {
	r.Call = call
	defer func() {
		if p := recover(); p != nil {
			s := fmt.Sprint(p)
			r.Panic = &s
		}
	}()
	res, err := fn()
	if err != nil {
		s := err.Error()
		r.Error = &s
	} else {
		r.Result = &res
	}
	return r
}

func genMisc(o *outDir) {
	// Programmer errors and API error strings.
	var calls []apiResult
	calls = append(calls,
		callAPI("root.AddCommand(root)", func() (string, error) {
			c := &cobra.Command{Use: "root"}
			c.AddCommand(c)
			return "", nil
		}),
		callAPI("MarkFlagRequired(\"nope\")", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).MarkFlagRequired("nope")
		}),
		callAPI("MarkPersistentFlagRequired(\"nope\")", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).MarkPersistentFlagRequired("nope")
		}),
		callAPI("MarkFlagFilename(\"nope\", \"yaml\")", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).MarkFlagFilename("nope", "yaml")
		}),
		callAPI("MarkFlagDirname(\"nope\")", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).MarkFlagDirname("nope")
		}),
		callAPI("MarkFlagCustom(\"nope\", \"f\")", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).MarkFlagCustom("nope", "f")
		}),
		callAPI("MarkFlagsRequiredTogether(\"a\", \"nope\")", func() (string, error) {
			c := &cobra.Command{Use: "root"}
			c.Flags().String("a", "", "")
			c.MarkFlagsRequiredTogether("a", "nope")
			return "", nil
		}),
		callAPI("MarkFlagsOneRequired(\"a\", \"nope\")", func() (string, error) {
			c := &cobra.Command{Use: "root"}
			c.Flags().String("a", "", "")
			c.MarkFlagsOneRequired("a", "nope")
			return "", nil
		}),
		callAPI("MarkFlagsMutuallyExclusive(\"a\", \"nope\")", func() (string, error) {
			c := &cobra.Command{Use: "root"}
			c.Flags().String("a", "", "")
			c.MarkFlagsMutuallyExclusive("a", "nope")
			return "", nil
		}),
		callAPI("RegisterFlagCompletionFunc(\"nope\", ...)", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).RegisterFlagCompletionFunc("nope", cobra.NoFileCompletions)
		}),
		callAPI("RegisterFlagCompletionFunc(\"a\", ...) twice", func() (string, error) {
			c := &cobra.Command{Use: "root"}
			c.Flags().String("a", "", "")
			must(c.RegisterFlagCompletionFunc("a", cobra.NoFileCompletions))
			return "", c.RegisterFlagCompletionFunc("a", cobra.NoFileCompletions)
		}),
		callAPI("GenFishCompletionFile(\"nonexistent-dir/x\", true)", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).GenFishCompletionFile("nonexistent-dir/x", true)
		}),
		callAPI("CompletionWithDesc(\"a\", \"b c\")", func() (string, error) {
			return cobra.CompletionWithDesc("a", "b c"), nil
		}),
		callAPI("AppendActiveHelp([\"a\"], \"msg\")", func() (string, error) {
			return fmt.Sprintf("%q", cobra.AppendActiveHelp([]cobra.Completion{"a"}, "msg")), nil
		}),
		callAPI("MarkZshCompPositionalArgumentFile(1, \"*.txt\")", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).MarkZshCompPositionalArgumentFile(1, "*.txt")
		}),
		callAPI("MarkZshCompPositionalArgumentWords(1, \"a\")", func() (string, error) {
			return "", (&cobra.Command{Use: "root"}).MarkZshCompPositionalArgumentWords(1, "a")
		}),
	)
	// Help flag shorthand already taken (COB-108, inferred).
	calls = append(calls, callAPI("root with flag host/-h executed with --help", func() (string, error) {
		c := &cobra.Command{Use: "root", Run: func(*cobra.Command, []string) {}}
		c.Flags().StringP("host", "h", "", "host")
		var b bytes.Buffer
		c.SetOut(&b)
		c.SetErr(&b)
		c.SetArgs([]string{"--help"})
		err := c.Execute()
		return b.String(), err
	}))
	o.json("misc/api_errors.json", calls, "COB-020,COB-108,COB-151,COB-152,COB-206,COB-296,COB-297,COB-320,COB-346,COB-349,COB-370,COB-414",
		"programmer errors (Go panics) and API error strings; each entry has result, error or panic")

	// Template helper functions (MAY, COB-185).
	var tf []apiResult
	for _, c := range []struct {
		call string
		fn   func() (string, error)
	}{
		{"Gt(2, 1)", func() (string, error) { return fmt.Sprint(cobra.Gt(2, 1)), nil }},
		{"Gt(\"10\", \"9\")", func() (string, error) { return fmt.Sprint(cobra.Gt("10", "9")), nil }},
		{"Gt(\"x\", \"-1\")", func() (string, error) { return fmt.Sprint(cobra.Gt("x", "-1")), nil }},
		{"Gt([a b], [c])", func() (string, error) { return fmt.Sprint(cobra.Gt([]string{"a", "b"}, []string{"c"})), nil }},
		{"Eq(1, 1)", func() (string, error) { return fmt.Sprint(cobra.Eq(1, 1)), nil }},
		{"Eq(\"a\", \"a\")", func() (string, error) { return fmt.Sprint(cobra.Eq("a", "a")), nil }},
		{"Eq([a], [a])", func() (string, error) { return fmt.Sprint(cobra.Eq([]string{"a"}, []string{"a"})), nil }},
	} {
		tf = append(tf, callAPI(c.call, c.fn))
	}
	o.json("misc/template_funcs.json", tf, "COB-185", "cobra.Gt / cobra.Eq results (template FuncMap)")

	// Print redirection (COB-202) and UsageString redirection (COB-172).
	{
		c := &cobra.Command{Use: "root"}
		var out, errb bytes.Buffer
		c.SetOut(&out)
		c.SetErr(&errb)
		c.Print("Print")
		c.Println("Print", "line")
		c.Printf("%s", "Print")
		c.PrintErr("PrintErr")
		c.PrintErrln("PrintErr", "line")
		c.PrintErrf("%s", "PrintErr")
		o.json("misc/print_redirection.json", map[string]string{"out": out.String(), "err": errb.String()}, "COB-202",
			"Print, Println(\"Print\",\"line\"), Printf, PrintErr, PrintErrln(\"PrintErr\",\"line\"), PrintErrf with SetOut/SetErr")
	}
	{
		c := &cobra.Command{Use: "root", Run: func(*cobra.Command, []string) {}}
		c.SetUsageFunc(func(c *cobra.Command) error {
			c.Print("[stdout1]")
			c.PrintErr("[stderr2]")
			c.Print("[stdout3]")
			return nil
		})
		o.write("misc/usage_string_redirected.golden", []byte(c.UsageString()), "COB-172", "UsageString() with a usage func printing [stdout1][stderr2][stdout3]")
	}
	// DebugFlags (SHOULD) for the nested fixture's child.
	for _, sp := range fixtures() {
		if sp.F.Name != "nested" {
			continue
		}
		root := sp.F.Build()
		var b bytes.Buffer
		root.SetOut(&b)
		child := findByPath(root, []string{"parent", "child"})
		child.DebugFlags()
		o.write("misc/debug_flags_nested_parent_child.golden", b.Bytes(), "COB-039", "DebugFlags() on 'root parent child' of fixture nested (fresh tree)")
		resetConfig()
	}
	// Active-help env config per root name (COB-321/COB-322).
	type envRow struct {
		Root    string `json:"root"`
		EnvVar  string `json:"env_var"`
		Matched bool   `json:"active_help_config_is_0_when_env_var_is_0"`
	}
	var rows []envRow
	for _, r := range []struct{ root, env string }{
		{"prog", "PROG_ACTIVE_HELP"}, {"foo.bar", "FOO_BAR_ACTIVE_HELP"}, {"quux-BAZ", "QUUX_BAZ_ACTIVE_HELP"},
		{"prog:colon", "PROG_COLON_ACTIVE_HELP"}, {"héllo", "H_LLO_ACTIVE_HELP"}, {"a b", "A_ACTIVE_HELP"},
	} {
		c := &cobra.Command{Use: r.root}
		must(os.Setenv(r.env, "0"))
		rows = append(rows, envRow{r.root, r.env, cobra.GetActiveHelpConfig(c) == "0"})
		must(os.Unsetenv(r.env))
	}
	o.json("misc/active_help_env_names.json", rows, "COB-321,COB-322", "GetActiveHelpConfig: which <ROOT>_ACTIVE_HELP variable name is read for each root name (Use)")
}
