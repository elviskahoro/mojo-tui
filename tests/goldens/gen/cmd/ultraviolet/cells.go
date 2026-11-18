package main

import (
	"fmt"
	"image/color"
	"strings"

	"github.com/charmbracelet/colorprofile"
	uv "github.com/charmbracelet/ultraviolet"
	"github.com/charmbracelet/x/ansi"
)

// ---------- helpers ----------

func styleJSON(s uv.Style) any {
	if s.IsZero() {
		return nil
	}
	o := obj{"sgr": s.String()}
	if s.Attrs != 0 {
		o["attrs"] = int(s.Attrs)
	}
	if s.Underline != 0 {
		o["underline"] = int(s.Underline)
	}
	if s.Fg != nil {
		o["fg"] = colorJSON(s.Fg)
	}
	if s.Bg != nil {
		o["bg"] = colorJSON(s.Bg)
	}
	if s.UnderlineColor != nil {
		o["ul_color"] = colorJSON(s.UnderlineColor)
	}
	return o
}

// cellJSON: [content, width] for plain cells, an object otherwise.
func cellJSON(c *uv.Cell) any {
	if c == nil {
		return nil
	}
	if c.Style.IsZero() && c.Link.IsZero() {
		return []any{strJSON(c.Content), c.Width}
	}
	o := obj{"c": strJSON(c.Content), "w": c.Width}
	if !c.Style.IsZero() {
		o["style"] = styleJSON(c.Style)
	}
	if !c.Link.IsZero() {
		o["link"] = obj{"url": c.Link.URL, "params": c.Link.Params}
	}
	return o
}

type cellGrid interface {
	Bounds() uv.Rectangle
	CellAt(x, y int) *uv.Cell
}

// gridJSON dumps every cell, row by row.
func gridJSON(b cellGrid) []any {
	r := b.Bounds()
	rows := []any{}
	for y := r.Min.Y; y < r.Max.Y; y++ {
		row := []any{}
		for x := r.Min.X; x < r.Max.X; x++ {
			row = append(row, cellJSON(b.CellAt(x, y)))
		}
		rows = append(rows, row)
	}
	return rows
}

func bufferJSON(b *uv.Buffer) obj {
	lines := []string{}
	renders := []string{}
	for y := 0; y < b.Height(); y++ {
		lines = append(lines, b.Line(y).String())
		renders = append(renders, b.Line(y).Render())
	}
	return obj{"width": b.Width(), "height": b.Height(), "lines": lines, "line_renders": renders, "cells": gridJSON(b)}
}

func touchedJSON(rb *uv.RenderBuffer) any {
	out := []any{}
	for _, t := range rb.Touched {
		if t == nil {
			out = append(out, nil)
			continue
		}
		out = append(out, []int{t.FirstCell, t.LastCell})
	}
	return out
}

func rgb(r, g, b uint8) color.Color { return color.RGBA{r, g, b, 0xff} }

// ---------- events ----------

