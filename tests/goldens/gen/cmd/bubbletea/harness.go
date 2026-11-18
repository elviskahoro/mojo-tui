package main

import (
	"bytes"
	"fmt"
	"image/color"
	"io"
	"strings"
	"sync"
	"time"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/colorprofile"
)

// spec is the declarative part of a View the scenario model returns.
type spec struct {
	content string
	alt     bool
	mouse   tea.MouseMode
	focus   bool
	noBP    bool
	kb      tea.KeyboardEnhancements
	cursor  *tea.Cursor
	fg, bg  color.Color
	title   string
	pb      *tea.ProgressBar
	ps      *tea.ProgramStatus
	// showLog appends the log of received (non-startup) messages to content.
	showLog bool
	// onMouse installs View.OnMouse returning a mouseHandled message.
	onMouse bool
}

type mouseHandled struct{ s string }

// Control messages sent by the driver.
type setSpec struct{ s spec }
type runCmd struct{ cmd tea.Cmd }

// scenarioModel renders its current spec and records every message that is
// not a startup message or a driver control message.
type scenarioModel struct {
	s       spec
	log     []string
	mu      *sync.Mutex
	seen    map[string]bool
	started chan struct{}
	quitOn  string // key string that returns tea.Quit
}

func newScenarioModel(s spec) *scenarioModel {
	return &scenarioModel{s: s, mu: &sync.Mutex{}, seen: map[string]bool{}, started: make(chan struct{})}
}

func (m *scenarioModel) Init() tea.Cmd { return nil }

func (m *scenarioModel) markStart(k string) {
	if m.seen[k] {
		return
	}
	m.seen[k] = true
	if m.seen["size"] && m.seen["profile"] && m.seen["env"] {
		close(m.started)
	}
}

func (m *scenarioModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case setSpec:
		m.s = msg.s
		return m, nil
	case runCmd:
		return m, msg.cmd
	case tea.WindowSizeMsg:
		if !m.seen["size"] {
			m.markStart("size")
			return m, nil
		}
	case tea.ColorProfileMsg:
		if !m.seen["profile"] {
			m.markStart("profile")
			return m, nil
		}
	case tea.EnvMsg:
		m.markStart("env")
		return m, nil
	case tea.KeyPressMsg:
		if m.quitOn != "" && msg.String() == m.quitOn {
			m.addLog(msg)
			return m, tea.Quit
		}
	}
	m.addLog(msg)
	return m, nil
}

func (m *scenarioModel) addLog(msg tea.Msg) {
	m.mu.Lock()
	m.log = append(m.log, describeMsg(msg))
	m.mu.Unlock()
}

func (m *scenarioModel) logCopy() []string {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]string(nil), m.log...)
}

func (m *scenarioModel) View() tea.View {
	v := tea.NewView(m.s.content)
	if m.s.showLog {
		m.mu.Lock()
		lines := append([]string{m.s.content}, m.log...)
		m.mu.Unlock()
		v.SetContent(strings.Join(lines, "\n"))
	}
	v.AltScreen = m.s.alt
	v.MouseMode = m.s.mouse
	v.ReportFocus = m.s.focus
	v.DisableBracketedPasteMode = m.s.noBP
	v.KeyboardEnhancements = m.s.kb
	if m.s.cursor != nil {
		c := *m.s.cursor
		v.Cursor = &c
	}
	v.ForegroundColor = m.s.fg
	v.BackgroundColor = m.s.bg
	v.WindowTitle = m.s.title
	if m.s.pb != nil {
		pb := *m.s.pb
		v.ProgressBar = &pb
	}
	if m.s.ps != nil {
		ps := *m.s.ps
		v.ProgramStatus = &ps
	}
	if m.s.onMouse {
		v.OnMouse = func(msg tea.MouseMsg) tea.Cmd {
			s := "OnMouse " + msg.String()
			return func() tea.Msg { return mouseHandled{s} }
		}
	}
	return v
}

// describeMsg renders a message as "<Go type> <String()>" (String only when
// the type implements fmt.Stringer).
func describeMsg(msg tea.Msg) string {
	t := fmt.Sprintf("%T", msg)
	if strings.HasPrefix(t, "tea.") && len(t) > 4 && t[4] >= 'a' && t[4] <= 'z' {
		// Unexported runtime request messages also reach update (RT-006);
		// their fields may hold pointers, so record the type only.
		return t
	}
	if s, ok := msg.(fmt.Stringer); ok {
		return fmt.Sprintf("%s %q", t, s.String())
	}
	return fmt.Sprintf("%s %+v", t, msg)
}

// recWriter records all writes and when the last one happened.
type recWriter struct {
	mu   sync.Mutex
	buf  bytes.Buffer
	n    int
	last time.Time
}

func (w *recWriter) Write(p []byte) (int, error) {
	w.mu.Lock()
	defer w.mu.Unlock()
	w.buf.Write(p)
	w.n++
	w.last = time.Now()
	return len(p), nil
}

func (w *recWriter) state() (int, time.Time) {
	w.mu.Lock()
	defer w.mu.Unlock()
	return w.n, w.last
}

func (w *recWriter) bytes() []byte {
	w.mu.Lock()
	defer w.mu.Unlock()
	return append([]byte(nil), w.buf.Bytes()...)
}

