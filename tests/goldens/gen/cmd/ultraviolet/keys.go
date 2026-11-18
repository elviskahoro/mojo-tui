package main

import (
	"reflect"

	uv "github.com/charmbracelet/ultraviolet"
)

func compactKey(k uv.Key) obj {
	o := obj{"code": int(k.Code), "keystroke": strJSON(k.Keystroke())}
	if k.Mod != 0 {
		o["mod"] = int(k.Mod)
	}
	if k.Text != "" {
		o["text"] = strJSON(k.Text)
	}
	if k.ShiftedCode != 0 {
		o["shifted_code"] = int(k.ShiftedCode)
	}
	if k.BaseCode != 0 {
		o["base_code"] = int(k.BaseCode)
	}
	return o
}

func genKeyTable(g *generator) {
	base := buildKeysTable(0, scanTerm, false)
	var cases []obj
	for _, seq := range sortedKeys(base) {
		k := base[seq]
		c := obj{"seq": bytesJSON([]byte(seq)), "key": compactKey(k)}
		// What the stateless decoder makes of the same bytes (one call).
		var dec uv.EventDecoder
		n, ev := dec.Decode([]byte(seq))
		evs := flatten(ev)
		agrees := n == len(seq) && len(evs) == 1 && reflect.DeepEqual(evs[0], uv.KeyPressEvent(k))
		c["decoder_agrees"] = agrees
		if !agrees {
			c["decoder"] = obj{"n": n, "event": eventJSON(ev)}
		}
		cases = append(cases, c)
	}
	g.writeCases("keytable/default.json", "TERM-057,TERM-058",
		"the scanner's sequence->key lookup table with no legacy flags (no terminfo), sorted by sequence; decoder_agrees tells whether EventDecoder.Decode alone yields the same KeyPress",
		obj{"title": "default key lookup table", "count": len(base), "terminfo": false,
			"format": "seq = table key bytes; key = Key fields (code, keystroke, mod, text...). decoder present only when the stateless decoder disagrees."},
		cases)

	flagSets := []struct {
		name string
		f    uv.LegacyKeyEncoding
	}{
		{"ctrl_at", uv.LegacyKeyEncoding(0).CtrlAt(true)},
		{"ctrl_i", uv.LegacyKeyEncoding(0).CtrlI(true)},
		{"ctrl_m", uv.LegacyKeyEncoding(0).CtrlM(true)},
		{"ctrl_open_bracket", uv.LegacyKeyEncoding(0).CtrlOpenBracket(true)},
		{"backspace", uv.LegacyKeyEncoding(0).Backspace(true)},
		{"find", uv.LegacyKeyEncoding(0).Find(true)},
		{"select", uv.LegacyKeyEncoding(0).Select(true)},
		{"fkeys", uv.LegacyKeyEncoding(0).FKeys(true)},
	}
	var diffs []obj
	for _, fs := range flagSets {
		t := buildKeysTable(fs.f, scanTerm, false)
		added, changed, removed := []obj{}, []obj{}, []obj{}
		for _, seq := range sortedKeys(t) {
			k := t[seq]
			bk, ok := base[seq]
			switch {
			case !ok:
				added = append(added, obj{"seq": bytesJSON([]byte(seq)), "key": compactKey(k)})
			case !reflect.DeepEqual(bk, k):
				changed = append(changed, obj{"seq": bytesJSON([]byte(seq)), "from": compactKey(bk), "to": compactKey(k)})
			}
		}
		for _, seq := range sortedKeys(base) {
			if _, ok := t[seq]; !ok {
				removed = append(removed, obj{"seq": bytesJSON([]byte(seq)), "key": compactKey(base[seq])})
			}
		}
		diffs = append(diffs, obj{"flags": fs.name, "bits": int(fs.f), "count": len(t), "added": added, "changed": changed, "removed": removed})
	}
	g.writeJSON("keytable/legacy_flag_diffs.json", diffs, "TERM-042,TERM-057,TERM-058",
		"how each LegacyKeyEncoding flag changes the lookup table relative to keytable/default.json (added/changed/removed sequences); FKeys only affects terminfo-derived keys, so it changes nothing here")
}

var allMods = uv.ModCtrl | uv.ModAlt | uv.ModShift | uv.ModMeta | uv.ModHyper | uv.ModSuper

