// Command cobra writes golden files for 09-cobra.md (spf13/cobra at adbc881,
// spf13/pflag at d77ebfa) into the directory given by -out.
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"runtime/debug"
	"sort"
	"strings"
	"time"

	"github.com/spf13/cobra"
)

type manifestEntry struct{ file, reqs, desc string }

type outDir struct {
	root    string
	entries map[string]manifestEntry
}

func (o *outDir) write(rel string, data []byte, reqs, desc string) {
	if _, dup := o.entries[rel]; dup {
		panic("duplicate golden " + rel)
	}
	p := filepath.Join(o.root, filepath.FromSlash(rel))
	must(os.MkdirAll(filepath.Dir(p), 0o755))
	must(os.WriteFile(p, data, 0o644))
	desc = strings.NewReplacer("\t", " ", "\n", " ").Replace(desc)
	if reqs == "" {
		reqs = "-"
	}
	o.entries[rel] = manifestEntry{rel, reqs, desc}
}

func (o *outDir) json(rel string, v any, reqs, desc string) {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	must(enc.Encode(v))
	o.write(rel, buf.Bytes(), reqs, desc)
}

func (o *outDir) manifest() {
	var keys []string
	for k := range o.entries {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	var b strings.Builder
	b.WriteString("file\trequirement_ids\tdescription\n")
	for _, k := range keys {
		e := o.entries[k]
		fmt.Fprintf(&b, "%s\t%s\t%s\n", e.file, e.reqs, e.desc)
	}
	must(os.WriteFile(filepath.Join(o.root, "MANIFEST.tsv"), []byte(b.String()), 0o644))
}

// capture runs fn with os.Stdout and os.Stderr redirected to pipes.
func capture(fn func()) (stdout, stderr string) {
	oldOut, oldErr := os.Stdout, os.Stderr
	ro, wo, _ := os.Pipe()
	re, we, _ := os.Pipe()
	os.Stdout, os.Stderr = wo, we
	outC := make(chan string)
	errC := make(chan string)
	go func() { b, _ := io.ReadAll(ro); outC <- string(b) }()
	go func() { b, _ := io.ReadAll(re); errC <- string(b) }()
	defer func() {
		wo.Close()
		we.Close()
		stdout, stderr = <-outC, <-errC
		os.Stdout, os.Stderr = oldOut, oldErr
	}()
	fn()
	return
}

func withEnv(env map[string]string, fn func()) {
	keys := make([]string, 0, len(env))
	for k := range env {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	for _, k := range keys {
		must(os.Setenv(k, env[k]))
	}
	defer func() {
		for _, k := range keys {
			must(os.Unsetenv(k))
		}
	}()
	fn()
}

// slug makes an ASCII file-name component: [A-Za-z0-9_-] kept, space -> _,
// anything else -> "x<hex code point>".
func slug(s string) string {
	if s == "" {
		return "_empty"
	}
	var b strings.Builder
	for _, r := range s {
		switch {
		case r >= 'a' && r <= 'z', r >= 'A' && r <= 'Z', r >= '0' && r <= '9', r == '_', r == '-':
			b.WriteRune(r)
		case r == ' ':
			b.WriteByte('_')
		default:
			fmt.Fprintf(&b, "x%x", r)
		}
	}
	return b.String()
}

// fixedDate is the date used for every doc generator: 1970-01-01 UTC
// (SOURCE_DATE_EPOCH=0).
var fixedDate = time.Unix(0, 0).UTC()

func main() {
	out := flag.String("out", "", "output directory (recreated)")
	flag.Parse()
	if *out == "" {
		fmt.Fprintln(os.Stderr, "usage: cobra -out DIR")
		os.Exit(2)
	}
	savedEnv = map[string]string{"GOMODCACHE": os.Getenv("GOMODCACHE"), "GOPATH": os.Getenv("GOPATH"), "HOME": os.Getenv("HOME"), "COBRA_SRC": os.Getenv("COBRA_SRC")}
	// Deterministic environment: no inherited COBRA_*/BASH_COMP_DEBUG_FILE etc.
	os.Clearenv()
	time.Local = time.UTC

	must(os.RemoveAll(*out))
	must(os.MkdirAll(*out, 0o755))
	o := &outDir{root: *out, entries: map[string]manifestEntry{}}

	genFixtures(o)
	genScripts(o)
	genDocs(o)
	genMisc(o)
	copyUpstream(o)
	resetConfig()
	o.manifest()
	_ = cobra.ShellCompDirectiveDefault
}

func copyUpstream(o *outDir) {
	// spf13/cobra ships no golden files at adbc881; only its licence is copied.
	src := savedEnv["COBRA_SRC"]
	if src == "" {
		src = moduleDir()
	}
	data, err := os.ReadFile(filepath.Join(src, "LICENSE.txt"))
	must(err)
	o.write("upstream/LICENSE", data, "-", "spf13/cobra LICENSE.txt (Apache-2.0); cobra ships no golden files at adbc881")
}

var savedEnv map[string]string

// moduleDir returns the module-cache directory of the linked cobra module.
func moduleDir() string {
	cache := savedEnv["GOMODCACHE"]
	if cache == "" {
		gp := savedEnv["GOPATH"]
		if gp == "" {
			gp = filepath.Join(savedEnv["HOME"], "go")
		}
		cache = filepath.Join(gp, "pkg", "mod")
	}
	bi, ok := debug.ReadBuildInfo()
	if ok {
		for _, d := range bi.Deps {
			if d.Path == "github.com/spf13/cobra" {
				return filepath.Join(cache, "github.com/spf13/cobra@"+d.Version)
			}
		}
	}
	return ""
}
