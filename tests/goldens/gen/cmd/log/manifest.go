package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"log"
	"os"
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

func writeAll(out string) {
	if err := os.RemoveAll(out); err != nil {
		log.Fatal(err)
	}
	sort.Slice(entries, func(i, j int) bool { return entries[i].file < entries[j].file })
	var man strings.Builder
	man.WriteString("file\trequirement_ids\tdescription\n")
	for _, e := range entries {
		p := filepath.Join(out, filepath.FromSlash(e.file))
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			log.Fatal(err)
		}
		if err := os.WriteFile(p, e.data, 0o644); err != nil {
			log.Fatal(err)
		}
		fmt.Fprintf(&man, "%s\t%s\t%s\n", e.file, e.reqs, e.desc)
	}
	if err := os.WriteFile(filepath.Join(out, "MANIFEST.tsv"), []byte(man.String()), 0o644); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("wrote %d files to %s\n", len(entries), out)
}
