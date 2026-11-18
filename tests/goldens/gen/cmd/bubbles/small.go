package main

import (
	"fmt"
	"strings"
	"time"

	"charm.land/bubbles/v2/cursor"
	"charm.land/bubbles/v2/help"
	"charm.land/bubbles/v2/key"
	"charm.land/bubbles/v2/paginator"
	"charm.land/bubbles/v2/spinner"
	"charm.land/bubbles/v2/stopwatch"
	"charm.land/bubbles/v2/timer"
	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
)

// ---------------------------------------------------------------- help

type helpKeys struct {
	short []key.Binding
	full  [][]key.Binding
}

func (h helpKeys) ShortHelp() []key.Binding  { return h.short }
func (h helpKeys) FullHelp() [][]key.Binding { return h.full }

func genHelp() {
	b := func(k, d string) key.Binding { return key.NewBinding(key.WithKeys(k), key.WithHelp(k, d)) }
	off := key.NewBinding(key.WithKeys("x"), key.WithHelp("x", "disabled"), key.WithDisabled())
	km := helpKeys{
		short: []key.Binding{b("↑/k", "up"), b("↓/j", "down"), off, b("/", "filter"), b("q", "quit"), b("?", "more")},
		full: [][]key.Binding{
			{b("↑/k", "up"), b("↓/j", "down"), b("g/home", "go to start"), b("G/end", "go to end")},
			{off},
			nil,
			{b("/", "filter"), off, b("esc", "clear filter")},
			{b("q", "quit"), b("?", "close help")},
		},
	}
	m := help.New()
	viewPlain("help/short_default", m.View(km), "CMP-HLP-001,CMP-HLP-002,CMP-HLP-003,CMP-HLP-004,CMP-KEY-008",
		"help short view, default separator \" • \", unlimited width, disabled binding skipped")
	m.ShowAll = true
	viewPlain("help/full_default", m.View(km), "CMP-HLP-001,CMP-HLP-002,CMP-HLP-003,CMP-HLP-006",
		"help full view, default 4-space separator; nil group and all-disabled group skipped")
	for _, w := range []int{1, 10, 20, 25, 30, 40, 60} {
		m.ShowAll = false
		m.SetWidth(w)
		viewPlain(fmt.Sprintf("help/short_width_%02d", w), m.View(km), "CMP-HLP-005,CMP-HLP-009",
			fmt.Sprintf("help short view limited to width %d (ellipsis tail rule)", w))
		m.ShowAll = true
		viewPlain(fmt.Sprintf("help/full_width_%02d", w), m.View(km), "CMP-HLP-007,CMP-HLP-009",
			fmt.Sprintf("help full view limited to width %d (per-column ellipsis rule)", w))
	}
	m = help.New()
	view("help/empty_short", m.ShortHelpView(nil), "CMP-HLP-004", "ShortHelpView of no bindings is empty")
	view("help/empty_full", m.FullHelpView(nil), "CMP-HLP-006", "FullHelpView of no groups is empty")
	// Explicit styles: colour-independent of the default theme.
	m.Styles = help.Styles{
		ShortKey:       lipgloss.NewStyle().Foreground(lipgloss.Color("#5ad4e6")),
		ShortDesc:      lipgloss.NewStyle().Foreground(lipgloss.Color("#8b888f")),
		ShortSeparator: lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c")),
		Ellipsis:       lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c")),
		FullKey:        lipgloss.NewStyle().Foreground(lipgloss.Color("#5ad4e6")).Bold(true),
		FullDesc:       lipgloss.NewStyle().Foreground(lipgloss.Color("#8b888f")),
		FullSeparator:  lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c")),
	}
	m.ShortSeparator = " | "
	m.FullSeparator = " | "
	m.Ellipsis = "..."
	view("help/short_explicit_styles", m.View(km), "CMP-HLP-004,CMP-CORE-015",
		"help short view with explicit styles, custom separator \" | \"")
	m.SetWidth(24)
	view("help/short_explicit_styles_width_24", m.View(km), "CMP-HLP-005",
		"help short view, explicit styles, custom ellipsis \"...\", width 24")
	m.ShowAll = true
	m.SetWidth(0)
	view("help/full_explicit_styles", m.View(km), "CMP-HLP-006,CMP-CORE-015",
		"help full view with explicit styles (FullKey bold), custom separator \" | \"")
}

