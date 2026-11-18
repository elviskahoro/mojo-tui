package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"sort"
	"strings"
	"sync"
	"time"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/colorprofile"
)

// recModel is a headless model whose behaviour is configured by hooks.
type recModel struct {
	mu     *sync.Mutex
	log    *[]string
	init   tea.Cmd
	update func(m *recModel, msg tea.Msg) tea.Cmd
	view   func() tea.View
}

func newRec() *recModel {
	return &recModel{mu: &sync.Mutex{}, log: &[]string{}}
}

func (m *recModel) record(s string) {
	m.mu.Lock()
	*m.log = append(*m.log, s)
	m.mu.Unlock()
}

func (m *recModel) entries() []string {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]string{}, *m.log...)
}

func (m *recModel) Init() tea.Cmd { return m.init }
func (m *recModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	if m.update != nil {
		return m, m.update(m, msg)
	}
	return m, nil
}
func (m *recModel) View() tea.View {
	if m.view != nil {
		return m.view()
	}
	return tea.NewView("rec")
}

type tagMsg string

func tag(s string) tea.Cmd { return func() tea.Msg { return tagMsg(s) } }

// headless options: no renderer, no input, no signals.
func headless(extra ...tea.ProgramOption) []tea.ProgramOption {
	return append([]tea.ProgramOption{tea.WithInput(nil), tea.WithOutput(io.Discard), tea.WithoutRenderer(), tea.WithoutSignalHandler(),
		tea.WithEnvironment(defaultEnv), tea.WithColorProfile(colorprofile.ANSI256), tea.WithWindowSize(80, 24)}, extra...)
}

func runWithTimeout(p *tea.Program, d time.Duration) (tea.Model, error, bool) {
	type r struct {
		m   tea.Model
		err error
	}
	ch := make(chan r, 1)
	go func() {
		m, err := p.Run()
		ch <- r{m, err}
	}()
	select {
	case res := <-ch:
		return res.m, res.err, true
	case <-time.After(d):
		p.Kill()
		return nil, errors.New("timeout"), false
	}
}

func errInfo(err error) map[string]any {
	if err == nil {
		return map[string]any{"error": nil}
	}
	return map[string]any{
		"error":               err.Error(),
		"is_ErrProgramKilled": errors.Is(err, tea.ErrProgramKilled),
		"is_ErrInterrupted":   errors.Is(err, tea.ErrInterrupted),
		"is_ErrProgramPanic":  errors.Is(err, tea.ErrProgramPanic),
		"is_context_Canceled": errors.Is(err, context.Canceled),
		"is_DeadlineExceeded": errors.Is(err, context.DeadlineExceeded),
	}
}

// quitOnTag returns an update func that records tagMsgs and quits on "done".
func quitOnTag(m *recModel, msg tea.Msg) tea.Cmd {
	if t, ok := msg.(tagMsg); ok {
		m.record(string(t))
		if t == "done" {
			return tea.Quit
		}
	}
	return nil
}

