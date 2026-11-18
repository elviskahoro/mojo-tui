package main

import (
	"fmt"
	"strings"

	"charm.land/bubbles/v2/viewport"
	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
)

func numberedLines(n int, f string) string {
	var b []string
	for i := 1; i <= n; i++ {
		b = append(b, fmt.Sprintf(f, i))
	}
	return strings.Join(b, "\n")
}

type vpState struct {
	Step          string  `json:"step"`
	YOffset       int     `json:"y_offset"`
	XOffset       int     `json:"x_offset"`
	AtTop         bool    `json:"at_top"`
	AtBottom      bool    `json:"at_bottom"`
	PastBottom    bool    `json:"past_bottom"`
	ScrollPercent float64 `json:"scroll_percent"`
	HScrollPct    float64 `json:"horizontal_scroll_percent"`
	Total         int     `json:"total_line_count"`
	Visible       int     `json:"visible_line_count"`
	View          string  `json:"view"`
}

func vpSnap(step string, m viewport.Model) vpState {
	return vpState{step, m.YOffset(), m.XOffset(), m.AtTop(), m.AtBottom(), m.PastBottom(), m.ScrollPercent(),
		m.HorizontalScrollPercent(), m.TotalLineCount(), m.VisibleLineCount(), m.View()}
}

