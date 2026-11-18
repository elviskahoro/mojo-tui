// Command ultraviolet writes golden files for spec/00-terminal.md (TERM-*)
// from the pinned github.com/charmbracelet/ultraviolet sources.
//
// Usage: go run ./cmd/ultraviolet -out ../ultraviolet
//
// Everything is headless and deterministic: renderers write into byte
// buffers, colour profiles are set explicitly, and the input scanner is
// driven directly (no timers, no TTY).
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

type manifestEntry struct {
	file string
	reqs string
	desc string
}

type generator struct {
	out      string
	manifest []manifestEntry
	seen     map[string]bool
}

func main() {
	out := flag.String("out", "../ultraviolet", "output directory (recreated from scratch)")
	upstream := flag.String("upstream", "", "ultraviolet clone to copy upstream testdata from (default $UPSTREAM_ULTRAVIOLET)")
	flag.Parse()
	if *upstream == "" {
		*upstream = upstreamSrc("UPSTREAM_ULTRAVIOLET")
	}

	if err := os.RemoveAll(*out); err != nil {
		fatal(err)
	}
	g := &generator{out: *out, seen: map[string]bool{}}

	genDecode(g)
	genScan(g)
	genKeyTable(g)
	genKeys(g)
	genEvents(g)
	genCells(g)
	genBuffers(g)
	genStyled(g)
	genTabStops(g)
	genEncoders(g)
	genRenderer(g)
	genScreen(g)
	copyUpstream(g, *upstream)

	g.writeManifest()
}

func fatal(err error) {
	fmt.Fprintln(os.Stderr, "ultraviolet goldens:", err)
	os.Exit(1)
}

// add registers a file in the manifest. reqs is a comma-separated list of
// requirement IDs (or "-").
func (g *generator) add(rel, reqs, desc string) {
	if g.seen[rel] {
		fatal(fmt.Errorf("duplicate golden %s", rel))
	}
	g.seen[rel] = true
	desc = strings.ReplaceAll(desc, "\t", " ")
	desc = strings.ReplaceAll(desc, "\n", " ")
	g.manifest = append(g.manifest, manifestEntry{rel, reqs, desc})
}

func (g *generator) writeRaw(rel string, data []byte, reqs, desc string) {
	p := filepath.Join(g.out, rel)
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		fatal(err)
	}
	if err := os.WriteFile(p, data, 0o644); err != nil {
		fatal(err)
	}
	g.add(rel, reqs, desc)
}

func (g *generator) writeJSON(rel string, v any, reqs, desc string) {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	if err := enc.Encode(v); err != nil {
		fatal(fmt.Errorf("%s: %w", rel, err))
	}
	g.writeRaw(rel, buf.Bytes(), reqs, desc)
}

func (g *generator) writeManifest() {
	sort.Slice(g.manifest, func(i, j int) bool { return g.manifest[i].file < g.manifest[j].file })
	var b strings.Builder
	b.WriteString("file\trequirement_ids\tdescription\n")
	for _, e := range g.manifest {
		fmt.Fprintf(&b, "%s\t%s\t%s\n", e.file, e.reqs, e.desc)
	}
	if err := os.WriteFile(filepath.Join(g.out, "MANIFEST.tsv"), []byte(b.String()), 0o644); err != nil {
		fatal(err)
	}
}

// copyUpstream copies the testdata ultraviolet ships (the conformance
// corpus and fuzz regression seeds) plus its LICENSE.
func copyUpstream(g *generator, repo string) {
	cp := func(srcRel, desc string) {
		data, err := os.ReadFile(filepath.Join(repo, srcRel))
		if err != nil {
			fatal(err)
		}
		g.writeRaw(filepath.ToSlash(filepath.Join("upstream", srcRel)), data, "-", desc)
	}
	cp("LICENSE", "ultraviolet MIT licence (credit for copied upstream testdata)")
	var files []string
	root := filepath.Join(repo, "internal", "conformance", "testdata")
	err := filepath.WalkDir(root, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() {
			return nil
		}
		rel, err := filepath.Rel(repo, p)
		if err != nil {
			return err
		}
		files = append(files, rel)
		return nil
	})
	if err != nil {
		fatal(err)
	}
	sort.Strings(files)
	for _, f := range files {
		desc := "upstream libghostty conformance fuzz regression seed (go test fuzz v1 encoding of an op program; replay against a VT oracle)"
		if strings.HasSuffix(f, "corpus_decode.txt") {
			desc = "upstream decoded op names for each conformance fuzz seed"
		}
		cp(f, desc)
	}
}

// upstreamSrc returns the path of an upstream clone at the pinned commit, taken from the
// environment variable env. Module downloads omit some files (nested modules, some testdata),
// so the upstream copies are made from a real clone; .rwx/tui-goldens.yml provides one.
func upstreamSrc(env string) string {
	v := os.Getenv(env)
	if v == "" {
		fmt.Fprintf(os.Stderr, "set %s to a clone of the upstream repo at the pinned commit\n", env)
		os.Exit(2)
	}
	return v
}
