// Command lipgloss generates golden files for spec/01-style.md (STY-*) from
// charm.land/lipgloss/v2 at the version pinned in go.mod.
//
// Usage: go run ./cmd/lipgloss -out ../lipgloss
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"io/fs"
	"log"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
)

type entry struct {
	file string
	reqs string
	desc string
	data []byte
}

var (
	entries []entry
	seen    = map[string]bool{}
)

// add registers one output file. reqs is a comma-separated list of
// requirement IDs; desc is a one-line description.
func add(file, reqs, desc string, data []byte) {
	if seen[file] {
		log.Fatalf("duplicate golden %s", file)
	}
	if strings.ContainsAny(desc, "\t\n") || strings.ContainsAny(reqs, "\t\n ") {
		log.Fatalf("bad manifest fields for %s", file)
	}
	seen[file] = true
	entries = append(entries, entry{file, reqs, desc, data})
}

func addS(file, reqs, desc, s string) { add(file, reqs, desc, []byte(s)) }

func addJSON(file, reqs, desc string, v any) {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	if err := enc.Encode(v); err != nil {
		log.Fatalf("%s: %v", file, err)
	}
	add(file, reqs, desc, buf.Bytes())
}

func upstreamDir() string {
	out, err := exec.Command("go", "list", "-m", "-f", "{{.Dir}}", "charm.land/lipgloss/v2").Output()
	if err != nil {
		log.Fatalf("locating lipgloss module (pass -upstream): %v", err)
	}
	return strings.TrimSpace(string(out))
}

func copyUpstream(src string) {
	lic, err := os.ReadFile(filepath.Join(src, "LICENSE"))
	if err != nil {
		log.Fatal(err)
	}
	add("upstream/LICENSE", "-", "lipgloss MIT license (credit for copied upstream goldens)", lic)
	var files []string
	err = filepath.WalkDir(src, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() {
			if d.Name() == "examples" || d.Name() == ".git" {
				return filepath.SkipDir
			}
			return nil
		}
		rel, _ := filepath.Rel(src, p)
		if strings.Contains(filepath.ToSlash(rel), "/testdata/") || strings.HasPrefix(filepath.ToSlash(rel), "testdata/") {
			files = append(files, rel)
		}
		return nil
	})
	if err != nil {
		log.Fatal(err)
	}
	sort.Strings(files)
	for _, rel := range files {
		b, err := os.ReadFile(filepath.Join(src, rel))
		if err != nil {
			log.Fatal(err)
		}
		r := filepath.ToSlash(rel)
		reqs := "-"
		switch {
		case strings.HasPrefix(r, "table/"):
			reqs = "STY-TBL-023"
		case strings.HasPrefix(r, "list/"):
			reqs = "STY-LST-006"
		case strings.HasPrefix(r, "tree/"):
			reqs = "STY-TREE-016"
		}
		add("upstream/"+r, reqs, "copied verbatim from upstream lipgloss "+r, b)
	}
}

func main() {
	out := flag.String("out", "../lipgloss", "output directory (recreated from scratch)")
	up := flag.String("upstream", "", "lipgloss source dir to copy testdata from (default: module dir from go list)")
	flag.Parse()
	if *up == "" {
		*up = upstreamDir()
	}

	genColor()
	genProfile()
	genStyle()
	genBorders()
	genLayout()
	genText()
	genCanvas()
	genTable()
	genList()
	genTree()
	copyUpstream(*up)

	if err := os.RemoveAll(*out); err != nil {
		log.Fatal(err)
	}
	sort.Slice(entries, func(i, j int) bool { return entries[i].file < entries[j].file })
	var man strings.Builder
	man.WriteString("file\trequirement_ids\tdescription\n")
	for _, e := range entries {
		p := filepath.Join(*out, filepath.FromSlash(e.file))
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			log.Fatal(err)
		}
		if err := os.WriteFile(p, e.data, 0o644); err != nil {
			log.Fatal(err)
		}
		fmt.Fprintf(&man, "%s\t%s\t%s\n", e.file, e.reqs, e.desc)
	}
	if err := os.WriteFile(filepath.Join(*out, "MANIFEST.tsv"), []byte(man.String()), 0o644); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("wrote %d files to %s\n", len(entries), *out)
}