// ---------------------------------------------------------------- cursor

func genCursor() {
	type st struct {
		Step      string `json:"step"`
		Mode      string `json:"mode"`
		IsBlinked bool   `json:"is_blinked"`
		View      string `json:"view"`
		HasCmd    bool   `json:"returns_cmd"`
	}
	var steps []st
	c := cursor.New()
	c.Style = lipgloss.NewStyle().Foreground(lipgloss.Color("#948ae3"))
	c.TextStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#f7f1ff"))
	c.SetChar("a")
	rec := func(name string, hasCmd bool) {
		steps = append(steps, st{name, c.Mode().String(), c.IsBlinked, c.View(), hasCmd})
	}
	rec("New()+SetChar(a)", false)
	cmd := c.Focus()
	rec("Focus()", cmd != nil)
	cmd = c.SetMode(cursor.CursorStatic)
	rec("SetMode(static)", cmd != nil)
	cmd = c.SetMode(cursor.CursorHide)
	rec("SetMode(hidden)", cmd != nil)
	cmd = c.SetMode(cursor.Mode(7))
	rec("SetMode(7) out of range", cmd != nil)
	cmd = c.SetMode(cursor.CursorBlink)
	rec("SetMode(blink)", cmd != nil)
	c.Blur()
	rec("Blur()", false)
	cmd = c.SetMode(cursor.CursorStatic)
	rec("SetMode(static) while blurred", cmd != nil)
	putJSON("cursor/states", steps, "CMP-CUR-001,CMP-CUR-002,CMP-CUR-003,CMP-CUR-004,CMP-CUR-009,CMP-CUR-010",
		"cursor mode/IsBlinked/View after Focus, SetMode and Blur; explicit Style/TextStyle colours")

	c = cursor.New()
	c.SetChar("x")
	view("cursor/blurred_default_style", c.View(), "CMP-CUR-009", "blurred cursor renders TextStyle (unstyled) char")
	c.Focus()
	view("cursor/focused_default_style", c.View(), "CMP-CUR-009", "focused cursor renders reverse-video char with default Style")
	c.SetChar("世")
	view("cursor/focused_wide_char", c.View(), "CMP-CUR-009,CMP-CUR-010", "focused cursor over a wide character")
	c.SetChar("")
	view("cursor/focused_empty_char", c.View(), "CMP-CUR-009", "focused cursor with empty char")

	names := []string{}
	for _, md := range []cursor.Mode{cursor.CursorBlink, cursor.CursorStatic, cursor.CursorHide} {
		names = append(names, fmt.Sprintf("%d=%s", int(md), md.String()))
	}
	putJSON("cursor/mode_strings", names, "CMP-CUR-002", "cursor Mode integer values and String()")
}

// ---------------------------------------------------------------- spinner

var spinners = []struct {
	name string
	s    spinner.Spinner
}{
	{"Line", spinner.Line}, {"Dot", spinner.Dot}, {"MiniDot", spinner.MiniDot},
	{"Jump", spinner.Jump}, {"Pulse", spinner.Pulse}, {"Points", spinner.Points},
	{"Globe", spinner.Globe}, {"Moon", spinner.Moon}, {"Monkey", spinner.Monkey},
	{"Meter", spinner.Meter}, {"Hamburger", spinner.Hamburger}, {"Ellipsis", spinner.Ellipsis},
}