// step is one driver action.
type step struct {
	view  *spec   // replace the model's spec
	cmd   tea.Cmd // returned from Update
	msg   tea.Msg // sent with Program.Send
	input string  // written to the program input
	fn    func(*tea.Program)
	quiet time.Duration // quiet period after the last write (default 300ms)
}

const (
	endQuit = iota
	endKill
	endInterrupt
	endNone // model quits by itself
)

type scenario struct {
	rel, ids, desc string
	w, h           int
	profile        colorprofile.Profile
	env            []string
	initial        spec
	steps          []step
	early          []step // performed before the first frame is flushed
	end            int
	noInput        bool
	opts           []tea.ProgramOption
	quitOn         string
	// logFile, when set, receives the model's message log as JSON.
	logFile, logIDs, logDesc string
}

type runResult struct {
	out []byte
	err error
	log []string
}

var defaultEnv = []string{"TERM=xterm-256color"}

// runScenario runs a scenario, advancing one step per rendered frame.
func runScenario(sc scenario) (runResult, error) {
	w, h := sc.w, sc.h
	if w == 0 {
		w, h = 20, 6
	}
	if sc.profile == colorprofile.Unknown {
		sc.profile = colorprofile.ANSI256 // like upstream's screen_test.go
	}
	env := sc.env
	if env == nil {
		env = defaultEnv
	}
	out := &recWriter{}
	m := newScenarioModel(sc.initial)
	m.quitOn = sc.quitOn

	var pr *io.PipeReader
	var pw *io.PipeWriter
	opts := []tea.ProgramOption{
		tea.WithFPS(1),
		tea.WithWindowSize(w, h),
		tea.WithColorProfile(sc.profile),
		tea.WithEnvironment(env),
		tea.WithOutput(out),
		tea.WithoutSignalHandler(),
	}
	hasInput := false
	for _, s := range append(append([]step(nil), sc.early...), sc.steps...) {
		if s.input != "" {
			hasInput = true
		}
	}
	switch {
	case sc.noInput:
		opts = append(opts, tea.WithInput(nil))
	case hasInput:
		pr, pw = io.Pipe()
		opts = append(opts, tea.WithInput(pr))
	default:
		opts = append(opts, tea.WithInput(&bytes.Buffer{}))
	}
	opts = append(opts, sc.opts...)
	p := tea.NewProgram(m, opts...)

	done := make(chan runResult, 1)
	go func() {
		_, err := p.Run()
		done <- runResult{err: err}
	}()

	fail := func(format string, args ...any) (runResult, error) {
		p.Kill()
		if pw != nil {
			_ = pw.Close()
		}
		<-done
		return runResult{}, fmt.Errorf("%s: %s", sc.rel, fmt.Sprintf(format, args...))
	}

	var startedAt time.Time
	select {
	case <-m.started:
		startedAt = time.Now()
	case <-time.After(5 * time.Second):
		return fail("startup messages not received")
	}
	act := func(i int, s step) error {
		switch {
		case s.view != nil:
			p.Send(setSpec{*s.view})
		case s.cmd != nil:
			p.Send(runCmd{s.cmd})
		case s.msg != nil:
			p.Send(s.msg)
		case s.input != "":
			if _, err := pw.Write([]byte(s.input)); err != nil {
				return fmt.Errorf("step %d input: %w", i, err)
			}
		case s.fn != nil:
			s.fn(p)
		}
		return nil
	}
	for i, s := range sc.early {
		if err := act(i, s); err != nil {
			return fail("%v", err)
		}
	}
	// The first tick (1s after the renderer started, which happened before
	// the startup messages were processed) flushes the startup queries and
	// the initial frame. Writes before it (e.g. an early Println) are not
	// enough, so wait past the tick first.
	time.Sleep(time.Until(startedAt.Add(1300 * time.Millisecond)))
	if !waitStep(out, 0, 300*time.Millisecond, 3*time.Second) {
		return fail("no initial frame")
	}
	for i, s := range sc.steps {
		n0, _ := out.state()
		if err := act(i, s); err != nil {
			return fail("%v", err)
		}
		q := s.quiet
		if q == 0 {
			q = 300 * time.Millisecond
		}
		waitStep(out, n0, q, 1400*time.Millisecond)
	}
	if pw != nil {
		_ = pw.Close()
	}
	switch sc.end {
	case endQuit:
		p.Quit()
	case endKill:
		p.Kill()
	case endInterrupt:
		p.Send(tea.InterruptMsg{})
	}
	var res runResult
	select {
	case res = <-done:
	case <-time.After(10 * time.Second):
		return fail("program did not exit")
	}
	res.out = out.bytes()
	res.log = m.logCopy()
	return res, nil
}

// waitStep waits for a write after n0 followed by a quiet period q. If no
// write happens within none, it returns false.
func waitStep(out *recWriter, n0 int, q, none time.Duration) bool {
	start := time.Now()
	for {
		n, last := out.state()
		if n > n0 {
			if time.Since(last) >= q {
				return true
			}
		} else if time.Since(start) >= none {
			return false
		}
		time.Sleep(5 * time.Millisecond)
	}
}

func errString(err error) any {
	if err == nil {
		return nil
	}
	return err.Error()
}
