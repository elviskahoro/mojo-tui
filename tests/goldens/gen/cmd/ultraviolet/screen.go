package main

import (
	"bytes"
	"image/color"
	"io"

	"github.com/charmbracelet/colorprofile"
	uv "github.com/charmbracelet/ultraviolet"
	"github.com/charmbracelet/x/ansi"
)

// ---------- encoders ----------

func enc(f func(w io.Writer) error) any {
	var b bytes.Buffer
	err := f(&b)
	o := obj{"out": strJSON(b.String())}
	if err != nil {
		o["error"] = err.Error()
	}
	return o
}

func genEncoders(g *generator) {
	var cases []obj
	add := func(name string, v any) { cases = append(cases, obj{"name": name, "result": v}) }

	for _, sh := range []struct {
		name string
		s    uv.CursorShape
	}{{"block", uv.CursorBlock}, {"underline", uv.CursorUnderline}, {"bar", uv.CursorBar}} {
		for _, blink := range []bool{true, false} {
			sh, blink := sh, blink
			add("CursorShape.Encode "+sh.name+" blink="+boolStr(blink), obj{"param": sh.s.Encode(blink),
				"encode_cursor_style": enc(func(w io.Writer) error { return uv.EncodeCursorStyle(w, sh.s, blink) })})
		}
	}
	for _, c := range []struct {
		name string
		c    color.Color
	}{{"rgb", rgb(0x22, 0x22, 0x22)}, {"ansi red", ansi.Red}, {"indexed 208", ansi.IndexedColor(208)}, {"nil (reset)", nil}, {"rgba translucent", color.RGBA{0x10, 0x20, 0x30, 0x80}}} {
		c := c
		add("EncodeBackgroundColor "+c.name, enc(func(w io.Writer) error { return uv.EncodeBackgroundColor(w, c.c) }))
		add("EncodeForegroundColor "+c.name, enc(func(w io.Writer) error { return uv.EncodeForegroundColor(w, c.c) }))
		add("EncodeCursorColor "+c.name, enc(func(w io.Writer) error { return uv.EncodeCursorColor(w, c.c) }))
	}
	for _, on := range []bool{true, false} {
		on := on
		add("EncodeBracketedPaste "+boolStr(on), enc(func(w io.Writer) error { return uv.EncodeBracketedPaste(w, on) }))
	}
	for m, name := range []string{"none", "press", "click", "drag", "motion"} {
		m := uv.MouseMode(m)
		add("EncodeMouseMode "+name, enc(func(w io.Writer) error { return uv.EncodeMouseMode(w, m) }))
	}
	for e, name := range []string{"legacy", "sgr", "sgr-pixel"} {
		e := uv.MouseEncoding(e)
		add("EncodeMouseEncoding "+name, enc(func(w io.Writer) error { return uv.EncodeMouseEncoding(w, e) }))
	}
	for st := uv.ProgressBarNone; st <= uv.ProgressBarWarning; st++ {
		for _, v := range []int{-5, 0, 42, 100, 150} {
			pb := uv.NewProgressBar(st, v)
			add("EncodeProgressBar "+st.String()+" "+itoa(v), obj{"clamped_value": pb.Value,
				"out": enc(func(w io.Writer) error { return uv.EncodeProgressBar(w, pb) })})
		}
	}
	add("EncodeProgressBar nil", enc(func(w io.Writer) error { return uv.EncodeProgressBar(w, nil) }))
	for _, ps := range []*uv.ProgramStatus{
		nil,
		{State: uv.ProgramStateIdle},
		{State: uv.ProgramStateWorking, Progress: 40, HasProgress: true, App: "demo", Title: "Build", Message: "compiling"},
		{State: uv.ProgramStateBlocked, Kind: uv.ProgramStatusKindQuestion, ID: "job/1"},
		{State: uv.ProgramStateDone},
		{State: uv.ProgramStateError, Message: "boom; with=chars"},
		{State: uv.ProgramStateClear, ID: "job/1"},
		{State: "bogus"},
	} {
		ps := ps
		name := "nil"
		if ps != nil {
			name = string(ps.State)
		}
		add("EncodeProgramStatus "+name, enc(func(w io.Writer) error { return uv.EncodeProgramStatus(w, ps) }))
	}
	for _, f := range []int{0, 1, 3, 31} {
		ke := uv.NewKeyboardEnhancements(f)
		add("EncodeKeyboardEnhancements NewKeyboardEnhancements("+itoa(f)+")", enc(func(w io.Writer) error { return uv.EncodeKeyboardEnhancements(w, ke) }))
	}
	add("EncodeKeyboardEnhancements nil", enc(func(w io.Writer) error { return uv.EncodeKeyboardEnhancements(w, nil) }))
	for _, t := range []string{"hello", "", "with\x07bel", "日本"} {
		t := t
		add("EncodeWindowTitle "+t, enc(func(w io.Writer) error { return uv.EncodeWindowTitle(w, t) }))
	}
	g.writeCases("encode/mode_encoders.json", "TERM-074,TERM-075,TERM-082,TERM-101,TERM-102,TERM-103,TERM-104,TERM-066,TERM-067",
		"exact bytes of every mode encoder: cursor shape/colour, fg/bg colours (set and reset), bracketed paste, mouse modes and encodings, progress bar (clamped), program status, kitty keyboard flags, window title",
		obj{"title": "mode encoders"}, cases)
}