func genSpinner() {
	type spin struct {
		Name     string   `json:"name"`
		FPSNanos int64    `json:"fps_ns"`
		Frames   []string `json:"frames"`
		Widths   []int    `json:"frame_widths"`
		Views    []string `json:"views_after_ticks"`
	}
	var all []spin
	style := lipgloss.NewStyle().Foreground(lipgloss.Color("#948ae3"))
	for _, sp := range spinners {
		m := spinner.New(spinner.WithSpinner(sp.s), spinner.WithStyle(style))
		var widths []int
		for _, f := range sp.s.Frames {
			widths = append(widths, lipgloss.Width(f))
		}
		var views []string
		for i := 0; i <= len(sp.s.Frames); i++ { // one full cycle plus wrap
			views = append(views, m.View())
			m, _ = m.Update(m.Tick())
		}
		all = append(all, spin{sp.name, int64(sp.s.FPS), sp.s.Frames, widths, views})
		view("spinner/"+strings.ToLower(sp.name)+"_frame0_styled", spinner.New(spinner.WithSpinner(sp.s), spinner.WithStyle(style)).View(),
			"CMP-SPN-001,CMP-SPN-007", sp.name+" spinner first frame rendered with an explicit foreground style")
	}
	putJSON("spinner/builtin", all, "CMP-SPN-001,CMP-SPN-004,CMP-SPN-007",
		"every built-in spinner: frames, interval in ns, cell widths, styled View() after 0..len(frames) accepted ticks (wraps to frame 0)")

	// Routing: foreign id ignored, id 0 accepted, stale tag ignored.
	a := spinner.New(spinner.WithSpinner(spinner.Line))
	b := spinner.New(spinner.WithSpinner(spinner.Line))
	type step struct {
		Step string `json:"step"`
		A    string `json:"a_view"`
		B    string `json:"b_view"`
		ACmd bool   `json:"a_returned_cmd"`
		BCmd bool   `json:"b_returned_cmd"`
	}
	var steps []step
	deliver := func(name string, msg tea.Msg) {
		var ca, cb tea.Cmd
		a, ca = a.Update(msg)
		b, cb = b.Update(msg)
		steps = append(steps, step{name, a.View(), b.View(), ca != nil, cb != nil})
	}
	steps = append(steps, step{"initial", a.View(), b.View(), false, false})
	deliver("a.Tick() (a's id, tag 0)", a.Tick())
	staleA := a.Tick() // tag 1
	deliver("a.Tick() (a's id, tag 1)", staleA)
	deliver("replay stale a tick (tag 1, a now at tag 2)", staleA)
	deliver("TickMsg{ID: 0} global tick", spinner.TickMsg{})
	deliver("b.Tick()", b.Tick())
	deliver("TickMsg{ID: 9999} foreign id", spinner.TickMsg{ID: 9999})
	putJSON("spinner/routing", steps, "CMP-SPN-003,CMP-SPN-004,CMP-SPN-006,CMP-CORE-002",
		"two Line spinners: ticks routed by id, stale tags dropped, ID 0 accepted by both")

	m := spinner.New(spinner.WithSpinner(spinner.Spinner{}))
	view("spinner/empty_frames_error", m.View(), "CMP-SPN-007", "spinner with no frames renders \"(error)\"")
	m = spinner.New()
	view("spinner/default_new", m.View(), "CMP-SPN-002", "spinner.New() defaults to Line frame 0 with zero style")
}

// ---------------------------------------------------------------- timer / durations

