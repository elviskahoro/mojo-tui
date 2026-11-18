package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"image/color"
	"unicode"

	"charm.land/fang/v2"
	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/x/ansi"
	"github.com/spf13/cobra"
	"golang.org/x/text/cases"
	"golang.org/x/text/language"
)

func mustJSON(v any) []byte {
	var b bytes.Buffer
	enc := json.NewEncoder(&b)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	if err := enc.Encode(v); err != nil {
		panic(err)
	}
	return b.Bytes()
}

// ---- version (CLI-020..CLI-028) ----

func (w *worker) versionGoldens() {
	sha40 := "0123456789abcdef0123456789abcdef01234567"
	cases := []struct {
		name, ids, desc string
		args            []string
		opts            []fang.Option
	}{
		{"explicit", "CLI-021", "WithVersion(v1.2.3)", []string{"--version"}, []fang.Option{fang.WithVersion("v1.2.3")}},
		{"explicit-short-flag", "CLI-020,CLI-021", "WithVersion(v1.2.3), -v", []string{"-v"}, []fang.Option{fang.WithVersion("v1.2.3")}},
		{"commit-6", "CLI-023", "WithVersion(v1.2.3) WithCommit(aaabbb): too short, ignored", []string{"--version"}, []fang.Option{fang.WithVersion("v1.2.3"), fang.WithCommit("aaabbb")}},
		{"commit-7", "CLI-023", "WithCommit with exactly 7 chars", []string{"--version"}, []fang.Option{fang.WithVersion("v1.2.3"), fang.WithCommit("abcdef1")}},
		{"commit-40", "CLI-023,CLI-024", "WithCommit with a 40-char SHA", []string{"--version"}, []fang.Option{fang.WithVersion("v1.2.3"), fang.WithCommit(sha40)}},
		{"no-version", "CLI-022,CLI-025", "no WithVersion; generator binary is built by `go run` so build info has no Main.Sum", []string{"--version"}, nil},
		{"no-version-commit", "CLI-024", "no WithVersion but WithCommit: suffix still applies", []string{"--version"}, []fang.Option{fang.WithCommit(sha40)}},
		{"without-version-short", "CLI-026", "WithoutVersion, -v", []string{"-v"}, []fang.Option{fang.WithoutVersion()}},
		{"without-version-help", "CLI-026", "WithoutVersion, --help has no version row", []string{"--help"}, []fang.Option{fang.WithoutVersion()}},
	}
	for _, c := range cases {
		root := &cobra.Command{Use: "simple"}
		res := w.execute("notty", root, c.args, c.opts...)
		w.record("version/"+c.name, c.args, res, c.ids, w.widthDesc()+"; profile=notty; "+c.desc)
	}
}

// ---- man pages (CLI-040..CLI-047) ----

func (w *worker) manGoldens() {
	trees := []struct {
		name string
		mk   func() *cobra.Command
		opts []fang.Option
	}{
		{"simple", func() *cobra.Command { return &cobra.Command{Use: "simple"} }, nil},
		{"complete", func() *cobra.Command { return &cobra.Command{Use: "simple", Short: "Short help", Long: "Long help"} }, nil},
		{"with_flags", upstreamWithFlags, nil},
		{"with_subcommands", upstreamWithSubcommands, nil},
		{"with_examples", upstreamWithExamples, nil},
		{"with_command_groups", upstreamWithGroups, nil},
		{"with_multiline_flag_descriptions", upstreamMultiline, nil},
		{"without_completions", func() *cobra.Command { return &cobra.Command{Use: "simple", Short: "no completions"} }, []fang.Option{fang.WithoutCompletions()}},
		{"app", appTree, []fang.Option{fang.WithVersion("v2.3.4")}},
	}
	ids := "CLI-041,CLI-045,CLI-046,D13"
	for _, t := range trees {
		args := []string{"man"}
		res := w.execute("notty", t.mk(), args, t.opts...)
		if res.err != nil || res.panicked != nil || len(res.stdout) > 0 || len(res.stderr) > 0 || len(res.procErr) > 0 {
			panic(fmt.Sprintf("man %s: unexpected result %s", t.name, outcome(args, res)))
		}
		w.g.write("man/"+t.name+".golden", fixManDate(res.procOut), ids,
			"roff page written by `man` to the process stdout (not the command writer); tree "+t.name+
				"; the .TH date (time.Now() upstream) is replaced with 1970-01-01; "+outcome(args, res))
	}
	args := []string{"man", "extra"}
	res := w.execute("notty", &cobra.Command{Use: "simple"}, args)
	w.record("man/extra-arg-error", args, res, "CLI-040,CLI-044", w.widthDesc()+"; man takes no positional args")
}