func boolStr(b bool) string {
	if b {
		return "true"
	}
	return "false"
}

func itoa(i int) string {
	return string(mustJSON(i))
}

// ---------- TerminalScreen ----------

type screenRun struct {
	out   *bytes.Buffer
	s     *uv.TerminalScreen
	steps []obj
	all   bytes.Buffer
}

func newScreen(w, h int) *screenRun {
	out := &bytes.Buffer{}
	s := uv.NewTerminalScreen(out, uv.Environ{"TERM=xterm-256color"})
	s.SetColorProfile(colorprofile.TrueColor)
	s.Resize(w, h)
	return &screenRun{out: out, s: s}
}

// step runs f, then records whatever reached the writer.
func (r *screenRun) step(name string, f func(s *uv.TerminalScreen)) {
	f(r.s)
	b := r.out.Bytes()
	r.all.Write(b)
	r.steps = append(r.steps, obj{"op": name, "out": strJSON(string(b))})
	r.out.Reset()
}

func styled(s string) uv.Drawable { return uv.NewStyledString(s) }

func display(s string) func(*uv.TerminalScreen) {
	return func(t *uv.TerminalScreen) { _ = t.Display(styled(s)) }
}

func flush(t *uv.TerminalScreen) { _ = t.Flush() }

func (g *generator) screenGolden(name, reqs, desc string, w, h int, build func(r *screenRun)) {
	r := newScreen(w, h)
	build(r)
	g.writeRaw("screen/"+name+".golden", r.all.Bytes(), reqs, desc+" (raw concatenated output)")
	g.writeJSON("screen/"+name+".json", obj{
		"setup": obj{"term": "xterm-256color", "profile": "TrueColor", "width": w, "height": h, "writer": "bytes.Buffer (not a tty: no hard tabs, no backspace optimisation)"},
		"steps": r.steps,
	}, reqs, desc+" (per-step output)")
}

