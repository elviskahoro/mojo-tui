package main

import (
	"errors"
	"fmt"
	"strings"

	"charm.land/bubbles/v2/textinput"
	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
)

type tiStep struct {
	Step     string `json:"step"`
	Value    string `json:"value"`
	Position int    `json:"position"`
	Err      string `json:"err"`
	View     string `json:"view_plain"`
}

func tiSnap(step string, m textinput.Model) tiStep {
	e := ""
	if m.Err != nil {
		e = m.Err.Error()
	}
	return tiStep{step, m.Value(), m.Position(), e, stripANSI(m.View())}
}

// monokaiInputStyles are explicit, non-default styles (README D8 palette).
func monokaiInputStyles() textinput.Styles {
	s := textinput.DefaultStyles(true)
	s.Focused.Prompt = lipgloss.NewStyle().Foreground(lipgloss.Color("#948ae3"))
	s.Focused.Text = lipgloss.NewStyle().Foreground(lipgloss.Color("#f7f1ff"))
	s.Focused.Placeholder = lipgloss.NewStyle().Foreground(lipgloss.Color("#8b888f"))
	s.Focused.Suggestion = lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c"))
	s.Blurred = s.Focused
	s.Blurred.Text = lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c"))
	s.Cursor.Color = lipgloss.Color("#948ae3")
	return s
}

func newTI(focus bool) textinput.Model {
	m := textinput.New()
	if focus {
		m.Focus()
	}
	return m
}

