// Command bubbles generates golden files for spec/03-components.md (CMP-*)
// from charm.land/bubbles/v2 at the commit pinned in goldens/gen/go.mod.
//
// Usage: go run ./cmd/bubbles -out ../bubbles
//
// Every scenario drives a component's Update directly with constructed
// messages (no real timers, no TTY) and records View() bytes. View() output
// of Lip Gloss v2 styles is profile-free (full TrueColor SGR, no
// downsampling), and every DefaultStyles call below passes isDark=true
// explicitly, so nothing depends on the environment.
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"reflect"
	"runtime/debug"
	"sort"
	"strings"
	"unicode"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/x/ansi"
)

const bubblesModule = "charm.land/bubbles/v2"

type entry struct{ file, reqs, desc string }

var (
	outDir   string
	manifest []entry
	seen     = map[string]bool{}
)

func check(err error) {
	if err != nil {
		fmt.Fprintln(os.Stderr, "error:", err)
		os.Exit(1)
	}
}

// put writes raw bytes to <out>/<rel> and records a manifest row.
func put(rel string, data []byte, reqs, desc string) {
	if seen[rel] {
		check(fmt.Errorf("duplicate golden %s", rel))
	}
	seen[rel] = true
	p := filepath.Join(outDir, filepath.FromSlash(rel))
	check(os.MkdirAll(filepath.Dir(p), 0o755))
	check(os.WriteFile(p, data, 0o644))
	if strings.ContainsAny(desc, "\t\n") {
		check(fmt.Errorf("bad description for %s", rel))
	}
	manifest = append(manifest, entry{rel, reqs, desc})
}

// view writes a raw View() golden.
func view(rel, s, reqs, desc string) {
	put(rel+".golden", []byte(s), reqs, desc)
}

// viewPlain writes the raw golden plus an ANSI-stripped twin (.plain.golden)
// for scenarios rendered with upstream default colours (README D8: the port's
// default palette differs, so the plain twin is the style-independent check).
func viewPlain(rel, s, reqs, desc string) {
	view(rel, s, reqs, desc+" (raw, upstream default styles)")
	put(rel+".plain.golden", []byte(ansi.Strip(s)), reqs, desc+" (ANSI stripped)")
}

func stripANSI(s string) string { return ansi.Strip(s) }

func putJSON(rel string, v any, reqs, desc string) {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	check(enc.Encode(v))
	put(rel+".json", buf.Bytes(), reqs, desc)
}

// kp builds a key press from its string form ("a", "G", "enter",
// "ctrl+shift+left", "space", "alt+<"). Printable keys without ctrl/alt carry
// Text, as a terminal would deliver them.
func kp(s string) tea.KeyPressMsg {
	var k tea.KeyPressMsg
	name := s
	for {
		i := strings.Index(name, "+")
		if i <= 0 || i == len(name)-1 {
			break
		}
		switch name[:i] {
		case "ctrl":
			k.Mod |= tea.ModCtrl
		case "alt":
			k.Mod |= tea.ModAlt
		case "shift":
			k.Mod |= tea.ModShift
		default:
			check(fmt.Errorf("bad modifier in %q", s))
		}
		name = name[i+1:]
	}
	special := map[string]rune{
		"enter": tea.KeyEnter, "tab": tea.KeyTab, "backspace": tea.KeyBackspace,
		"delete": tea.KeyDelete, "up": tea.KeyUp, "down": tea.KeyDown,
		"left": tea.KeyLeft, "right": tea.KeyRight, "home": tea.KeyHome,
		"end": tea.KeyEnd, "pgup": tea.KeyPgUp, "pgdown": tea.KeyPgDown,
		"esc": tea.KeyEscape, "space": tea.KeySpace,
	}
	if c, ok := special[name]; ok {
		k.Code = c
		if name == "space" && k.Mod == 0 {
			k.Text = " "
		}
		return k
	}
	r := []rune(name)
	if len(r) != 1 {
		check(fmt.Errorf("bad key %q", s))
	}
	k.Code = r[0]
	if k.Mod&(tea.ModCtrl|tea.ModAlt) == 0 {
		k.Text = name
		if k.Mod&tea.ModShift != 0 {
			// A shifted printable key arrives with its shifted text, e.g. "G".
			k.ShiftedCode = unicode.ToUpper(r[0])
			k.Text = string(k.ShiftedCode)
		}
	}
	return k
}

// keys turns "a b ctrl+c" or a literal text (typed rune by rune) into presses.
func typed(text string) []tea.Msg {
	var out []tea.Msg
	for _, r := range text {
		if r == ' ' {
			out = append(out, kp("space"))
			continue
		}
		out = append(out, tea.KeyPressMsg{Code: r, Text: string(r)})
	}
	return out
}

