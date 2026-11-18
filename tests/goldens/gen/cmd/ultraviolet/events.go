package main

import (
	"encoding/hex"
	"fmt"
	"image/color"
	"reflect"
	"sort"
	"unicode/utf8"

	uv "github.com/charmbracelet/ultraviolet"
	"github.com/charmbracelet/x/ansi"
)

// obj is a JSON object; encoding/json sorts map keys, so output is stable.
type obj = map[string]any

// bytesJSON describes a byte string losslessly: hex is canonical, repr is a
// Go-quoted rendering for humans.
func bytesJSON(b []byte) obj {
	return obj{"hex": hex.EncodeToString(b), "repr": fmt.Sprintf("%q", b)}
}

// strJSON returns s as a JSON string if it is valid UTF-8, else a bytes
// object (JSON strings cannot carry invalid UTF-8).
func strJSON(s string) any {
	if utf8.ValidString(s) {
		return s
	}
	return bytesJSON([]byte(s))
}

var modNames = []struct {
	m    uv.KeyMod
	name string
}{
	{uv.ModShift, "shift"},
	{uv.ModAlt, "alt"},
	{uv.ModCtrl, "ctrl"},
	{uv.ModMeta, "meta"},
	{uv.ModHyper, "hyper"},
	{uv.ModSuper, "super"},
	{uv.ModCapsLock, "capslock"},
	{uv.ModNumLock, "numlock"},
	{uv.ModScrollLock, "scrolllock"},
}

func modList(m uv.KeyMod) []string {
	out := []string{}
	for _, n := range modNames {
		if m&n.m != 0 {
			out = append(out, n.name)
		}
	}
	return out
}

// codeName names a key code: the upstream keystroke of the bare code.
func codeName(r rune) string {
	if r == 0 {
		return ""
	}
	return uv.Key{Code: r}.Keystroke()
}

func keyJSON(typ string, k uv.Key) obj {
	o := obj{
		"type":      typ,
		"code":      int(k.Code),
		"code_name": codeName(k.Code),
		"text":      strJSON(k.Text),
		"mod":       int(k.Mod),
		"mods":      modList(k.Mod),
		"string":    strJSON(k.String()),
		"keystroke": strJSON(k.Keystroke()),
	}
	if k.ShiftedCode != 0 {
		o["shifted_code"] = int(k.ShiftedCode)
	}
	if k.BaseCode != 0 {
		o["base_code"] = int(k.BaseCode)
	}
	if k.IsRepeat {
		o["is_repeat"] = true
	}
	return o
}

var mouseButtonNames = map[uv.MouseButton]string{}

func init() {
	for b := 0; b <= 11; b++ {
		mouseButtonNames[uv.MouseButton(b)] = uv.Mouse{Button: uv.MouseButton(b)}.String()
	}
}

func mouseJSON(typ string, m uv.Mouse, s string) obj {
	return obj{
		"type":        typ,
		"x":           m.X,
		"y":           m.Y,
		"button":      int(m.Button),
		"button_name": mouseButtonNames[m.Button],
		"mod":         int(m.Mod),
		"mods":        modList(m.Mod),
		"string":      s,
	}
}

func colorJSON(c color.Color) any {
	if c == nil {
		return nil
	}
	r, g, b, a := c.RGBA()
	return obj{
		"go_type": fmt.Sprintf("%T", c),
		"rgba":    fmt.Sprintf("#%02x%02x%02x%02x", r>>8, g>>8, b>>8, a>>8),
	}
}

func intsJSON(v []int) []int {
	if v == nil {
		return []int{}
	}
	return v
}