func genTimer() {
	durs := []time.Duration{0, 1, 999, 1500, time.Microsecond, 1500 * time.Microsecond, 999 * time.Millisecond,
		500 * time.Millisecond, time.Second, 1500 * time.Millisecond, 10 * time.Second, time.Minute, 90 * time.Second,
		time.Hour + 2*time.Minute + 3*time.Second, 100 * time.Hour, -500 * time.Millisecond, -time.Second,
		-1, 83333333, 2*time.Second + 50*time.Millisecond, 1<<63 - 1}
	type dj struct {
		Nanos int64  `json:"ns"`
		View  string `json:"view"`
	}
	var rows []dj
	for _, d := range durs {
		rows = append(rows, dj{int64(d), timer.New(d).View()})
	}
	putJSON("timer/duration_strings", rows, "CMP-TMR-008,CMP-SW-006",
		"timer.New(d).View() = Go time.Duration.String() for representative durations (ns, µs, ms, s, m, h, negative, max)")

	type tstep struct {
		Step     string `json:"step"`
		View     string `json:"view"`
		Running  bool   `json:"running"`
		Timedout bool   `json:"timedout"`
		Cmd      bool   `json:"returned_cmd"`
	}
	run := func(name string, timeout, interval time.Duration, n int) {
		t := timer.New(timeout, timer.WithInterval(interval))
		steps := []tstep{{"New", t.View(), t.Running(), t.Timedout(), false}}
		for i := 0; i < n; i++ {
			var c tea.Cmd
			t, c = t.Update(timer.TickMsg{ID: t.ID()})
			steps = append(steps, tstep{fmt.Sprintf("tick %d", i+1), t.View(), t.Running(), t.Timedout(), c != nil})
		}
		putJSON("timer/"+name, steps, "CMP-TMR-001,CMP-TMR-002,CMP-TMR-005,CMP-TMR-008,CMP-TMR-009", fmt.Sprintf("timer %v interval %v: View/Running/Timedout after %d ticks (ticks after timeout ignored)", timeout, interval, n))
	}
	run("countdown_3s_by_1s", 3*time.Second, time.Second, 5)
	run("overshoot_2500ms_by_1s", 2500*time.Millisecond, time.Second, 4)
	run("countdown_1s_by_100ms", time.Second, 100*time.Millisecond, 12)

	// Routing: foreign id ignored; ID 0 accepted; stop via StartStopMsg is private, so use Stop() cmd output.
	t := timer.New(5*time.Second, timer.WithInterval(time.Second))
	steps := []tstep{{"New", t.View(), t.Running(), t.Timedout(), false}}
	t, _ = t.Update(timer.TickMsg{ID: t.ID() + 1000})
	steps = append(steps, tstep{"foreign id tick", t.View(), t.Running(), t.Timedout(), false})
	t, _ = t.Update(timer.TickMsg{ID: 0})
	steps = append(steps, tstep{"ID 0 tick", t.View(), t.Running(), t.Timedout(), false})
	stop := t.Stop()()
	t, _ = t.Update(stop)
	steps = append(steps, tstep{"Stop() message", t.View(), t.Running(), t.Timedout(), false})
	t, _ = t.Update(timer.TickMsg{ID: t.ID()})
	steps = append(steps, tstep{"tick while stopped", t.View(), t.Running(), t.Timedout(), false})
	start := t.Start()()
	t, _ = t.Update(start)
	steps = append(steps, tstep{"Start() message", t.View(), t.Running(), t.Timedout(), false})
	t, _ = t.Update(timer.TickMsg{ID: t.ID()})
	steps = append(steps, tstep{"tick", t.View(), t.Running(), t.Timedout(), false})
	putJSON("timer/routing_start_stop", steps, "CMP-TMR-004,CMP-TMR-005,CMP-TMR-007",
		"timer: foreign-id tick ignored, ID 0 accepted, Stop/Start messages gate ticks (returned_cmd not tracked)")
}

// ---------------------------------------------------------------- stopwatch

