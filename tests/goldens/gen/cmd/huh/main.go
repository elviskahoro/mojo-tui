// Command huh generates golden files for the forms spec (04-forms.md) from
// charm.land/huh/v2 at the pinned commit.
//
// Usage: go run ./cmd/huh -out ../huh
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"image/color"
	"os"
	"path/filepath"
	"reflect"
	"runtime"
	"sort"
	"strings"
	"time"

	tea "charm.land/bubbletea/v2"
	"charm.land/huh/v2"
	"github.com/charmbracelet/colorprofile"
	"github.com/charmbracelet/x/ansi"
)

// gen collects output files and manifest rows.
type gen struct {
	out   string
	rows  map[string]string // file -> "ids\tdescription"
	files map[string][]byte
}

func (g *gen) put(rel string, data []byte, ids, desc string) {
	if _, dup := g.files[rel]; dup {
		panic("duplicate golden: " + rel)
	}
	g.files[rel] = data
	g.rows[rel] = ids + "\t" + desc
}

// view writes a raw (ANSI kept, TrueColor profile) and a stripped golden.
func (g *gen) view(rel, s, ids, desc string) {
	raw := forceProfile(s)
	g.put(rel+".golden", []byte(raw), ids, desc+" (raw ANSI, TrueColor)")
	g.put(rel+".stripped.golden", []byte(ansi.Strip(raw)), ids, desc+" (ANSI stripped)")
}

func (g *gen) json(rel string, v any, ids, desc string) {
	b, err := json.MarshalIndent(v, "", "  ")
	if err != nil {
		panic(err)
	}
	g.put(rel+".json", append(b, '\n'), ids, desc)
}

// forceProfile passes s through a colorprofile writer pinned to TrueColor so
// the colour profile never depends on the environment.
func forceProfile(s string) string {
	var buf bytes.Buffer
	w := &colorprofile.Writer{Forward: &buf, Profile: colorprofile.TrueColor}
	if _, err := w.WriteString(s); err != nil {
		panic(err)
	}
	return buf.String()
}

func main() {
	out := flag.String("out", "../huh", "output directory (recreated from scratch)")
	flag.Parse()

	// Pin the environment: no TERM=dumb accessible fallback, no NO_COLOR,
	// no $EDITOR influence on the Text field.
	os.Setenv("TERM", "xterm-256color")
	os.Unsetenv("NO_COLOR")
	os.Unsetenv("CLICOLOR_FORCE")
	os.Unsetenv("EDITOR")

	abs, err := filepath.Abs(*out)
	if err != nil {
		panic(err)
	}
	g := &gen{out: abs, rows: map[string]string{}, files: map[string][]byte{}}

	genTitleDesc(g)
	genForm(g)
	genInput(g)
	genText(g)
	genSelect(g)
	genMultiSelect(g)
	genConfirm(g)
	genNote(g)
	genFilePicker(g)
	genNavigation(g)
	genDynamic(g)
	genThemes(g)
	genLayouts(g)
	genEdge(g)
	genAccessible(g)
	genValidate(g)
	genKeymap(g)
	genSpinner(g)

	if err := os.RemoveAll(abs); err != nil {
		panic(err)
	}
	names := make([]string, 0, len(g.files))
	for k := range g.files {
		names = append(names, k)
	}
	sort.Strings(names)
	var man strings.Builder
	man.WriteString("file\trequirement_ids\tdescription\n")
	for _, n := range names {
		p := filepath.Join(abs, filepath.FromSlash(n))
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			panic(err)
		}
		if err := os.WriteFile(p, g.files[n], 0o644); err != nil {
			panic(err)
		}
		man.WriteString(n + "\t" + g.rows[n] + "\n")
	}
	if err := os.WriteFile(filepath.Join(abs, "MANIFEST.tsv"), []byte(man.String()), 0o644); err != nil {
		panic(err)
	}
	fmt.Fprintf(os.Stderr, "huh: wrote %d files to %s\n", len(names), abs)
}

// ---------------------------------------------------------------------------
// Headless driver

type model interface {
	Update(tea.Msg) (huh.Model, tea.Cmd)
	View() string
}

// driver delivers messages to a model and drains returned Cmds
// synchronously, depth first, in declaration order (Batch members in order,
// Sequence members in order). Timer Cmds (cursor blink, spinner/tea ticks)
// are dropped without being run, so cursors stay in their focused (visible)
// state and spinners stay on the frame they reached.
//
// The driver emulates a fixed 80x24 terminal: tea.RequestWindowSize (which
// Form.Init issues) is answered with WindowSizeMsg{80, 24}. Background colour
// is never reported unless a scenario sends one, so hasDarkBg stays false.
type driver struct {
	m     model
	drop  func(tea.Msg) bool
	win   *tea.WindowSizeMsg
	steps int
}

func drive(m model) *driver {
	return &driver{m: m, win: &tea.WindowSizeMsg{Width: termWidth, Height: termHeight}}
}

const (
	termWidth  = 80
	termHeight = 24
)

var cmdSliceType = reflect.TypeOf((*tea.Cmd)(nil)).Elem()