func genScreen(g *generator) {
	g.screenGolden("inline_first_frame", "TERM-178,TERM-133,TERM-181,TERM-184", "inline TerminalScreen: Display of a 2-line frame on a 20x5 screen", 20, 5, func(r *screenRun) {
		r.step("Display(\"Hello\\nWorld\")", display("Hello\nWorld"))
	})
	g.screenGolden("inline_single_cell_change", "TERM-134,TERM-135,TERM-184", "inline: second Display changes one cell", 20, 5, func(r *screenRun) {
		r.step("Display(\"Hello\\nWorld\")", display("Hello\nWorld"))
		r.step("Display(\"Hello\\nWorlD\")", display("Hello\nWorlD"))
		r.step("Display(nil) no change", func(t *uv.TerminalScreen) { _ = t.Display(nil) })
	})
	g.screenGolden("altscreen_enter_display_exit", "TERM-179,TERM-180,TERM-175,TERM-164", "EnterAltScreen, Display, ExitAltScreen, Display", 20, 4, func(r *screenRun) {
		r.step("Display(\"inline\")", display("inline"))
		r.step("EnterAltScreen; Flush", func(t *uv.TerminalScreen) { t.EnterAltScreen(); flush(t) })
		r.step("Display(\"full\\nscreen\")", display("full\nscreen"))
		r.step("ExitAltScreen; Flush", func(t *uv.TerminalScreen) { t.ExitAltScreen(); flush(t) })
		r.step("Display(\"inline again\")", display("inline again"))
	})
	g.screenGolden("altscreen_with_visible_cursor_and_kitty", "TERM-179,TERM-180,TERM-067", "alt screen enter/exit re-assert visible cursor and kitty flags", 10, 3, func(r *screenRun) {
		r.step("ShowCursor; SetKeyboardEnhancements(3); Flush", func(t *uv.TerminalScreen) {
			t.ShowCursor()
			t.SetKeyboardEnhancements(uv.NewKeyboardEnhancements(3))
			flush(t)
		})
		r.step("EnterAltScreen; Flush", func(t *uv.TerminalScreen) { t.EnterAltScreen(); flush(t) })
		r.step("EnterAltScreen again; Flush", func(t *uv.TerminalScreen) { t.EnterAltScreen(); flush(t) })
		r.step("ExitAltScreen; Flush", func(t *uv.TerminalScreen) { t.ExitAltScreen(); flush(t) })
	})
	g.screenGolden("cursor_visible_positioned", "TERM-181,TERM-182", "visible cursor: output wrapped in hide/show cursor; Flush's move to the cursor position is queued in the renderer and only reaches the writer with the next Render (upstream)", 20, 3, func(r *screenRun) {
		r.step("ShowCursor; SetCursorPosition(3,1); Display(\"ab\\ncd\")", func(t *uv.TerminalScreen) {
			t.ShowCursor()
			t.SetCursorPosition(3, 1)
			_ = t.Display(styled("ab\ncd"))
		})
		r.step("SetCursorPosition(0,0); Display(\"ab\\ncX\")", func(t *uv.TerminalScreen) {
			t.SetCursorPosition(0, 0)
			_ = t.Display(styled("ab\ncX"))
		})
		r.step("Flush with nothing pending", flush)
	})
	g.screenGolden("synchronized_updates", "TERM-182", "mode 2026 on: non-empty output wrapped in CSI ?2026 h/l; empty flush writes nothing", 20, 3, func(r *screenRun) {
		r.step("SetSynchronizedUpdates(true); ShowCursor; Display(\"sync\")", func(t *uv.TerminalScreen) {
			t.SetSynchronizedUpdates(true)
			t.ShowCursor()
			_ = t.Display(styled("sync"))
		})
		r.step("Flush with nothing pending", flush)
	})
	g.screenGolden("inline_cursor_at_last_column", "TERM-181", "hidden cursor in inline mode: if the renderer cursor ends at width-1 it is moved to column 0 (queued in the renderer, not written by this Flush; upstream)", 5, 2, func(r *screenRun) {
		r.step("Display(\"abcde\")", display("abcde"))
	})
	g.screenGolden("reset_and_restore_all_modes", "TERM-185,TERM-186,TERM-105,TERM-103,TERM-104", "every mode set, then Reset (stop/suspend) and Restore (resume)", 20, 3, func(r *screenRun) {
		r.step("Display(\"app\")", display("app"))
		r.step("set all modes; Flush", func(t *uv.TerminalScreen) {
			t.EnterAltScreen()
			t.ShowCursor()
			t.SetCursorStyle(uv.CursorBar, false)
			t.SetCursorColor(rgb(0x94, 0x8a, 0xe3))
			t.SetBackgroundColor(rgb(0x22, 0x22, 0x22))
			t.SetForegroundColor(rgb(0xf7, 0xf1, 0xff))
			t.EnableBracketedPaste()
			t.SetMouseMode(uv.MouseModeMotion)
			t.SetMouseEncoding(uv.MouseEncodingSGR)
			t.SetKeyboardEnhancements(uv.NewKeyboardEnhancements(3))
			t.SetWindowTitle("demo")
			t.SetProgressBar(uv.NewProgressBar(uv.ProgressBarDefault, 50))
			t.SetProgramStatus(&uv.ProgramStatus{State: uv.ProgramStateWorking})
			flush(t)
		})
		r.step("Display(\"full\")", display("full"))
		r.step("Reset; Flush", func(t *uv.TerminalScreen) { t.Reset(); flush(t) })
		r.step("Restore; Flush", func(t *uv.TerminalScreen) { t.Restore(); flush(t) })
	})
	g.screenGolden("reset_defaults", "TERM-185,TERM-178", "Reset and Restore on a fresh inline screen with no modes set; Reset's move to the last row is only written by the Render inside Restore (upstream)", 20, 3, func(r *screenRun) {
		r.step("Display(\"x\")", display("x"))
		r.step("Reset; Flush", func(t *uv.TerminalScreen) { t.Reset(); flush(t) })
		r.step("Restore; Flush", func(t *uv.TerminalScreen) { t.Restore(); flush(t) })
	})
	g.screenGolden("reset_hidden_cursor_block_steady", "TERM-185", "Reset with an explicitly hidden cursor and a steady block shape", 20, 3, func(r *screenRun) {
		r.step("ShowCursor; SetCursorStyle(block, blink=false); HideCursor; Flush", func(t *uv.TerminalScreen) {
			t.ShowCursor()
			t.SetCursorStyle(uv.CursorBlock, false)
			t.HideCursor()
			flush(t)
		})
		r.step("Reset; Flush", func(t *uv.TerminalScreen) { t.Reset(); flush(t) })
	})
	g.screenGolden("setters_repeated", "TERM-187", "each setter called twice with the same value: upstream queues the sequence every time (no change detection)", 20, 3, func(r *screenRun) {
		r.step("SetMouseMode(drag) x2; Flush", func(t *uv.TerminalScreen) {
			t.SetMouseMode(uv.MouseModeDrag)
			t.SetMouseMode(uv.MouseModeDrag)
			flush(t)
		})
		r.step("EnableBracketedPaste x2; Flush", func(t *uv.TerminalScreen) {
			t.EnableBracketedPaste()
			t.EnableBracketedPaste()
			flush(t)
		})
		r.step("SetWindowTitle(\"t\") x2; Flush", func(t *uv.TerminalScreen) {
			t.SetWindowTitle("t")
			t.SetWindowTitle("t")
			flush(t)
		})
		r.step("SetCursorStyle(bar,true) x2; Flush", func(t *uv.TerminalScreen) {
			t.SetCursorStyle(uv.CursorBar, true)
			t.SetCursorStyle(uv.CursorBar, true)
			flush(t)
		})
		r.step("HideCursor x2; Flush", func(t *uv.TerminalScreen) {
			t.HideCursor()
			t.HideCursor()
			flush(t)
		})
	})
	g.screenGolden("insert_above", "TERM-177", "InsertAbove writes lines above an inline frame directly to the writer; empty content is a no-op", 10, 3, func(r *screenRun) {
		r.step("Display(\"frame1\\nframe2\")", display("frame1\nframe2"))
		r.step("InsertAbove(\"log line\\nsecond\")", func(t *uv.TerminalScreen) { _ = t.InsertAbove("log line\nsecond") })
		r.step("InsertAbove(\"\")", func(t *uv.TerminalScreen) { _ = t.InsertAbove("") })
		r.step("InsertAbove(long line wider than screen)", func(t *uv.TerminalScreen) { _ = t.InsertAbove("0123456789abcdefghijXYZ") })
		r.step("Display(\"frame1\\nframe3\")", display("frame1\nframe3"))
	})
	g.screenGolden("resize_inline", "TERM-188,TERM-163,TERM-164,TERM-167", "inline screen resized smaller then larger between frames", 10, 3, func(r *screenRun) {
		r.step("Display(\"aaaa\\nbbbb\\ncccc\")", display("aaaa\nbbbb\ncccc"))
		r.step("Resize(8,2); Display(\"aaaa\\nbbbb\")", func(t *uv.TerminalScreen) { t.Resize(8, 2); _ = t.Display(styled("aaaa\nbbbb")) })
		r.step("Resize(12,4); Display(\"aaaa\\nbbbb\\ncccc\\ndddd\")", func(t *uv.TerminalScreen) {
			t.Resize(12, 4)
			_ = t.Display(styled("aaaa\nbbbb\ncccc\ndddd"))
		})
	})
	g.screenGolden("resize_altscreen", "TERM-188,TERM-164,TERM-166", "alt screen resized between frames", 10, 3, func(r *screenRun) {
		r.step("EnterAltScreen; Display(\"aaaa\\nbbbb\")", func(t *uv.TerminalScreen) { t.EnterAltScreen(); _ = t.Display(styled("aaaa\nbbbb")) })
		r.step("Resize(6,2); Display(\"aaaa\\nbbbb\")", func(t *uv.TerminalScreen) { t.Resize(6, 2); _ = t.Display(styled("aaaa\nbbbb")) })
	})
	g.screenGolden("width_method_grapheme", "TERM-019,TERM-114,TERM-170,TERM-171", "same emoji frame rendered with wcwidth then with grapheme width set explicitly", 12, 2, func(r *screenRun) {
		r.step("Display(\"a👍🏽b\\n❤️x\") wcwidth", display("a👍🏽b\n❤️x"))
		r.step("SetWidthMethod(GraphemeWidth); Display(\"a👍🏽c\\n❤️y\")", func(t *uv.TerminalScreen) {
			t.SetWidthMethod(ansi.GraphemeWidth)
			_ = t.Display(styled("a👍🏽c\n❤️y"))
		})
	})
	g.screenGolden("styled_frame_profiles_truecolor", "TERM-142,TERM-112", "styled frame on a TrueColor screen", 20, 2, func(r *screenRun) {
		r.step("Display(styled)", display("\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;5;17mblue\x1b[m\n\x1b[4:3;58;2;1;2;3mcurly\x1b[m"))
	})
	for _, p := range []colorprofile.Profile{colorprofile.ANSI256, colorprofile.ANSI, colorprofile.Ascii, colorprofile.NoTTY} {
		p := p
		g.screenGolden("styled_frame_profiles_"+p.String(), "TERM-142,TERM-112", "styled frame on a "+p.String()+" screen (colours downsampled/dropped by the renderer)", 20, 2, func(r *screenRun) {
			r.s.SetColorProfile(p)
			r.step("Display(styled)", display("\x1b[1;38;2;252;97;141mred\x1b[m \x1b[48;5;17mblue\x1b[m\n\x1b[4:3;58;2;1;2;3mcurly\x1b[m"))
		})
	}
	g.screenGolden("program_status", "TERM-105,TERM-185", "program status is set, kept across Reset (not cleared), re-sent on Restore", 10, 2, func(r *screenRun) {
		r.step("SetProgramStatus(working 40%); Flush", func(t *uv.TerminalScreen) {
			t.SetProgramStatus(&uv.ProgramStatus{State: uv.ProgramStateWorking, Progress: 40, HasProgress: true})
			flush(t)
		})
		r.step("Reset; Flush", func(t *uv.TerminalScreen) { t.Reset(); flush(t) })
		r.step("Restore; Flush", func(t *uv.TerminalScreen) { t.Restore(); flush(t) })
		r.step("SetProgramStatus(nil); Flush", func(t *uv.TerminalScreen) { t.SetProgramStatus(nil); flush(t) })
	})
}
