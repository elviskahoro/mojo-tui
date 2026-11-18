package main

import (
	"fmt"
	"image/color"
	"log"
	"os"
	"path/filepath"
	"reflect"
	"strings"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/colorprofile"
)

// genUnit writes pure-function tables (no Program).
func genUnit(o *outputs) {
	genKeys(o)
	genMouse(o)
	genMsgStrings(o)
	genProgress(o)
	genKeyboardFlags(o)
	genCursor(o)
	genEnv(o)
	genCommands(o)
	genLogPrefix(o)
}

func genKeys(o *outputs) {
	type kc struct {
		name string
		k    tea.Key
	}
	cases := []kc{
		{"letter a", tea.Key{Code: 'a', Text: "a"}},
		{"shift+a with text A", tea.Key{Code: 'a', ShiftedCode: 'A', Text: "A", Mod: tea.ModShift}},
		{"shift+a no text", tea.Key{Code: 'a', Mod: tea.ModShift}},
		{"ctrl+a", tea.Key{Code: 'a', Mod: tea.ModCtrl}},
		{"ctrl+c", tea.Key{Code: 'c', Mod: tea.ModCtrl}},
		{"alt+a", tea.Key{Code: 'a', Mod: tea.ModAlt}},
		{"ctrl+alt+shift+a", tea.Key{Code: 'a', Mod: tea.ModCtrl | tea.ModAlt | tea.ModShift}},
		{"all mods", tea.Key{Code: 'x', Mod: tea.ModShift | tea.ModAlt | tea.ModCtrl | tea.ModMeta | tea.ModHyper | tea.ModSuper}},
		{"capslock+a", tea.Key{Code: 'a', Text: "A", Mod: tea.ModCapsLock}},
		{"question mark", tea.Key{Code: '/', ShiftedCode: '?', Text: "?", Mod: tea.ModShift}},
		{"space", tea.Key{Code: tea.KeySpace, Text: " "}},
		{"ctrl+space", tea.Key{Code: tea.KeySpace, Mod: tea.ModCtrl}},
		{"enter", tea.Key{Code: tea.KeyEnter}},
		{"shift+enter", tea.Key{Code: tea.KeyEnter, Mod: tea.ModShift}},
		{"tab", tea.Key{Code: tea.KeyTab}},
		{"shift+tab", tea.Key{Code: tea.KeyTab, Mod: tea.ModShift}},
		{"backspace", tea.Key{Code: tea.KeyBackspace}},
		{"alt+backspace", tea.Key{Code: tea.KeyBackspace, Mod: tea.ModAlt}},
		{"escape", tea.Key{Code: tea.KeyEscape}},
		{"up", tea.Key{Code: tea.KeyUp}},
		{"ctrl+shift+up", tea.Key{Code: tea.KeyUp, Mod: tea.ModCtrl | tea.ModShift}},
		{"down", tea.Key{Code: tea.KeyDown}},
		{"left", tea.Key{Code: tea.KeyLeft}},
		{"right", tea.Key{Code: tea.KeyRight}},
		{"home", tea.Key{Code: tea.KeyHome}},
		{"end", tea.Key{Code: tea.KeyEnd}},
		{"pgup", tea.Key{Code: tea.KeyPgUp}},
		{"pgdown", tea.Key{Code: tea.KeyPgDown}},
		{"insert", tea.Key{Code: tea.KeyInsert}},
		{"delete", tea.Key{Code: tea.KeyDelete}},
		{"f1", tea.Key{Code: tea.KeyF1}},
		{"f12", tea.Key{Code: tea.KeyF12}},
		{"f63", tea.Key{Code: tea.KeyF63}},
		{"kp enter", tea.Key{Code: tea.KeyKpEnter}},
		{"kp 5", tea.Key{Code: tea.KeyKp5}},
		{"left shift", tea.Key{Code: tea.KeyLeftShift}},
		{"media play", tea.Key{Code: tea.KeyMediaPlay}},
		{"extended multi-rune text", tea.Key{Code: tea.KeyExtended, Text: "üñ"}},
		{"unicode rune", tea.Key{Code: 'é', Text: "é"}},
		{"cjk rune", tea.Key{Code: '日', Text: "日"}},
		{"repeat a", tea.Key{Code: 'a', Text: "a", IsRepeat: true}},
		{"base code differs", tea.Key{Code: 'a', BaseCode: 'q', Text: "a"}},
		{"zero key", tea.Key{}},
	}
	var rows []map[string]any
	for _, c := range cases {
		rows = append(rows, map[string]any{
			"case":                 c.name,
			"key":                  keyJSON(c.k),
			"String":               c.k.String(),
			"Keystroke":            c.k.Keystroke(),
			"KeyPressMsg.String":   tea.KeyPressMsg(c.k).String(),
			"KeyReleaseMsg.String": tea.KeyReleaseMsg(c.k).String(),
		})
	}
	o.json("unit/key_strings.json", rows, "RT-067,RT-100", "Key.String/Keystroke and KeyPress/KeyReleaseMsg.String for representative keys (mod order ctrl,alt,shift,meta,hyper,super)")
}

