package main

import (
	"fmt"
	"regexp"
	"strings"
	"unicode"

	"charm.land/bubbles/v2/textarea"
	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"

	"github.com/elviskahoro/tui/tests/goldens/gen/cmd/bubbles/tacases"
)

var slugRe = regexp.MustCompile(`[^a-z0-9]+`)

func slug(s string) string {
	return strings.Trim(slugRe.ReplaceAllString(strings.ToLower(s), "_"), "_")
}

// upstreamStrip mirrors textarea_test.go stripString: strip ANSI, trim each
// line's trailing whitespace, drop empty lines.
func upstreamStrip(s string) string {
	var lines []string
	for _, l := range strings.Split(stripANSI(s), "\n") {
		if t := strings.TrimRightFunc(l, unicode.IsSpace); t != "" {
			lines = append(lines, t)
		}
	}
	return strings.Join(lines, "\n")
}

type taStep struct {
	Step   string `json:"step"`
	Value  string `json:"value"`
	Line   int    `json:"line"`
	Column int    `json:"column"`
	Height int    `json:"height"`
	YOff   int    `json:"scroll_y_offset"`
	Sel    string `json:"selected_text"`
	View   string `json:"view_plain"`
}

func taSnap(step string, m textarea.Model) taStep {
	return taStep{step, m.Value(), m.Line(), m.Column(), m.Height(), m.ScrollYOffset(), m.SelectedText(), stripANSI(m.View())}
}

func monokaiAreaStyles() textarea.Styles {
	s := textarea.DefaultStyles(true)
	f := &s.Focused
	f.Base = lipgloss.NewStyle()
	f.Text = lipgloss.NewStyle().Foreground(lipgloss.Color("#f7f1ff"))
	f.CursorLine = lipgloss.NewStyle().Background(lipgloss.Color("#2d2a2e"))
	f.CursorLineNumber = lipgloss.NewStyle().Foreground(lipgloss.Color("#fce566"))
	f.LineNumber = lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c"))
	f.EndOfBuffer = lipgloss.NewStyle().Foreground(lipgloss.Color("#69676c"))
	f.Placeholder = lipgloss.NewStyle().Foreground(lipgloss.Color("#8b888f"))
	f.Prompt = lipgloss.NewStyle().Foreground(lipgloss.Color("#948ae3"))
	f.Selection = lipgloss.NewStyle().Background(lipgloss.Color("#5ad4e6")).Foreground(lipgloss.Color("#222222"))
	s.Blurred = s.Focused
	s.Blurred.CursorLine = lipgloss.NewStyle()
	s.Blurred.Text = lipgloss.NewStyle().Foreground(lipgloss.Color("#8b888f"))
	s.Cursor.Color = lipgloss.Color("#948ae3")
	return s
}