func genStopwatch() {
	type sstep struct {
		Step    string `json:"step"`
		View    string `json:"view"`
		Running bool   `json:"running"`
	}
	startMsg := func(m stopwatch.Model) tea.Msg {
		// Start() = Sequence(emit StartStopMsg, tick); run only the immediate first command.
		msg := m.Start()()
		return firstOfSequence(msg)
	}
	sw := stopwatch.New(stopwatch.WithInterval(time.Second))
	steps := []sstep{{"New(WithInterval(1s))", sw.View(), sw.Running()}}
	sw, _ = sw.Update(stopwatch.TickMsg{ID: sw.ID()})
	steps = append(steps, sstep{"tick before start (ignored)", sw.View(), sw.Running()})
	sw, _ = sw.Update(startMsg(sw))
	steps = append(steps, sstep{"StartStopMsg from Start()", sw.View(), sw.Running()})
	for i := 0; i < 3; i++ {
		sw, _ = sw.Update(stopwatch.TickMsg{ID: sw.ID()})
		steps = append(steps, sstep{fmt.Sprintf("tick %d", i+1), sw.View(), sw.Running()})
	}
	sw, _ = sw.Update(stopwatch.TickMsg{ID: 0})
	steps = append(steps, sstep{"ID 0 tick (no wildcard, ignored)", sw.View(), sw.Running()})
	sw, _ = sw.Update(sw.Stop()())
	steps = append(steps, sstep{"Stop()", sw.View(), sw.Running()})
	sw, _ = sw.Update(stopwatch.TickMsg{ID: sw.ID()})
	steps = append(steps, sstep{"tick while stopped", sw.View(), sw.Running()})
	sw, _ = sw.Update(sw.Reset()())
	steps = append(steps, sstep{"Reset()", sw.View(), sw.Running()})
	putJSON("stopwatch/interval_1s", steps, "CMP-SW-001,CMP-SW-003,CMP-SW-004,CMP-SW-005,CMP-SW-006",
		"stopwatch WithInterval(1s): start, ticks, ID-0 tick ignored, stop, reset")

	sw = stopwatch.New()
	steps = []sstep{{"New() default interval", sw.View(), sw.Running()}}
	sw, _ = sw.Update(startMsg(sw))
	for i := 0; i < 3; i++ {
		sw, _ = sw.Update(stopwatch.TickMsg{ID: sw.ID()})
		steps = append(steps, sstep{fmt.Sprintf("tick %d", i+1), sw.View(), sw.Running()})
	}
	putJSON("stopwatch/default_interval_upstream", steps, "CMP-SW-002,DEVIATION",
		"UPSTREAM behaviour: stopwatch.New() leaves Interval 0 so ticks never advance (stays 0s); the port defaults to 1s (Deviation) and must replace this")
}

// firstOfSequence returns the message of the first command in a tea.Sequence
// (an unexported []tea.Cmd), or the message itself if it is not a sequence.
func firstOfSequence(msg tea.Msg) tea.Msg {
	cmds := cmdSlice(msg)
	if cmds == nil {
		return msg
	}
	return cmds[0]()
}

// ---------------------------------------------------------------- paginator

