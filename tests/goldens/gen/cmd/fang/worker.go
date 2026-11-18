package main

import (
	"bytes"
	"context"
	"fmt"
	"os"
	"regexp"
	"strings"

	"charm.land/fang/v2"
	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/colorprofile"
	"github.com/spf13/cobra"
)

// profileEnv is the environment (besides __FANG_TEST_WIDTH) that makes
// colorprofile.Detect(<in-memory buffer>, env) return the wanted profile.
var profileEnv = map[string]struct {
	env  []string
	want colorprofile.Profile
}{
	"notty":     {nil, colorprofile.NoTTY},
	"ascii":     {[]string{"TTY_FORCE=1", "TERM=xterm-256color", "NO_COLOR=1"}, colorprofile.ASCII},
	"ansi":      {[]string{"CLICOLOR_FORCE=1", "TERM=xterm"}, colorprofile.ANSI},
	"ansi256":   {[]string{"CLICOLOR_FORCE=1", "TERM=xterm-256color"}, colorprofile.ANSI256},
	"truecolor": {[]string{"CLICOLOR_FORCE=1", "TERM=xterm-256color", "COLORTERM=truecolor"}, colorprofile.TrueColor},
}

// schemeOpts returns the fang options selecting a colour scheme. "default"
// adds nothing: is_dark is then false because stdout is not a terminal.
func schemeOpts(name string) []fang.Option {
	switch name {
	case "default":
		return nil
	case "default-dark":
		return []fang.Option{fang.WithColorSchemeFunc(func(lipgloss.LightDarkFunc) fang.ColorScheme {
			return fang.DefaultColorScheme(lipgloss.LightDark(true))
		})}
	case "ansi-light":
		return []fang.Option{fang.WithColorSchemeFunc(fang.AnsiColorScheme)}
	case "ansi-dark":
		return []fang.Option{fang.WithColorSchemeFunc(func(lipgloss.LightDarkFunc) fang.ColorScheme {
			return fang.AnsiColorScheme(lipgloss.LightDark(true))
		})}
	case "theme-deprecated-dark":
		//nolint:staticcheck // the deprecated API is part of the spec (CLI-107).
		return []fang.Option{fang.WithTheme(fang.DefaultTheme(true))}
	}
	panic("unknown scheme " + name)
}

// config is one (profile, scheme) pair rendered for a set of scenarios.
type config struct {
	name    string
	profile string
	scheme  string
	cases   func(sc scenario) bool
	full    bool // also render runs marked extended
}

type worker struct {
	name  string
	width string // raw __FANG_TEST_WIDTH value; "" = unset
	g     *goldenWriter
}

func runWorker(name, out string) {
	realStdout := os.Stdout
	w := &worker{name: name, width: os.Getenv("__FANG_TEST_WIDTH"), g: &goldenWriter{root: out}}

	all := func(scenario) bool { return true }
	colorFull := func(sc scenario) bool { return sc.color >= 1 }
	colorSmall := func(sc scenario) bool { return sc.color >= 2 }

	var configs []config
	switch name {
	case "w45":
		configs = []config{
			{"plain", "notty", "default", all, true},
			{"truecolor-default-light", "truecolor", "default", colorFull, false},
		}
	case "w80":
		configs = []config{
			{"plain", "notty", "default", all, true},
			{"truecolor-default-light", "truecolor", "default", colorFull, false},
			{"truecolor-default-dark", "truecolor", "default-dark", colorFull, false},
			{"truecolor-ansi-light", "truecolor", "ansi-light", colorSmall, false},
			{"truecolor-ansi-dark", "truecolor", "ansi-dark", colorSmall, false},
			{"truecolor-theme-deprecated-dark", "truecolor", "theme-deprecated-dark", colorSmall, false},
			{"ansi256-default-dark", "ansi256", "default-dark", colorSmall, false},
			{"ansi-default-light", "ansi", "default", colorSmall, false},
			{"ansi-ansi-dark", "ansi", "ansi-dark", colorSmall, false},
			{"ascii-default-light", "ascii", "default", colorSmall, false},
		}
	case "w30":
		configs = []config{
			{"plain", "notty", "default", func(sc scenario) bool { return sc.narrow }, false},
			{"truecolor-default-dark", "truecolor", "default-dark", func(sc scenario) bool { return sc.narrow && sc.color >= 2 }, false},
		}
	case "wdefault":
		configs = []config{{"plain", "notty", "default", func(sc scenario) bool { return sc.narrow }, false}}
	case "w0":
		configs = []config{{"plain", "notty", "default", func(sc scenario) bool { return sc.name == "simple" || sc.name == "with_examples" }, false}}
	default:
		panic("unknown worker " + name)
	}

	scs := scenarios()
	for _, cfg := range configs {
		for _, sc := range scs {
			if !cfg.cases(sc) {
				continue
			}
			w.runScenario(cfg, sc)
		}
	}

	if name == "w45" {
		w.versionGoldens()
		w.manGoldens()
		w.completionGoldens()
		w.completeGoldens()
		w.usageErrorGoldens()
	}

	for _, r := range w.g.rows {
		fmt.Fprintln(realStdout, r)
	}
}