func genLifecycle(o *outputs) {
	results := map[string]any{}

	// RT-001
	{
		p := tea.NewProgram(nil)
		_, err := p.Run()
		results["RT-001_nil_model"] = errInfo(err)
	}
	// RT-021 / RT-026: kill during run
	{
		m := newRec()
		started := make(chan struct{})
		m.init = func() tea.Msg { close(started); return nil }
		p := tea.NewProgram(m, headless()...)
		go func() { <-started; p.Kill() }()
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-021_kill_during_run"] = errInfo(err)
	}
	// RT-013: kill before first run
	{
		p := tea.NewProgram(newRec(), headless()...)
		p.Kill()
		_, err, ok := runWithTimeout(p, 5*time.Second)
		results["RT-013_kill_before_run"] = map[string]any{"returned": ok, "err": errInfo(err)}
	}
	// RT-024: InterruptMsg via the Interrupt command
	{
		m := newRec()
		m.init = tea.Interrupt
		p := tea.NewProgram(m, headless()...)
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-024_interrupt_cmd"] = errInfo(err)
	}
	// RT-023: Quit from Init cmd
	{
		m := newRec()
		m.init = tea.Quit
		p := tea.NewProgram(m, headless()...)
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-023_quit_cmd"] = errInfo(err)
	}
	// RT-025 / RT-094: external context cancelled, with and without cause; deadline
	{
		ctx, cancel := context.WithCancel(context.Background())
		m := newRec()
		m.init = func() tea.Msg { cancel(); return nil }
		p := tea.NewProgram(m, headless(tea.WithContext(ctx))...)
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-025_context_cancel"] = errInfo(err)

		ctx2, cancel2 := context.WithCancelCause(context.Background())
		cause := errors.New("custom cause")
		m2 := newRec()
		m2.init = func() tea.Msg { cancel2(cause); return nil }
		p2 := tea.NewProgram(m2, headless(tea.WithContext(ctx2))...)
		_, err, _ = runWithTimeout(p2, 5*time.Second)
		info := errInfo(err)
		info["is_custom_cause"] = errors.Is(err, cause)
		info["context_Cause"] = context.Cause(ctx2).Error()
		results["RT-025_context_cancel_cause"] = info

		ctx3, cancel3 := context.WithTimeout(context.Background(), 50*time.Millisecond)
		defer cancel3()
		p3 := tea.NewProgram(newRec(), headless(tea.WithContext(ctx3))...)
		_, err, _ = runWithTimeout(p3, 5*time.Second)
		results["RT-094_context_deadline"] = errInfo(err)
	}
	// RT-027: update cancels the external context then blocks briefly
	{
		ctx, cancel := context.WithCancel(context.Background())
		m := newRec()
		m.init = tag("implode")
		m.update = func(m *recModel, msg tea.Msg) tea.Cmd {
			if msg == tagMsg("implode") {
				cancel()
				time.Sleep(100 * time.Millisecond)
			}
			return nil
		}
		p := tea.NewProgram(m, headless(tea.WithContext(ctx))...)
		_, err, ok := runWithTimeout(p, 5*time.Second)
		results["RT-027_context_implode"] = map[string]any{"returned": ok, "err": errInfo(err)}
	}
	// RT-033: input read error
	{
		p := tea.NewProgram(newRec(), tea.WithInput(errReader{}), tea.WithOutput(io.Discard), tea.WithoutRenderer(), tea.WithoutSignalHandler(),
			tea.WithEnvironment(defaultEnv), tea.WithColorProfile(colorprofile.ANSI256), tea.WithWindowSize(80, 24))
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-033_read_error"] = errInfo(err)
	}
	// RT-019: Quit during initialization (from Init)
	{
		m := newRec()
		var p *tea.Program
		m.init = func() tea.Msg { p.Quit(); return nil }
		p = tea.NewProgram(m, headless()...)
		_, err, ok := runWithTimeout(p, 5*time.Second)
		results["RT-019_quit_during_init"] = map[string]any{"returned": ok, "err": errInfo(err)}
	}
	// RT-018: Quit on an unstarted program is a no-op
	{
		m := newRec()
		m.init = tea.Sequence(tag("first"), tag("second"), tag("done"))
		m.update = quitOnTag
		p := tea.NewProgram(m, headless()...)
		p.Quit()
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-018_quit_before_run_preserves_messages"] = map[string]any{"err": errInfo(err), "update_tags": m.entries()}
	}
	// RT-016: Send before Run blocks until received
	{
		m := newRec()
		m.update = quitOnTag
		p := tea.NewProgram(m, headless()...)
		sent := make(chan struct{})
		go func() { p.Send(tagMsg("before-run")); p.Send(tagMsg("done")); close(sent) }()
		_, err, _ := runWithTimeout(p, 5*time.Second)
		<-sent
		results["RT-016_send_before_run"] = map[string]any{"err": errInfo(err), "update_tags": m.entries()}
	}
	// RT-017 / RT-050: Send and Println after exit do not block
	{
		m := newRec()
		m.init = tea.Quit
		p := tea.NewProgram(m, headless()...)
		_, _, _ = runWithTimeout(p, 5*time.Second)
		done := make(chan struct{})
		go func() { p.Send(tagMsg("late")); p.Println("late"); p.Printf("%s", "late"); p.Quit(); close(done) }()
		returned := false
		select {
		case <-done:
			returned = true
		case <-time.After(2 * time.Second):
		}
		results["RT-017_RT-050_send_println_after_exit"] = map[string]any{"returned_without_blocking": returned, "update_tags": m.entries()}
	}
	// RT-012: run twice
	{
		m := newRec()
		m.init = tag("done")
		m.update = quitOnTag
		p := tea.NewProgram(m, headless()...)
		_, err1, _ := runWithTimeout(p, 5*time.Second)
		_, err2, _ := runWithTimeout(p, 5*time.Second)
		results["RT-012_run_twice"] = map[string]any{"first": errInfo(err1), "second": errInfo(err2), "update_tags": m.entries()}
	}
	// RT-022: Wait from another goroutine with Quit / Kill
	for _, kill := range []bool{false, true} {
		m := newRec()
		started := make(chan struct{})
		m.init = func() tea.Msg { close(started); return nil }
		p := tea.NewProgram(m, headless()...)
		// Wait is only called once Run is in progress: Run replaces the
		// finished channel, so a Wait that starts before Run can block forever.
		waited := make(chan struct{})
		go func() {
			<-started
			go func() { p.Wait(); close(waited) }()
			time.Sleep(20 * time.Millisecond)
			if kill {
				p.Kill()
			} else {
				p.Quit()
			}
		}()
		_, err, _ := runWithTimeout(p, 5*time.Second)
		ok := false
		select {
		case <-waited:
			ok = true
		case <-time.After(2 * time.Second):
		}
		results[fmt.Sprintf("RT-022_wait_kill_%v", kill)] = map[string]any{"wait_returned": ok, "err": errInfo(err)}
	}
	// RT-097 / RT-098: filter vetoes the first 3 QuitMsgs
	{
		m := newRec()
		var p *tea.Program
		vetoed := 0
		m.init = func() tea.Msg { return tagMsg("go") }
		m.update = func(m *recModel, msg tea.Msg) tea.Cmd {
			if msg == tagMsg("go") {
				return tea.Quit
			}
			if t, ok := msg.(tagMsg); ok && t == "requit" {
				return tea.Quit
			}
			return nil
		}
		filter := func(_ tea.Model, msg tea.Msg) tea.Msg {
			if _, ok := msg.(tea.QuitMsg); ok {
				if vetoed < 3 {
					vetoed++
					m.record(fmt.Sprintf("vetoed quit #%d", vetoed))
					return tagMsg("requit")
				}
				m.record("accepted quit")
			}
			if t, ok := msg.(tagMsg); ok && t == "drop" {
				return nil
			}
			return msg
		}
		p = tea.NewProgram(m, headless(tea.WithFilter(filter))...)
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-098_filter_vetoes_quit"] = map[string]any{"err": errInfo(err), "events": m.entries()}
	}
	// RT-039..041: sequence ordering and nested batches
	{
		mk := func(init tea.Cmd) []string {
			m := newRec()
			m.init = init
			m.update = quitOnTag
			p := tea.NewProgram(m, headless()...)
			_, _, _ = runWithTimeout(p, 5*time.Second)
			return m.entries()
		}
		results["RT-039_sequence_order"] = mk(tea.Sequence(tag("1"), tag("2"), tag("3"), tag("4"), tag("done")))
		seqBatch := mk(tea.Sequence(tag("s1"), tea.Batch(tag("b1"), tag("b2"), tag("b3")), tag("s2"), tag("done")))
		results["RT-040_sequence_with_batch"] = map[string]any{
			"first": seqBatch[0], "batch_children_sorted": sortedCopy(seqBatch[1:4]), "rest": seqBatch[4:],
		}
		nested := mk(tea.Sequence(tag("a"), tea.Sequence(tag("b"), tag("c"), tea.Batch(tag("d1"), tag("d2"))), tag("e"), tag("done")))
		results["RT-041_nested_sequence"] = map[string]any{"head": nested[:3], "batch_sorted": sortedCopy(nested[3:5]), "tail": nested[5:]}
		// Batch: all delivered, order unspecified.
		m := newRec()
		var cmds []tea.Cmd
		for i := 0; i < 100; i++ {
			cmds = append(cmds, tag("inc"))
		}
		m.init = tea.Batch(cmds...)
		count := 0
		m.update = func(m *recModel, msg tea.Msg) tea.Cmd {
			if msg == tagMsg("inc") {
				count++
				if count == 100 {
					return tea.Quit
				}
			}
			return nil
		}
		p := tea.NewProgram(m, headless()...)
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-038_batch_100_all_delivered"] = map[string]any{"delivered": count, "err": errInfo(err)}
	}
	// RT-046: Tick / Every deliver their message when called once
	{
		tm := tea.Tick(time.Millisecond, func(time.Time) tea.Msg { return "tick" })()
		em := tea.Every(time.Millisecond, func(time.Time) tea.Msg { return "every ms" })()
		results["RT-046_tick_every"] = map[string]any{"tick": tm, "every": em}
	}
	// RT-007 / RT-069 / RT-073 / RT-088 / RT-090 / RT-095: startup messages
	for _, ws := range [][2]int{{0, 0}, {100, 40}} {
		m := newRec()
		seen := 0
		m.update = func(m *recModel, msg tea.Msg) tea.Cmd {
			switch msg := msg.(type) {
			case tea.WindowSizeMsg:
				m.record(fmt.Sprintf("WindowSizeMsg %dx%d", msg.Width, msg.Height))
				seen++
			case tea.ColorProfileMsg:
				m.record("ColorProfileMsg " + msg.Profile.String())
				seen++
			case tea.EnvMsg:
				m.record(fmt.Sprintf("EnvMsg %q TERM=%q", []string(msg), msg.Getenv("TERM")))
				seen++
			}
			if seen == 3 {
				return tea.Quit
			}
			return nil
		}
		p := tea.NewProgram(m, tea.WithInput(nil), tea.WithOutput(io.Discard), tea.WithoutRenderer(), tea.WithoutSignalHandler(),
			tea.WithEnvironment([]string{"TERM=dumb", "COLUMNS=132", "LINES=50"}), tea.WithColorProfile(colorprofile.ANSI), tea.WithWindowSize(ws[0], ws[1]))
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results[fmt.Sprintf("RT-007_startup_msgs_window_%dx%d", ws[0], ws[1])] = map[string]any{"err": errInfo(err), "msgs_sorted": sortedCopy(m.entries())}
	}
	// RT-091: WithoutRenderer writes nothing to the output
	{
		var buf bytes.Buffer
		m := newRec()
		m.init = tea.Sequence(tea.Println("printed"), tea.SetClipboard("x"), tea.Quit)
		p := tea.NewProgram(m, tea.WithInput(&bytes.Buffer{}), tea.WithOutput(&buf), tea.WithoutRenderer(), tea.WithoutSignalHandler(),
			tea.WithEnvironment(defaultEnv), tea.WithColorProfile(colorprofile.ANSI256), tea.WithWindowSize(80, 24))
		_, err, _ := runWithTimeout(p, 5*time.Second)
		results["RT-091_without_renderer_output"] = map[string]any{"err": errInfo(err), "output": buf.String()}
	}
	// RT-072 / RT-099: plausible window sizes reaching update
	{
		sizes := [][2]int{{80, 24}, {0, 0}, {500, 200}, {-1, 24}, {80, -1}, {5000, 1}, {23000, 23000}, {29000, 29000}, {2000, 2000},
			{4096, 1}, {4097, 1}, {1, 4096}, {1, 4097}, {4096, 256}, {4096, 257}, {1024, 1024}, {1025, 1024}, {2, 3}}
		m := newRec()
		m.update = func(m *recModel, msg tea.Msg) tea.Cmd {
			switch msg := msg.(type) {
			case tea.WindowSizeMsg:
				if msg.Width != 7 || msg.Height != 7 {
					m.record(fmt.Sprintf("%dx%d", msg.Width, msg.Height))
				}
			case tagMsg:
				return tea.Quit
			}
			return nil
		}
		filterSeen := []string{}
		filter := func(_ tea.Model, msg tea.Msg) tea.Msg {
			if ws, ok := msg.(tea.WindowSizeMsg); ok && (ws.Width != 7 || ws.Height != 7) {
				filterSeen = append(filterSeen, fmt.Sprintf("%dx%d", ws.Width, ws.Height))
			}
			return msg
		}
		p := tea.NewProgram(m, tea.WithInput(nil), tea.WithOutput(io.Discard), tea.WithoutRenderer(), tea.WithoutSignalHandler(),
			tea.WithEnvironment(defaultEnv), tea.WithColorProfile(colorprofile.ANSI256), tea.WithWindowSize(7, 7), tea.WithFilter(filter))
		go func() {
			for _, s := range sizes {
				p.Send(tea.WindowSizeMsg{Width: s[0], Height: s[1]})
			}
			p.Send(tagMsg("done"))
		}()
		_, err, _ := runWithTimeout(p, 5*time.Second)
		var table []map[string]any
		got := map[string]bool{}
		for _, e := range m.entries() {
			got[e] = true
		}
		for _, s := range sizes {
			k := fmt.Sprintf("%dx%d", s[0], s[1])
			table = append(table, map[string]any{"width": s[0], "height": s[1], "plausible": got[k]})
		}
		results["RT-072_plausible_window_size"] = map[string]any{"err": errInfo(err), "table": table, "filter_saw": filterSeen}
	}
	// RT-106: shouldQuerySynchronizedOutput env table (observed through output)
	{
		envs := [][]string{
			{"TERM=xterm-256color"},
			{"TERM=xterm-256color", "SSH_TTY=/dev/pts/0"},
			{"TERM=xterm-256color", "TERM_PROGRAM=Apple_Terminal"},
			{"TERM=xterm-256color", "TERM_PROGRAM=iTerm.app"},
			{"TERM=xterm-256color", "TERM_PROGRAM=iTerm.app", "SSH_TTY=/dev/pts/0"},
			{"TERM=xterm-256color", "TERM_PROGRAM=Apple_Terminal", "WT_SESSION=1"},
			{"TERM=xterm-256color", "SSH_TTY=/dev/pts/0", "WT_SESSION=1"},
			{"TERM=xterm-ghostty", "TERM_PROGRAM=Apple_Terminal"},
			{"TERM=wezterm", "SSH_TTY=x"},
			{"TERM=alacritty", "SSH_TTY=x"},
			{"TERM=xterm-kitty", "SSH_TTY=x"},
			{"TERM=rio", "SSH_TTY=x"},
			{"TERM=screen", "SSH_TTY=x"},
			{"TERM=", "TERM_PROGRAM=Apple_Terminal"},
		}
		var table []map[string]any
		for _, env := range envs {
			var buf bytes.Buffer
			m := newRec()
			m.init = tea.Quit
			p := tea.NewProgram(m, tea.WithInput(&bytes.Buffer{}), tea.WithOutput(&buf), tea.WithoutSignalHandler(),
				tea.WithEnvironment(env), tea.WithColorProfile(colorprofile.ANSI256), tea.WithWindowSize(20, 5), tea.WithFPS(1))
			_, _, _ = runWithTimeout(p, 5*time.Second)
			table = append(table, map[string]any{"environ": env, "queries_sync_output": strings.Contains(buf.String(), "\x1b[?2026$p\x1b[?2027$p")})
		}
		results["RT-106_should_query_synchronized_output"] = table
	}

	o.json("lifecycle/lifecycle.json", results,
		"RT-001,RT-007,RT-012,RT-013,RT-016,RT-017,RT-018,RT-019,RT-021,RT-022,RT-023,RT-024,RT-025,RT-026,RT-027,RT-033,RT-038,RT-039,RT-040,RT-041,RT-046,RT-050,RT-069,RT-072,RT-073,RT-088,RT-090,RT-091,RT-094,RT-095,RT-097,RT-098,RT-099,RT-106",
		"headless Program lifecycle outcomes keyed by requirement: Run() errors (with errors.Is flags), message delivery order, filter veto, startup messages, plausible sizes, sync-output query env table")

	genPanics(o)
}

