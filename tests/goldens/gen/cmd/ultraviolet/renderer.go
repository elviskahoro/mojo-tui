package main

import (
	"bytes"
	"fmt"
	"strings"
	_ "unsafe" // go:linkname

	"github.com/charmbracelet/colorprofile"
	uv "github.com/charmbracelet/ultraviolet"
	"github.com/charmbracelet/x/ansi"
)

// xtermCaps is the renderer's TERM -> capability mask (terminal_renderer.go).
//
//go:linkname xtermCaps github.com/charmbracelet/ultraviolet.xtermCaps
func xtermCaps(termtype string) uint

var capNames = []string{"VPA", "HPA", "CHA", "CHT", "CBT", "REP", "ECH", "ICH", "SD", "SU", "HT", "BS"}

func capList(v uint) []string {
	out := []string{}
	for i, n := range capNames {
		if v&(1<<i) != 0 {
			out = append(out, n)
		}
	}
	return out
}

// rendRun drives one TerminalRenderer and a ScreenBuffer frame.
type rendRun struct {
	out   bytes.Buffer
	r     *uv.TerminalRenderer
	scr   uv.ScreenBuffer
	steps []obj
	all   bytes.Buffer
	setup obj
}

type rendOpts struct {
	term        string
	w, h        int // terminal size
	fh          int // frame (buffer) height; 0 = h
	fullscreen  bool
	scrollOptim bool
	tabs        bool
	backspace   bool
	mapNewline  bool
	grapheme    bool
	profile     colorprofile.Profile
}

func newRend(o rendOpts) *rendRun {
	if o.term == "" {
		o.term = "xterm-256color"
	}
	if o.profile == 0 {
		o.profile = colorprofile.TrueColor
	}
	if o.fh == 0 {
		o.fh = o.h
	}
	rr := &rendRun{}
	rr.r = uv.NewTerminalRenderer(&rr.out, []string{"TERM=" + o.term})
	rr.r.SetColorProfile(o.profile)
	rr.r.SetScrollOptim(o.scrollOptim)
	rr.r.SetMapNewline(o.mapNewline)
	if o.tabs {
		rr.r.SetTabStops(o.w)
	} else {
		rr.r.SetTabStops(-1)
	}
	rr.r.SetBackspace(o.backspace)
	if o.grapheme {
		rr.r.SetGraphemeWidth(true)
	}
	if o.fullscreen {
		rr.r.SetFullscreen(true)
		rr.r.SetRelativeCursor(false)
		rr.r.SaveCursor()
		rr.r.Erase()
	} else {
		rr.r.SetFullscreen(false)
		rr.r.SetRelativeCursor(true)
	}
	rr.r.Resize(o.w, o.h)
	rr.scr = uv.NewScreenBuffer(o.w, o.fh)
	if o.grapheme {
		rr.scr.Method = ansi.GraphemeWidth
	}
	mode := "inline (relative cursor)"
	if o.fullscreen {
		mode = "fullscreen (absolute cursor; SaveCursor+Erase before first frame)"
	}
	rr.setup = obj{"term": o.term, "caps": capList(xtermCaps(o.term)), "terminal_size": []int{o.w, o.h}, "frame_size": []int{o.w, o.fh},
		"mode": mode, "scroll_optim": o.scrollOptim, "hard_tabs": o.tabs, "backspace": o.backspace, "map_newline": o.mapNewline,
		"grapheme_width": o.grapheme, "profile": o.profile.String()}
	return rr
}

// record captures the renderer output produced by f.
func (rr *rendRun) record(name string, frame string, f func()) {
	f()
	_ = rr.r.Flush()
	b := rr.out.Bytes()
	rr.all.Write(b)
	st := obj{"op": name, "out": strJSON(string(b))}
	if frame != "" {
		st["frame"] = strJSON(frame)
	}
	x, y := rr.r.Position()
	st["cursor_after"] = []int{x, y}
	rr.steps = append(rr.steps, st)
	rr.out.Reset()
}

// frame draws s (a StyledString, no wrap) over the whole buffer and renders.
func (rr *rendRun) frame(s string) {
	rr.frameWrap(s, false)
}