func keyJSON(k tea.Key) map[string]any {
	return map[string]any{"code": int(k.Code), "text": k.Text, "mod": int(k.Mod), "shifted_code": int(k.ShiftedCode), "base_code": int(k.BaseCode), "is_repeat": k.IsRepeat}
}

func genMouse(o *outputs) {
	buttons := []tea.MouseButton{tea.MouseNone, tea.MouseLeft, tea.MouseMiddle, tea.MouseRight, tea.MouseWheelUp, tea.MouseWheelDown,
		tea.MouseWheelLeft, tea.MouseWheelRight, tea.MouseBackward, tea.MouseForward, tea.MouseButton10, tea.MouseButton11}
	mods := []tea.KeyMod{0, tea.ModShift, tea.ModCtrl | tea.ModAlt, tea.ModCtrl | tea.ModAlt | tea.ModShift}
	var rows []map[string]any
	for _, b := range buttons {
		for _, md := range mods {
			m := tea.Mouse{X: 3, Y: 4, Button: b, Mod: md}
			rows = append(rows, map[string]any{
				"button": int(b), "mod": int(md),
				"MouseClickMsg":   tea.MouseClickMsg(m).String(),
				"MouseReleaseMsg": tea.MouseReleaseMsg(m).String(),
				"MouseWheelMsg":   tea.MouseWheelMsg(m).String(),
				"MouseMotionMsg":  tea.MouseMotionMsg(m).String(),
			})
		}
	}
	o.json("unit/mouse_strings.json", rows, "RT-100", "String() of the four mouse message types for every button x modifier combination (motion appends 'motion' / '+motion')")
}

func genMsgStrings(o *outputs) {
	rows := []map[string]any{}
	add := func(name string, m fmt.Stringer, extra map[string]any) {
		r := map[string]any{"msg": name, "type": fmt.Sprintf("%T", m), "String": m.String()}
		for k, v := range extra {
			r[k] = v
		}
		rows = append(rows, r)
	}
	add("ClipboardMsg system", tea.ClipboardMsg{Content: "hello", Selection: 'c'}, map[string]any{"Clipboard": string(tea.ClipboardMsg{Content: "hello", Selection: 'c'}.Clipboard())})
	add("ClipboardMsg primary", tea.ClipboardMsg{Content: "p", Selection: 'p'}, map[string]any{"Clipboard": string(tea.ClipboardMsg{Content: "p", Selection: 'p'}.Clipboard())})
	add("PasteMsg", tea.PasteMsg{Content: "pasted\ntext"}, nil)
	add("TerminalVersionMsg", tea.TerminalVersionMsg{Name: "kitty(0.40.0)"}, nil)
	add("CapabilityMsg", tea.CapabilityMsg{Content: "RGB"}, nil)
	for _, col := range []struct {
		name string
		c    color.Color
	}{{"black", color.Black}, {"white", color.White}, {"#222222", color.RGBA{0x22, 0x22, 0x22, 0xff}}, {"#f7f1ff", color.RGBA{0xf7, 0xf1, 0xff, 0xff}},
		{"#808080", color.RGBA{0x80, 0x80, 0x80, 0xff}}, {"#fc618d", color.RGBA{0xfc, 0x61, 0x8d, 0xff}}, {"#5ad4e6", color.RGBA{0x5a, 0xd4, 0xe6, 0xff}}} {
		add("BackgroundColorMsg "+col.name, tea.BackgroundColorMsg{Color: col.c}, map[string]any{"IsDark": tea.BackgroundColorMsg{Color: col.c}.IsDark()})
		add("ForegroundColorMsg "+col.name, tea.ForegroundColorMsg{Color: col.c}, map[string]any{"IsDark": tea.ForegroundColorMsg{Color: col.c}.IsDark()})
		add("CursorColorMsg "+col.name, tea.CursorColorMsg{Color: col.c}, map[string]any{"IsDark": tea.CursorColorMsg{Color: col.c}.IsDark()})
	}
	for _, p := range []colorprofile.Profile{colorprofile.Unknown, colorprofile.NoTTY, colorprofile.ASCII, colorprofile.ANSI, colorprofile.ANSI256, colorprofile.TrueColor} {
		rows = append(rows, map[string]any{"msg": "ColorProfileMsg", "type": "tea.ColorProfileMsg", "profile": int(p), "profile_String": p.String()})
	}
	o.json("unit/msg_strings.json", rows, "RT-100,RT-110,RT-111,RT-113,RT-114", "String()/IsDark()/Clipboard() of terminal reply messages")
}