func genPaginator() {
	p := paginator.New()
	type pj struct {
		Type         int    `json:"type"`
		Page         int    `json:"page"`
		PerPage      int    `json:"per_page"`
		TotalPages   int    `json:"total_pages"`
		ActiveDot    string `json:"active_dot"`
		InactiveDot  string `json:"inactive_dot"`
		ArabicFormat string `json:"arabic_format"`
	}
	putJSON("paginator/new_defaults", pj{int(p.Type), p.Page, p.PerPage, p.TotalPages, p.ActiveDot, p.InactiveDot, p.ArabicFormat},
		"CMP-PAG-001", "paginator.New() defaults")

	type sp struct {
		PerPage int `json:"per_page"`
		Items   int `json:"items"`
		Returns int `json:"returns"`
		Total   int `json:"total_pages"`
	}
	var sps []sp
	for _, c := range [][2]int{{1, 0}, {1, -3}, {1, 1}, {1, 7}, {3, 7}, {3, 9}, {10, 1}, {10, 100}, {10, 101}} {
		m := paginator.New(paginator.WithPerPage(c[0]), paginator.WithTotalPages(4))
		r := m.SetTotalPages(c[1])
		sps = append(sps, sp{c[0], c[1], r, m.TotalPages})
	}
	putJSON("paginator/set_total_pages", sps, "CMP-PAG-003",
		"SetTotalPages(items) starting from TotalPages=4: items<1 keeps the current total")

	type bounds struct {
		Page    int  `json:"page"`
		PerPage int  `json:"per_page"`
		Len     int  `json:"length"`
		Start   int  `json:"start"`
		End     int  `json:"end"`
		OnPage  int  `json:"items_on_page"`
		First   bool `json:"on_first_page"`
		Last    bool `json:"on_last_page"`
	}
	var bs, bad []bounds
	for _, c := range [][3]int{{0, 3, 10}, {1, 3, 10}, {3, 3, 10}, {0, 5, 0}, {0, 5, 3}, {2, 5, 15}} {
		m := paginator.New(paginator.WithPerPage(c[1]))
		m.SetTotalPages(c[2])
		m.Page = c[0]
		s, e := m.GetSliceBounds(c[2])
		bs = append(bs, bounds{c[0], c[1], c[2], s, e, m.ItemsOnPage(c[2]), m.OnFirstPage(), m.OnLastPage()})
	}
	putJSON("paginator/slice_bounds", bs, "CMP-PAG-005,CMP-PAG-007", "GetSliceBounds/ItemsOnPage/OnFirst/OnLastPage for in-range pages")
	for _, c := range [][3]int{{5, 3, 10}, {4, 3, 10}} {
		m := paginator.New(paginator.WithPerPage(c[1]))
		m.SetTotalPages(c[2])
		m.Page = c[0]
		s, e := m.GetSliceBounds(c[2])
		bad = append(bad, bounds{c[0], c[1], c[2], s, e, m.ItemsOnPage(c[2]), m.OnFirstPage(), m.OnLastPage()})
	}
	putJSON("paginator/slice_bounds_past_end_upstream", bad, "CMP-PAG-006,DEVIATION",
		"UPSTREAM behaviour: Page past the data gives start > end and negative ItemsOnPage; the port clamps (Deviation) and must replace this")

	// Key navigation and views.
	m := paginator.New(paginator.WithTotalPages(5))
	type ks struct {
		Key    string `json:"key"`
		Page   int    `json:"page"`
		Arabic string `json:"arabic_view"`
		Dots   string `json:"dots_view"`
	}
	var kss []ks
	rec := func(k string) {
		d := m
		d.Type = paginator.Dots
		kss = append(kss, ks{k, m.Page, m.View(), d.View()})
	}
	rec("(initial)")
	for _, k := range strings.Fields("left right l pgdown right right right h pgup left left a") {
		m, _ = m.Update(kp(k))
		rec(k)
	}
	putJSON("paginator/keys_and_views", kss, "CMP-PAG-002,CMP-PAG-007,CMP-PAG-008,CMP-PAG-009",
		"5 pages: key presses move Page (clamped at both ends); Arabic and Dots views after each")

	for _, c := range []struct {
		name  string
		total int
		page  int
		typ   paginator.Type
		fmt   string
	}{
		{"arabic_1_of_1", 1, 0, paginator.Arabic, ""},
		{"arabic_3_of_12", 12, 2, paginator.Arabic, ""},
		{"arabic_custom_format", 12, 11, paginator.Arabic, "page %02d of %d (100%%)"},
		{"dots_1", 1, 0, paginator.Dots, ""},
		{"dots_first_of_6", 6, 0, paginator.Dots, ""},
		{"dots_last_of_6", 6, 5, paginator.Dots, ""},
	} {
		m := paginator.New(paginator.WithTotalPages(c.total))
		m.Page = c.page
		m.Type = c.typ
		if c.fmt != "" {
			m.ArabicFormat = c.fmt
		}
		view("paginator/"+c.name, m.View(), "CMP-PAG-009,CMP-PAG-010", "paginator view "+c.name)
	}
	m = paginator.New(paginator.WithTotalPages(4))
	m.Type = paginator.Dots
	m.Page = 1
	m.ActiveDot = lipgloss.NewStyle().Foreground(lipgloss.Color("#fce566")).Render("■")
	m.InactiveDot = lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c")).Render("□")
	view("paginator/dots_styled", m.View(), "CMP-PAG-009", "paginator Dots with pre-styled custom dots, page 2 of 4")
}