func genEvents(g *generator) {
	var cases []obj
	add := func(name string, e uv.Event, extra obj) {
		c := obj{"name": name, "event": eventJSON(e)}
		if s, ok := e.(fmt.Stringer); ok {
			c["string"] = try(func() any { return strJSON(s.String()) })
		}
		for k, v := range extra {
			c[k] = v
		}
		cases = append(cases, c)
	}
	add("unknown", uv.UnknownEvent("\x1b[?"), nil)
	add("unknown csi", uv.UnknownCsiEvent("\x1b[z"), nil)
	add("unknown osc", uv.UnknownOscEvent("\x1b]0;x\x07"), nil)
	add("unknown dcs", uv.UnknownDcsEvent("\x1bPx\x1b\\"), nil)
	add("unknown sos", uv.UnknownSosEvent("\x1bXx\x1b\\"), nil)
	add("unknown pm", uv.UnknownPmEvent("\x1b^x\x1b\\"), nil)
	add("unknown apc", uv.UnknownApcEvent("\x1b_x\x1b\\"), nil)
	add("multi", uv.MultiEvent{uv.KeyPressEvent{Code: 'a', Text: "a"}, uv.FocusEvent{}, uv.UnknownCsiEvent("\x1b[z")}, nil)
	add("multi empty", uv.MultiEvent{}, nil)
	for _, s := range []uv.Event{uv.WindowSizeEvent{Width: 80, Height: 24}, uv.PixelSizeEvent{Width: 800, Height: 600}, uv.CellSizeEvent{Width: 8, Height: 16}} {
		var b uv.Rectangle
		switch s := s.(type) {
		case uv.WindowSizeEvent:
			b = s.Bounds()
		case uv.PixelSizeEvent:
			b = s.Bounds()
		case uv.CellSizeEvent:
			b = s.Bounds()
		}
		add("size bounds", s, obj{"bounds": []int{b.Min.X, b.Min.Y, b.Max.X, b.Max.Y}})
	}
	add("key press", uv.KeyPressEvent{Code: 'a', Mod: uv.ModCtrl}, obj{"match_ctrl_a": uv.KeyPressEvent{Code: 'a', Mod: uv.ModCtrl}.MatchString("ctrl+a")})
	add("key release", uv.KeyReleaseEvent{Code: uv.KeyEnter, Mod: uv.ModShift}, nil)
	add("key press text", uv.KeyPressEvent{Code: 'a', Text: "a"}, nil)
	add("key release text", uv.KeyReleaseEvent{Code: 'a', Text: "a"}, nil)
	add("mouse click", uv.MouseClickEvent{X: 1, Y: 2, Button: uv.MouseLeft, Mod: uv.ModCtrl | uv.ModShift}, nil)
	add("mouse release", uv.MouseReleaseEvent{Button: uv.MouseRight}, nil)
	add("mouse wheel", uv.MouseWheelEvent{Button: uv.MouseWheelDown, Mod: uv.ModAlt}, nil)
	add("mouse motion no button", uv.MouseMotionEvent{X: 3, Y: 4}, nil)
	add("mouse motion with button", uv.MouseMotionEvent{Button: uv.MouseLeft}, nil)
	add("paste", uv.PasteEvent{Content: "hello\nworld"}, nil)
	add("terminal version", uv.TerminalVersionEvent{Name: "kitty(0.36)"}, nil)
	add("capability", uv.CapabilityEvent{Content: "RGB"}, nil)
	add("clipboard", uv.ClipboardEvent{Content: "hi", Selection: uv.SystemClipboard}, obj{"clipboard": string(rune(uv.ClipboardEvent{Content: "hi", Selection: uv.SystemClipboard}.Clipboard()))})
	for _, c := range []struct {
		name string
		col  color.Color
	}{
		{"black", rgb(0, 0, 0)}, {"white", rgb(255, 255, 255)}, {"mid gray 0x80", rgb(0x80, 0x80, 0x80)}, {"gray 0x7f", rgb(0x7f, 0x7f, 0x7f)},
		{"pure blue", rgb(0, 0, 255)}, {"yellow", rgb(255, 255, 0)}, {"monokai bg #222222", rgb(0x22, 0x22, 0x22)}, {"monokai fg #f7f1ff", rgb(0xf7, 0xf1, 0xff)},
		{"ansi red", ansi.Red}, {"indexed 231", ansi.IndexedColor(231)}, {"nil", nil},
	} {
		add("fg "+c.name, uv.ForegroundColorEvent{Color: c.col}, nil)
		add("bg "+c.name, uv.BackgroundColorEvent{Color: c.col}, nil)
		add("cursor "+c.name, uv.CursorColorEvent{Color: c.col}, nil)
	}
	g.writeCases("events/event_methods.json", "TERM-088,TERM-077,TERM-068",
		"event String()/Bounds()/IsDark() results (IsDark: HSL lightness < 0.5, nil counts as dark). Upstream panics (recorded as {panic}) for String() of BackgroundColor/CursorColor and IsDark() of CursorColor when the colour is nil",
		obj{"title": "event methods"}, cases)

	// Keyboard enhancements.
	var ke []obj
	for f := -1; f <= 32; f++ {
		e := uv.KeyboardEnhancementsEvent{Flags: f}
		k := uv.NewKeyboardEnhancements(f)
		o := obj{
			"flags":                        f,
			"event_disambiguation":         e.SupportsKeyDisambiguation(),
			"event_key_releases":           e.SupportsKeyReleases(),
			"event_uniform_key_layout":     e.SupportsUniformKeyLayout(),
			"event_contains_1_and_2":       e.Contains(3),
			"new_keyboard_enhancements":    structJSON(*k),
			"new_keyboard_enhancements_rt": k.Flags(),
		}
		ke = append(ke, o)
	}
	all := uv.KeyboardEnhancements{ReportEventTypes: true, ReportAlternateKeys: true, ReportAllKeysAsEscapeCodes: true, ReportAssociatedText: true}
	ke = append(ke, obj{"struct": structJSON(all), "flags_of_struct": all.Flags()})
	g.writeCases("events/keyboard_enhancements.json", "TERM-065,TERM-066",
		"KeyboardEnhancementsEvent helpers and NewKeyboardEnhancements(flags)/Flags() round trip for flags -1..32",
		obj{"title": "keyboard enhancements"}, ke)
}

// ---------- cells and styles ----------