func genViewport() {
	// Key / mouse scrolling over 30 numbered lines, 20x6.
	m := viewport.New(viewport.WithWidth(20), viewport.WithHeight(6))
	m.SetContent(numberedLines(30, "line %02d"))
	steps := []vpState{vpSnap("initial", m)}
	for _, k := range strings.Fields("j down k up space f pgdown d ctrl+d u b pgup ctrl+u k") {
		m, _ = m.Update(kp(k))
		steps = append(steps, vpSnap("key "+k, m))
	}
	wheel := []struct {
		name string
		msg  tea.MouseWheelMsg
	}{
		{"wheel down", tea.MouseWheelMsg{Button: tea.MouseWheelDown}},
		{"wheel down", tea.MouseWheelMsg{Button: tea.MouseWheelDown}},
		{"wheel up", tea.MouseWheelMsg{Button: tea.MouseWheelUp}},
	}
	for _, w := range wheel {
		m, _ = m.Update(w.msg)
		steps = append(steps, vpSnap(w.name, m))
	}
	m.GotoBottom()
	steps = append(steps, vpSnap("GotoBottom()", m))
	m.ScrollDown(5)
	steps = append(steps, vpSnap("ScrollDown(5) at bottom", m))
	m.SetYOffset(-4)
	steps = append(steps, vpSnap("SetYOffset(-4)", m))
	m.SetYOffset(99)
	steps = append(steps, vpSnap("SetYOffset(99)", m))
	m.GotoTop()
	steps = append(steps, vpSnap("GotoTop()", m))
	m.MouseWheelEnabled = false
	m, _ = m.Update(tea.MouseWheelMsg{Button: tea.MouseWheelDown})
	steps = append(steps, vpSnap("wheel down with MouseWheelEnabled=false", m))
	m.SetContent(numberedLines(3, "short %d"))
	steps = append(steps, vpSnap("SetContent(3 lines) shorter than height", m))
	putJSON("viewport/scroll_keys_mouse", steps, "CMP-VP-001,CMP-VP-003,CMP-VP-008,CMP-VP-013,CMP-VP-021,CMP-VP-022,CMP-VP-023,CMP-VP-024,CMP-VP-026,CMP-VP-028,CMP-VP-029",
		"20x6 viewport over 30 lines: default keys, mouse wheel (delta 3), Goto/SetYOffset clamping; state and View() after each step")

	// Horizontal scroll with wide characters.
	wide := "abc世界def日本語ghi\n0123456789abcdefghij\n😀x😀y😀z😀\nshort"
	m = viewport.New(viewport.WithWidth(7), viewport.WithHeight(4))
	m.SetContent(wide)
	m.SetHorizontalStep(1)
	steps = []vpState{vpSnap("initial (lines cut to width)", m)}
	for i := 0; i < 6; i++ {
		m, _ = m.Update(kp("right"))
		steps = append(steps, vpSnap("key right (step 1)", m))
	}
	m.SetXOffset(100)
	steps = append(steps, vpSnap("SetXOffset(100) clamps", m))
	m, _ = m.Update(kp("h"))
	steps = append(steps, vpSnap("key h", m))
	m.SetHorizontalStep(-3)
	m, _ = m.Update(kp("left"))
	steps = append(steps, vpSnap("SetHorizontalStep(-3) then left (step 0)", m))
	m.SetHorizontalStep(6)
	m, _ = m.Update(tea.MouseWheelMsg{Button: tea.MouseWheelLeft})
	steps = append(steps, vpSnap("wheel left (step 6)", m))
	m, _ = m.Update(tea.MouseWheelMsg{Button: tea.MouseWheelDown, Mod: tea.ModShift})
	steps = append(steps, vpSnap("shift+wheel down scrolls right", m))
	putJSON("viewport/horizontal_wide_chars", steps, "CMP-VP-019,CMP-VP-025,CMP-VP-026,CMP-VP-029,CMP-CORE-009",
		"7x4 viewport, CJK and emoji content scrolled horizontally: ansi.Cut keeps double-width cells whole")

	// Soft wrap with gutter.
	long := "The quick brown fox jumps over the lazy dog.\n\n世界世界世界世界世界世界\nend"
	m = viewport.New(viewport.WithWidth(16), viewport.WithHeight(6))
	m.SoftWrap = true
	m.LeftGutterFunc = func(c viewport.GutterContext) string {
		if c.Soft {
			return "   ┆ "
		}
		if c.Index >= c.TotalLines {
			return "   ~ "
		}
		return fmt.Sprintf("%3d │ ", c.Index+1)
	}
	m.SetContent(long)
	steps = []vpState{vpSnap("softwrap+gutter initial", m)}
	for i := 0; i < 4; i++ {
		m, _ = m.Update(kp("j"))
		steps = append(steps, vpSnap("key j", m))
	}
	m.SetXOffset(3)
	steps = append(steps, vpSnap("SetXOffset(3) ignored under soft wrap", m))
	putJSON("viewport/softwrap_gutter", steps, "CMP-VP-005,CMP-VP-011,CMP-VP-014,CMP-VP-018,CMP-VP-020,CMP-VP-025",
		"16x6 soft-wrapped viewport with a line-number gutter (Soft continuation marker), scrolling by wrapped rows")

	// FillHeight, frame styles, StyleLineFunc.
	m = viewport.New(viewport.WithWidth(14), viewport.WithHeight(6))
	m.FillHeight = true
	m.SetContent("one\ntwo")
	view("viewport/fill_height", m.View(), "CMP-VP-016,CMP-VP-030", "FillHeight=true pads 2 lines of content to 6 rows of width 14")
	m.FillHeight = false
	view("viewport/no_fill_height", m.View(), "CMP-VP-030", "FillHeight=false: View still pads to the model height")
	m.Style = lipgloss.NewStyle().Border(lipgloss.NormalBorder()).Padding(0, 1).BorderForeground(lipgloss.Color("#948ae3"))
	view("viewport/bordered_padded", m.View(), "CMP-VP-005,CMP-VP-030", "14x6 viewport with normal border (explicit colour) and horizontal padding 1")
	m = viewport.New(viewport.WithWidth(20), viewport.WithHeight(5))
	m.Style = lipgloss.NewStyle().Width(12).Height(3)
	m.SetContent(numberedLines(5, "styled size %d"))
	view("viewport/style_width_height_override", m.View(), "CMP-VP-030", "Style.Width(12)/Height(3) shrink a 20x5 viewport")
	m = viewport.New(viewport.WithWidth(16), viewport.WithHeight(5))
	m.StyleLineFunc = func(i int) lipgloss.Style {
		if i%2 == 0 {
			return lipgloss.NewStyle().Foreground(lipgloss.Color("#5ad4e6"))
		}
		return lipgloss.NewStyle().Background(lipgloss.Color("#222222"))
	}
	m.SetContent(numberedLines(8, "row %d"))
	m.ScrollDown(1)
	view("viewport/style_line_func", m.View(), "CMP-VP-016", "StyleLineFunc alternating styles by absolute line index, scrolled down 1")

	// Highlights.
	content := "foo bar foo\nbaz foo qux\n世界 foo\nfoo"
	var matches [][]int
	for i := 0; i+3 <= len(content); i++ {
		if content[i:i+3] == "foo" {
			matches = append(matches, []int{i, i + 3})
		}
	}
	m = viewport.New(viewport.WithWidth(16), viewport.WithHeight(3))
	m.HighlightStyle = lipgloss.NewStyle().Background(lipgloss.Color("#fce566")).Foreground(lipgloss.Color("#222222"))
	m.SelectedHighlightStyle = lipgloss.NewStyle().Background(lipgloss.Color("#fd9353")).Foreground(lipgloss.Color("#222222"))
	m.SetContent(content)
	m.SetHighlights(matches)
	view("viewport/highlights_initial", m.View(), "CMP-VP-032,CMP-VP-033,CMP-VP-035", "all \"foo\" byte ranges highlighted, first one selected, 16x3")
	for i := 1; i <= 5; i++ {
		m.HighlightNext()
		view(fmt.Sprintf("viewport/highlights_next_%d", i), m.View(), "CMP-VP-035,CMP-VP-036", fmt.Sprintf("after %d HighlightNext (wraps; scrolls match into view)", i))
	}
	m.HighlightPrevious()
	view("viewport/highlights_previous", m.View(), "CMP-VP-036", "HighlightPrevious after wrapping")
	m.ClearHighlights()
	view("viewport/highlights_cleared", m.View(), "CMP-VP-036", "ClearHighlights")
	m.SetHighlights([][]int{{8, 15}, {30, 30}})
	view("viewport/highlight_spanning_lines", m.View(), "CMP-VP-033,CMP-VP-035", "one match spanning a newline, plus an empty range that is dropped")

	// Content normalisation and zero sizes.
	m = viewport.New(viewport.WithWidth(10), viewport.WithHeight(4))
	m.SetContentLines([]string{"a\r\nb", "c\rd", "e"})
	putJSON("viewport/set_content_lines_crlf", map[string]any{"content": m.GetContent(), "total": m.TotalLineCount(), "view": m.View()},
		"CMP-VP-006,CMP-VP-007,CMP-VP-009", "SetContentLines splits embedded \\r\\n and \\r lines in place")
	m.SetContentLines([]string{""})
	putJSON("viewport/set_content_single_empty", map[string]any{"content": m.GetContent(), "total": m.TotalLineCount(), "view": m.View()},
		"CMP-VP-007", "a single empty line becomes no lines")

	var zs []map[string]any
	for _, sz := range [][2]int{{0, 0}, {1, 0}, {0, 1}, {1, 1}, {2, 2}} {
		for _, sw := range []bool{false, true} {
			m := viewport.New(viewport.WithWidth(sz[0]), viewport.WithHeight(sz[1]))
			m.SoftWrap = sw
			m.SetContent("hello world\nsecond")
			zs = append(zs, map[string]any{"width": sz[0], "height": sz[1], "soft_wrap": sw, "view": m.View(), "visible": m.VisibleLineCount()})
		}
	}
	putJSON("viewport/zero_sizes", zs, "CMP-VP-015,CMP-VP-030,CMP-CORE-011", "View() and VisibleLineCount at tiny/zero sizes, with and without soft wrap")

	// Soft wrap with zero content width: upstream divides by zero (TotalLineCount overflows).
	m = viewport.New(viewport.WithWidth(2), viewport.WithHeight(3))
	m.SoftWrap = true
	m.Style = lipgloss.NewStyle().Border(lipgloss.NormalBorder())
	m.SetContent("abc\ndef")
	putJSON("viewport/softwrap_zero_content_width_upstream", map[string]any{"total_line_count": m.TotalLineCount(), "view": m.View()},
		"CMP-VP-012,DEVIATION", "UPSTREAM behaviour: soft wrap with maxWidth 0 (width 2 minus border) computes line heights by float division by zero; the port treats each line as height 1 (Deviation) and must replace this")

	// EnsureVisible.
	m = viewport.New(viewport.WithWidth(10), viewport.WithHeight(3))
	m.SetContent(numberedLines(10, "item %d is a long line of text"))
	var ev []vpState
	m.EnsureVisible(6, 0, 4)
	ev = append(ev, vpSnap("EnsureVisible(6,0,4)", m))
	m.EnsureVisible(6, 20, 26)
	ev = append(ev, vpSnap("EnsureVisible(6,20,26)", m))
	m.EnsureVisible(1, 0, 3)
	ev = append(ev, vpSnap("EnsureVisible(1,0,3)", m))
	putJSON("viewport/ensure_visible", ev, "CMP-VP-027", "EnsureVisible line/column cases on a 10x3 viewport")
}