func (rr *rendRun) frameWrap(s string, wrap bool) {
	rr.record("draw+render", s, func() {
		st := uv.NewStyledString(s)
		st.Wrap = wrap
		st.Draw(rr.scr, rr.scr.Bounds())
		rr.r.Render(rr.scr.RenderBuffer)
	})
}

func (rr *rendRun) render(name string) {
	rr.record(name, "", func() { rr.r.Render(rr.scr.RenderBuffer) })
}

// resize resizes the terminal (renderer) and the frame buffer.
func (rr *rendRun) resize(w, h, fh int) {
	rr.record(fmt.Sprintf("Resize(%d,%d) frame %dx%d (no render)", w, h, w, fh), "", func() {
		rr.r.Resize(w, h)
		rr.scr.Resize(w, fh)
	})
}

func (g *generator) rendGolden(name, reqs, desc string, o rendOpts, build func(rr *rendRun)) {
	rr := newRend(o)
	build(rr)
	g.writeRaw("renderer/"+name+".golden", rr.all.Bytes(), reqs, desc+" (raw concatenated output of all steps)")
	g.writeJSON("renderer/"+name+".json", obj{"setup": rr.setup, "steps": rr.steps}, reqs,
		desc+" (setup and per-step frame input, output bytes and model cursor)")
}