func sampleStyles() []struct {
	name string
	s    uv.Style
} {
	return []struct {
		name string
		s    uv.Style
	}{
		{"zero", uv.Style{}},
		{"bold", uv.Style{Attrs: uv.AttrBold}},
		{"faint", uv.Style{Attrs: uv.AttrFaint}},
		{"bold+faint", uv.Style{Attrs: uv.AttrBold | uv.AttrFaint}},
		{"italic", uv.Style{Attrs: uv.AttrItalic}},
		{"blink", uv.Style{Attrs: uv.AttrBlink}},
		{"rapid blink", uv.Style{Attrs: uv.AttrRapidBlink}},
		{"blink+rapid", uv.Style{Attrs: uv.AttrBlink | uv.AttrRapidBlink}},
		{"reverse", uv.Style{Attrs: uv.AttrReverse}},
		{"conceal", uv.Style{Attrs: uv.AttrConceal}},
		{"strike", uv.Style{Attrs: uv.AttrStrikethrough}},
		{"all attrs", uv.Style{Attrs: 0xff}},
		{"underline single", uv.Style{Underline: uv.UnderlineSingle}},
		{"underline double", uv.Style{Underline: uv.UnderlineDouble}},
		{"underline curly", uv.Style{Underline: uv.UnderlineCurly}},
		{"underline dotted", uv.Style{Underline: uv.UnderlineDotted}},
		{"underline dashed", uv.Style{Underline: uv.UnderlineDashed}},
		{"fg ansi red", uv.Style{Fg: ansi.Red}},
		{"fg ansi bright red", uv.Style{Fg: ansi.BrightRed}},
		{"bg ansi blue", uv.Style{Bg: ansi.Blue}},
		{"bg ansi bright white", uv.Style{Bg: ansi.BrightWhite}},
		{"fg indexed 208", uv.Style{Fg: ansi.IndexedColor(208)}},
		{"bg indexed 17", uv.Style{Bg: ansi.IndexedColor(17)}},
		{"fg rgb monokai purple", uv.Style{Fg: rgb(0x94, 0x8a, 0xe3)}},
		{"bg rgb monokai bg", uv.Style{Bg: rgb(0x22, 0x22, 0x22)}},
		{"fg rgb exact ansi", uv.Style{Fg: rgb(0x80, 0, 0)}},
		{"ul color rgb", uv.Style{Underline: uv.UnderlineCurly, UnderlineColor: rgb(0xfc, 0x61, 0x8d)}},
		{"ul color indexed", uv.Style{Underline: uv.UnderlineSingle, UnderlineColor: ansi.IndexedColor(9)}},
		{"ul color without underline", uv.Style{UnderlineColor: rgb(1, 2, 3)}},
		{"fg+bg+bold", uv.Style{Fg: rgb(0xf7, 0xf1, 0xff), Bg: rgb(0x22, 0x22, 0x22), Attrs: uv.AttrBold}},
		{"everything", uv.Style{Fg: rgb(1, 2, 3), Bg: ansi.IndexedColor(100), UnderlineColor: ansi.Green, Underline: uv.UnderlineDouble, Attrs: uv.AttrItalic | uv.AttrReverse}},
		{"fg rgba translucent", uv.Style{Fg: color.RGBA{0x40, 0x40, 0x40, 0x80}}},
	}
}