func (w *worker) widthDesc() string {
	if w.width == "" {
		return "__FANG_TEST_WIDTH unset, stdout not a TTY (W=120)"
	}
	return "__FANG_TEST_WIDTH=" + w.width
}

// setEnv replaces the whole process environment.
func (w *worker) setEnv(profile string) {
	os.Clearenv()
	if w.width != "" {
		_ = os.Setenv("__FANG_TEST_WIDTH", w.width)
	}
	pe, ok := profileEnv[profile]
	if !ok {
		panic("unknown profile " + profile)
	}
	for _, kv := range pe.env {
		k, v, _ := strings.Cut(kv, "=")
		_ = os.Setenv(k, v)
	}
	if got := colorprofile.Detect(&bytes.Buffer{}, os.Environ()); got != pe.want {
		panic(fmt.Sprintf("profile %s: detected %v, want %v", profile, got, pe.want))
	}
}

type result struct {
	stdout, stderr   []byte // the command's SetOut/SetErr buffers
	procOut, procErr []byte // the real process os.Stdout/os.Stderr
	err              error
	panicked         any
}

// execute runs fang.Execute in-process with injected args and writers. The
// process-level stdout/stderr are swapped for temp files so that output fang
// or cobra writes there directly (the `man` page, completion debug lines) is
// captured too.
func (w *worker) execute(profile string, root *cobra.Command, args []string, opts ...fang.Option) (res result) {
	w.setEnv(profile)
	var stdout, stderr bytes.Buffer
	root.SetOut(&stdout)
	root.SetErr(&stderr)
	if args == nil {
		args = []string{} // nil would make cobra fall back to os.Args
	}
	root.SetArgs(args)

	po, err := os.CreateTemp("", "fang-gen-stdout-*")
	if err != nil {
		panic(err)
	}
	pe, err := os.CreateTemp("", "fang-gen-stderr-*")
	if err != nil {
		panic(err)
	}
	origOut, origErr := os.Stdout, os.Stderr
	os.Stdout, os.Stderr = po, pe
	defer func() {
		os.Stdout, os.Stderr = origOut, origErr
		res.panicked = recover()
		res.stdout, res.stderr = stdout.Bytes(), stderr.Bytes()
		_ = po.Close()
		_ = pe.Close()
		res.procOut, _ = os.ReadFile(po.Name())
		res.procErr, _ = os.ReadFile(pe.Name())
		_ = os.Remove(po.Name())
		_ = os.Remove(pe.Name())
	}()
	res.err = fang.Execute(context.Background(), root, opts...)
	return res
}