// ---- completion scripts (CLI-060..CLI-065) ----

func (w *worker) completionGoldens() {
	roots := []struct {
		name string
		mk   func() *cobra.Command
	}{
		{"simple", func() *cobra.Command { return &cobra.Command{Use: "simple"} }},
		{"app", appTree},
		{"my-app", func() *cobra.Command { c := appTree(); c.Use = "my-app"; return c }},
	}
	for _, r := range roots {
		for _, shell := range []string{"bash", "zsh", "fish", "powershell"} {
			args := []string{"completion", shell}
			res := w.execute("notty", r.mk(), args)
			w.record("completion/"+r.name+"/"+shell, args, res, "CLI-062,CLI-064",
				"completion script from cobra's default completion command under fang, root "+r.name)
			if r.name == "app" {
				args = []string{"completion", shell, "--no-descriptions"}
				res = w.execute("notty", r.mk(), args)
				w.record("completion/"+r.name+"/"+shell+"-no-descriptions", args, res, "CLI-062,CLI-064,CLI-065",
					"completion script without descriptions, root "+r.name)
			}
		}
	}
}

func (w *worker) completeGoldens() {
	cases := []struct {
		name string
		args []string
	}{
		{"empty", []string{"__complete", ""}},
		{"prefix-s", []string{"__complete", "s"}},
		{"nodesc-empty", []string{"__completeNoDesc", ""}},
		{"serve-empty", []string{"__complete", "serve", ""}},
		{"serve-dash", []string{"__complete", "serve", "-"}},
		{"serve-dashdash", []string{"__complete", "serve", "--"}},
		{"serve-dashdash-t", []string{"__complete", "serve", "--t"}},
		{"alias-run-dashdash", []string{"__complete", "run", "--"}},
		{"root-dash", []string{"__complete", "-"}},
		{"flag-value", []string{"__complete", "--config", ""}},
		{"flag-value-shorthand", []string{"__complete", "-c", ""}},
		{"pick-validargs", []string{"__complete", "pick", ""}},
		{"pick-validargs-prefix", []string{"__complete", "pick", "r"}},
		{"pick-after-one", []string{"__complete", "pick", "red", ""}},
		{"db-empty", []string{"__complete", "db", ""}},
		{"help-empty", []string{"__complete", "help", ""}},
		{"help-db", []string{"__complete", "help", "db", ""}},
		{"completion-empty", []string{"__complete", "completion", ""}},
		{"login-dashdash", []string{"__complete", "login", "--"}},
		{"login-dash", []string{"__complete", "login", "-"}},
		{"hidden-secret", []string{"__complete", "sec"}},
		{"after-flags", []string{"__complete", "-V", "serve", "8080", ""}},
		{"after-dashdash", []string{"__complete", "serve", "--", ""}},
	}
	for _, c := range cases {
		res := w.execute("notty", appTree(), c.args, fang.WithVersion("v2.3.4"))
		w.record("complete/"+c.name, c.args, res, "CLI-063,CLI-235",
			"cobra __complete protocol through fang on the app tree; candidates then :<directive>")
	}
}

// ---- usage error detection (CLI-193, CLI-194) ----

func (w *worker) usageErrorGoldens() {
	msgs := []string{
		"flag needs an argument: --x",
		"unknown flag: --x",
		"unknown shorthand flag: 'x' in -x",
		"unknown command \"x\" for \"u\"",
		"unknown commandx",
		"invalid argument \"x\" for \"--n\" flag: strconv.ParseInt: parsing \"x\": invalid syntax",
		"invalid argument",
		"Unknown flag: --x",
		" unknown flag: --x",
		"error: unknown flag: --x",
		"required flag(s) \"a\" not set",
		"accepts 1 arg(s), received 0",
		"if any flags in the group [a b] are set none of the others can be; [a b] were all set",
		"something else",
	}
	type entry struct {
		Message      string `json:"message"`
		IsUsageError bool   `json:"is_usage_error"`
	}
	var out []entry
	for _, m := range msgs {
		msg := m
		root := &cobra.Command{Use: "u", RunE: func(*cobra.Command, []string) error { return errors.New(msg) }}
		res := w.execute("notty", root, nil)
		if res.err == nil || res.err.Error() != msg {
			panic("usage error probe did not return the error: " + msg)
		}
		out = append(out, entry{msg, bytes.Contains(res.stderr, []byte("for usage."))})
	}
	w.g.write("unit/is_usage_error.json", mustJSON(out), "CLI-193,CLI-194",
		"whether the default error handler prints the Try --help hint, observed via a RunE returning each message")
}