func genRenderer(g *generator) {
	// Capabilities by TERM.
	var caps []obj
	for _, t := range []string{"xterm", "xterm-256color", "xterm-ghostty", "xterm-kitty", "xterm-rio", "kitty", "ghostty", "contour", "foot", "rio", "st-256color",
		"tmux-256color", "wezterm", "alacritty", "screen", "screen-256color", "linux", "vt100", "dumb", "", "rxvt-unicode-256color", "konsole"} {
		caps = append(caps, obj{"term": t, "caps": capList(xtermCaps(t))})
	}
	g.writeCases("renderer/capabilities.json", "TERM-154",
		"renderer capability set chosen from TERM (HT and BS are never set by TERM; they come from termios)", obj{"title": "capabilities by TERM"}, caps)

	full := func(w, h int) rendOpts { return rendOpts{w: w, h: h, fullscreen: true, scrollOptim: true} }
	inline := func(w, h, fh int) rendOpts { return rendOpts{w: w, h: h, fh: fh} }

	// ----- fullscreen basics -----
	g.rendGolden("full_first_frame", "TERM-133,TERM-164,TERM-175,TERM-144", "fullscreen first frame: clear screen then paint", full(10, 4), func(rr *rendRun) {
		rr.frame("Hello\nWorld")
	})
	g.rendGolden("full_diagonal_cells", "TERM-133,TERM-151,TERM-152", "fullscreen frame with sparse cells (X on a diagonal)", full(5, 3), func(rr *rendRun) {
		rr.frame("X\n X\n  X")
	})
	g.rendGolden("full_single_cell_change", "TERM-134,TERM-135,TERM-149", "fullscreen: second frame changes one cell", full(10, 4), func(rr *rendRun) {
		rr.frame("Hello\nWorld")
		rr.frame("Hello\nWorLd")
		rr.frame("Hello\nWorLd!")
	})
	g.rendGolden("full_no_change_noop", "TERM-132", "render with no touched lines writes nothing", full(10, 3), func(rr *rendRun) {
		rr.frame("same")
		rr.render("Render again with nothing touched")
		rr.frame("same")
	})
	g.rendGolden("full_far_moves", "TERM-149,TERM-150,TERM-151,TERM-152", "fullscreen 40x12: isolated changes far apart choose CUP vs relative moves", full(40, 12), func(rr *rendRun) {
		rr.frame("")
		rr.frame(strings.Repeat("\n", 10) + strings.Repeat(" ", 30) + "z")
		rr.frame("a" + strings.Repeat("\n", 10) + strings.Repeat(" ", 30) + "z")
		rr.frame("a\n" + strings.Repeat(" ", 20) + "m" + strings.Repeat("\n", 9) + strings.Repeat(" ", 30) + "z")
		rr.frame("a\n" + strings.Repeat(" ", 20) + "m\n" + strings.Repeat(" ", 19) + "n" + strings.Repeat("\n", 8) + strings.Repeat(" ", 30) + "z")
	})
	g.rendGolden("full_erase_to_eol", "TERM-135,TERM-136", "trailing blanks cleared with EL0", full(10, 2), func(rr *rendRun) {
		rr.frame("\nABCEFGHIJK")
		rr.frame("\nABCE      ")
	})
	g.rendGolden("full_erase_to_bol", "TERM-135,TERM-136", "leading blanks cleared with EL1 when cheaper", full(20, 2), func(rr *rendRun) {
		rr.frame("ABCDEFGHIJKLMNOPQRST")
		rr.frame("               PQRST")
	})
	g.rendGolden("full_styled_blank_not_clearable", "TERM-136", "blanks with underline/reverse/link are written, not cleared", full(12, 3), func(rr *rendRun) {
		rr.frame("ABCDEFGHIJKL\nABCDEFGHIJKL\nABCDEFGHIJKL")
		rr.frame("AB\x1b[4m          \x1b[m\nAB\x1b[7m          \x1b[m\nAB\x1b]8;;http://x\x07          \x1b]8;;\x07")
	})
	g.rendGolden("full_bg_blank_clear", "TERM-136,TERM-142", "blanks with only a background colour are clearable (BCE assumed)", full(12, 2), func(rr *rendRun) {
		rr.frame("ABCDEFGHIJKL")
		rr.frame("AB\x1b[44m          \x1b[m")
	})
	g.rendGolden("full_ech_xterm", "TERM-137", "run of blanks inside a line uses ECH (xterm has ECH)", full(40, 1), func(rr *rendRun) {
		rr.frame(strings.Repeat("X", 40))
		rr.frame("XX" + strings.Repeat(" ", 30) + "XXXXXXXX")
	})
	g.rendGolden("full_ech_short_run", "TERM-137", "short blank run below the ECH threshold is written as spaces", full(20, 1), func(rr *rendRun) {
		rr.frame(strings.Repeat("X", 20))
		rr.frame("XX   XXXXXXXXXXXXXXX")
	})
	o := full(40, 1)
	o.term = "dumb"
	g.rendGolden("full_ech_dumb", "TERM-137,TERM-154", "same blank run on TERM=dumb (no ECH cap)", o, func(rr *rendRun) {
		rr.frame(strings.Repeat("X", 40))
		rr.frame("XX" + strings.Repeat(" ", 30) + "XXXXXXXX")
	})
	o = full(40, 2)
	o.term = "kitty"
	g.rendGolden("full_rep_kitty", "TERM-138,TERM-154", "run of equal ASCII cells uses REP on kitty (all caps); final margin cell written explicitly", o, func(rr *rendRun) {
		rr.frame(strings.Repeat("=", 20) + "\n" + strings.Repeat("-", 40))
	})
	g.rendGolden("full_rep_xterm", "TERM-138,TERM-154", "same run on xterm-256color (no REP cap)", full(40, 2), func(rr *rendRun) {
		rr.frame(strings.Repeat("=", 20) + "\n" + strings.Repeat("-", 40))
	})
	g.rendGolden("full_insert_chars", "TERM-139", "inserted character shifts the rest with ICH", full(20, 1), func(rr *rendRun) {
		rr.frame("abcdefghijklmnop")
		rr.frame("abXcdefghijklmnop")
		rr.frame("abXYZcdefghijklmnop")
		rr.frame("abXYZcdefghijklmnoQp")
		rr.frame("abXYZcdefghijklmnoQp   ")
		rr.frame("WabXYZcdefghijklmnoQp")
	})
	o = full(20, 1)
	o.term = "dumb"
	g.rendGolden("full_insert_chars_dumb", "TERM-139", "inserted characters without the ICH cap (IRM or repaint)", o, func(rr *rendRun) {
		rr.frame("abcdefghijklmnop")
		rr.frame("abXcdefghijklmnop")
	})
	g.rendGolden("full_delete_chars", "TERM-140", "removed characters use DCH when cheaper", full(20, 1), func(rr *rendRun) {
		rr.frame("abcdefghijklmnopqrs")
		rr.frame("abdefghijklmnopqrs")
		rr.frame("abhijklmnopqrs")
	})
	g.rendGolden("full_clear_bottom_rows", "TERM-141", "rows that became blank at the bottom are cleared with ED0 from the first such row", full(10, 5), func(rr *rendRun) {
		rr.frame("1111\n2222\n3333\n4444\n5555")
		rr.frame("1111\n2222")
		rr.frame("1111\n2222\n\n\n5555")
		rr.frame("")
	})
	g.rendGolden("full_styles", "TERM-142,TERM-144,TERM-110", "styled cells: pen changes via StyleDiff, pen reset at frame end", full(20, 3), func(rr *rendRun) {
		rr.frame("\x1b[1mbold\x1b[m \x1b[3;31mit\x1b[m\n\x1b[38;2;148;138;227mpurple\x1b[48;5;236m on\x1b[m\n\x1b[4:3;58;5;9mcurly\x1b[24m \x1b[9mstrike\x1b[m")
		rr.frame("\x1b[1mbold\x1b[m \x1b[3;32mit\x1b[m\n\x1b[38;2;148;138;227mpurple\x1b[48;5;236m on\x1b[m\n\x1b[4:3;58;5;9mcurly\x1b[24m \x1b[9mstrike\x1b[m")
	})
	g.rendGolden("full_attrs_all", "TERM-110,TERM-142", "every attribute and underline style in one frame", full(30, 2), func(rr *rendRun) {
		rr.frame("\x1b[1mB\x1b[2mF\x1b[22;3mI\x1b[23;5mL\x1b[25;6mR\x1b[26;7mV\x1b[27;8mC\x1b[28;9mS\x1b[m\n\x1b[4:1ma\x1b[4:2mb\x1b[4:3mc\x1b[4:4md\x1b[4:5me\x1b[24mf")
	})
	for _, p := range []colorprofile.Profile{colorprofile.TrueColor, colorprofile.ANSI256, colorprofile.ANSI, colorprofile.Ascii, colorprofile.NoTTY} {
		o := full(20, 2)
		o.profile = p
		g.rendGolden("full_profile_"+strings.ToLower(p.String()), "TERM-112,TERM-142", "same styled frame downsampled for the "+p.String()+" profile", o, func(rr *rendRun) {
			rr.frame("\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;2;34;34;34mbg\x1b[m \x1b[38;5;208morange\x1b[m\n\x1b[4;58;2;90;212;230mul\x1b[m \x1b]8;;https://e.com\x07link\x1b]8;;\x07")
		})
	}
	g.rendGolden("full_hyperlinks", "TERM-113,TERM-143", "hyperlink spanning two rows is re-opened on each row", full(10, 3), func(rr *rendRun) {
		rr.frame("\x1b]8;id=7;https://example.com\x07abcdefghij\nklm\x1b]8;;\x07 plain")
		rr.frame("\x1b]8;id=7;https://example.com\x07abcdefghij\nklm\x1b]8;;\x07 plaiN")
	})
	g.rendGolden("full_wide_chars", "TERM-145,TERM-170,TERM-171,TERM-172", "wide CJK and emoji cells (placeholders never written; drift rows repainted)", full(10, 3), func(rr *rendRun) {
		rr.frame("日本語\nab😀cd\nplain")
		rr.frame("日本語\nab😀ce\nplaiN")
		rr.frame("日X語\nab😀ce\nplaiN")
	})
	o = full(10, 3)
	o.grapheme = true
	g.rendGolden("full_wide_chars_grapheme", "TERM-114,TERM-170,TERM-171", "same wide/emoji frames with grapheme width (mode 2027) enabled", o, func(rr *rendRun) {
		rr.frame("日本語\nab👍🏽cd\n❤️x")
		rr.frame("日本語\nab👍🏽ce\n❤️y")
	})
	g.rendGolden("full_drift_row_no_wrap", "TERM-170,TERM-171", "row whose width under wcwidth differs (VS16 emoji) is painted with autowrap off and re-anchored", full(6, 2), func(rr *rendRun) {
		rr.frame("a❤️bcd\nxyz")
		rr.frame("a❤️bce\nxyz")
	})
	g.rendGolden("full_wide_clipped_at_margin", "TERM-172,TERM-119", "wide cell that would cross the right margin is clipped", full(5, 2), func(rr *rendRun) {
		rr.frame("abcd日\nxy")
		rr.frame("abcd日\nxz")
	})
	g.rendGolden("full_phantom_cursor", "TERM-146", "writing the last column leaves a pending wrap; the next write continues on the next row", full(5, 3), func(rr *rendRun) {
		rr.frame("abcde\nfghij")
		rr.frame("abcdE\nFghij")
	})
	g.rendGolden("full_lower_right_corner", "TERM-147", "the lower-right cell is written with autowrap off", full(5, 2), func(rr *rendRun) {
		rr.frame("abcde\nfghij")
		rr.frame("abcde\nfghiJ")
	})
	g.rendGolden("full_corner_cluster", "TERM-147", "a multi-codepoint cluster in the lower-right corner keeps autowrap on and emits CR", full(5, 2), func(rr *rendRun) {
		rr.frame("abcde\nfghié")
	})
	g.rendGolden("full_margin_cluster", "TERM-147,TERM-146", "multi-codepoint cluster at the right margin of a non-final row", full(5, 3), func(rr *rendRun) {
		rr.frame("abcdé\nfg")
	})
	g.rendGolden("full_zero_width_cells", "TERM-148,TERM-145", "zero-width content and combining marks never loop or emit placeholders", full(6, 2), func(rr *rendRun) {
		rr.frame("a\u200bb́c\nx")
		rr.frame("a\u200bb́d\nx")
	})

	// ----- scrolling -----
	lorem := "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Vivamus at ornare risus, quis lobortis magna."
	g.rendGolden("full_scroll_up_one", "TERM-157,TERM-158,TERM-159,TERM-160,TERM-161,TERM-162", "wrapped text scrolled by one row uses hardware scroll", full(10, 5), func(rr *rendRun) {
		rr.frameWrap(lorem, true)
		rr.frameWrap(lorem[10:], true)
	})
	g.rendGolden("full_scroll_up_two", "TERM-157,TERM-158,TERM-159,TERM-160,TERM-161,TERM-162", "wrapped text scrolled by two rows", full(10, 5), func(rr *rendRun) {
		rr.frameWrap(lorem, true)
		rr.frameWrap(lorem[20:], true)
	})
	g.rendGolden("full_scroll_insert_line", "TERM-160,TERM-161", "a line inserted in the middle shifts the rest down", full(10, 5), func(rr *rendRun) {
		rr.frame("ABC\nDEF\nGHI\n")
		rr.frame("ABC\n\nDEF\nGHI")
	})
	g.rendGolden("full_scroll_delete_line", "TERM-160,TERM-161", "a line deleted in the middle shifts the rest up", full(10, 6), func(rr *rendRun) {
		rr.frame("AAA\nBBB\nCCC\nDDD\nEEE\nFFF")
		rr.frame("AAA\nCCC\nDDD\nEEE\nFFF")
	})
	g.rendGolden("full_scroll_down_top", "TERM-160,TERM-161", "new line at the top shifts everything down (scroll down)", full(10, 6), func(rr *rendRun) {
		rr.frame("111\n222\n333\n444\n555\n666")
		rr.frame("000\n111\n222\n333\n444\n555")
	})
	g.rendGolden("full_scroll_log_tail", "TERM-158,TERM-159,TERM-160,TERM-161", "log-style view advancing by 3 lines each frame", full(16, 8), func(rr *rendRun) {
		var lines []string
		for i := 0; i < 20; i++ {
			lines = append(lines, fmt.Sprintf("line %02d content", i))
		}
		rr.frame(strings.Join(lines[0:8], "\n"))
		rr.frame(strings.Join(lines[3:11], "\n"))
		rr.frame(strings.Join(lines[6:14], "\n"))
	})
	o = full(10, 6)
	o.scrollOptim = false
	g.rendGolden("full_scroll_optim_off", "TERM-157", "same delete-line change with scroll optimisation off: rows repainted", o, func(rr *rendRun) {
		rr.frame("AAA\nBBB\nCCC\nDDD\nEEE\nFFF")
		rr.frame("AAA\nCCC\nDDD\nEEE\nFFF")
	})
	o = full(10, 6)
	o.term = "dumb"
	g.rendGolden("full_scroll_dumb_term", "TERM-161,TERM-154", "delete-line change on TERM=dumb (no SU/SD caps: IL/DL path)", o, func(rr *rendRun) {
		rr.frame("AAA\nBBB\nCCC\nDDD\nEEE\nFFF")
		rr.frame("AAA\nCCC\nDDD\nEEE\nFFF")
	})
	o = full(10, 6)
	o.term = "linux"
	g.rendGolden("full_scroll_linux_term", "TERM-161,TERM-154", "scroll up two rows on TERM=linux (no SU/SD caps)", o, func(rr *rendRun) {
		rr.frame("111\n222\n333\n444\n555\n666")
		rr.frame("333\n444\n555\n666\n777\n888")
	})
	inl := inline(10, 5, 5)
	inl.scrollOptim = true
	g.rendGolden("inline_scroll_optim_ignored", "TERM-157", "scroll optimisation enabled but inline: no hardware scroll", inl, func(rr *rendRun) {
		rr.frame("AAA\nBBB\nCCC\nDDD\nEEE")
		rr.frame("BBB\nCCC\nDDD\nEEE\nFFF")
	})

	// ----- resize, erase, redraw -----
	g.rendGolden("full_resize_grow_shrink", "TERM-163,TERM-164,TERM-166", "fullscreen resize: latched resize clears and repaints", full(10, 3), func(rr *rendRun) {
		rr.frame("abc\ndef\nghi")
		rr.resize(12, 4, 4)
		rr.frame("abc\ndef\nghi\njkl")
		rr.resize(6, 2, 2)
		rr.frame("abc\ndef")
	})
	g.rendGolden("full_resize_same_size", "TERM-163", "Resize to the same size does not latch a repaint", full(10, 3), func(rr *rendRun) {
		rr.frame("abc\ndef")
		rr.resize(10, 3, 3)
		rr.render("Render after same-size Resize")
	})
	g.rendGolden("full_resize_no_touches", "TERM-165", "a real resize with no touched lines still repaints", full(10, 3), func(rr *rendRun) {
		rr.frame("abc\ndef")
		rr.record("Resize(12,3) renderer only; Render", "", func() {
			rr.r.Resize(12, 3)
			rr.r.Render(rr.scr.RenderBuffer)
		})
	})
	g.rendGolden("full_erase_redraw", "TERM-175", "Erase marks a full clear for the next render; Redraw = erase + render", full(10, 3), func(rr *rendRun) {
		rr.frame("abc\ndef")
		rr.record("Erase; Render", "", func() { rr.r.Erase(); rr.r.Render(rr.scr.RenderBuffer) })
		rr.record("Redraw", "", func() { rr.r.Redraw(rr.scr.RenderBuffer) })
	})
	g.rendGolden("renderer_enter_exit_alt_screen", "TERM-179,TERM-180,TERM-175", "TerminalRenderer.EnterAltScreen/ExitAltScreen around frames", inline(10, 5, 2), func(rr *rendRun) {
		rr.frame("inline\nframe")
		rr.record("EnterAltScreen; resize frame to 10x5; draw+render", "alt", func() {
			rr.r.EnterAltScreen()
			rr.scr.Resize(10, 5)
			st := uv.NewStyledString("alt")
			st.Draw(rr.scr, rr.scr.Bounds())
			rr.r.Render(rr.scr.RenderBuffer)
		})
		rr.record("ExitAltScreen; resize frame to 10x2; draw+render", "inline\nframe", func() {
			rr.r.ExitAltScreen()
			rr.scr.Resize(10, 2)
			st := uv.NewStyledString("inline\nframe")
			st.Draw(rr.scr, rr.scr.Bounds())
			rr.r.Render(rr.scr.RenderBuffer)
		})
	})

	// ----- inline -----
	g.rendGolden("inline_first_frame", "TERM-133,TERM-153,TERM-178", "inline first frame: starts with CR, never absolute moves", inline(20, 10, 3), func(rr *rendRun) {
		rr.frame("Hello, World!\nsecond\nthird")
	})
	g.rendGolden("inline_updates", "TERM-134,TERM-151,TERM-153", "inline frame updates use relative moves only", inline(20, 10, 3), func(rr *rendRun) {
		rr.frame("one\ntwo\nthree")
		rr.frame("one\ntwO\nthree")
		rr.frame("ONE\ntwO\nthreE")
		rr.frame("one")
	})
	g.rendGolden("inline_scroll_to_bottom", "TERM-133,TERM-153", "inline single-row frames", rendOpts{w: 10, h: 5}, func(rr *rendRun) {
		rr.frame("ABC")
		rr.frame("XXX")
	})
	g.rendGolden("inline_grow", "TERM-169,TERM-151", "inline frame grows from 2 to 4 rows (new rows painted with newlines)", inline(10, 10, 2), func(rr *rendRun) {
		rr.frame("aaa\nbbb")
		rr.record("frame buffer Resize(10,4)", "", func() { rr.scr.Resize(10, 4) })
		rr.frame("aaa\nbbb\nccc\nddd")
	})
	g.rendGolden("inline_shrink", "TERM-167,TERM-169", "inline frame shrinks from 4 to 2 rows: ED0 from the first given-up row", inline(10, 10, 4), func(rr *rendRun) {
		rr.frame("aaa\nbbb\nccc\nddd")
		rr.record("frame buffer Resize(10,2)", "", func() { rr.scr.Resize(10, 2) })
		rr.frame("aaa\nbbb")
	})
	g.rendGolden("inline_shrink_and_narrow", "TERM-167,TERM-173", "inline frame shrinks in height across a width change", inline(10, 10, 4), func(rr *rendRun) {
		rr.frame("aaa\nbbb\nccc\nddd")
		rr.resize(8, 10, 2)
		rr.frame("aaa\nbbb")
	})
	g.rendGolden("inline_collapse_to_zero", "TERM-168", "inline frame collapses to 0 rows without erasing above its origin", inline(10, 10, 3), func(rr *rendRun) {
		rr.frame("aaa\nbbb\nccc")
		rr.record("frame buffer Resize(10,0)", "", func() { rr.scr.Resize(10, 0) })
		rr.render("Render 0-row frame")
		rr.record("frame buffer Resize(10,2)", "", func() { rr.scr.Resize(10, 2) })
		rr.frame("xxx\nyyy")
	})
	g.rendGolden("inline_resize_width", "TERM-163,TERM-164,TERM-173", "inline terminal width change repaints all rows (including drift-prone ones)", inline(12, 10, 3), func(rr *rendRun) {
		rr.frame("ab日本\n❤️ok\nplain")
		rr.resize(10, 10, 3)
		rr.frame("ab日本\n❤️ok\nplain")
	})
	g.rendGolden("inline_wide_drift", "TERM-170,TERM-171", "inline rows with wide and VS16 cells repainted, others diffed", inline(10, 10, 3), func(rr *rendRun) {
		rr.frame("a日b\nc❤️d\nefg")
		rr.frame("a日B\nc❤️D\nefG")
	})
	g.rendGolden("inline_prepend_one_line", "TERM-176", "PrependString of one line above an inline frame", inline(10, 10, 2), func(rr *rendRun) {
		rr.frame("frame1\nframe2")
		rr.record("PrependString(\"above\"); Render", "", func() {
			rr.r.PrependString(rr.scr.RenderBuffer, "above")
			rr.r.Render(rr.scr.RenderBuffer)
		})
	})
	g.rendGolden("inline_prepend_lines", "TERM-176", "PrependString of several lines, one wider than the terminal (wraps)", inline(10, 10, 2), func(rr *rendRun) {
		rr.frame("frame1\nframe2")
		rr.record("PrependString(3 lines, one 25 wide); Render", "", func() {
			rr.r.PrependString(rr.scr.RenderBuffer, "first\n0123456789012345678901234\nthird")
			rr.r.Render(rr.scr.RenderBuffer)
		})
		rr.record("PrependString(\"\") no-op; Render", "", func() {
			rr.r.PrependString(rr.scr.RenderBuffer, "")
			rr.r.Render(rr.scr.RenderBuffer)
		})
		rr.frame("frame1\nFRAME2")
	})
	o = inline(10, 10, 3)
	o.mapNewline = true
	g.rendGolden("inline_map_newline", "TERM-156,TERM-151", "SetMapNewline(true): LF implies column 0 in the model", o, func(rr *rendRun) {
		rr.frame("abc\n   def\n      ghi")
		rr.frame("abc\n   deF\n      ghI")
	})

	// ----- cursor movement (MoveTo) -----
	type mv struct{ fx, fy, tx, ty int }
	moves := []mv{
		{-1, -1, 0, 0}, {-1, -1, 5, 3}, {0, 0, 0, 0}, {0, 0, 1, 0}, {0, 0, 5, 0}, {0, 0, 0, 1}, {0, 0, 0, 5}, {5, 5, 0, 5}, {5, 5, 4, 5},
		{5, 5, 1, 5}, {5, 5, 5, 4}, {5, 5, 5, 0}, {5, 5, 6, 6}, {0, 0, 9, 0}, {0, 0, 16, 0}, {3, 0, 16, 0}, {20, 3, 2, 3}, {20, 3, 17, 3},
		{10, 10, 30, 2}, {0, 0, 39, 11}, {39, 11, 0, 0}, {12, 4, 12, 9}, {12, 9, 12, 4}, {0, 5, 8, 5}, {16, 5, 8, 5}, {35, 0, 0, 1},
	}
	type mvcfg struct {
		name, term                string
		relative, tabs, backspace bool
	}
	var mvCases []obj
	for _, c := range []mvcfg{
		{"xterm absolute", "xterm-256color", false, false, false},
		{"xterm absolute tabs+bs", "xterm-256color", false, true, true},
		{"xterm relative", "xterm-256color", true, false, false},
		{"xterm relative tabs+bs", "xterm-256color", true, true, true},
		{"kitty absolute", "kitty", false, false, false},
		{"kitty absolute tabs", "kitty", false, true, false},
		{"linux absolute", "linux", false, false, false},
		{"dumb absolute", "dumb", false, false, false},
		{"dumb relative", "dumb", true, false, false},
	} {
		for _, primed := range []bool{true, false} {
			for _, m := range moves {
				var out bytes.Buffer
				r := uv.NewTerminalRenderer(&out, []string{"TERM=" + c.term})
				r.SetColorProfile(colorprofile.TrueColor)
				r.SetFullscreen(!c.relative)
				r.SetRelativeCursor(c.relative)
				if c.tabs {
					r.SetTabStops(40)
				} else {
					r.SetTabStops(-1)
				}
				r.SetBackspace(c.backspace)
				r.Resize(40, 12)
				if primed {
					// A blank frame has been rendered, so the renderer knows the
					// screen contents and size (the normal case).
					r.Render(uv.NewRenderBuffer(40, 12))
					_ = r.Flush()
					out.Reset()
				}
				r.SetPosition(m.fx, m.fy)
				r.MoveTo(m.tx, m.ty)
				_ = r.Flush()
				x, y := r.Position()
				mvCases = append(mvCases, obj{"config": c.name, "primed": primed, "from": []int{m.fx, m.fy}, "to": []int{m.tx, m.ty}, "out": out.String(), "cursor_after": []int{x, y}})
			}
		}
	}
	g.writeCases("renderer/move_to.json", "TERM-149,TERM-150,TERM-151,TERM-152,TERM-153,TERM-155,TERM-154",
		"TerminalRenderer.MoveTo on a 40x12 terminal from a set position: chosen sequence per TERM caps, absolute vs relative mode, hard tabs (stops every 8) and backspace",
		obj{"title": "cursor movement", "terminal_size": []int{40, 12}, "configs": "term/relative/tabs/backspace as named; from (-1,-1) = unknown position; primed = a blank 40x12 frame was rendered first (normal case); unprimed = MoveTo before any Render (renderer has no screen model yet)"}, mvCases)

	// Overwrite optimisation: moving right over identical cells re-emits them.
	o = full(30, 2)
	g.rendGolden("full_overwrite_move", "TERM-152", "short right moves over unchanged identical-pen cells may re-emit them instead of CUF", o, func(rr *rendRun) {
		rr.frame("abcdefghijklmnopqrstuvwxyz")
		rr.frame("aBcDefgHijklmnopqrstuvwxyz")
	})
	o = full(30, 2)
	o.tabs = true
	o.backspace = true
	g.rendGolden("full_tabs_backspace", "TERM-152,TERM-009,TERM-010", "frame updates with hard tabs and backspace movement enabled", o, func(rr *rendRun) {
		rr.frame("0123456789012345678901234567\nx")
		rr.frame("0123456789012345678901234567\n                x")
		rr.frame("0123456789012345678901234567\n               yx")
	})
}