func outcome(args []string, res result) string {
	s := fmt.Sprintf("args=%q; ", args)
	switch {
	case res.panicked != nil:
		s += fmt.Sprintf("PANIC %v", res.panicked)
	case res.err != nil:
		s += fmt.Sprintf("returns error %q", res.err.Error())
	default:
		s += "returns nil"
	}
	return s
}

// record writes the primary golden (stdout on success, stderr on error, as
// upstream does) and side files for any other non-empty stream.
func (w *worker) record(base string, args []string, res result, ids, desc string) {
	desc = desc + "; " + outcome(args, res)
	primary, other, otherName := res.stdout, res.stderr, "stderr"
	what := "command stdout"
	switch {
	case res.panicked != nil:
		what = "command stdout written before the panic"
	case res.err != nil:
		primary, other, otherName = res.stderr, res.stdout, "stdout"
		what = "command stderr"
	}
	w.g.write(base+".golden", primary, ids, what+"; "+desc)
	if len(other) > 0 {
		w.g.write(base+"."+otherName+".golden", other, ids, "command "+otherName+"; "+desc)
	}
	if len(res.procOut) > 0 {
		w.g.write(base+".proc-stdout.golden", res.procOut, ids, "process os.Stdout; "+desc)
	}
	if len(res.procErr) > 0 {
		w.g.write(base+".proc-stderr.golden", res.procErr, ids, "process os.Stderr; "+desc)
	}
	if res.panicked != nil {
		w.g.write(base+".panic.golden", []byte(fmt.Sprint(res.panicked)+"\n"), ids,
			"upstream panics in this scenario; "+desc)
	}
}

func (w *worker) runScenario(cfg config, sc scenario) {
	var shared *cobra.Command
	if sc.shared {
		shared = sc.mk()
	}
	for _, r := range sc.runs {
		if r.extended && !cfg.full {
			continue
		}
		root := shared
		if root == nil {
			root = sc.mk()
		}
		opts := append(append([]fang.Option{}, sc.opts...), schemeOpts(cfg.scheme)...)
		if r.opts != nil {
			opts = append(append([]fang.Option{}, r.opts...), schemeOpts(cfg.scheme)...)
		}
		res := w.execute(cfg.profile, root, r.args, opts...)
		base := w.name + "/" + cfg.name + "/" + sc.name + "/" + r.name
		if sc.flat {
			base = w.name + "/" + cfg.name + "/" + sc.name
		}
		ids := joinIDs(sc.ids, r.ids)
		if cfg.scheme == "default" || cfg.scheme == "default-dark" || cfg.scheme == "theme-deprecated-dark" {
			if cfg.profile != "notty" && cfg.profile != "ascii" {
				ids = joinIDs(ids, "D8")
			}
		}
		desc := fmt.Sprintf("%s; profile=%s scheme=%s; tree %s: %s", w.widthDesc(), cfg.profile, cfg.scheme, sc.name, sc.desc)
		if r.desc != "" {
			desc += "; " + r.desc
		}
		if strings.Contains(ids, "D8") {
			desc += "; colours are upstream charmtone defaults, the port's default theme is Monokai (README D8)"
		}
		w.record(base, r.args, res, ids, desc)
	}
}

func joinIDs(a, b string) string {
	var parts []string
	seen := map[string]bool{}
	for _, s := range []string{a, b} {
		for _, p := range strings.Split(s, ",") {
			p = strings.TrimSpace(p)
			if p == "" || p == "-" || seen[p] {
				continue
			}
			seen[p] = true
			parts = append(parts, p)
		}
	}
	return strings.Join(parts, ",")
}

var thLine = regexp.MustCompile(`(?m)^(\.TH [^\n]*?)"\d{4}-\d{2}-\d{2}"`)

// fixManDate replaces the build date mango stamps into the .TH line with
// time.Now(); it is the only non-deterministic byte range in the page.
func fixManDate(b []byte) []byte {
	return thLine.ReplaceAll(b, []byte(`${1}"1970-01-01"`))
}