func genTextinput() {
	const reqView = "CMP-TI-033,CMP-TI-034,CMP-TI-035,CMP-TI-036,CMP-TI-041"
	// Plain values.
	m := newTI(true)
	m.SetValue("hello world")
	viewPlain("textinput/value_focused_cursor_end", m.View(), "CMP-TI-001,CMP-TI-002,CMP-TI-034", "focused, value \"hello world\", cursor at end (cursor over a space)")
	m.SetCursor(6)
	viewPlain("textinput/value_focused_cursor_mid", m.View(), "CMP-TI-007,CMP-TI-034", "focused, cursor at rune 6 (over 'w')")
	m.SetWidth(20)
	viewPlain("textinput/value_focused_width20", m.View(), "CMP-TI-035", "width 20: value padded with spaces (one extra when cursor inside text)")
	m.CursorEnd()
	viewPlain("textinput/value_focused_width20_end", m.View(), "CMP-TI-035", "width 20, cursor at end")
	m.Blur()
	viewPlain("textinput/value_blurred_width20", m.View(), "CMP-TI-002,CMP-TI-041", "blurred value, width 20 (blurred text style)")
	m.SetStyles(monokaiInputStyles())
	view("textinput/value_blurred_explicit_styles", m.View(), "CMP-TI-041,CMP-CORE-015", "blurred, explicit styles")
	m.Focus()
	view("textinput/value_focused_explicit_styles", m.View(), "CMP-TI-040,CMP-TI-041,CMP-CORE-015", "focused, explicit styles (cursor colour #948ae3)")
	m = newTI(true)
	m.Prompt = "$ "
	m.SetValue("ls -la")
	viewPlain("textinput/custom_prompt", m.View(), "CMP-TI-034", "custom prompt \"$ \"")
	m = newTI(true)
	viewPlain("textinput/empty_focused", m.View(), "CMP-TI-034", "empty value, no placeholder, focused")

	// Placeholders.
	for _, ph := range []struct{ name, text string }{{"ascii", "Type something here..."}, {"cjk", "输入消息..."}, {"cjk_long", "作業ディレクトリを指定してください"}} {
		for _, w := range []int{0, 10, 20, 32} {
			for _, f := range []bool{true, false} {
				m := newTI(f)
				m.Placeholder = ph.text
				m.SetWidth(w)
				st := "focused"
				if !f {
					st = "blurred"
				}
				viewPlain(fmt.Sprintf("textinput/placeholder_%s_w%02d_%s", ph.name, w, st), m.View(), reqView+",CMP-TI-037,CMP-TI-038",
					fmt.Sprintf("placeholder %q width %d %s (upstream output, incl. known-wrong CJK/truncation per CMP-TI-038)", ph.text, w, st))
			}
		}
	}
	m = textinput.New()
	m.Placeholder = "A very long placeholder, or maybe not so much"
	m.SetWidth(10)
	putJSON("textinput/placeholder_skipped_upstream_tests", map[string]any{
		"TestChinesePlaceholder": map[string]string{"upstream_expected": "> 输入消息...       ", "actual": func() string {
			t := textinput.New()
			t.Placeholder = "输入消息..."
			t.SetWidth(20)
			return t.View()
		}()},
		"TestPlaceholderTruncate": map[string]string{"upstream_expected": "> A very …", "actual": m.View()},
	}, "CMP-TI-038", "the two skipped upstream placeholder tests: their expectation vs actual upstream View() (raw); port matches actual for v0")

	// Echo modes.
	for _, e := range []struct {
		name string
		mode textinput.EchoMode
	}{{"password", textinput.EchoPassword}, {"none", textinput.EchoNone}} {
		m := newTI(true)
		m.EchoMode = e.mode
		m.SetValue("pa世ss")
		viewPlain("textinput/echo_"+e.name+"_end", m.View(), "CMP-TI-028", "echo "+e.name+" with a wide rune (2 mask chars), cursor at end")
		m.SetCursor(2)
		viewPlain("textinput/echo_"+e.name+"_mid", m.View(), "CMP-TI-028", "echo "+e.name+", cursor on the wide rune")
	}
	m = newTI(true)
	m.EchoMode = textinput.EchoPassword
	m.EchoCharacter = '•'
	m.SetValue("secret")
	viewPlain("textinput/echo_password_custom_char", m.View(), "CMP-TI-028", "EchoCharacter '•'")

	// Overflow window moving through a 3x-width value.
	m = newTI(true)
	m.SetWidth(10)
	m.SetValue("abcdefghij世界klmnopqrstuvwxyz0123")
	steps := []tiStep{tiSnap("SetValue (cursor at end)", m)}
	for i := 0; i < 34; i++ {
		m, _ = m.Update(kp("left"))
		steps = append(steps, tiSnap("left", m))
	}
	for i := 0; i < 34; i++ {
		m, _ = m.Update(kp("right"))
		steps = append(steps, tiSnap("right", m))
	}
	m, _ = m.Update(kp("home"))
	steps = append(steps, tiSnap("home", m))
	m, _ = m.Update(kp("end"))
	steps = append(steps, tiSnap("end", m))
	putJSON("textinput/overflow_window", steps, "CMP-TI-012,CMP-TI-013,CMP-TI-035",
		"width 10, 34-rune value with CJK: visible window (stripped view) while moving left then right through it")
	m.SetCursor(15)
	viewPlain("textinput/overflow_cursor_15", m.View(), "CMP-TI-013", "overflow window raw view with cursor at rune 15")

	// Editing sequences.
	type seq struct {
		name, init string
		pos        int
		msgs       []tea.Msg
		labels     []string
		reqs       string
		echo       textinput.EchoMode
	}
	ks := func(spec string) ([]tea.Msg, []string) { return keySeq(spec), strings.Fields(spec) }
	mk := func(name, init string, pos int, spec, reqs string) seq {
		msgs, labels := ks(spec)
		return seq{name: name, init: init, pos: pos, msgs: msgs, labels: labels, reqs: reqs}
	}
	seqs := []seq{
		mk("delete_char", "hello", 5, "backspace backspace ctrl+h left delete ctrl+d home backspace delete", "CMP-TI-014,CMP-TI-015"),
		mk("word_motion", "foo  bar baz", 12, "alt+left alt+b ctrl+left alt+left alt+right alt+f ctrl+right ctrl+right", "CMP-TI-019"),
		mk("delete_word_backward", "one two   three", 15, "alt+backspace ctrl+w ctrl+backspace ctrl+w", "CMP-TI-017"),
		mk("delete_word_forward", "one two   three", 0, "alt+delete alt+d ctrl+delete alt+d", "CMP-TI-018"),
		mk("delete_before_after", "hello world", 5, "ctrl+k ctrl+a ctrl+e ctrl+u", "CMP-TI-016"),
		mk("delete_before_mid", "hello world", 6, "ctrl+u", "CMP-TI-016"),
		mk("line_start_end", "abc", 1, "ctrl+a ctrl+e home end ctrl+b ctrl+f right", "CMP-TI-007,CMP-TI-022"),
		mk("tab_without_suggestion", "abc", 3, "tab", "CMP-TI-027"),
	}
	pw := mk("password_word_ops", "one two three", 7, "alt+left alt+right ctrl+w", "CMP-TI-017,CMP-TI-019")
	pw.echo = textinput.EchoPassword
	seqs = append(seqs, pw)
	pw2 := mk("password_delete_word_forward", "one two three", 4, "alt+d", "CMP-TI-018")
	pw2.echo = textinput.EchoPassword
	seqs = append(seqs, pw2)
	for _, s := range seqs {
		m := newTI(true)
		m.EchoMode = s.echo
		m.SetValue(s.init)
		m.SetCursor(s.pos)
		steps := []tiStep{tiSnap(fmt.Sprintf("SetValue(%q) SetCursor(%d)", s.init, s.pos), m)}
		for i, msg := range s.msgs {
			m, _ = m.Update(msg)
			steps = append(steps, tiSnap(s.labels[i], m))
		}
		putJSON("textinput/edit_"+s.name, steps, s.reqs+",CMP-TI-022", "key sequence: value/position/stripped view after each press")
	}

	// Typing, paste sanitisation, CharLimit, validation.
	m = newTI(true)
	steps = []tiStep{tiSnap("New+Focus", m)}
	for _, msg := range typed("héllo 世界") {
		m, _ = m.Update(msg)
		steps = append(steps, tiSnap("type "+msg.(tea.KeyPressMsg).String(), m))
	}
	m, _ = m.Update(tea.PasteMsg{Content: "\ta\r\nb\x1bc\xffd"})
	steps = append(steps, tiSnap("paste \"\\ta\\r\\nb\\x1bc\\xffd\"", m))
	m.SetCursor(0)
	m, _ = m.Update(tea.PasteMsg{Content: "<<"})
	steps = append(steps, tiSnap("SetCursor(0) paste \"<<\"", m))
	m.SetValue("x\ty\nz")
	steps = append(steps, tiSnap("SetValue(\"x\\ty\\nz\")", m))
	m.Reset()
	steps = append(steps, tiSnap("Reset()", m))
	putJSON("textinput/typing_and_paste", steps, "CMP-TI-004,CMP-TI-006,CMP-TI-009,CMP-TI-011,CMP-TI-025,CMP-CORE-012,CMP-CORE-013",
		"typing runes, bracketed paste with tab/CRLF/ESC/invalid UTF-8 (sanitised: tab/newline -> space, controls and invalid bytes dropped)")

	m = newTI(true)
	m.CharLimit = 5
	steps = []tiStep{tiSnap("CharLimit=5", m)}
	for _, msg := range typed("abcdefg") {
		m, _ = m.Update(msg)
		steps = append(steps, tiSnap("type "+msg.(tea.KeyPressMsg).String(), m))
	}
	m.SetCursor(2)
	m, _ = m.Update(tea.PasteMsg{Content: "XYZ"})
	steps = append(steps, tiSnap("paste at 2 when full", m))
	m, _ = m.Update(kp("backspace"))
	m, _ = m.Update(tea.PasteMsg{Content: "XYZ"})
	steps = append(steps, tiSnap("backspace then paste XYZ (1 rune of room)", m))
	m.SetValue("0123456789")
	steps = append(steps, tiSnap("SetValue 10 runes", m))
	putJSON("textinput/char_limit", steps, "CMP-TI-005,CMP-TI-011", "CharLimit 5: typed, pasted and SetValue input truncated to the remaining room")
	m.SetWidth(8)
	viewPlain("textinput/char_limit_view", m.View(), "CMP-TI-005,CMP-TI-035", "CharLimit 5 value in a width-8 input")

	m = newTI(true)
	m.Validate = func(s string) error {
		if strings.ContainsAny(s, "0123456789") {
			return errors.New("digits not allowed")
		}
		return nil
	}
	steps = []tiStep{tiSnap("Validate set", m)}
	for _, msg := range typed("ab1") {
		m, _ = m.Update(msg)
		steps = append(steps, tiSnap("type "+msg.(tea.KeyPressMsg).String(), m))
	}
	m, _ = m.Update(kp("backspace"))
	steps = append(steps, tiSnap("backspace", m))
	m.SetValue("9")
	steps = append(steps, tiSnap("SetValue(\"9\")", m))
	putJSON("textinput/validate", steps, "CMP-TI-004,CMP-TI-014,CMP-TI-029", "Validate error stored in Err but never blocks the edit")

	// Suggestions.
	m = newTI(true)
	m.ShowSuggestions = true
	m.SetSuggestions([]string{"apple", "Apricot", "banana", "application", "ap"})
	type sug struct {
		Step    string   `json:"step"`
		Value   string   `json:"value"`
		Matched []string `json:"matched"`
		Index   int      `json:"index"`
		Current string   `json:"current"`
		View    string   `json:"view"`
	}
	ss := []sug{}
	snap := func(step string) {
		ss = append(ss, sug{step, m.Value(), m.MatchedSuggestions(), m.CurrentSuggestionIndex(), m.CurrentSuggestion(), m.View()})
	}
	snap("SetSuggestions")
	for _, msg := range typed("ap") {
		m, _ = m.Update(msg)
		snap("type " + msg.(tea.KeyPressMsg).String())
	}
	for _, k := range strings.Fields("down down down down ctrl+p up") {
		m, _ = m.Update(kp(k))
		snap(k)
	}
	m.Blur()
	snap("Blur() (completion not rendered)")
	m.Focus()
	m, _ = m.Update(kp("tab"))
	snap("Focus() then tab accepts")
	m, _ = m.Update(kp("x"))
	snap("type x (no match)")
	m.SetValue("")
	m, _ = m.Update(kp("B"))
	snap("SetValue(\"\") type B (case-insensitive)")
	putJSON("textinput/suggestions", ss, "CMP-TI-021,CMP-TI-024,CMP-TI-030,CMP-TI-031,CMP-TI-032,CMP-TI-034",
		"suggestions: prefix matches (case-insensitive), next/prev wrap, accept with tab, blurred input hides completion; raw View()")
	m = newTI(true)
	m.ShowSuggestions = true
	m.SetSuggestions([]string{"charmbracelet"})
	m.SetValue("char")
	viewPlain("textinput/suggestion_focused", m.View(), "CMP-TI-034", "suggestion completion rendered after the cursor, focused")
	m.SetWidth(20)
	viewPlain("textinput/suggestion_focused_width20", m.View(), "CMP-TI-034,CMP-TI-035", "suggestion completion, width 20")
	m.Blur()
	viewPlain("textinput/suggestion_blurred", m.View(), "CMP-TI-032,CMP-TI-034", "blurred input does not render the completion")

	// Unfocused update is a no-op; real cursor position.
	m = newTI(false)
	m, cmd := m.Update(kp("a"))
	type cur struct {
		Case  string `json:"case"`
		Nil   bool   `json:"nil"`
		X     int    `json:"x"`
		Y     int    `json:"y"`
		Blink bool   `json:"blink"`
		Shape int    `json:"shape"`
	}
	curs := []cur{}
	addCur := func(name string, m textinput.Model) {
		c := m.Cursor()
		if c == nil {
			curs = append(curs, cur{Case: name, Nil: true})
			return
		}
		curs = append(curs, cur{name, false, c.X, c.Y, c.Blink, int(c.Shape)})
	}
	addCur("virtual cursor on, focused", func() textinput.Model { m := newTI(true); m.SetValue("abc"); return m }())
	for _, c := range []struct {
		name  string
		value string
		pos   int
		width int
	}{{"real cursor, ascii end", "abc", 3, 0}, {"real cursor, CJK value pos 2 (rune index, not cells)", "世界abc", 2, 0}, {"real cursor, width 4 clamps x", "abcdefghij", 10, 4}} {
		m := textinput.New()
		m.SetVirtualCursor(false)
		m.Focus()
		m.SetWidth(c.width)
		m.SetValue(c.value)
		m.SetCursor(c.pos)
		addCur(c.name, m)
	}
	m2 := textinput.New()
	m2.SetVirtualCursor(false)
	addCur("real cursor, unfocused", m2)
	putJSON("textinput/real_cursor", map[string]any{"unfocused_update_value": m.Value(), "unfocused_update_cmd": cmd != nil, "cursors": curs},
		"CMP-TI-020,CMP-TI-039,CMP-TI-040", "Update while unfocused ignores input; Cursor() position with the virtual cursor disabled (x uses rune index, CMP-TI-039 / Q13)")
	m = textinput.New()
	m.SetVirtualCursor(false)
	m.Focus()
	m.SetValue("no virtual cursor")
	viewPlain("textinput/virtual_cursor_off", m.View(), "CMP-TI-040", "virtual cursor off: no reverse-video cell (cursor mode hidden)")
}