// timer Cmds are recognised by the name of the closure's function.
var timerCmdNames = []string{
	"cursor.(*Model).Blink",
	"bubbletea/v2.Tick",
	"bubbletea/v2.Every",
}

func cmdName(c tea.Cmd) string {
	f := runtime.FuncForPC(reflect.ValueOf(c).Pointer())
	if f == nil {
		return "?"
	}
	return f.Name()
}

func (d *driver) run(c tea.Cmd) {
	if c == nil {
		return
	}
	name := cmdName(c)
	for _, t := range timerCmdNames {
		if strings.Contains(name, t) {
			return
		}
	}
	ch := make(chan tea.Msg, 1)
	go func() { ch <- c() }()
	select {
	case msg := <-ch:
		d.deliver(msg)
	case <-time.After(2 * time.Second):
		fmt.Fprintf(os.Stderr, "huh: dropped blocking cmd %s\n", name)
	}
}

func (d *driver) deliver(msg tea.Msg) {
	if msg == nil {
		return
	}
	if b, ok := msg.(tea.BatchMsg); ok {
		for _, c := range b {
			d.run(c)
		}
		return
	}
	rv := reflect.ValueOf(msg)
	if rv.Kind() == reflect.Slice && rv.Type().Elem() == cmdSliceType {
		for i := 0; i < rv.Len(); i++ {
			c, _ := rv.Index(i).Interface().(tea.Cmd)
			d.run(c)
		}
		return
	}
	if typeName(msg) == "tea.windowSizeMsg" {
		if d.win != nil {
			d.deliver(*d.win)
		}
		return
	}
	if d.drop != nil && d.drop(msg) {
		return
	}
	d.steps++
	if d.steps > 5000 {
		panic("huh: message loop did not settle")
	}
	_, cmd := d.m.Update(msg)
	d.run(cmd)
}

// send delivers one message and drains everything it causes.
func (d *driver) send(msgs ...tea.Msg) *driver {
	for _, m := range msgs {
		d.deliver(m)
	}
	return d
}

// keys sends key presses described in a compact syntax, e.g.
// "j", "enter", "ctrl+d", "shift+tab", "type:Hello".
func (d *driver) keys(ks ...string) *driver {
	for _, k := range ks {
		if strings.HasPrefix(k, "type:") {
			for _, r := range strings.TrimPrefix(k, "type:") {
				d.deliver(runeKey(r))
			}
			continue
		}
		d.deliver(parseKey(k))
	}
	return d
}

// nudge sends a nil message, as TestSelectDynamic does with f.Update(nil).
func (d *driver) nudge() *driver {
	_, cmd := d.m.Update(nil)
	d.run(cmd)
	return d
}

func (d *driver) view() string { return d.m.View() }

func runeKey(r rune) tea.KeyPressMsg {
	return tea.KeyPressMsg(tea.Key{Text: string(r), Code: r, ShiftedCode: r})
}

func parseKey(s string) tea.KeyPressMsg {
	var mod tea.KeyMod
	for {
		switch {
		case strings.HasPrefix(s, "ctrl+") && len(s) > 5:
			mod |= tea.ModCtrl
			s = s[5:]
			continue
		case strings.HasPrefix(s, "shift+") && len(s) > 6:
			mod |= tea.ModShift
			s = s[6:]
			continue
		case strings.HasPrefix(s, "alt+") && len(s) > 4:
			mod |= tea.ModAlt
			s = s[4:]
			continue
		}
		break
	}
	named := map[string]rune{
		"enter": tea.KeyEnter, "tab": tea.KeyTab, "esc": tea.KeyEscape,
		"up": tea.KeyUp, "down": tea.KeyDown, "left": tea.KeyLeft, "right": tea.KeyRight,
		"home": tea.KeyHome, "end": tea.KeyEnd, "backspace": tea.KeyBackspace,
		"space": tea.KeySpace, "pgup": tea.KeyPgUp, "pgdown": tea.KeyPgDown,
	}
	if code, ok := named[s]; ok {
		k := tea.Key{Code: code, Mod: mod}
		if code == tea.KeySpace && mod == 0 {
			k.Text = " "
		}
		return tea.KeyPressMsg(k)
	}
	r := []rune(s)
	if len(r) != 1 {
		panic("bad key " + s)
	}
	if mod != 0 {
		return tea.KeyPressMsg(tea.Key{Code: r[0], Mod: mod})
	}
	return runeKey(r[0])
}

func dark() tea.Msg  { return tea.BackgroundColorMsg{Color: color.Black} }
func light() tea.Msg { return tea.BackgroundColorMsg{Color: color.White} }

func winsize(w, h int) tea.Msg { return tea.WindowSizeMsg{Width: w, Height: h} }

// start runs Init and drains its Cmds.
func start(f *huh.Form) *driver {
	d := drive(f)
	d.run(f.Init())
	return d
}

func typeName(v any) string { return fmt.Sprintf("%T", v) }

// valueJSON renders an arbitrary field value as JSON-friendly data.
func valueJSON(v any) any {
	if v == nil {
		return nil
	}
	return v
}
