// Command pflag generates golden files for spec/10-pflag.md (FLG-*) from
// github.com/spf13/pflag at d77ebfa.
//
//	cd goldens/gen && go run ./cmd/pflag -out ../pflag
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"
)

type entry struct {
	reqs []string
	desc string
}

// emitter collects files in memory and writes them at the end.
type emitter struct {
	files map[string][]byte
	meta  map[string]entry
}

func newEmitter() *emitter {
	return &emitter{files: map[string][]byte{}, meta: map[string]entry{}}
}

func (e *emitter) add(path string, data []byte, reqs []string, desc string) {
	if _, dup := e.files[path]; dup {
		panic("duplicate golden " + path)
	}
	if strings.ContainsAny(desc, "\t\n") {
		panic("bad description for " + path)
	}
	e.files[path] = data
	e.meta[path] = entry{reqs: reqs, desc: desc}
}

func (e *emitter) json(path string, v any, reqs []string, desc string) {
	e.add(path, marshal(v), reqs, desc)
}

func marshal(v any) []byte {
	var b bytes.Buffer
	enc := json.NewEncoder(&b)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	if err := enc.Encode(v); err != nil {
		panic(err)
	}
	return b.Bytes()
}

// caseFile writes a parse case as {"input": case, "result": result}.
func (e *emitter) caseFile(dir string, c *Case) {
	res, dev := runCase(c)
	reqs := append([]string{}, c.reqs...)
	if dev || c.devTags || lossyFloatSlice(c) {
		reqs = append(reqs, "DEVIATION")
	}
	e.json(filepath.Join(dir, c.Name+".json"), map[string]any{"input": c, "result": res}, reqs, c.desc)
}

// lossyFloatSlice reports whether a float slice getter result in this case
// differs from the stored values (upstream converts through %f; FLG-232 Deviation).
func lossyFloatSlice(c *Case) bool {
	has := false
	for _, f := range c.Flags {
		if f.Kind == "float32Slice" || f.Kind == "float64Slice" {
			has = true
		}
	}
	if !has {
		return false
	}
	for _, a := range c.Args {
		if lossyRe.MatchString(a) {
			return true
		}
	}
	return false
}

var lossyRe = regexp.MustCompile(`\.[0-9]{7,}|[eE]-`)

func (e *emitter) write(out string) error {
	if err := os.RemoveAll(out); err != nil {
		return err
	}
	paths := make([]string, 0, len(e.files))
	for p := range e.files {
		paths = append(paths, p)
	}
	sort.Strings(paths)
	var man strings.Builder
	man.WriteString("file\trequirement_ids\tdescription\n")
	for _, p := range paths {
		full := filepath.Join(out, p)
		if err := os.MkdirAll(filepath.Dir(full), 0o755); err != nil {
			return err
		}
		if err := os.WriteFile(full, e.files[p], 0o644); err != nil {
			return err
		}
		m := e.meta[p]
		reqs := uniq(m.reqs)
		r := strings.Join(reqs, ",")
		if r == "" {
			r = "-"
		}
		fmt.Fprintf(&man, "%s\t%s\t%s\n", filepath.ToSlash(p), r, m.desc)
	}
	return os.WriteFile(filepath.Join(out, "MANIFEST.tsv"), []byte(man.String()), 0o644)
}

func uniq(xs []string) []string {
	seen := map[string]bool{}
	var out []string
	var dev bool
	for _, x := range xs {
		if x == "DEVIATION" {
			dev = true
			continue
		}
		if !seen[x] {
			seen[x] = true
			out = append(out, x)
		}
	}
	if dev {
		out = append(out, "DEVIATION")
	}
	return out
}

func main() {
	// Child modes for the ExitOnError / PanicOnError process goldens.
	if mode := os.Getenv("PFLAG_GOLDEN_CHILD"); mode != "" {
		runChild(mode, os.Args[1:])
		return
	}
	out := flag.String("out", "../pflag", "output directory (recreated)")
	upstream := flag.String("upstream", "", "pflag source clone (for LICENSE); default: module cache")
	flag.Parse()

	time.Local = time.UTC
	e := newEmitter()
	genFixtures(e)
	genUpstreamScenarios(e)
	genKinds(e)
	genShort(e)
	genUnknown(e)
	genHelpDeprecation(e)
	genErrors(e)
	genUsage(e)
	genValues(e)
	genScenarios(e)
	genFuzz(e)
	genGoCompat(e)
	genDeviations(e)
	genExit(e)
	copyUpstream(e, *upstream)
	if err := e.write(*out); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	fmt.Printf("wrote %d files to %s\n", len(e.files)+1, *out)
}