func genKeys(g *generator) {
	// Every named key code plus representative runes, under each modifier set.
	var codes []rune
	for c := uv.KeyUp; c <= uv.KeyIsoLevel5Shift; c++ {
		codes = append(codes, c)
	}
	codes = append(codes, uv.KeyBackspace, uv.KeyTab, uv.KeyEnter, uv.KeyEscape, uv.KeySpace, 'a', 'A', '1', '/', '[', '@', 'é', 0x1F600, uv.KeyExtended, 0)
	mods := []uv.KeyMod{0, uv.ModShift, uv.ModAlt, uv.ModCtrl, uv.ModMeta, uv.ModHyper, uv.ModSuper, uv.ModCapsLock, uv.ModNumLock, uv.ModScrollLock,
		uv.ModCtrl | uv.ModAlt, uv.ModCtrl | uv.ModShift, allMods, allMods | uv.ModCapsLock | uv.ModNumLock}
	var cases []obj
	for _, c := range codes {
		row := obj{"code": int(c)}
		ks := []any{}
		for _, m := range mods {
			ks = append(ks, strJSON(uv.Key{Code: c, Mod: m}.Keystroke()))
		}
		row["keystrokes"] = ks
		cases = append(cases, row)
	}
	modBits := []int{}
	for _, m := range mods {
		modBits = append(modBits, int(m))
	}
	g.writeCases("keys/keystroke_codes.json", "TERM-068",
		"Key{Code, Mod}.Keystroke() for every named key code and sample runes under 14 modifier sets (modifier order ctrl,alt,shift,meta,hyper,super; lock mods never printed)",
		obj{"title": "keystroke names", "mods": modBits, "format": "keystrokes[i] is the keystroke for mods[i]"}, cases)

	// String() vs Keystroke() with text, shifted and base codes.
	specials := []uv.Key{
		{Code: 'a', Text: "a"},
		{Code: 'a', Text: "A", ShiftedCode: 'A', Mod: uv.ModShift},
		{Code: 'a', Mod: uv.ModShift},
		{Code: 'a', Mod: uv.ModCtrl},
		{Code: 'a', Text: "A", Mod: uv.ModCapsLock},
		{Code: uv.KeySpace, Text: " "},
		{Code: uv.KeySpace, Mod: uv.ModCtrl},
		{Code: uv.KeyExtended, Text: "👨\u200d👩\u200d👧"},
		{Code: uv.KeyExtended, Text: "é", Mod: uv.ModAlt},
		{Code: 'ф', BaseCode: 'a', Text: "ф"},
		{Code: 'ф', BaseCode: 'a', Mod: uv.ModCtrl},
		{Code: 'q', BaseCode: 'a', Mod: uv.ModCtrl},
		{Code: uv.KeyEnter, Text: "\r"},
		{Code: uv.KeyTab, Text: "\t"},
		{Code: uv.KeyLeftCtrl, Mod: uv.ModCtrl},
		{Code: uv.KeyRightAlt, Mod: uv.ModAlt | uv.ModCtrl},
		{Code: uv.KeyLeftShift, Mod: uv.ModShift},
		{Code: uv.KeyLeftSuper, Mod: uv.ModSuper | uv.ModShift},
		{Code: uv.KeyRightHyper, Mod: uv.ModHyper},
		{Code: uv.KeyLeftMeta, Mod: uv.ModMeta},
		{Code: '1', Text: "!", ShiftedCode: '!', Mod: uv.ModShift},
		{Code: '/', Text: "?", ShiftedCode: '?', Mod: uv.ModShift},
		{Code: 'a', Text: "a", IsRepeat: true},
		{},
	}
	var sc []obj
	for _, k := range specials {
		sc = append(sc, keyJSON("Key", k))
	}
	g.writeCases("keys/string_and_keystroke.json", "TERM-068",
		"Key.String() (text unless empty or space) vs Key.Keystroke() for keys with text, shifted/base codes, multi-rune text and modifier keys",
		obj{"title": "Key.String and Key.Keystroke"}, sc)

	// MatchString matrix.
	keys := []uv.Key{
		{Code: 'a', Text: "a"},
		{Code: 'a', Text: "A", ShiftedCode: 'A', Mod: uv.ModShift},
		{Code: 'a', Mod: uv.ModShift},
		{Code: 'a', Text: "A", Mod: uv.ModCapsLock},
		{Code: 'a', Mod: uv.ModCtrl},
		{Code: 'a', Mod: uv.ModCtrl | uv.ModAlt},
		{Code: 'a', Mod: uv.ModCtrl | uv.ModCapsLock},
		{Code: uv.KeyEnter},
		{Code: uv.KeyEnter, Mod: uv.ModShift},
		{Code: uv.KeyTab, Mod: uv.ModShift},
		{Code: uv.KeySpace, Text: " "},
		{Code: uv.KeySpace, Mod: uv.ModCtrl},
		{Code: uv.KeyUp, Mod: uv.ModAlt},
		{Code: uv.KeyF1},
		{Code: uv.KeyF13},
		{Code: '1', Text: "!", ShiftedCode: '!', Mod: uv.ModShift},
		{Code: uv.KeyExtended, Text: "👍🏽"},
		{Code: 'é', Text: "é"},
		{Code: uv.KeyEscape},
		{Code: 'c', Mod: uv.ModSuper | uv.ModHyper | uv.ModMeta},
	}
	specs := []string{
		"a", "A", "shift+a", "capslock+a", "ctrl+a", "alt+ctrl+a", "ctrl+alt+a", "ctrl+capslock+a", "enter", "shift+enter",
		"shift+tab", "space", " ", "ctrl+space", "alt+up", "f1", "f13", "!", "shift+1", "👍🏽", "é", "esc", "escape",
		"super+hyper+meta+c", "meta+c", "ctrl+", "+", "", "numlock+a", "scrolllock+a",
	}
	var mc []obj
	for _, k := range keys {
		matched := []string{}
		for _, s := range specs {
			if k.MatchString(s) {
				matched = append(matched, s)
			}
		}
		mc = append(mc, obj{"key": keyJSON("Key", k), "matches": matched})
	}
	g.writeCases("keys/match_string.json", "TERM-069",
		"Key.MatchString: for each key, which of the specs match (any spec not listed does not match)",
		obj{"title": "Key.MatchString", "specs": specs}, mc)

	// Mouse strings.
	var ms []obj
	for b := 0; b <= 12; b++ {
		row := obj{"button": b}
		ss := []string{}
		for _, m := range mods {
			ss = append(ss, uv.Mouse{Button: uv.MouseButton(b), Mod: m}.String())
		}
		row["strings"] = ss
		row["button_string"] = uv.MouseButton(b).String()
		ms = append(ms, row)
	}
	g.writeCases("keys/mouse_string.json", "TERM-077",
		"Mouse{Button, Mod}.String() for buttons 0-12 under the same 14 modifier sets as keystroke_codes.json (only ctrl, alt, shift are printed)",
		obj{"title": "Mouse.String", "mods": modBits}, ms)

	// MousePixelToCell.
	var px []obj
	for _, c := range []struct {
		x, y int
		ws   uv.Winsize
	}{
		{0, 0, uv.Winsize{Row: 24, Col: 80, Xpixel: 800, Ypixel: 480}},
		{9, 19, uv.Winsize{Row: 24, Col: 80, Xpixel: 800, Ypixel: 480}},
		{10, 20, uv.Winsize{Row: 24, Col: 80, Xpixel: 800, Ypixel: 480}},
		{799, 479, uv.Winsize{Row: 24, Col: 80, Xpixel: 800, Ypixel: 480}},
		{100, 100, uv.Winsize{Row: 24, Col: 80}},
		{100, 100, uv.Winsize{Row: 24, Col: 80, Xpixel: 800}},
		{100, 100, uv.Winsize{Row: 24, Col: 80, Ypixel: 480}},
		{1000, 1000, uv.Winsize{Row: 50, Col: 200, Xpixel: 1601, Ypixel: 999}},
	} {
		m := uv.MousePixelToCell(uv.Mouse{X: c.x, Y: c.y, Button: uv.MouseLeft, Mod: uv.ModCtrl}, &c.ws)
		px = append(px, obj{
			"in":      obj{"x": c.x, "y": c.y},
			"winsize": obj{"row": c.ws.Row, "col": c.ws.Col, "xpixel": c.ws.Xpixel, "ypixel": c.ws.Ypixel},
			"out":     obj{"x": m.X, "y": m.Y, "button": int(m.Button), "mod": int(m.Mod)},
		})
	}
	g.writeCases("keys/mouse_pixel_to_cell.json", "TERM-076",
		"MousePixelToCell scaling (integer division; 0 when a pixel dimension is 0); button and mods preserved",
		obj{"title": "MousePixelToCell"}, px)
}