type errReader struct{}

func (errReader) Read([]byte) (int, error) { return 0, errors.New("read boom") }

func sortedCopy(s []string) []string {
	c := append([]string{}, s...)
	sort.Strings(c)
	return c
}

// genPanics runs panicking programs with os.Stderr redirected and keeps the
// deterministic prefix of the panic report (the stack trace is dropped).
func genPanics(o *outputs) {
	type pc struct {
		name string
		mk   func(m *recModel)
	}
	cases := []pc{
		{"update", func(m *recModel) {
			m.init = tag("boom")
			m.update = func(_ *recModel, msg tea.Msg) tea.Cmd {
				if msg == tagMsg("boom") {
					panic("testing panic behavior")
				}
				return nil
			}
		}},
		{"cmd", func(m *recModel) {
			m.init = func() tea.Msg { panic("testing goroutine panic behavior") }
		}},
		{"init", func(*recModel) {}},
		{"multiline", func(m *recModel) {
			m.init = func() tea.Msg { panic("line one\nline two") }
		}},
	}
	results := map[string]any{}
	for _, c := range cases {
		m := newRec()
		c.mk(m)
		var model tea.Model = m
		if c.name == "init" {
			model = initPanicModel{}
		}
		var buf bytes.Buffer
		p := tea.NewProgram(model, tea.WithInput(&bytes.Buffer{}), tea.WithOutput(&buf), tea.WithoutSignalHandler(),
			tea.WithEnvironment(defaultEnv), tea.WithColorProfile(colorprofile.ANSI256), tea.WithWindowSize(20, 5), tea.WithFPS(1))
		stderr, err, ok := captureStderr(func() (error, bool) {
			_, err, ok := runWithTimeout(p, 5*time.Second)
			return err, ok
		})
		if !ok {
			o.fail("panic case %s did not return", c.name)
			continue
		}
		prefix := stderr
		if i := strings.Index(stderr, "Restoring terminal...\r\n\r\n"); i >= 0 {
			prefix = stderr[:i+len("Restoring terminal...\r\n\r\n")]
		}
		results[c.name] = map[string]any{"err": errInfo(err), "stderr_prefix": prefix, "stack_follows_with_crlf": strings.Contains(stderr[len(prefix):], "goroutine ") && strings.Contains(stderr[len(prefix):], "\r\n")}
		o.write("lifecycle/panic_"+c.name+"_output.golden", buf.Bytes(), "RT-010,RT-076,RT-081",
			"terminal output when a panic in "+c.name+" is caught: no final render, terminal restored")
	}
	o.json("lifecycle/panic.json", results, "RT-076,RT-077,RT-079",
		"caught panics in Update, a Cmd goroutine, Init: Run() error flags and the stderr report up to the stack trace")
}