func genProgress(o *outputs) {
	var states []map[string]any
	for s := -1; s <= 6; s++ {
		states = append(states, map[string]any{"state": s, "String": tea.ProgressBarState(s).String()})
	}
	var clamp []map[string]any
	for _, val := range []int{-100, -1, 0, 1, 50, 99, 100, 101, 1000} {
		pb := tea.NewProgressBar(tea.ProgressBarDefault, val)
		clamp = append(clamp, map[string]any{"in": val, "value": pb.Value, "state": pb.State.String()})
	}
	o.json("unit/progress_bar.json", map[string]any{"state_strings": states, "new_progress_bar_clamp": clamp}, "RT-138",
		"ProgressBarState.String (Unknown outside 0..4) and NewProgressBar value clamping to [0,100]")
}

func genKeyboardFlags(o *outputs) {
	var rows []map[string]any
	for f := 0; f < 32; f++ {
		k := tea.KeyboardEnhancementsMsg{Flags: f}
		rows = append(rows, map[string]any{
			"flags":                        f,
			"SupportsKeyDisambiguation":    k.SupportsKeyDisambiguation(),
			"SupportsEventTypes":           k.SupportsEventTypes(),
			"SupportsAlternateKeys":        k.SupportsAlternateKeys(),
			"SupportsAllKeysAsEscapeCodes": k.SupportsAllKeysAsEscapeCodes(),
			"SupportsAssociatedText":       k.SupportsAssociatedText(),
		})
	}
	o.json("unit/keyboard_enhancements_msg.json", rows, "RT-108", "KeyboardEnhancementsMsg accessors for kitty flag values 0..31")
}

func genCursor(o *outputs) {
	cur := tea.NewCursor(3, 4)
	o.json("unit/new_cursor.json", map[string]any{
		"x": cur.X, "y": cur.Y, "color_is_nil": cur.Color == nil, "shape": int(cur.Shape), "blink": cur.Blink,
		"shapes": map[string]int{"CursorBlock": int(tea.CursorBlock), "CursorUnderline": int(tea.CursorUnderline), "CursorBar": int(tea.CursorBar)},
	}, "RT-134", "NewCursor(3,4) defaults: block shape, blinking, no colour")
}

func genEnv(o *outputs) {
	env := tea.EnvMsg([]string{"TERM=xterm-256color", "EMPTY=", "DUP=first", "DUP=second", "EQ=a=b", "NOEQUALS", "lower=1"})
	var rows []map[string]any
	for _, k := range []string{"TERM", "EMPTY", "DUP", "EQ", "NOEQUALS", "MISSING", "lower", "LOWER", ""} {
		val, ok := env.LookupEnv(k)
		rows = append(rows, map[string]any{"key": k, "Getenv": env.Getenv(k), "LookupEnv_value": val, "LookupEnv_found": ok})
	}
	o.json("unit/env_msg.json", map[string]any{"environ": []string(env), "lookups": rows}, "RT-015",
		"EnvMsg.Getenv/LookupEnv over a fixed environ (duplicates, empty values, '=' in values, missing keys)")
}

