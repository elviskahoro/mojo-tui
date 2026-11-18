// Command bubbletea generates golden files for spec/02-runtime.md (prefix RT-)
// from charm.land/bubbletea/v2 at the pinned commit.
//
// Usage: go run ./cmd/bubbletea -out ../bubbletea
//
// Program scenarios run real tea.Programs headlessly (in-memory input and
// output, fixed window size, explicit colour profile and environment). The
// renderer is ticked at 1 FPS and the driver only advances to the next step
// after the previous frame has been written, so every intermediate frame is
// flushed exactly once and the bytes do not depend on scheduling.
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
	"sync"
)

var upstreamDir string

type manifestEntry struct {
	ids  string
	desc string
}

type outputs struct {
	root string
	mu   sync.Mutex
	m    map[string]manifestEntry
	errs []string
}

func (o *outputs) write(rel string, data []byte, ids, desc string) {
	o.mu.Lock()
	defer o.mu.Unlock()
	if _, dup := o.m[rel]; dup {
		o.errs = append(o.errs, "duplicate output "+rel)
		return
	}
	p := filepath.Join(o.root, filepath.FromSlash(rel))
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		o.errs = append(o.errs, err.Error())
		return
	}
	if err := os.WriteFile(p, data, 0o644); err != nil {
		o.errs = append(o.errs, err.Error())
		return
	}
	o.m[rel] = manifestEntry{ids: ids, desc: desc}
}

func (o *outputs) json(rel string, v any, ids, desc string) {
	b, err := json.MarshalIndent(v, "", "  ")
	if err != nil {
		o.fail("%s: %v", rel, err)
		return
	}
	o.write(rel, append(b, '\n'), ids, desc)
}

func (o *outputs) fail(format string, args ...any) {
	o.mu.Lock()
	defer o.mu.Unlock()
	o.errs = append(o.errs, fmt.Sprintf(format, args...))
}

func main() {
	out := flag.String("out", "../bubbletea", "output directory (recreated from scratch)")
	flag.Parse()
	upstreamDir = upstreamSrc("UPSTREAM_BUBBLETEA")

	if err := os.RemoveAll(*out); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	o := &outputs{root: *out, m: map[string]manifestEntry{}}

	copyUpstream(o)
	genUnit(o)
	genLifecycle(o)
	genPrograms(o)
	genInput(o)

	writeManifest(o)
	if len(o.errs) > 0 {
		for _, e := range o.errs {
			fmt.Fprintln(os.Stderr, "error:", e)
		}
		os.Exit(1)
	}
	fmt.Fprintf(os.Stderr, "wrote %d files to %s\n", len(o.m)+1, *out)
}

func copyUpstream(o *outputs) {
	type item struct{ src, ids, desc string }
	var items []item
	_ = filepath.WalkDir(upstreamDir, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() && d.Name() == ".git" {
			return filepath.SkipDir
		}
		if !d.IsDir() && strings.HasSuffix(path, ".golden") {
			rel, _ := filepath.Rel(upstreamDir, path)
			items = append(items, item{src: rel})
		}
		return nil
	})
	items = append(items, item{src: "LICENSE"})
	upIDs := map[string]string{
		"testdata/TestClearMsg/bg_fg_cur_color.golden":           "RT-111,RT-116,RT-117",
		"testdata/TestClearMsg/clear_screen.golden":              "RT-052",
		"testdata/TestClearMsg/read_set_clipboard.golden":        "RT-109,RT-110,RT-117",
		"testdata/TestViewModel/altscreen.golden":                "RT-123,RT-161",
		"testdata/TestViewModel/altscreen_autoexit.golden":       "RT-123,RT-124",
		"testdata/TestViewModel/bg_set_color.golden":             "RT-131",
		"testdata/TestViewModel/bp_stop_start.golden":            "RT-125",
		"testdata/TestViewModel/cursor_hide.golden":              "RT-133",
		"testdata/TestViewModel/cursor_hideshow.golden":          "RT-133,RT-132",
		"testdata/TestViewModel/kitty_stop_startreleases.golden": "RT-129,RT-130",
		"testdata/TestViewModel/mouse_allmotion.golden":          "RT-127,RT-140",
		"testdata/TestViewModel/mouse_cellmotion.golden":         "RT-127,RT-140",
		"testdata/TestViewModel/mouse_disable.golden":            "RT-127",
	}
	for _, it := range items {
		b, err := os.ReadFile(filepath.Join(upstreamDir, it.src))
		if err != nil {
			o.fail("copy %s: %v", it.src, err)
			continue
		}
		ids := upIDs[filepath.ToSlash(it.src)]
		if ids == "" {
			ids = "-"
		}
		desc := "upstream bubbletea golden copied verbatim (screen_test.go; views coalesced into the final frame, WithFPS(1))"
		switch {
		case it.src == "LICENSE":
			desc = "bubbletea MIT license (credit for copied goldens)"
		case strings.HasPrefix(it.src, "examples/"):
			desc = "upstream examples/simple teatest golden (stale: written by an older bubbletea, test is disabled upstream)"
		}
		o.write("upstream/"+filepath.ToSlash(it.src), b, ids, desc)
	}
}

func writeManifest(o *outputs) {
	files := make([]string, 0, len(o.m))
	for f := range o.m {
		files = append(files, f)
	}
	sort.Strings(files)
	var b bytes.Buffer
	b.WriteString("file\trequirement_ids\tdescription\n")
	for _, f := range files {
		e := o.m[f]
		fmt.Fprintf(&b, "%s\t%s\t%s\n", f, e.ids, strings.ReplaceAll(e.desc, "\t", " "))
	}
	if err := os.WriteFile(filepath.Join(o.root, "MANIFEST.tsv"), b.Bytes(), 0o644); err != nil {
		o.fail("manifest: %v", err)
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