type initPanicModel struct{}

func (initPanicModel) Init() tea.Cmd                       { panic("panic in init") }
func (initPanicModel) Update(tea.Msg) (tea.Model, tea.Cmd) { return initPanicModel{}, nil }
func (initPanicModel) View() tea.View                      { return tea.NewView("x") }

// lockedBuf is a bytes.Buffer safe for concurrent use.
type lockedBuf struct {
	mu sync.Mutex
	b  bytes.Buffer
}

func (l *lockedBuf) Write(p []byte) (int, error) {
	l.mu.Lock()
	defer l.mu.Unlock()
	return l.b.Write(p)
}

func (l *lockedBuf) String() string {
	l.mu.Lock()
	defer l.mu.Unlock()
	return l.b.String()
}

// captureStderr redirects os.Stderr while f runs and until the panic report
// (which a Cmd goroutine may print after Run returned) is complete.
func captureStderr(f func() (error, bool)) (string, error, bool) {
	r, w, err := os.Pipe()
	if err != nil {
		return "", err, false
	}
	old := os.Stderr
	os.Stderr = w
	out := &lockedBuf{}
	done := make(chan struct{})
	go func() { _, _ = io.Copy(out, r); close(done) }()
	e, ok := f()
	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		s := out.String()
		if i := strings.Index(s, "Restoring terminal...\r\n\r\n"); i >= 0 && strings.HasSuffix(s, "\r\n") && strings.Contains(s[i:], "goroutine ") {
			break
		}
		time.Sleep(10 * time.Millisecond)
	}
	time.Sleep(50 * time.Millisecond)
	os.Stderr = old
	_ = w.Close()
	<-done
	_ = r.Close()
	return out.String(), e, ok
}
