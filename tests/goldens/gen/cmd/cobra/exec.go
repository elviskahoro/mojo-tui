package main

import (
	"bytes"
	"fmt"
	"sort"
	"strings"

	"github.com/spf13/cobra"
	"github.com/spf13/pflag"
)

// Case is one argument vector executed against a fresh tree.
type Case struct {
	Name string
	Argv []string
	Env  map[string]string
	// DefaultWriters: no SetOut/SetErr; output goes to the process streams.
	DefaultWriters bool
	// Repeat: execute the same tree this many times (fang's pattern); 0 = once.
	Repeat int
	Reqs   string
	Desc   string
}

type changedFlag struct {
	Name  string `json:"name"`
	Type  string `json:"type"`
	Value string `json:"value"`
}

type runResult struct {
	Out           string        `json:"out"`
	Err           string        `json:"err"`
	ProcessStdout string        `json:"process_stdout"`
	ProcessStderr string        `json:"process_stderr"`
	Error         *string       `json:"error"`
	Panic         *string       `json:"panic,omitempty"`
	CommandPath   *string       `json:"command_path"`
	ChangedFlags  []changedFlag `json:"changed_flags"`
}

type caseResult struct {
	Fixture string            `json:"fixture"`
	Argv    []string          `json:"argv"`
	Env     map[string]string `json:"env,omitempty"`
	Writers string            `json:"writers"`
	runResult
	Runs []runResult `json:"runs,omitempty"`
}

func changedFlags(c *cobra.Command) []changedFlag {
	res := []changedFlag{}
	if c == nil {
		return res
	}
	c.Flags().VisitAll(func(f *pflag.Flag) {
		if f.Changed {
			res = append(res, changedFlag{f.Name, f.Value.Type(), f.Value.String()})
		}
	})
	return res
}

func execOnce(root *cobra.Command, argv []string, defaultWriters bool) (r runResult) {
	var outBuf, errBuf bytes.Buffer
	if !defaultWriters {
		root.SetOut(&outBuf)
		root.SetErr(&errBuf)
	}
	args := append([]string{}, argv...)
	root.SetArgs(args)
	var cmd *cobra.Command
	var err error
	r.ProcessStdout, r.ProcessStderr = capture(func() {
		defer func() {
			if p := recover(); p != nil {
				s := fmt.Sprint(p)
				r.Panic = &s
			}
		}()
		cmd, err = root.ExecuteC()
	})
	r.Out, r.Err = outBuf.String(), errBuf.String()
	if err != nil {
		s := err.Error()
		r.Error = &s
	}
	if cmd != nil {
		p := cmd.CommandPath()
		r.CommandPath = &p
	}
	r.ChangedFlags = changedFlags(cmd)
	return r
}

func runCase(f *Fixture, c Case) caseResult {
	res := caseResult{Fixture: f.Name, Argv: c.Argv, Env: c.Env, Writers: "set"}
	if res.Argv == nil {
		res.Argv = []string{}
	}
	if c.DefaultWriters {
		res.Writers = "default"
	}
	withEnv(c.Env, func() {
		root := f.Build()
		if c.Repeat > 0 {
			for i := 0; i < c.Repeat; i++ {
				res.Runs = append(res.Runs, execOnce(root, c.Argv, c.DefaultWriters))
			}
			res.runResult = res.Runs[len(res.Runs)-1]
		} else {
			res.runResult = execOnce(root, c.Argv, c.DefaultWriters)
		}
	})
	resetConfig()
	return res
}

const execDoc = "fields: out/err = buffers set with SetOut/SetErr on the root (writers=set), process_stdout/process_stderr = os.Stdout/os.Stderr, error = ExecuteC error, command_path = returned command, changed_flags = flags with Changed in the returned command's Flags() (VisitAll order)"

// walk lists every command of a fresh tree (depth-first, Commands() order),
// including only fixture-defined commands.
func walk(c *cobra.Command, fn func(*cobra.Command)) {
	fn(c)
	for _, ch := range c.Commands() {
		walk(ch, fn)
	}
}

func pathWords(c *cobra.Command) []string {
	var words []string
	for p := c; p.HasParent(); p = p.Parent() {
		words = append([]string{p.Name()}, words...)
	}
	return words
}

func cmdSlug(c *cobra.Command) string {
	w := pathWords(c)
	if len(w) == 0 {
		return "root"
	}
	return "root_" + slug(strings.Join(w, " "))
}

type findResult struct {
	Method      string   `json:"method"`
	Argv        []string `json:"argv"`
	CommandPath *string  `json:"command_path"`
	Args        []string `json:"args"`
	Error       *string  `json:"error"`
}

func runFind(f *Fixture, method string, argv []string) findResult {
	root := f.Build()
	defer resetConfig()
	var c *cobra.Command
	var a []string
	var err error
	if method == "find" {
		c, a, err = root.Find(argv)
	} else {
		c, a, err = root.Traverse(argv)
	}
	r := findResult{Method: method, Argv: argv, Args: a}
	if r.Args == nil {
		r.Args = []string{}
	}
	if c != nil {
		p := c.CommandPath()
		r.CommandPath = &p
	}
	if err != nil {
		s := err.Error()
		r.Error = &s
	}
	return r
}

func sortedKeys[V any](m map[string]V) []string {
	var k []string
	for x := range m {
		k = append(k, x)
	}
	sort.Strings(k)
	return k
}