func cmdKind(cmd tea.Cmd) any {
	if cmd == nil {
		return "nil"
	}
	msg := cmd()
	rv := reflect.ValueOf(msg)
	t := fmt.Sprintf("%T", msg)
	if rv.Kind() == reflect.Slice {
		var inner []any
		for i := 0; i < rv.Len(); i++ {
			c, _ := rv.Index(i).Interface().(tea.Cmd)
			inner = append(inner, cmdKind(c))
		}
		return map[string]any{"type": t, "len": rv.Len(), "children": inner}
	}
	return map[string]any{"type": t, "msg": fmt.Sprintf("%v", msg)}
}

type namedMsg string

func genCommands(o *outputs) {
	a := func() tea.Msg { return namedMsg("a") }
	b := func() tea.Msg { return namedMsg("b") }
	cases := []struct {
		name string
		cmds []tea.Cmd
	}{
		{"no cmds", nil},
		{"single nil", []tea.Cmd{nil}},
		{"all nil", []tea.Cmd{nil, nil, nil}},
		{"single cmd", []tea.Cmd{a}},
		{"single cmd among nils", []tea.Cmd{nil, a, nil}},
		{"two cmds", []tea.Cmd{a, b}},
		{"mixed nil cmds", []tea.Cmd{nil, tea.Quit, nil, tea.Quit, nil, nil}},
		{"nested batch", []tea.Cmd{a, tea.Batch(a, b)}},
		{"nested sequence", []tea.Cmd{a, tea.Sequence(a, b)}},
	}
	var rows []map[string]any
	for _, c := range cases {
		rows = append(rows, map[string]any{"case": c.name, "Batch": cmdKind(tea.Batch(c.cmds...)), "Sequence": cmdKind(tea.Sequence(c.cmds...))})
	}
	o.json("unit/batch_sequence_compaction.json", rows, "RT-034,RT-036,RT-037",
		"Batch/Sequence drop nil cmds: 0 valid -> nil, 1 -> that cmd (its msg shown), else BatchMsg/sequenceMsg of the remaining cmds")
}

func genLogPrefix(o *outputs) {
	dir, err := os.MkdirTemp("", "bt-golden-log")
	if err != nil {
		o.fail("tempdir: %v", err)
		return
	}
	defer os.RemoveAll(dir)
	var rows []map[string]any
	for i, prefix := range []string{"", "debug", "debug ", "debug\t", "debug:", "日本", "x\n", "trailing nbsp "} {
		path := filepath.Join(dir, fmt.Sprintf("log%d.txt", i))
		lg := log.New(os.Stderr, "", 0)
		f, err := tea.LogToFileWith(path, prefix, lg)
		if err != nil {
			o.fail("LogToFileWith: %v", err)
			return
		}
		lg.Print("message")
		_ = f.Close()
		b, _ := os.ReadFile(path)
		st, _ := os.Stat(path)
		rows = append(rows, map[string]any{"prefix": prefix, "logger_prefix": lg.Prefix(), "file_content": string(b), "file_mode": fmt.Sprintf("%#o", st.Mode().Perm())})
	}
	// Append mode: a second LogToFileWith on the same file keeps old content.
	path := filepath.Join(dir, "append.txt")
	for _, msg := range []string{"first", "second"} {
		lg := log.New(os.Stderr, "", 0)
		f, err := tea.LogToFileWith(path, "p", lg)
		if err != nil {
			o.fail("LogToFileWith: %v", err)
			return
		}
		lg.Print(msg)
		_ = f.Close()
	}
	b, _ := os.ReadFile(path)
	o.json("unit/log_to_file.json", map[string]any{"prefix_cases": rows, "append_two_opens": strings.Split(string(b), "\n")}, "RT-156,RT-157,RT-158",
		"LogToFileWith with log.New(_, \"\", 0): prefix gets a trailing space unless it ends in whitespace; file opened append/create 0600")
}