// eventJSON converts one decoded event into a JSON object with a "type" tag.
func eventJSON(e uv.Event) obj {
	switch e := e.(type) {
	case nil:
		return obj{"type": "nil"}
	case uv.KeyPressEvent:
		return keyJSON("KeyPress", uv.Key(e))
	case uv.KeyReleaseEvent:
		return keyJSON("KeyRelease", uv.Key(e))
	case uv.MouseClickEvent:
		return mouseJSON("MouseClick", uv.Mouse(e), e.String())
	case uv.MouseReleaseEvent:
		return mouseJSON("MouseRelease", uv.Mouse(e), e.String())
	case uv.MouseWheelEvent:
		return mouseJSON("MouseWheel", uv.Mouse(e), e.String())
	case uv.MouseMotionEvent:
		return mouseJSON("MouseMotion", uv.Mouse(e), e.String())
	case uv.UnknownEvent:
		return obj{"type": "Unknown", "kind": "raw", "bytes": bytesJSON([]byte(e))}
	case uv.UnknownCsiEvent:
		return obj{"type": "Unknown", "kind": "csi", "bytes": bytesJSON([]byte(e))}
	case uv.UnknownSs3Event:
		return obj{"type": "Unknown", "kind": "ss3", "bytes": bytesJSON([]byte(e))}
	case uv.UnknownOscEvent:
		return obj{"type": "Unknown", "kind": "osc", "bytes": bytesJSON([]byte(e))}
	case uv.UnknownDcsEvent:
		return obj{"type": "Unknown", "kind": "dcs", "bytes": bytesJSON([]byte(e))}
	case uv.UnknownSosEvent:
		return obj{"type": "Unknown", "kind": "sos", "bytes": bytesJSON([]byte(e))}
	case uv.UnknownPmEvent:
		return obj{"type": "Unknown", "kind": "pm", "bytes": bytesJSON([]byte(e))}
	case uv.UnknownApcEvent:
		return obj{"type": "Unknown", "kind": "apc", "bytes": bytesJSON([]byte(e))}
	case uv.MultiEvent:
		evs := []obj{}
		for _, x := range e {
			evs = append(evs, eventJSON(x))
		}
		return obj{"type": "Multi", "events": evs}
	case uv.WindowSizeEvent:
		return obj{"type": "WindowSize", "width": e.Width, "height": e.Height}
	case uv.PixelSizeEvent:
		return obj{"type": "PixelSize", "width": e.Width, "height": e.Height}
	case uv.CellSizeEvent:
		return obj{"type": "CellSize", "width": e.Width, "height": e.Height}
	case uv.CursorPositionEvent:
		return obj{"type": "CursorPosition", "x": e.X, "y": e.Y}
	case uv.FocusEvent:
		return obj{"type": "Focus"}
	case uv.BlurEvent:
		return obj{"type": "Blur"}
	case uv.DarkColorSchemeEvent:
		return obj{"type": "DarkColorScheme"}
	case uv.LightColorSchemeEvent:
		return obj{"type": "LightColorScheme"}
	case uv.PasteEvent:
		return obj{"type": "Paste", "content": strJSON(e.Content)}
	case uv.PasteStartEvent:
		return obj{"type": "PasteStart"}
	case uv.PasteEndEvent:
		return obj{"type": "PasteEnd"}
	case uv.TerminalVersionEvent:
		return obj{"type": "TerminalVersion", "name": strJSON(e.Name)}
	case uv.ModifyOtherKeysEvent:
		return obj{"type": "ModifyOtherKeys", "mode": e.Mode}
	case uv.KittyGraphicsEvent:
		return obj{"type": "KittyGraphics", "options": structJSON(e.Options), "payload": bytesJSON(e.Payload)}
	case uv.KeyboardEnhancementsEvent:
		return obj{"type": "KeyboardEnhancements", "flags": e.Flags}
	case uv.PrimaryDeviceAttributesEvent:
		return obj{"type": "PrimaryDeviceAttributes", "params": intsJSON(e)}
	case uv.SecondaryDeviceAttributesEvent:
		return obj{"type": "SecondaryDeviceAttributes", "params": intsJSON(e)}
	case uv.TertiaryDeviceAttributesEvent:
		return obj{"type": "TertiaryDeviceAttributes", "unit_id": strJSON(string(e))}
	case uv.ModeReportEvent:
		o := obj{"type": "ModeReport", "value": int(e.Value)}
		switch m := e.Mode.(type) {
		case ansi.DECMode:
			o["mode"], o["private"] = int(m), true
		case ansi.ANSIMode:
			o["mode"], o["private"] = int(m), false
		case nil:
			o["mode"] = nil
		default:
			o["mode"], o["mode_go_type"] = m.Mode(), fmt.Sprintf("%T", m)
		}
		return o
	case uv.ForegroundColorEvent:
		return obj{"type": "ForegroundColor", "color": colorJSON(e.Color), "string": try(func() any { return e.String() }), "is_dark": try(func() any { return e.IsDark() })}
	case uv.BackgroundColorEvent:
		return obj{"type": "BackgroundColor", "color": colorJSON(e.Color), "string": try(func() any { return e.String() }), "is_dark": try(func() any { return e.IsDark() })}
	case uv.CursorColorEvent:
		return obj{"type": "CursorColor", "color": colorJSON(e.Color), "string": try(func() any { return e.String() }), "is_dark": try(func() any { return e.IsDark() })}
	case uv.WindowOpEvent:
		return obj{"type": "WindowOp", "op": e.Op, "args": intsJSON(e.Args)}
	case uv.CapabilityEvent:
		return obj{"type": "Capability", "content": strJSON(e.Content)}
	case uv.ClipboardEvent:
		sel := ""
		if e.Selection != 0 {
			sel = string(rune(e.Selection))
		}
		return obj{"type": "Clipboard", "content": strJSON(e.Content), "selection": sel}
	case uv.ProgramStatusSupportEvent:
		return obj{"type": "ProgramStatusSupport"}
	}
	// Unexported types (e.g. ignoredEvent) or anything new upstream.
	t := reflect.TypeOf(e)
	o := obj{"type": "go:" + t.String()}
	if t.Name() == "ignoredEvent" {
		// A cancelled/ignored sequence: consumed, delivers nothing (TERM-100).
		o["type"] = "Ignored"
	}
	if t.Kind() == reflect.String {
		o["bytes"] = bytesJSON([]byte(reflect.ValueOf(e).String()))
	}
	return o
}

// structJSON dumps the non-zero exported fields of a struct, sorted by name.
func structJSON(v any) obj {
	o := obj{}
	rv := reflect.ValueOf(v)
	rt := rv.Type()
	for i := 0; i < rt.NumField(); i++ {
		f := rt.Field(i)
		if !f.IsExported() || rv.Field(i).IsZero() {
			continue
		}
		o[f.Name] = fmt.Sprint(rv.Field(i).Interface())
	}
	return o
}

// flatten turns a decoded event into the list delivered to the app:
// MultiEvent is expanded and nil (ignored) yields nothing.
func flatten(e uv.Event) []uv.Event {
	switch e := e.(type) {
	case nil:
		return nil
	case uv.MultiEvent:
		return []uv.Event(e)
	}
	return []uv.Event{e}
}

func eventsJSON(evs []uv.Event) []obj {
	out := []obj{}
	for _, e := range evs {
		out = append(out, eventJSON(e))
	}
	return out
}

func sortedKeys[V any](m map[string]V) []string {
	ks := make([]string, 0, len(m))
	for k := range m {
		ks = append(ks, k)
	}
	sort.Strings(ks)
	return ks
}

// try calls f and returns its result, or {"panic": message} if upstream
// panics (e.g. String() on a colour event whose colour is nil).
func try(f func() any) (v any) {
	defer func() {
		if r := recover(); r != nil {
			v = obj{"panic": fmt.Sprint(r)}
		}
	}()
	return f()
}
