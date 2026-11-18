package main

import (
	"errors"
	"fmt"
	"image/color"
	"io"
	"sort"
	"sync"
	"time"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/colorprofile"
)

func v(s spec) step                 { return step{view: &s} }
func c(cmd tea.Cmd) step            { return step{cmd: cmd} }
func in(s string) step              { return step{input: s} }
func send(msg tea.Msg) step         { return step{msg: msg} }
func cursorAt(x, y int) *tea.Cursor { return tea.NewCursor(x, y) }

func cursorShape(x, y int, shape tea.CursorShape, blink bool) *tea.Cursor {
	cur := tea.NewCursor(x, y)
	cur.Shape = shape
	cur.Blink = blink
	return cur
}

func msgCmd(msg tea.Msg) tea.Cmd { return func() tea.Msg { return msg } }

var (
	red   = color.RGBA{0xfc, 0x61, 0x8d, 0xff}
	blue  = color.RGBA{0x5a, 0xd4, 0xe6, 0xff}
	white = color.RGBA{0xff, 0xff, 0xff, 0xff}
)

// fakeExec is an ExecCommand that writes to its stdout instead of starting a
// process.
type fakeExec struct {
	out  io.Writer
	text string
	err  error
}

func (f *fakeExec) Run() error {
	if f.out != nil && f.text != "" {
		_, _ = io.WriteString(f.out, f.text)
	}
	return f.err
}
func (f *fakeExec) SetStdin(io.Reader)    {}
func (f *fakeExec) SetStdout(w io.Writer) { f.out = w }
func (f *fakeExec) SetStderr(io.Writer)   {}

type execDone struct{ err string }

func execCB(err error) tea.Msg {
	if err != nil {
		return execDone{err.Error()}
	}
	return execDone{"<nil>"}
}