// ---- unit tables computed in the parent process ----

func writeUnitGoldens(g *goldenWriter) {
	inputs := []string{
		// fang theme_test.go cases
		"hello world", "  hello world", "hello\nworld", "hello\tworld", "", "   ", "hello",
		"Hello world", "error: something happened", "Error: something happened",
		"error:\ndetails here\nmore info", "Error:\ndetails here\nmore info",
		"\t\n  hello\tworld", "1234 world", "a cat", "été chaud", "- item", "ABC", "ABC def",
		"你好 世界", "你好\n世界",
		// additional cases
		"pretty-print the output", "don't stop", "o'neil and co", "iPhone app", "ÉTÉ CHAUD",
		"x-ray-VISION now", "123abc def", "'quoted' word", "(paren) word", "αβγ δ", "ΣΊΣΥΦΟΣ x",
		"ǆemal x", "ﬁle name", "straße x", " nbsp lead", "　全角 space", "日本 x",
		"été decomposed", "unknown flag: --nope-nope-nope.", "a.b.c d", "snake_case_word x",
	}
	type entry struct {
		Input  string `json:"input"`
		Output string `json:"output"`
	}
	var out []entry
	for _, in := range inputs {
		out = append(out, entry{in, titleFirstWord(in)})
	}
	g.write("unit/title_first_word.json", mustJSON(out), "CLI-120,CLI-121,CLI-122,CLI-123,CLI-124,CLI-125",
		"title_first_word table: fang's unexported titleFirstWord (theme.go#L202-L222) copied verbatim, run with golang.org/x/text cases.Title(AmericanEnglish)")

	type scheme struct {
		Name   string           `json:"name"`
		IsDark bool             `json:"is_dark"`
		Slots  []map[string]any `json:"slots"`
	}
	var schemes []scheme
	for _, fn := range []struct {
		name string
		f    func(lipgloss.LightDarkFunc) fang.ColorScheme
	}{{"default", fang.DefaultColorScheme}, {"ansi", fang.AnsiColorScheme}} {
		for _, dark := range []bool{false, true} {
			cs := fn.f(lipgloss.LightDark(dark))
			slots := []struct {
				n string
				c color.Color
			}{
				{"base", cs.Base}, {"title", cs.Title}, {"description", cs.Description}, {"codeblock", cs.Codeblock},
				{"program", cs.Program}, {"dimmed_argument", cs.DimmedArgument}, {"comment", cs.Comment},
				{"flag", cs.Flag}, {"flag_default", cs.FlagDefault}, {"command", cs.Command},
				{"quoted_string", cs.QuotedString}, {"argument", cs.Argument}, {"help", cs.Help}, {"dash", cs.Dash},
				{"error_header_fg", cs.ErrorHeader[0]}, {"error_header_bg", cs.ErrorHeader[1]}, {"error_details", cs.ErrorDetails},
			}
			s := scheme{Name: fn.name, IsDark: dark}
			for _, sl := range slots {
				s.Slots = append(s.Slots, map[string]any{"slot": sl.n, "color": colorString(sl.c)})
			}
			schemes = append(schemes, s)
		}
	}
	g.write("unit/color_schemes.json", mustJSON(schemes), "CLI-100,CLI-102,CLI-103,CLI-104,CLI-107,D8",
		"DefaultColorScheme and AnsiColorScheme slot values for light and dark; null = unset (no colour); "+
			"ansi16:N = basic ANSI colour; default values are upstream charmtone, the port's default is Monokai (README D8)")
}

func colorString(c color.Color) any {
	switch v := c.(type) {
	case nil:
		return nil
	case lipgloss.NoColor:
		return nil
	case ansi.BasicColor:
		return fmt.Sprintf("ansi16:%d", int(v))
	case ansi.IndexedColor:
		return fmt.Sprintf("ansi256:%d", int(v))
	}
	r, g, b, _ := c.RGBA()
	return fmt.Sprintf("#%02x%02x%02x", r>>8, g>>8, b>>8)
}

// titleFirstWord is fang's unexported theme.go titleFirstWord, verbatim.
func titleFirstWord(s string) string {
	runes := []rune(s)
	start := 0
	for start < len(runes) && unicode.IsSpace(runes[start]) {
		start++
	}
	if start >= len(runes) {
		return s
	}
	end := start
	for end < len(runes) && !unicode.IsSpace(runes[end]) {
		end++
	}
	firstWord := cases.Title(language.AmericanEnglish).String(string(runes[start:end]))
	return string(runes[:start]) + firstWord + string(runes[end:])
}