func genTextarea() {
	// Every reproducible upstream TestView case, raw.
	type tvRow struct {
		Name          string `json:"name"`
		File          string `json:"file"`
		MatchesUpstrm bool   `json:"stripped_view_matches_upstream_expectation"`
		ColumnOffset  int    `json:"line_info_column_offset"`
		UpstreamCol   int    `json:"upstream_expected_cursor_col"`
		UpstreamRow   int    `json:"upstream_expected_cursor_row"`
		Line          int    `json:"line"`
		Height        int    `json:"height"`
	}
	var rows []tvRow
	for _, c := range tacases.Cases() {
		m := tacases.NewTextArea()
		if c.ModelFunc != nil {
			m = c.ModelFunc(m)
		}
		v := m.View()
		file := "textarea/testview/" + slug(c.Name)
		viewPlain(file, v, "CMP-TA-008,CMP-TA-045,CMP-TA-046,CMP-TA-047,CMP-TA-049,CMP-TA-050,CMP-TA-051", "upstream TestView case \""+c.Name+"\" (newTextArea: prompt \"> \", placeholder, focused)")
		rows = append(rows, tvRow{c.Name, file + ".golden", upstreamStrip(v) == upstreamStrip(c.WantView), m.LineInfo().ColumnOffset, c.WantCol, c.WantRow, m.Line(), m.Height()})
	}
	putJSON("textarea/testview/index", map[string]any{"cases": rows, "dropped_need_unexported_fields": tacases.Dropped},
		"CMP-TA-029,CMP-TA-051", "index of upstream TestView cases exported raw; flags whether the stripped view equals upstream's expectation")

	// Explicit styles, bordered base, blurred.
	m := textarea.New()
	m.SetStyles(monokaiAreaStyles())
	m.SetWidth(30)
	m.SetHeight(4)
	m.Focus()
	m.SetValue("first line\nsecond line is long enough to wrap around\nthird")
	view("textarea/explicit_styles_focused", m.View(), "CMP-TA-003,CMP-TA-005,CMP-TA-046,CMP-CORE-015", "explicit styles, 30x4, three lines with soft wrap, cursor at end")
	m.Blur()
	view("textarea/explicit_styles_blurred", m.View(), "CMP-TA-003,CMP-TA-046", "explicit styles, blurred")
	m = textarea.New()
	s := monokaiAreaStyles()
	s.Focused.Base = lipgloss.NewStyle().Border(lipgloss.RoundedBorder()).BorderForeground(lipgloss.Color("#948ae3")).Padding(0, 1)
	m.SetStyles(s)
	m.Focus()
	m.SetWidth(30)
	m.SetHeight(3)
	m.SetValue("bordered base style")
	view("textarea/bordered_base", m.View(), "CMP-TA-006,CMP-TA-050", "Base style with rounded border and padding; width 30 includes the frame")
	m = textarea.New()
	m.Focus()
	m.SetWidth(24)
	m.SetHeight(3)
	m.SetValue("default styles\nline two")
	viewPlain("textarea/default_styles_focused", m.View(), "CMP-TA-001,CMP-TA-004", "textarea.New() default prompt \"┃ \", line numbers, cursor line style")
	m.Blur()
	viewPlain("textarea/default_styles_blurred", m.View(), "CMP-TA-004", "textarea.New() blurred")
	m = textarea.New()
	m.Placeholder = "Write a message, it will wrap over several rows of the area"
	m.SetWidth(24)
	m.SetHeight(4)
	m.Focus()
	viewPlain("textarea/placeholder_wrapped_focused", m.View(), "CMP-TA-045", "multi-row wrapped placeholder, focused")
	m.Blur()
	viewPlain("textarea/placeholder_wrapped_blurred", m.View(), "CMP-TA-045", "multi-row wrapped placeholder, blurred")
	m = textarea.New()
	m.Focus()
	m.SetWidth(24)
	m.SetHeight(4)
	m.SetPromptFunc(4, func(pi textarea.PromptInfo) string {
		if pi.LineNumber == 0 {
			return "> "
		}
		return fmt.Sprintf("%d.", pi.LineNumber)
	})
	m.SetWidth(24)
	m.SetValue("a\nb\nc")
	viewPlain("textarea/prompt_func", m.View(), "CMP-TA-009", "SetPromptFunc(4, ...) left-pads narrower prompts")

	// Selection rendering.
	m = textarea.New()
	m.SetStyles(monokaiAreaStyles())
	m.ShowLineNumbers = false
	m.Prompt = ""
	m.SetWidth(20)
	m.SetHeight(4)
	m.Focus()
	m.SetValue("hello world\nsecond line\nthird")
	m.MoveToBegin()
	steps := []taStep{taSnap("MoveToBegin", m)}
	for _, k := range strings.Fields("shift+right shift+right shift+right ctrl+shift+right shift+down shift+down shift+left") {
		m, _ = m.Update(kp(k))
		steps = append(steps, taSnap(k, m))
	}
	view("textarea/selection_multiline_explicit", m.View(), "CMP-TA-048,CMP-TA-056", "multi-line keyboard selection rendered with explicit Selection style")
	m, _ = m.Update(kp("X"))
	steps = append(steps, taSnap("type X replaces selection", m))
	m, _ = m.Update(kp("ctrl+g"))
	steps = append(steps, taSnap("ctrl+g select all", m))
	view("textarea/selection_all_explicit", m.View(), "CMP-TA-048,CMP-TA-057", "SelectAll rendered with explicit Selection style")
	m, _ = m.Update(kp("backspace"))
	steps = append(steps, taSnap("backspace deletes selection", m))
	putJSON("textarea/selection_keys", steps, "CMP-TA-055,CMP-TA-056,CMP-TA-057,CMP-TA-058,CMP-TA-059",
		"keyboard selection: value, cursor, SelectedText and stripped view after each key")
	m = textarea.New()
	m.ShowLineNumbers = false
	m.Prompt = ""
	m.SetWidth(20)
	m.SetHeight(3)
	m.Focus()
	m.SetValue("hello")
	m.CursorStart()
	for range 3 {
		m, _ = m.Update(kp("shift+right"))
	}
	viewPlain("textarea/selection_default_style", m.View(), "CMP-TA-004,CMP-TA-048", "TestSelectionRendering scenario raw (default selection bg)")

	// Dynamic height.
	m = textarea.New()
	m.DynamicHeight = true
	m.MinHeight = 2
	m.MaxHeight = 5
	m.ShowLineNumbers = true
	m.SetWidth(20)
	m.Focus()
	steps = []taStep{taSnap("DynamicHeight MinHeight=2 MaxHeight=5", m)}
	for _, msg := range []tea.Msg{kp("a"), kp("enter"), kp("b"), kp("enter"), kp("c"), kp("enter"), kp("d"), kp("enter"), kp("e"), kp("enter"), kp("f")} {
		m, _ = m.Update(msg)
		steps = append(steps, taSnap(msg.(tea.KeyPressMsg).String(), m))
	}
	m, _ = m.Update(tea.PasteMsg{Content: " a long pasted tail that soft wraps"})
	steps = append(steps, taSnap("paste long tail", m))
	for range 4 {
		m, _ = m.Update(kp("ctrl+u"))
		m, _ = m.Update(kp("backspace"))
		steps = append(steps, taSnap("ctrl+u backspace", m))
	}
	putJSON("textarea/dynamic_height", steps, "CMP-TA-053,CMP-TA-054", "DynamicHeight grows on newline/soft wrap/paste up to MaxHeight and shrinks on deletion; stripped view each step")
	view("textarea/dynamic_height_final", m.View(), "CMP-TA-053", "dynamic height after shrinking (raw, default styles)")

	m = textarea.New()
	m.DynamicHeight = true
	m.MaxHeight = 3
	m.MaxContentHeight = 4
	m.ShowLineNumbers = false
	m.SetWidth(12)
	m.Focus()
	steps = []taStep{taSnap("MaxHeight=3 MaxContentHeight=4", m)}
	for _, msg := range []tea.Msg{kp("1"), kp("enter"), kp("2"), kp("enter"), kp("3"), kp("enter"), kp("4"), kp("enter"), kp("5"), tea.PasteMsg{Content: "x\ny\nz"}} {
		m, _ = m.Update(msg)
		steps = append(steps, taSnap(fmt.Sprintf("%q", msg), m))
	}
	putJSON("textarea/max_content_height", steps, "CMP-TA-014,CMP-TA-036,CMP-TA-037", "MaxContentHeight blocks Enter and paste at the visual-line budget; viewport scrolls beyond MaxHeight")

	// Editing operations.
	type seq struct{ name, init, keys, reqs string }
	for _, s := range []seq{
		{"word_case", "hello big world", "home alt+u alt+l alt+c alt+c", "CMP-TA-038"},
		{"transpose", "abcd", "ctrl+t ctrl+t home right ctrl+t", "CMP-TA-038"},
		{"delete_merge_lines", "one\ntwo\nthree", "up home backspace ctrl+e delete ctrl+k ctrl+k", "CMP-TA-031,CMP-TA-033,CMP-TA-034"},
		{"delete_before_cursor", "one\ntwo words", "left left ctrl+u ctrl+u", "CMP-TA-032"},
		{"word_delete", "alpha beta  gamma\ndelta", "alt+backspace ctrl+w ctrl+w ctrl+w alt+< alt+d alt+delete", "CMP-TA-035"},
		{"word_motion", "  lead  words\n  next", "alt+< alt+right alt+right alt+right alt+left alt+left alt+left alt+left ctrl+end", "CMP-TA-026,CMP-TA-027,CMP-TA-028"},
		{"vertical_memory", "a long first line\nab\nanother long line", "alt+< ctrl+e down down up up", "CMP-TA-023,CMP-TA-024"},
		{"char_wrap_across_lines", "ab\ncd", "alt+< right right right left left left", "CMP-TA-025"},
	} {
		m := textarea.New()
		m.Focus()
		m.SetWidth(30)
		m.SetValue(s.init)
		steps := []taStep{taSnap(fmt.Sprintf("SetValue(%q)", s.init), m)}
		for _, k := range strings.Fields(s.keys) {
			m, _ = m.Update(kp(k))
			steps = append(steps, taSnap(k, m))
		}
		putJSON("textarea/edit_"+s.name, steps, s.reqs+",CMP-TA-041", "key sequence over a 30-wide textarea: value/line/column/stripped view after each press")
	}

	// Insertion, sanitising and limits.
	m = textarea.New()
	m.Focus()
	m.SetWidth(30)
	steps = []taStep{taSnap("New", m)}
	m.InsertString("tab\there\r\nesc\x1b\xffok")
	steps = append(steps, taSnap("InsertString with tab, CRLF, ESC, invalid UTF-8", m))
	m.CharLimit = 20
	m.InsertString("0123456789abcdef")
	steps = append(steps, taSnap("CharLimit=20 InsertString 16 runes", m))
	m.InsertRune('Z')
	steps = append(steps, taSnap("InsertRune at limit", m))
	m.SetValue("😀👍🏽 emoji")
	steps = append(steps, taSnap("SetValue emoji (Length counts cells)", m))
	putJSON("textarea/insert_sanitize_limit", steps, "CMP-TA-010,CMP-TA-011,CMP-TA-012,CMP-CORE-013", "InsertString sanitising (tab -> 4 spaces, CR/LF newlines, controls dropped) and CharLimit by cell length")

	// Word and LineInfo.
	m = textarea.New()
	m.SetWidth(16)
	m.SetValue("the quick brown fox jumps over")
	type li struct {
		Col  int               `json:"column"`
		Word string            `json:"word"`
		Info textarea.LineInfo `json:"line_info"`
	}
	var lis []li
	for _, c := range []int{0, 3, 4, 10, 11, 20, 30} {
		m.SetCursorColumn(c)
		lis = append(lis, li{m.Column(), m.Word(), m.LineInfo()})
	}
	putJSON("textarea/line_info_word", lis, "CMP-TA-018,CMP-TA-020,CMP-TA-039", "LineInfo and Word() at several columns of a soft-wrapped line (text width 16 minus gutter)")

	// Aliasing: copies share the viewport pointer upstream (CMP-TA-063 Deviation).
	a := textarea.New()
	a.SetWidth(20)
	a.SetHeight(2)
	a.Focus()
	a.SetValue("1\n2\n3\n4\n5\n6")
	a.MoveToBegin()
	a, _ = a.Update(nil)
	b := a
	before := a.ScrollYOffset()
	b, _ = b.Update(kp("ctrl+end"))
	putJSON("textarea/copy_shares_viewport_upstream", map[string]any{
		"original_offset_before": before, "copy_offset_after_ctrl_end": b.ScrollYOffset(), "original_offset_after_copy_scrolled": a.ScrollYOffset(),
	}, "CMP-TA-063,DEVIATION", "UPSTREAM behaviour: moving the cursor in a copy of a textarea Model (ctrl+end) scrolls the original's shared viewport; the port gives each copy its own viewport (Deviation) and must replace this")

	// Real cursor.
	m = textarea.New()
	m.SetVirtualCursor(false)
	m.Focus()
	m.SetWidth(30)
	m.SetValue("ab\ncdef")
	c := m.Cursor()
	cj := map[string]any{"nil": c == nil}
	if c != nil {
		cj["x"], cj["y"], cj["blink"] = c.X, c.Y, c.Blink
	}
	putJSON("textarea/real_cursor", cj, "CMP-TA-052", "Cursor() with the virtual cursor disabled, cursor at end of line 2 (prompt + line numbers offset)")
}