func keySeq(spec string) []tea.Msg {
	var out []tea.Msg
	for _, f := range strings.Fields(spec) {
		out = append(out, kp(f))
	}
	return out
}

// cmdSlice returns the commands inside a tea.BatchMsg or tea.Sequence message
// (unexported []tea.Cmd), or nil if msg is neither.
func cmdSlice(msg tea.Msg) []tea.Cmd {
	v := reflect.ValueOf(msg)
	if !v.IsValid() || v.Kind() != reflect.Slice || v.Type().Elem() != reflect.TypeOf(tea.Cmd(nil)) {
		return nil
	}
	out := make([]tea.Cmd, v.Len())
	for i := range out {
		out[i] = v.Index(i).Interface().(tea.Cmd)
	}
	return out
}

func main() {
	flag.StringVar(&outDir, "out", "", "output directory (recreated from scratch)")
	upstream := flag.String("upstream", "", "bubbles source dir to copy upstream goldens from (default: module cache copy of the pinned version)")
	flag.Parse()
	if outDir == "" {
		check(fmt.Errorf("-out is required"))
	}
	abs, err := filepath.Abs(outDir) // the filepicker scenarios chdir into a temp fixture
	check(err)
	outDir = abs
	check(os.RemoveAll(outDir))
	check(os.MkdirAll(outDir, 0o755))

	genKey()
	genHelp()
	genCursor()
	genSpinner()
	genTimer()
	genStopwatch()
	genProgress()
	genPaginator()
	genViewport()
	genTextinput()
	genTextarea()
	genTable()
	genList()
	genFilepicker()
	genTree()

	src := *upstream
	if src == "" {
		src = moduleDir()
	}
	copyUpstream(src)
	writeManifest()
}

func moduleDir() string {
	bi, ok := debug.ReadBuildInfo()
	if !ok {
		check(fmt.Errorf("no build info; pass -upstream"))
	}
	ver := ""
	for _, d := range bi.Deps {
		if d.Path == bubblesModule {
			ver = d.Version
			if d.Replace != nil {
				ver = d.Replace.Version
			}
		}
	}
	if ver == "" {
		check(fmt.Errorf("bubbles not in build info; pass -upstream"))
	}
	out, err := exec.Command("go", "env", "GOMODCACHE").Output()
	check(err)
	return filepath.Join(strings.TrimSpace(string(out)), bubblesModule+"@"+ver)
}

// upstreamReqs maps upstream golden directories to requirement IDs.
var upstreamReqs = []struct{ prefix, reqs string }{
	{"help/testdata/TestFullHelp/", "CMP-HLP-006,CMP-HLP-007,CMP-HLP-008"},
	{"progress/testdata/TestBlend/", "CMP-PRG-013,CMP-PRG-014,CMP-PRG-015,CMP-PRG-017"},
	{"viewport/testdata/TestSizing/", "CMP-VP-018,CMP-VP-020,CMP-VP-030,CMP-VP-031"},
	{"table/testdata/", "CMP-TBL-014,CMP-TBL-015,CMP-TBL-017"},
	{"tree/testdata/", "CMP-TREE-017,CMP-TREE-018,CMP-TREE-022"},
}

func copyUpstream(src string) {
	var files []string
	check(filepath.WalkDir(src, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() && d.Name() == ".git" {
			return filepath.SkipDir
		}
		rel, _ := filepath.Rel(src, p)
		rel = filepath.ToSlash(rel)
		if !d.IsDir() && strings.Contains("/"+rel, "/testdata/") {
			files = append(files, rel)
		}
		return nil
	}))
	sort.Strings(files)
	if len(files) == 0 {
		check(fmt.Errorf("no upstream testdata under %s", src))
	}
	for _, rel := range files {
		data, err := os.ReadFile(filepath.Join(src, rel))
		check(err)
		reqs := "-"
		for _, u := range upstreamReqs {
			if strings.HasPrefix(rel, u.prefix) {
				reqs = u.reqs
			}
		}
		put("upstream/"+rel, data, reqs, "copied verbatim from upstream bubbles@1deada9 "+rel)
	}
	lic, err := os.ReadFile(filepath.Join(src, "LICENSE"))
	check(err)
	put("upstream/LICENSE", lic, "-", "upstream bubbles MIT licence (credit for copied goldens and transcribed test cases)")
}

func writeManifest() {
	sort.Slice(manifest, func(i, j int) bool { return manifest[i].file < manifest[j].file })
	var b strings.Builder
	b.WriteString("file\trequirement_ids\tdescription\n")
	for _, e := range manifest {
		fmt.Fprintf(&b, "%s\t%s\t%s\n", e.file, e.reqs, e.desc)
	}
	check(os.WriteFile(filepath.Join(outDir, "MANIFEST.tsv"), []byte(b.String()), 0o644))
}
