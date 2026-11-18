package main

import (
	"bytes"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"

	"github.com/spf13/pflag"
)

// Process goldens for ExitOnError / PanicOnError and the global CommandLine
// set (§5.3, FLG-131, FLG-134, FLG-135, FLG-260). The generator re-executes
// itself with PFLAG_GOLDEN_CHILD set and records stdout, stderr and the exit
// status. For panics only stderr up to the "panic: ..." line is kept (the
// goroutine trace has addresses and paths); the port aborts instead (FLG-135).

func childFlags(fs *pflag.FlagSet) {
	fs.BoolP("verbose", "v", false, "verbose output")
	fs.String("name", "world", "who to greet")
	fs.Int("n", 1, "repeat `count`")
}

func runChild(mode string, args []string) {
	switch mode {
	case "exit", "panic":
		eh := pflag.ExitOnError
		if mode == "panic" {
			eh = pflag.PanicOnError
		}
		fs := pflag.NewFlagSet("prog", eh)
		childFlags(fs)
		_ = fs.Parse(args)
		os.Stdout.WriteString("parsed ok; args=" + strings.Join(fs.Args(), ",") + "\n")
	case "exit_custom_usage":
		fs := pflag.NewFlagSet("prog", pflag.ExitOnError)
		childFlags(fs)
		fs.Usage = func() { os.Stderr.WriteString("custom usage\n") }
		_ = fs.Parse(args)
		os.Stdout.WriteString("parsed ok\n")
	case "global":
		os.Args = append([]string{"prog"}, args...)
		childFlags(pflag.CommandLine)
		pflag.Parse()
		os.Stdout.WriteString("parsed ok; args=" + strings.Join(pflag.Args(), ",") + "\n")
	default:
		os.Stderr.WriteString("bad child mode\n")
		os.Exit(3)
	}
}

func genExit(e *emitter) {
	self, err := os.Executable()
	if err != nil {
		panic(err)
	}
	type run struct {
		mode string
		args []string
		reqs []string
		desc string
	}
	runs := []run{
		{"exit", []string{"--help"}, []string{"FLG-134", "FLG-095"}, "ExitOnError --help: usage on stderr, exit 0"},
		{"exit", []string{"-h"}, []string{"FLG-134", "FLG-108"}, "ExitOnError -h: usage on stderr, exit 0"},
		{"exit", []string{"--nope"}, []string{"FLG-134", "FLG-132"}, "ExitOnError --nope: usage then 'unknown flag: --nope', exit 2"},
		{"exit", []string{"--n", "x"}, []string{"FLG-134", "FLG-142"}, "ExitOnError invalid value: usage then message, exit 2"},
		{"exit", []string{"--name"}, []string{"FLG-134", "FLG-094"}, "ExitOnError missing value, exit 2"},
		{"exit", []string{"-v", "a", "--", "b"}, []string{"FLG-134"}, "ExitOnError success"},
		{"exit_custom_usage", []string{"--nope"}, []string{"FLG-131", "FLG-132"}, "custom Usage callback replaces the default printer"},
		{"exit_custom_usage", []string{"--help"}, []string{"FLG-131"}, "custom Usage on --help"},
		{"panic", []string{"--nope"}, []string{"FLG-135", "FLG-132"}, "PanicOnError: usage, then panic with the message (port: abort)"},
		{"panic", []string{"--help"}, []string{"FLG-135"}, "PanicOnError --help panics with pflag: help requested"},
		{"global", []string{"--nope"}, []string{"FLG-260", "FLG-131"}, "global CommandLine: Usage of <argv0>: then error, exit 2"},
		{"global", []string{"--help"}, []string{"FLG-260", "FLG-131"}, "global CommandLine --help, exit 0"},
		{"global", []string{"--name=x", "rest"}, []string{"FLG-260"}, "global CommandLine success"},
	}
	for _, r := range runs {
		cmd := exec.Command(self, r.args...)
		cmd.Env = []string{"PFLAG_GOLDEN_CHILD=" + r.mode, "GOTRACEBACK=none", "TMPDIR=" + os.TempDir()}
		if runtime.GOOS == "windows" {
			cmd.Env = append(cmd.Env, "SYSTEMROOT="+os.Getenv("SYSTEMROOT"))
		}
		var so, se bytes.Buffer
		cmd.Stdout, cmd.Stderr = &so, &se
		code := 0
		if err := cmd.Run(); err != nil {
			var ee *exec.ExitError
			if !errors.As(err, &ee) {
				panic(err)
			}
			code = ee.ExitCode()
		}
		stderr := se.String()
		if i := strings.Index(stderr, "panic: "); i >= 0 {
			end := strings.Index(stderr[i:], "\n")
			if end < 0 {
				end = len(stderr) - i
			}
			stderr = stderr[:i+end+1]
		}
		name := r.mode + "_" + strings.NewReplacer("-", "", "=", "_", " ", "_").Replace(strings.Join(r.args, "_"))
		e.json(filepath.Join("process", name+".json"), map[string]any{
			"mode": r.mode, "argv": r.args, "exit_code": code, "stdout": so.String(), "stderr": stderr,
			"set": "NewFlagSet(prog, <mode>) or the global CommandLine with argv0=prog; flags: BoolP verbose/v false 'verbose output', String name world 'who to greet', Int n 1 'repeat `count`'",
		}, r.reqs, r.desc)
	}
}