func programScenarios() []scenario {
	hello := spec{content: "hello"}
	three := spec{content: "one\ntwo\nthree"}
	styled := "\x1b[1;38;2;252;97;141mbold red\x1b[m \x1b[4;48;2;90;212;230munder on blue\x1b[m\n" +
		"\x1b[38;5;208m256-orange\x1b[m \x1b[32mgreen\x1b[m \x1b[7mrev\x1b[m\n" +
		"\x1b]8;;https://example.com\x07link\x1b]8;;\x07 plain"

	ks := func(et, alt, all, assoc bool) tea.KeyboardEnhancements {
		return tea.KeyboardEnhancements{ReportEventTypes: et, ReportAlternateKeys: alt, ReportAllKeysAsEscapeCodes: all, ReportAssociatedText: assoc}
	}

	scs := []scenario{
		// --- lifecycle / startup and shutdown -------------------------------------
		{rel: "program/inline_startup_quit.golden", ids: "RT-002,RT-003,RT-009,RT-023,RT-106,RT-125,RT-129,RT-130,RT-140,RT-142,RT-160,RT-161",
			desc:    "inline view 'hello', first tick flushes DECRQM 2026/2027 queries then the frame; QuitMsg; final render and close sequence",
			initial: hello},
		{rel: "program/inline_empty_view.golden", ids: "RT-120,RT-140", desc: "empty content (frame height 0) then quit", initial: spec{}},
		{rel: "program/inline_kill.golden", ids: "RT-010,RT-021,RT-030", desc: "Program.Kill after first frame: no final render, terminal restored",
			initial: hello, steps: []step{v(spec{content: "changed"})}, end: endKill},
		{rel: "program/inline_interrupt.golden", ids: "RT-010,RT-024", desc: "InterruptMsg after first frame: no final render",
			initial: hello, steps: []step{v(spec{content: "changed"})}, end: endInterrupt},
		{rel: "program/inline_quit_renders_final.golden", ids: "RT-009,RT-118", desc: "view changed in the same tick as QuitMsg is still rendered by the final flush",
			initial: hello, steps: []step{{fn: func(p *tea.Program) { p.Send(setSpec{spec{content: "final"}}); p.Quit() }}}, end: endNone},
		{rel: "program/inline_ctrl_c_key.golden", ids: "RT-067,RT-100", desc: "input byte 0x03 arrives as KeyPressMsg 'ctrl+c'; model returns Quit",
			initial: spec{content: "press", showLog: true}, quitOn: "ctrl+c", steps: []step{{input: "\x03", quiet: 1500 * time.Millisecond}}, end: endNone},
		{rel: "program/no_input_startup_quit.golden", ids: "RT-085,RT-086,RT-087", desc: "WithInput(nil): no DECRQM queries, no modifyOtherKeys/kitty push or pop",
			initial: hello, noInput: true},
		{rel: "program/no_input_kitty_flags.golden", ids: "RT-087", desc: "WithInput(nil) with KeyboardEnhancements requested: still no kitty/modifyOtherKeys sequences",
			noInput: true, initial: spec{content: "k", kb: ks(true, true, false, false)}, steps: []step{v(spec{content: "k2", kb: ks(true, false, false, false)})}},
		{rel: "program/env_apple_terminal.golden", ids: "RT-106", desc: "TERM_PROGRAM=Apple_Terminal: DECRQM 2026/2027 queries are not sent",
			env: []string{"TERM=xterm-256color", "TERM_PROGRAM=Apple_Terminal"}, initial: hello},

		// --- content diffing ------------------------------------------------------
		{rel: "program/inline_content_change.golden", ids: "RT-004,RT-005,RT-118,RT-119", desc: "single-line content edits across frames: hello -> help! -> hello world -> identical (skipped)",
			initial: hello, steps: []step{v(spec{content: "help!"}), v(spec{content: "hello world"}), v(spec{content: "hello world"})}},
		{rel: "program/inline_grow_shrink.golden", ids: "RT-120,RT-122", desc: "inline frame height follows line count: 1 -> 3 -> 5 -> 2 -> 0 lines",
			initial: hello, steps: []step{v(three), v(spec{content: "a\nb\nc\nd\ne"}), v(spec{content: "x\ny"}), v(spec{})}},
		{rel: "program/inline_taller_than_terminal.golden", ids: "RT-121", desc: "7-line content in a 20x4 terminal keeps only the bottom 4 lines",
			w: 20, h: 4, initial: spec{content: "l1\nl2\nl3\nl4\nl5\nl6\nl7"}, steps: []step{v(spec{content: "m1\nm2\nm3\nm4\nm5\nm6\nm7"})}},
		{rel: "program/inline_line_wider_than_terminal.golden", ids: "RT-118", desc: "30-column line in a 20-column terminal",
			initial: spec{content: "abcdefghijklmnopqrstuvwxyz0123"}, steps: []step{v(spec{content: "short"})}},
		{rel: "program/inline_last_column.golden", ids: "RT-135", desc: "content exactly 20 columns wide, no cursor: cursor moved off the last column",
			initial: spec{content: "12345678901234567890"}, steps: []step{v(spec{content: "1234567890123456789X"})}},
		{rel: "program/inline_wide_chars.golden", ids: "RT-105,RT-148", desc: "CJK and emoji content with the default (wcwidth) width method",
			initial: spec{content: "日本語 ok\n👩‍👩‍👧 fam"}, steps: []step{v(spec{content: "日本 ok!\n👩‍👩‍👧 fam"})}},
		{rel: "program/styled_content.golden", ids: "RT-090,RT-161", desc: "SGR + OSC 8 styled multi-line content, TrueColor profile",
			profile: colorprofile.TrueColor, initial: spec{content: styled}},

		// --- alt screen -------------------------------------------------------------
		{rel: "program/altscreen_toggle.golden", ids: "RT-123,RT-129,RT-130,RT-144", desc: "inline -> alt screen -> inline -> alt screen across separate frames",
			initial: hello, steps: []step{v(spec{content: "alt", alt: true}), v(spec{content: "back"}), v(spec{content: "alt2", alt: true})}},
		{rel: "program/altscreen_start_autoexit.golden", ids: "RT-120,RT-123,RT-124", desc: "alt screen from the first frame, content edit, quit exits alt screen",
			initial: spec{content: "alt\nscreen", alt: true}, steps: []step{v(spec{content: "alt\nSCREEN", alt: true})}},
		{rel: "program/altscreen_kill.golden", ids: "RT-021,RT-124", desc: "Kill while in alt screen",
			initial: spec{content: "alt", alt: true}, end: endKill},

		// --- modes ----------------------------------------------------------------
		{rel: "program/mouse_modes.golden", ids: "RT-127", desc: "MouseMode none -> cell motion -> all motion -> cell motion -> none",
			initial: hello, steps: []step{v(spec{content: "cell", mouse: tea.MouseModeCellMotion}), v(spec{content: "all", mouse: tea.MouseModeAllMotion}),
				v(spec{content: "cel2", mouse: tea.MouseModeCellMotion}), v(spec{content: "none"})}},
		{rel: "program/mouse_allmotion_quit.golden", ids: "RT-127,RT-140", desc: "all-motion mouse mode active at quit is reset by close",
			initial: hello, steps: []step{v(spec{content: "all", mouse: tea.MouseModeAllMotion})}},
		{rel: "program/focus_toggle.golden", ids: "RT-126,RT-140", desc: "ReportFocus on -> off -> on, active at quit",
			initial: hello, steps: []step{v(spec{content: "f1", focus: true}), v(spec{content: "f0"}), v(spec{content: "f2", focus: true})}},
		{rel: "program/bracketed_paste_toggle.golden", ids: "RT-125,RT-140", desc: "DisableBracketedPasteMode true -> false -> true across frames, disabled at quit",
			initial: hello, steps: []step{v(spec{content: "nobp", noBP: true}), v(spec{content: "bp"}), v(spec{content: "nobp2", noBP: true})}},
		{rel: "program/kitty_flags_in_place.golden", ids: "RT-129", desc: "KeyboardEnhancements changed frame by frame: set-in-place CSI =flags;1u then CSI ?u",
			initial: hello, steps: []step{v(spec{content: "et", kb: ks(true, false, false, false)}), v(spec{content: "alt", kb: ks(true, true, false, false)}),
				v(spec{content: "all", kb: ks(true, true, true, false)}), v(spec{content: "assoc", kb: ks(true, true, true, true)}), v(spec{content: "none"})}},
		{rel: "program/kitty_flags_initial.golden", ids: "RT-129,RT-130", desc: "all KeyboardEnhancements on from the first frame (push) and popped on close",
			initial: spec{content: "kb", kb: ks(true, true, true, true)}},
		{rel: "program/kitty_flags_altscreen.golden", ids: "RT-129,RT-130", desc: "kitty flags with alt-screen switches: pop and re-push per switch",
			initial: spec{content: "kb", kb: ks(true, false, false, false)}, steps: []step{v(spec{content: "alt", alt: true, kb: ks(true, false, false, false)}),
				v(spec{content: "inline", kb: ks(true, true, false, false)})}},

		// --- cursor -------------------------------------------------------------------
		{rel: "program/cursor_show_move_hide.golden", ids: "RT-133,RT-134,RT-136", desc: "hidden -> shown at (0,0) -> moved to (3,1) -> hidden; 2-line content",
			initial: spec{content: "abcdef\nghijkl"}, steps: []step{v(spec{content: "abcdef\nghijkl", cursor: cursorAt(0, 0)}),
				v(spec{content: "abcdef\nghijkl", cursor: cursorAt(3, 1)}), v(spec{content: "abcdef\nghijkl"})}},
		{rel: "program/cursor_shapes.golden", ids: "RT-132,RT-134", desc: "DECSCUSR for block/underline/bar x blink/steady, non-default at quit is reset to 0",
			initial: spec{content: "c", cursor: cursorAt(1, 0)}, steps: []step{
				v(spec{content: "c", cursor: cursorShape(1, 0, tea.CursorBlock, false)}),
				v(spec{content: "c", cursor: cursorShape(1, 0, tea.CursorUnderline, true)}),
				v(spec{content: "c", cursor: cursorShape(1, 0, tea.CursorUnderline, false)}),
				v(spec{content: "c", cursor: cursorShape(1, 0, tea.CursorBar, true)}),
				v(spec{content: "c", cursor: cursorShape(1, 0, tea.CursorBar, false)}),
			}},
		{rel: "program/cursor_color.golden", ids: "RT-131,RT-140", desc: "cursor colour set -> changed -> unset (OSC 12 / OSC 112), set again at quit",
			initial: spec{content: "c", cursor: cursorAt(0, 0)}, steps: func() []step {
				c1, c2, c3 := cursorAt(0, 0), cursorAt(0, 0), cursorAt(0, 0)
				c1.Color, c2.Color = red, blue
				c3.Color = white
				return []step{v(spec{content: "c", cursor: c1}), v(spec{content: "c", cursor: c2}), v(spec{content: "c", cursor: cursorAt(0, 0)}), v(spec{content: "c", cursor: c3})}
			}()},
		{rel: "program/cursor_altscreen.golden", ids: "RT-123,RT-133", desc: "visible cursor at (2,1) in alt screen (absolute positioning)",
			initial: spec{content: "alt\nscreen", alt: true, cursor: cursorAt(2, 1)}, steps: []step{v(spec{content: "alt\nscreen", alt: true, cursor: cursorAt(4, 0)})}},

		// --- colours, title, progress, status --------------------------------------------
		{rel: "program/fg_bg_colors.golden", ids: "RT-131,RT-140", desc: "terminal fg/bg colours set, changed, unset (OSC 10/11, 110/111), set at quit",
			initial: hello, steps: []step{v(spec{content: "fg", fg: red}), v(spec{content: "bg", fg: red, bg: blue}), v(spec{content: "sw", fg: blue, bg: red}),
				v(spec{content: "un"}), v(spec{content: "end", fg: white, bg: blue})}},
		{rel: "program/window_title.golden", ids: "RT-128,RT-140", desc: "title '' -> one -> two -> '' -> three; close clears the set title",
			initial: hello, steps: []step{v(spec{content: "t1", title: "one"}), v(spec{content: "t2", title: "two"}), v(spec{content: "t0"}), v(spec{content: "t3", title: "three"})}},
		{rel: "program/window_title_initial_empty.golden", ids: "RT-128", desc: "no title ever set: no OSC 2 at start or close", initial: hello},
		{rel: "program/progress_bar.golden", ids: "RT-137,RT-138,RT-140", desc: "OSC 9;4 for each ProgressBar state and value, unchanged state skipped, active at quit",
			initial: hello, steps: []step{
				v(spec{content: "d10", pb: tea.NewProgressBar(tea.ProgressBarDefault, 10)}),
				v(spec{content: "d50", pb: tea.NewProgressBar(tea.ProgressBarDefault, 50)}),
				v(spec{content: "e", pb: tea.NewProgressBar(tea.ProgressBarError, 70)}),
				v(spec{content: "i", pb: tea.NewProgressBar(tea.ProgressBarIndeterminate, 0)}),
				v(spec{content: "w", pb: tea.NewProgressBar(tea.ProgressBarWarning, 150)}),
				v(spec{content: "n", pb: tea.NewProgressBar(tea.ProgressBarNone, 0)}),
				v(spec{content: "nil"}),
				v(spec{content: "q", pb: tea.NewProgressBar(tea.ProgressBarDefault, -5)}),
			}},
		{rel: "program/program_status.golden", ids: "RT-139", desc: "OSC 7501 program status set/changed/ID change/unset; status left set at quit",
			initial: hello, steps: []step{
				v(spec{content: "s1", ps: &tea.ProgramStatus{State: tea.ProgramStateWorking, App: "gen", Title: "Build", Progress: 10, HasProgress: true}}),
				v(spec{content: "s2", ps: &tea.ProgramStatus{State: tea.ProgramStateWorking, App: "gen", Title: "Build", Progress: 60, HasProgress: true}}),
				v(spec{content: "s3", ps: &tea.ProgramStatus{State: tea.ProgramStateBlocked, ID: "job/1", App: "gen", Kind: tea.ProgramStatusKindQuestion, Message: "Continue?"}}),
				v(spec{content: "s4"}),
				v(spec{content: "s5", ps: &tea.ProgramStatus{State: tea.ProgramStateDone, App: "gen"}}),
			}},

		// --- terminal replies changing renderer state ------------------------------
		{rel: "program/sync_output_enabled.golden", ids: "RT-104,RT-136", desc: "DECRPM reply 2026 reset (\\x1b[?2026;2$y) enables synchronized output: later frames wrapped in ?2026h/l",
			initial: spec{content: "a", cursor: cursorAt(1, 0)}, steps: []step{in("\x1b[?2026;2$y"), v(spec{content: "ab", cursor: cursorAt(2, 0)}), v(spec{content: "abc"})}},
		{rel: "program/unicode_core_enabled.golden", ids: "RT-105,RT-140", desc: "DECRPM reply 2027 set (\\x1b[?2027;1$y) switches to grapheme width and emits ?2027h; close resets ?2027l",
			initial: spec{content: "👩‍👩‍👧 x"}, steps: []step{in("\x1b[?2027;1$y"), v(spec{content: "👩‍👩‍👧 y"})}},
		{rel: "program/capability_rgb_upgrade.golden", ids: "RT-103,RT-107", desc: "ANSI256 profile; XTGETTCAP reply for RGB upgrades to TrueColor; styled content re-rendered",
			profile: colorprofile.ANSI256, initial: spec{content: "\x1b[38;2;10;200;30mtc\x1b[m"},
			steps: []step{in("\x1bP1+r524742\x1b\\"), v(spec{content: "\x1b[38;2;10;200;30mtc2\x1b[m"})}},

		// --- resize -----------------------------------------------------------------
		{rel: "program/resize_inline.golden", ids: "RT-004,RT-074,RT-075,RT-122", desc: "WindowSizeMsg 20x6 -> 30x6 -> 10x4 in inline mode",
			initial: three, steps: []step{send(tea.WindowSizeMsg{Width: 30, Height: 6}), send(tea.WindowSizeMsg{Width: 10, Height: 4})}},
		{rel: "program/resize_altscreen.golden", ids: "RT-074,RT-075,RT-122", desc: "WindowSizeMsg 20x6 -> 12x3 in alt screen",
			initial: spec{content: "alt\nscreen", alt: true}, steps: []step{send(tea.WindowSizeMsg{Width: 12, Height: 3})}},
		{rel: "program/resize_implausible_dropped.golden", ids: "RT-072,RT-099", desc: "WindowSizeMsg 5000x1 and -1x5 are dropped (no update, no redraw); 15x5 accepted",
			initial: spec{content: "log", showLog: true}, steps: []step{send(tea.WindowSizeMsg{Width: 5000, Height: 1}), send(tea.WindowSizeMsg{Width: -1, Height: 5}), send(tea.WindowSizeMsg{Width: 15, Height: 5})}},

		// --- commands writing to the output buffer -----------------------------------
		{rel: "query/clear_screen.golden", ids: "RT-052", desc: "ClearScreen between frames forces a full redraw", initial: three, steps: []step{send(tea.ClearScreen())}},
		{rel: "query/raw.golden", ids: "RT-051,RT-116", desc: "Raw(\"\\x1b]0;raw\\x07\") written verbatim on the next frame", initial: hello, steps: []step{c(tea.Raw("\x1b]0;raw\x07"))}},
		{rel: "query/set_clipboard.golden", ids: "RT-109", desc: "SetClipboard(\"hi there\") emits OSC 52 c", initial: hello, steps: []step{c(tea.SetClipboard("hi there"))}},
		{rel: "query/set_primary_clipboard.golden", ids: "RT-109", desc: "SetPrimaryClipboard(\"hi\") emits OSC 52 p", initial: hello, steps: []step{c(tea.SetPrimaryClipboard("hi"))}},
		{rel: "query/read_clipboard.golden", ids: "RT-110", desc: "ReadClipboard emits OSC 52 c query", initial: hello, steps: []step{send(tea.ReadClipboard())}},
		{rel: "query/read_primary_clipboard.golden", ids: "RT-110", desc: "ReadPrimaryClipboard emits OSC 52 p query", initial: hello, steps: []step{send(tea.ReadPrimaryClipboard())}},
		{rel: "query/request_background_color.golden", ids: "RT-111", desc: "OSC 11 query", initial: hello, steps: []step{send(tea.RequestBackgroundColor())}},
		{rel: "query/request_foreground_color.golden", ids: "RT-111", desc: "OSC 10 query", initial: hello, steps: []step{send(tea.RequestForegroundColor())}},
		{rel: "query/request_cursor_color.golden", ids: "RT-111", desc: "OSC 12 query", initial: hello, steps: []step{send(tea.RequestCursorColor())}},
		{rel: "query/request_cursor_position.golden", ids: "RT-112", desc: "DSR 6 cursor position report request", initial: hello, steps: []step{send(tea.RequestCursorPosition())}},
		{rel: "query/request_terminal_version.golden", ids: "RT-113", desc: "XTVERSION query", initial: hello, steps: []step{send(tea.RequestTerminalVersion())}},
		{rel: "query/request_capability.golden", ids: "RT-114", desc: "XTGETTCAP query for RGB", initial: hello, steps: []step{c(tea.RequestCapability("RGB"))}},
		{rel: "query/request_program_status_support.golden", ids: "RT-115", desc: "OSC 7501 support query", initial: hello, steps: []step{send(tea.RequestProgramStatusSupport())}},
		{rel: "query/request_window_size_non_tty.golden", ids: "RT-047", desc: "RequestWindowSize is a no-op when output is not a tty", initial: hello, steps: []step{send(tea.RequestWindowSize())}},
		{rel: "query/no_input_queries_suppressed.golden", ids: "RT-086", desc: "WithInput(nil): every reply-expecting query is skipped; SetClipboard and Raw still written",
			noInput: true, initial: hello, steps: []step{
				send(tea.ReadClipboard()), send(tea.RequestBackgroundColor()), send(tea.RequestForegroundColor()), send(tea.RequestCursorColor()),
				send(tea.RequestCursorPosition()), send(tea.RequestTerminalVersion()), c(tea.RequestCapability("RGB")), send(tea.RequestProgramStatusSupport()),
				c(tea.SetClipboard("ok")), c(tea.Raw("RAW")),
			}},

		// --- insert above (Println) -----------------------------------------------------
		{rel: "print/println_basic.golden", ids: "RT-048,RT-146", desc: "Println and Printf above a 1-line inline view",
			initial: hello, steps: []step{c(tea.Println("line one")), c(tea.Printf("n=%d", 2)), c(tea.Println("a\nb"))}},
		{rel: "print/println_multiline_view.golden", ids: "RT-048,RT-146", desc: "Println above a 3-line inline view",
			initial: three, steps: []step{c(tea.Println("above"))}},
		{rel: "print/program_println.golden", ids: "RT-048", desc: "Program.Println / Program.Printf from outside the loop",
			initial: hello, steps: []step{{fn: func(p *tea.Program) { p.Println("from", "outside") }}, {fn: func(p *tea.Program) { p.Printf("%03d", 7) }}}},
		{rel: "print/println_empty_noop.golden", ids: "RT-145", desc: "Println(\"\") writes nothing", initial: hello, steps: []step{c(tea.Println(""))}},
		{rel: "print/println_altscreen.golden", ids: "RT-049,DEVIATION", desc: "Println while in alt screen: upstream still writes the insert-above sequence (RT-049 says no-op; the port should emit nothing)", initial: spec{content: "alt", alt: true}, steps: []step{c(tea.Println("hidden"))}},
		{rel: "print/println_before_first_flush.golden", ids: "RT-147", desc: "Println sent before the first frame is flushed uses the pending view height",
			initial: three, early: []step{c(tea.Println("early"))}},
		{rel: "print/println_wrap_boundaries.golden", ids: "RT-146,RT-149", desc: "10-column terminal: 10-column line (no wrap), 11 columns (1 extra row), 25 columns (2 extra rows)",
			w: 10, h: 6, initial: hello, steps: []step{c(tea.Println("0123456789")), c(tea.Println("0123456789A")), c(tea.Println("0123456789012345678901234"))}},
		{rel: "print/println_width_wcwidth.golden", ids: "RT-148", desc: "4-column terminal, family emoji ZWJ sequence measured with the default wcwidth method",
			w: 4, h: 6, initial: spec{content: "v"}, steps: []step{c(tea.Println("👩‍👩‍👧"))}},
		{rel: "print/println_width_grapheme.golden", ids: "RT-105,RT-148", desc: "same as println_width_wcwidth after a 2027 reply switches to grapheme width",
			w: 4, h: 6, initial: spec{content: "v"}, steps: []step{in("\x1b[?2027;1$y"), c(tea.Println("👩‍👩‍👧"))}},

		// --- exec ------------------------------------------------------------------------
		{rel: "exec/exec_inline.golden", ids: "RT-053,RT-056,RT-058,RT-059,RT-063", desc: "Exec of a fake command writing 'child output\\r\\n': view blanked, terminal released, child output, restore re-emits modes",
			initial: spec{content: "before", mouse: tea.MouseModeCellMotion, title: "t"}, steps: []step{
				{cmd: tea.Exec(&fakeExec{text: "child output\r\n"}, execCB), quiet: 1500 * time.Millisecond},
				v(spec{content: "after", mouse: tea.MouseModeCellMotion, title: "t"}),
			}},
		{rel: "exec/exec_altscreen.golden", ids: "RT-053,RT-056,RT-063", desc: "Exec while in alt screen: last view does not leak",
			initial: spec{content: "alt view", alt: true}, steps: []step{
				{cmd: tea.Exec(&fakeExec{text: "child\r\n"}, execCB), quiet: 1500 * time.Millisecond},
				v(spec{content: "alt again", alt: true}),
			}},
		{rel: "exec/exec_error.golden", ids: "RT-055", desc: "Exec whose Run fails: terminal restored and callback receives the error",
			initial: spec{content: "x", showLog: true}, steps: []step{{cmd: tea.Exec(&fakeExec{err: errors.New("exit status 1")}, execCB), quiet: 1500 * time.Millisecond}}},
		{rel: "exec/exec_no_input.golden", ids: "RT-057", desc: "Exec with WithInput(nil)", noInput: true,
			initial: spec{content: "x", showLog: true}, steps: []step{{cmd: tea.Exec(&fakeExec{text: "child\r\n"}, execCB), quiet: 1500 * time.Millisecond}}},

		// --- input translation through the program -----------------------------------------
		{rel: "program/input_echo.golden", ids: "RT-004,RT-100,RT-125", desc: "typed keys, bracketed paste and focus events appended to the view",
			initial: spec{content: "log", showLog: true, focus: true}, steps: []step{in("a"), in("\x1b[A"), in("\x1b[200~pasted\x1b[201~"), in("\x1b[I")}},
		{rel: "program/on_mouse.golden", ids: "RT-101", desc: "SGR mouse click/release with View.OnMouse: handler Cmd result and the mouse msg both reach update",
			initial: spec{content: "m", showLog: true, onMouse: true, mouse: tea.MouseModeCellMotion}, steps: []step{in("\x1b[<0;3;1M"), in("\x1b[<0;3;1m")}},
	}

	// Colour profiles (RT-090).
	for _, pr := range []struct {
		name string
		p    colorprofile.Profile
	}{{"truecolor", colorprofile.TrueColor}, {"ansi256", colorprofile.ANSI256}, {"ansi", colorprofile.ANSI}, {"ascii", colorprofile.ASCII}, {"notty", colorprofile.NoTTY}} {
		scs = append(scs, scenario{rel: "profile/" + pr.name + ".golden", ids: "RT-090,RT-131", profile: pr.p,
			desc:    fmt.Sprintf("styled content and bg colour rendered with WithColorProfile(%s)", pr.p),
			initial: spec{content: styled, bg: blue}})
	}
	return scs
}

func genPrograms(o *outputs) {
	scs := programScenarios()
	type res struct {
		sc  scenario
		r   runResult
		err error
	}
	results := make([]res, len(scs))
	var wg sync.WaitGroup
	sem := make(chan struct{}, 32)
	for i, sc := range scs {
		wg.Add(1)
		go func() {
			defer wg.Done()
			sem <- struct{}{}
			defer func() { <-sem }()
			r, err := runScenario(sc)
			results[i] = res{sc, r, err}
		}()
	}
	wg.Wait()
	sort.Slice(results, func(i, j int) bool { return results[i].sc.rel < results[j].sc.rel })
	for _, r := range results {
		if r.err != nil {
			o.fail("%v", r.err)
			continue
		}
		o.write(r.sc.rel, r.r.out, r.sc.ids, r.sc.desc)
		log := r.r.log
		if log == nil {
			log = []string{}
		}
		rel := r.sc.rel[:len(r.sc.rel)-len(".golden")] + ".json"
		o.json(rel, map[string]any{"run_error": errString(r.r.err), "update_msgs": log}, r.sc.ids,
			"Run() error and messages delivered to update (startup ColorProfile/WindowSize/Env and driver control msgs omitted) for "+r.sc.rel)
	}
}