func genCells(g *generator) {
	styles := sampleStyles()

	// Style.String for each sample.
	var ss []obj
	for _, s := range styles {
		ss = append(ss, obj{"name": s.name, "style": styleJSON(s.s), "string": s.s.String(), "styled": s.s.Styled("x")})
	}
	g.writeCases("cell/style_string.json", "TERM-110,TERM-111",
		"Style.String() (full SGR) and Style.Styled(\"x\") for sample styles covering every attribute, underline style and colour kind",
		obj{"title": "Style.String"}, ss)

	// StyleDiff matrix.
	names := []string{}
	for _, s := range styles {
		names = append(names, s.name)
	}
	var diffs []obj
	for i := range styles {
		row := []string{}
		for j := range styles {
			from, to := styles[i].s, styles[j].s
			row = append(row, uv.StyleDiff(&from, &to))
		}
		diffs = append(diffs, obj{"from": styles[i].name, "to_diffs": row})
	}
	var nilFrom = styles[1].s
	diffs = append(diffs, obj{"special": "nil->nil", "diff": uv.StyleDiff(nil, nil)},
		obj{"special": "nil->bold", "diff": uv.StyleDiff(nil, &nilFrom)},
		obj{"special": "bold->nil", "diff": uv.StyleDiff(&nilFrom, nil)})
	g.writeCases("cell/style_diff.json", "TERM-111,TERM-142",
		"StyleDiff(from, to) for every pair of sample styles: to_diffs[j] is the SGR that moves from row style to styles[j]",
		obj{"title": "StyleDiff matrix", "styles": names}, diffs)

	// ConvertStyle per profile.
	profiles := []colorprofile.Profile{colorprofile.TrueColor, colorprofile.ANSI256, colorprofile.ANSI, colorprofile.Ascii, colorprofile.NoTTY}
	var cs []obj
	for _, s := range styles {
		row := obj{"name": s.name}
		for _, p := range profiles {
			c := uv.ConvertStyle(s.s, p)
			row[p.String()] = obj{"style": styleJSON(c), "string": c.String()}
		}
		cs = append(cs, row)
	}
	var links []obj
	for _, p := range profiles {
		l := uv.ConvertLink(uv.NewLink("https://example.com", "id=1"), p)
		links = append(links, obj{"profile": p.String(), "url": l.URL, "params": l.Params})
	}
	g.writeCases("cell/convert_style.json", "TERM-112",
		"ConvertStyle under each colour profile (TrueColor unchanged; ANSI256/ANSI downsample; Ascii drops colours; NoTTY drops everything) and ConvertLink",
		obj{"title": "ConvertStyle", "links": links}, cs)

	// NewCell and cell predicates.
	var nc []obj
	for _, s := range []string{"", " ", "a", "ab", "é", "é", "日", "日本", "😀", "👍🏽", "👨\u200d👩\u200d👧", "🇯🇵", "❤", "❤️", "\u200b", "\t", "\x1b", "กั", "́", "Ａ", "ｱ", "⌚", "☃"} {
		row := obj{"input": strJSON(s)}
		for _, m := range []struct {
			name string
			m    ansi.Method
		}{{"wcwidth", ansi.WcWidth}, {"grapheme", ansi.GraphemeWidth}} {
			c := uv.NewCell(m.m, s)
			row[m.name] = obj{"cell": cellJSON(c), "is_zero": c.IsZero(), "string_width": m.m.StringWidth(s)}
		}
		nc = append(nc, row)
	}
	g.writeCases("cell/new_cell.json", "TERM-106,TERM-107,TERM-114,TERM-115",
		"NewCell(method, s) keeps the first grapheme; width per method (wcwidth vs grapheme); string_width is the method's width of the whole input",
		obj{"title": "NewCell", "empty_cell": cellJSON(&uv.EmptyCell)}, nc)

	// Cell equality and IsZero (must terminate).
	type cellCase struct {
		name string
		a, b uv.Cell
	}
	ccs := []cellCase{
		{"equal plain", uv.Cell{Content: "a", Width: 1}, uv.Cell{Content: "a", Width: 1}},
		{"different content", uv.Cell{Content: "a", Width: 1}, uv.Cell{Content: "b", Width: 1}},
		{"different width", uv.Cell{Content: "a", Width: 1}, uv.Cell{Content: "a", Width: 2}},
		{"same color different types", uv.Cell{Content: "a", Width: 1, Style: uv.Style{Fg: ansi.Red}}, uv.Cell{Content: "a", Width: 1, Style: uv.Style{Fg: color.RGBA{0x80, 0, 0, 0xff}}}},
		{"rgb vs rgba same value", uv.Cell{Content: "a", Width: 1, Style: uv.Style{Fg: ansi.RGBColor{R: 1, G: 2, B: 3}}}, uv.Cell{Content: "a", Width: 1, Style: uv.Style{Fg: rgb(1, 2, 3)}}},
		{"nil vs black", uv.Cell{Content: "a", Width: 1}, uv.Cell{Content: "a", Width: 1, Style: uv.Style{Fg: rgb(0, 0, 0)}}},
		{"different link", uv.Cell{Content: "a", Width: 1, Link: uv.NewLink("a")}, uv.Cell{Content: "a", Width: 1, Link: uv.NewLink("b")}},
		{"link params", uv.Cell{Content: "a", Width: 1, Link: uv.NewLink("a", "id=1")}, uv.Cell{Content: "a", Width: 1, Link: uv.NewLink("a")}},
		{"zero vs empty", uv.Cell{}, uv.EmptyCell},
		{"zero vs zero", uv.Cell{}, uv.Cell{}},
		{"attrs differ", uv.Cell{Content: "a", Width: 1, Style: uv.Style{Attrs: uv.AttrBold}}, uv.Cell{Content: "a", Width: 1}},
		{"underline differs", uv.Cell{Content: "a", Width: 1, Style: uv.Style{Underline: uv.UnderlineCurly}}, uv.Cell{Content: "a", Width: 1, Style: uv.Style{Underline: uv.UnderlineSingle}}},
	}
	var eq []obj
	for _, c := range ccs {
		a, b := c.a, c.b
		eq = append(eq, obj{"name": c.name, "a": cellJSON(&a), "b": cellJSON(&b), "equal": a.Equal(&b), "a_is_zero": a.IsZero(), "b_is_zero": b.IsZero()})
	}
	g.writeCases("cell/equality.json", "TERM-106,TERM-108",
		"Cell.Equal (width, content, style by RGBA, link) and Cell.IsZero",
		obj{"title": "cell equality"}, eq)

	// Width tables: StyledString/StringWidth for both methods.
	var wt []obj
	for _, s := range []string{
		"abc", "日本語", "😀", "👍🏽", "👨\u200d👩\u200d👧\u200d👦", "🇯🇵🇺🇸", "❤️", "❤", "☃️", "é", "กั", "\u200b", "a\u200db", "Ａｂｃ", "ｱｲｳ",
		"⌚", "1️⃣", "🏳️\u200d🌈", "\u00ad", "한국어", "각", "Ω≈ç√", "\x1b[31mred\x1b[m", "tab\there", "😶\u200d🌫️", "🧑🏻\u200d💻",
	} {
		st := uv.NewStyledString(s)
		wt = append(wt, obj{"input": strJSON(s), "wcwidth": ansi.WcWidth.StringWidth(s), "grapheme": ansi.GraphemeWidth.StringWidth(s),
			"styled_wcwidth": st.WcWidth(), "styled_unicode_width": st.UnicodeWidth()})
	}
	g.writeCases("width/string_width.json", "TERM-114,TERM-115",
		"string widths under wcwidth and grapheme methods (and StyledString.WcWidth/UnicodeWidth) for emoji, ZWJ, VS16, flags, CJK, combining marks",
		obj{"title": "string width"}, wt)
}

// ---------- buffers ----------

func fillText(b interface{ SetCell(int, int, *uv.Cell) }, y int, s string) {
	x := 0
	for _, r := range s {
		c := uv.Cell{Content: string(r), Width: 1}
		b.SetCell(x, y, &c)
		x++
	}
}

func genBuffers(g *generator) {
	var cases []obj
	snap := func(name string, b *uv.Buffer, extra obj) {
		c := obj{"name": name, "buffer": bufferJSON(b)}
		for k, v := range extra {
			c[k] = v
		}
		cases = append(cases, c)
	}
	wide := func() *uv.Cell { return &uv.Cell{Content: "日", Width: 2} }
	red := uv.Style{Fg: ansi.Red}

	b := uv.NewBuffer(6, 1)
	b.SetCell(1, 0, wide())
	snap("wide cell writes zero placeholder", b, nil)

	b = uv.NewBuffer(6, 1)
	c := uv.Cell{Content: "日", Width: 2, Style: red}
	b.SetCell(1, 0, &c)
	b.SetCell(2, 0, &uv.Cell{Content: "x", Width: 1})
	snap("overwrite wide cell tail blanks the whole wide cell keeping style", b, nil)

	b = uv.NewBuffer(6, 1)
	b.SetCell(1, 0, &c)
	b.SetCell(1, 0, &uv.Cell{Content: "y", Width: 1})
	snap("overwrite wide cell head", b, nil)

	b = uv.NewBuffer(4, 1)
	cc := uv.Cell{Content: "😀", Width: 2, Style: red}
	b.SetCell(3, 0, &cc)
	snap("wide cell at right edge does not fit", b, nil)

	b = uv.NewBuffer(4, 1)
	fillText(b, 0, "abcd")
	b.SetCell(1, 0, nil)
	b.SetCell(10, 0, &uv.Cell{Content: "z", Width: 1})
	b.SetCell(-1, 0, &uv.Cell{Content: "z", Width: 1})
	snap("set nil writes EmptyCell; out of range is a no-op", b, nil)

	b = uv.NewBuffer(8, 1)
	fillText(b, 0, "ab  ")
	b.SetCell(5, 0, &uv.Cell{Content: " ", Width: 1, Style: uv.Style{Bg: ansi.Blue}})
	snap("trailing spaces trimmed by String but styled spaces rendered", b, nil)

	b = uv.NewBuffer(6, 1)
	l1 := uv.Cell{Content: "l", Width: 1, Link: uv.NewLink("https://a.example", "id=1")}
	b.SetCell(0, 0, &l1)
	b.SetCell(1, 0, &l1)
	b.SetCell(2, 0, &uv.Cell{Content: "i", Width: 1, Style: uv.Style{Attrs: uv.AttrItalic}, Link: uv.NewLink("https://a.example", "id=1")})
	b.SetCell(3, 0, &uv.Cell{Content: "n", Width: 1})
	b.SetCell(4, 0, wide())
	snap("line render with link, style and wide tail", b, nil)

	b = uv.NewBuffer(4, 3)
	fillText(b, 0, "abcd")
	fillText(b, 1, "efgh")
	fillText(b, 2, "ijkl")
	b.Resize(6, 2)
	snap("resize grow width, shrink height", b, nil)
	b.Resize(2, 4)
	snap("resize shrink width, grow height", b, nil)

	mk := func() *uv.Buffer {
		b := uv.NewBuffer(5, 5)
		for y, s := range []string{"00000", "11111", "22222", "33333", "44444"} {
			fillText(b, y, s)
		}
		return b
	}
	fill := &uv.Cell{Content: ".", Width: 1}
	b = mk()
	b.InsertLine(1, 2, nil)
	snap("InsertLine(1,2,nil)", b, nil)
	b = mk()
	b.InsertLine(3, 10, fill)
	snap("InsertLine(3,10,'.') clamps n", b, nil)
	b = mk()
	b.DeleteLine(1, 2, fill)
	snap("DeleteLine(1,2,'.')", b, nil)
	b = mk()
	b.InsertLineArea(1, 1, fill, uv.Rect(1, 1, 3, 3))
	snap("InsertLineArea(1,1,'.',Rect(1,1,3,3))", b, nil)
	b = mk()
	b.DeleteLineArea(1, 1, fill, uv.Rect(1, 1, 3, 3))
	snap("DeleteLineArea(1,1,'.',Rect(1,1,3,3))", b, nil)
	b = mk()
	b.InsertCell(1, 2, 2, nil)
	snap("InsertCell(1,2,2,nil)", b, nil)
	b = mk()
	b.DeleteCell(1, 2, 2, fill)
	snap("DeleteCell(1,2,2,'.')", b, nil)
	b = mk()
	b.InsertCellArea(1, 2, 1, fill, uv.Rect(0, 0, 3, 5))
	snap("InsertCellArea(1,2,1,'.',Rect(0,0,3,5))", b, nil)
	b = mk()
	b.DeleteCellArea(0, 2, 9, fill, uv.Rect(0, 0, 3, 5))
	snap("DeleteCellArea(0,2,9,'.',Rect(0,0,3,5)) clamps n", b, nil)
	b = mk()
	b.FillArea(&uv.Cell{Content: "#", Width: 1}, uv.Rect(3, 3, 10, 10))
	snap("FillArea clipped to bounds", b, nil)
	b = mk()
	b.FillArea(&uv.Cell{Content: "#", Width: 1}, uv.Rect(1, 1, 0, 0))
	snap("FillArea zero-size area is a no-op", b, nil)
	b = mk()
	b.ClearArea(uv.Rect(1, 1, 2, 2))
	snap("ClearArea", b, nil)
	b = mk()
	b.Fill(wide())
	snap("Fill with a wide cell", b, nil)
	b = mk()
	snap("CloneArea(Rect(1,1,2,3))", b.CloneArea(uv.Rect(1, 1, 2, 3)), nil)
	b = mk()
	b.Clear()
	snap("Clear", b, nil)

	g.writeCases("buffer/operations.json", "TERM-116,TERM-117,TERM-118,TERM-119,TERM-120,TERM-121,TERM-122,TERM-123,TERM-124",
		"Line/Buffer mutations: wide-cell placement and overwrite, nil and out-of-range sets, Line.String/Render, Resize, Insert/Delete Line/Cell [Area], Fill/Clear/Clone; cells rows use [content,width] or {c,w,style,link}; null = no cell",
		obj{"title": "buffer operations"}, cases)

	// RenderBuffer touched tracking.
	var tc []obj
	rb := uv.NewRenderBuffer(6, 4)
	tc = append(tc, obj{"step": "new 6x4", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.SetCell(2, 1, &uv.Cell{Content: "a", Width: 1})
	rb.SetCell(4, 1, &uv.Cell{Content: "b", Width: 1})
	tc = append(tc, obj{"step": "SetCell(2,1) SetCell(4,1)", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.SetCell(0, 3, wide())
	tc = append(tc, obj{"step": "SetCell(0,3,wide)", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.TouchLine(1, 2, 3)
	tc = append(tc, obj{"step": "TouchLine(1,2,3)", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.Touched = nil
	rb.InsertLine(1, 1, nil)
	tc = append(tc, obj{"step": "reset; InsertLine(1,1)", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.Touched = nil
	rb.DeleteCell(1, 0, 2, nil)
	tc = append(tc, obj{"step": "reset; DeleteCell(1,0,2)", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.Touched = nil
	rb.FillArea(fill, uv.Rect(2, 2, 2, 2))
	tc = append(tc, obj{"step": "reset; FillArea(Rect(2,2,2,2))", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.Touched = nil
	rb.Resize(8, 6)
	tc = append(tc, obj{"step": "reset; Resize(8,6)", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	rb.Touched = nil
	rb.Clear()
	tc = append(tc, obj{"step": "reset; Clear", "touched_lines": rb.TouchedLines(), "touched": touchedJSON(rb)})
	g.writeCases("buffer/render_buffer_touched.json", "TERM-125",
		"RenderBuffer touched ranges [FirstCell, LastCell] per line after each mutation (null = untouched line); 'reset' sets Touched = nil",
		obj{"title": "RenderBuffer touch tracking"}, tc)

	// Windows and views.
	var wc []obj
	root := uv.NewWindow(8, 4, nil)
	ss := uv.NewStyledString("root....\nroot....\nroot....\nroot....")
	ss.Draw(root, root.Bounds())
	view := root.NewView(2, 1, 4, 2)
	uv.NewStyledString("VVVV\nVVVV").Draw(view, view.Bounds())
	sub := root.NewWindow(1, 2, 3, 2)
	uv.NewStyledString("WWW\nWWW").Draw(sub, sub.Bounds())
	wc = append(wc, obj{"step": "root 8x4 + view(2,1,4,2) drawn V + window(1,2,3,2) drawn W", "root": gridJSON(root), "view_bounds": rectJSON(view.Bounds()), "window_bounds": rectJSON(sub.Bounds()), "window": gridJSON(sub), "view_has_parent": view.HasParent()})
	view.MoveTo(0, 0)
	wc = append(wc, obj{"step": "view.MoveTo(0,0)", "view_bounds": rectJSON(view.Bounds())})
	view.MoveBy(1, 1)
	wc = append(wc, obj{"step": "view.MoveBy(1,1)", "view_bounds": rectJSON(view.Bounds())})
	view.Resize(2, 2)
	wc = append(wc, obj{"step": "view.Resize(2,2)", "view_bounds": rectJSON(view.Bounds())})
	g.writeCases("buffer/windows.json", "TERM-126",
		"Window views share the parent buffer, windows own one; coordinates translate by origin; MoveTo/MoveBy/Resize bounds",
		obj{"title": "windows and views"}, wc)

	// TrimSpace.
	var ts []obj
	for _, s := range []string{"a  \nb \n  c  ", "  \n", "x", "a\t \n", ""} {
		ts = append(ts, obj{"input": s, "output": uv.TrimSpace(s)})
	}
	g.writeCases("buffer/trim_space.json", "TERM-127", "TrimSpace trims trailing spaces of each line", obj{"title": "TrimSpace"}, ts)

	// Borders.
	var bc []obj
	for _, bd := range []struct {
		name string
		b    uv.Border
	}{
		{"normal", uv.NormalBorder()}, {"rounded", uv.RoundedBorder()}, {"block", uv.BlockBorder()}, {"outer half block", uv.OuterHalfBlockBorder()},
		{"inner half block", uv.InnerHalfBlockBorder()}, {"thick", uv.ThickBorder()}, {"double", uv.DoubleBorder()}, {"hidden", uv.HiddenBorder()},
		{"markdown", uv.MarkdownBorder()}, {"ascii", uv.ASCIIBorder()},
		{"normal styled+link", uv.NormalBorder().Style(uv.Style{Fg: rgb(0x5a, 0xd4, 0xe6)}).Link(uv.NewLink("https://x.example"))},
	} {
		for _, area := range []uv.Rectangle{uv.Rect(1, 1, 6, 4), uv.Rect(0, 0, 1, 1), uv.Rect(0, 0, 2, 1), uv.Rect(0, 0, 1, 3)} {
			dst := uv.NewScreenBuffer(8, 6)
			bb := bd.b
			bb.Draw(&dst, area)
			bc = append(bc, obj{"border": bd.name, "area": rectJSON(area), "lines": strings.Split(dst.Buffer.String(), "\n"), "render": dst.Buffer.Render()})
		}
	}
	g.writeCases("buffer/borders.json", "-",
		"Border constructors drawn into an 8x6 screen buffer at several areas (border.go; not a numbered requirement)",
		obj{"title": "borders"}, bc)
}

func rectJSON(r uv.Rectangle) obj {
	return obj{"x": r.Min.X, "y": r.Min.Y, "w": r.Dx(), "h": r.Dy()}
}

// ---------- styled strings ----------

func genStyled(g *generator) {
	inputs := []struct {
		name string
		s    string
		w, h int
		wrap bool
	}{
		{"plain", "hello", 10, 1, false},
		{"multi line", "ab\ncd\n\nef", 6, 5, false},
		{"crlf", "ab\r\ncd", 6, 2, false},
		{"cr resets column", "abcd\rXY", 6, 1, false},
		{"clip beyond area", "abcdefghij\n12345678901234", 5, 1, false},
		{"wrap", "abcdefghij", 4, 3, true},
		{"bold and reset", "\x1b[1mbold\x1b[0m plain", 12, 1, false},
		{"basic colors", "\x1b[31mr\x1b[42mg\x1b[39mx\x1b[49my\x1b[91mR\x1b[104mB", 8, 1, false},
		{"256 and truecolor ; form", "\x1b[38;5;208mo\x1b[48;2;34;34;34mb\x1b[58;2;1;2;3;4:3mu", 6, 1, false},
		{"truecolor : form", "\x1b[38:2::252:97:141mx\x1b[48:5:17my\x1b[58:5:9;4:1mz", 6, 1, false},
		{"all attributes on and off", "\x1b[1;2;3;4;5;6;7;8;9ma\x1b[22;23;24;25;27;28;29mb", 4, 1, false},
		{"underline styles", "\x1b[4:0ma\x1b[4:1mb\x1b[4:2mc\x1b[4:3md\x1b[4:4me\x1b[4:5mf\x1b[21mg", 8, 1, false},
		{"hyperlink", "\x1b]8;id=1;https://example.com\x1b\\link\x1b]8;;\x1b\\ no", 10, 1, false},
		{"hyperlink url with semicolons", "\x1b]8;;https://e.com/a;b;c\x07L\x1b]8;;\x07", 4, 1, false},
		{"hyperlink BEL", "\x1b]8;;http://x\x07ab\x1b]8;;\x07c", 4, 1, false},
		{"wide and emoji", "日本😀a", 8, 1, false},
		{"wide clipped at edge", "ab日", 3, 1, false},
		{"combining marks", "éạ̈", 4, 1, false},
		{"zwj family", "👨\u200d👩\u200d👧x", 4, 1, false},
		{"tab", "a\tb", 10, 1, false},
		{"apc passthrough terminated", "a\x1b_Gx\x1b\\b", 4, 1, false},
		{"dcs passthrough terminated", "a\x1bPqdata\x1b\\b", 4, 1, false},
		{"apc unterminated dropped", "a\x1b_Gxb", 4, 1, false},
		{"0x9c is not ST", "a\x1b_G\x9cb\x1b\\c", 4, 1, false},
		{"sgr reset empty", "\x1b[31ma\x1b[mb", 4, 1, false},
		{"empty lines preserved", "\n\nx\n", 3, 4, false},
	}
	var cases []obj
	for _, in := range inputs {
		for _, m := range []struct {
			name string
			m    ansi.Method
		}{{"wcwidth", ansi.WcWidth}, {"grapheme", ansi.GraphemeWidth}} {
			scr := uv.NewScreenBuffer(in.w, in.h)
			scr.Method = m.m
			st := uv.NewStyledString(in.s)
			st.Wrap = in.wrap
			st.Draw(scr, scr.Bounds())
			lines := []string{}
			for y := 0; y < in.h; y++ {
				lines = append(lines, scr.Line(y).Render())
			}
			b := st.Bounds()
			cases = append(cases, obj{"name": in.name, "method": m.name, "input": strJSON(in.s), "width": in.w, "height": in.h, "wrap": in.wrap,
				"cells": gridJSON(scr), "line_renders": lines, "styled_height": st.Height(), "bounds": rectJSON(b)})
		}
	}
	g.writeCases("styled/draw.json", "TERM-128,TERM-129,TERM-130,TERM-131,TERM-114",
		"StyledString.Draw into a ScreenBuffer under each width method: SGR (; and : forms), OSC 8 links, wide/combining graphemes, passthrough strings, wrap/clip, CR/LF",
		obj{"title": "StyledString.Draw"}, cases)
}

// ---------- tab stops ----------

func genTabStops(g *generator) {
	var cases []obj
	stopsOf := func(ts *uv.TabStops) []int {
		out := []int{}
		for c := 0; c < ts.Width(); c++ {
			if ts.IsStop(c) {
				out = append(out, c)
			}
		}
		return out
	}
	nav := func(ts *uv.TabStops) obj {
		next, prev := []int{}, []int{}
		for c := -1; c <= ts.Width(); c++ {
			next = append(next, ts.Next(c))
			prev = append(prev, ts.Prev(c))
		}
		return obj{"cols": fmt.Sprintf("-1..%d", ts.Width()), "next": next, "prev": prev,
			"find_0_+3": ts.Find(0, 3), "find_last_-2": ts.Find(ts.Width()-1, -2), "find_5_0": ts.Find(5, 0), "find_0_-1": ts.Find(0, -1), "find_0_+99": ts.Find(0, 99)}
	}
	ts := uv.DefaultTabStops(30)
	cases = append(cases, obj{"step": "DefaultTabStops(30)", "width": ts.Width(), "stops": stopsOf(ts), "nav": nav(ts)})
	ts2 := uv.NewTabStops(20, 4)
	cases = append(cases, obj{"step": "NewTabStops(20,4)", "width": ts2.Width(), "stops": stopsOf(ts2), "nav": nav(ts2)})
	ts.Set(3)
	ts.Reset(8)
	cases = append(cases, obj{"step": "Set(3) Reset(8)", "width": ts.Width(), "stops": stopsOf(ts), "nav": nav(ts)})
	ts.Resize(50)
	cases = append(cases, obj{"step": "Resize(50)", "width": ts.Width(), "stops": stopsOf(ts)})
	ts.Resize(10)
	cases = append(cases, obj{"step": "Resize(10)", "width": ts.Width(), "stops": stopsOf(ts)})
	ts.Clear()
	cases = append(cases, obj{"step": "Clear()", "width": ts.Width(), "stops": stopsOf(ts), "nav": nav(ts)})
	ts.Resize(20)
	cases = append(cases, obj{"step": "Resize(20) after Clear", "width": ts.Width(), "stops": stopsOf(ts)})
	ts3 := uv.DefaultTabStops(0)
	cases = append(cases, obj{"step": "DefaultTabStops(0)", "width": ts3.Width(), "stops": stopsOf(ts3), "next_0": ts3.Next(0), "prev_0": ts3.Prev(0)})
	ts4 := uv.DefaultTabStops(1)
	cases = append(cases, obj{"step": "DefaultTabStops(1)", "width": ts4.Width(), "stops": stopsOf(ts4), "nav": nav(ts4)})
	g.writeCases("tabstop/tabstops.json", "TERM-190",
		"TabStops: default interval 8, Set/Reset/Clear, Resize extends with default stops, Next/Prev/Find clamp to [0,width-1]",
		obj{"title": "tab stops"}, cases)
}
