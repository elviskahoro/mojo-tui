package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"

	"charm.land/bubbles/v2/table"
	"charm.land/lipgloss/v2"
)

var biscuitCols = []table.Column{{Title: "Name", Width: 25}, {Title: "Country of Origin", Width: 16}, {Title: "Dunk-able", Width: 12}}
var biscuitRows = []table.Row{{"Chocolate Digestives", "UK", "Yes"}, {"Tim Tams", "Australia", "No"}, {"Hobnobs", "UK", "Yes"}}

func monokaiTableStyles() table.Styles {
	return table.Styles{
		Header:   lipgloss.NewStyle().Bold(true).Padding(0, 1).Foreground(lipgloss.Color("#5ad4e6")),
		Cell:     lipgloss.NewStyle().Padding(0, 1),
		Selected: lipgloss.NewStyle().Bold(true).Foreground(lipgloss.Color("#fce566")),
	}
}

func genTable() {
	// Upstream goldens whose producing test is skipped upstream: compare.
	type cmp struct {
		Golden          string `json:"upstream_golden"`
		Skipped         string `json:"upstream_skip"`
		MatchesUpstream bool   `json:"generated_equals_upstream_golden"`
		Generated       string `json:"generated_file"`
	}
	var cmps []cmp
	src := moduleDir()
	compare := func(name, golden, skip, got string) {
		file := "table/upstream_skipped_" + name
		view(file, got, "CMP-TBL-017", "what upstream actually renders for "+golden+" (its test is skipped upstream)")
		want, err := os.ReadFile(filepath.Join(src, golden))
		check(err)
		cmps = append(cmps, cmp{golden, skip, string(want) == got, file + ".golden"})
	}
	t := table.New(table.WithWidth(30), table.WithHeight(15), table.WithColumns(biscuitCols), table.WithRows(biscuitRows))
	compare("width_less_than_columns", "table/testdata/TestModel_View/Width_less_than_columns.golden", "TestModel_View case has skip: true", stripANSI(t.View()))
	t = table.New(table.WithHeight(6), table.WithWidth(80), table.WithColumns(biscuitCols), table.WithRows(biscuitRows))
	box := lipgloss.NewStyle().BorderStyle(lipgloss.NormalBorder()).Align(lipgloss.Center)
	compare("centered_in_a_box", "table/testdata/TestModel_View_CenteredInABox.golden", "t.Skip() at top of test", box.Render(stripANSI(t.View())))
	putJSON("table/upstream_skipped_comparison", cmps, "CMP-TBL-017",
		"upstream goldens whose tests are skipped: does current upstream output equal the checked-in golden?")

	// Raw default styles and navigation.
	var rows []table.Row
	for i := 1; i <= 20; i++ {
		rows = append(rows, table.Row{fmt.Sprint(i), fmt.Sprintf("Item number %d", i), strings.Repeat("*", i%7)})
	}
	cols := []table.Column{{Title: "#", Width: 3}, {Title: "Name", Width: 16}, {Title: "Stars", Width: 6}}
	t = table.New(table.WithColumns(cols), table.WithRows(rows), table.WithHeight(7), table.WithWidth(31), table.WithFocused(true))
	viewPlain("table/default_styles_focused", t.View(), "CMP-TBL-001,CMP-TBL-004,CMP-TBL-009,CMP-TBL-014,CMP-TBL-015", "20 rows, height 7 (6 body rows), width 31, default styles, cursor on row 1")
	type nav struct {
		Key    string `json:"key"`
		Cursor int    `json:"cursor"`
		View   string `json:"view_plain"`
	}
	navs := []nav{{"(initial)", t.Cursor(), stripANSI(t.View())}}
	for _, k := range strings.Fields("down j j j j j j pgdown f space d ctrl+d up k b pgup u ctrl+u G end g home") {
		t, _ = t.Update(kp(k))
		navs = append(navs, nav{k, t.Cursor(), stripANSI(t.View())})
	}
	t.Blur()
	t, _ = t.Update(kp("down"))
	navs = append(navs, nav{"down while blurred (ignored)", t.Cursor(), stripANSI(t.View())})
	t.MoveDown(3)
	navs = append(navs, nav{"MoveDown(3) while blurred", t.Cursor(), stripANSI(t.View())})
	t.SetCursor(50)
	navs = append(navs, nav{"SetCursor(50) clamps", t.Cursor(), stripANSI(t.View())})
	putJSON("table/navigation", navs, "CMP-TBL-002,CMP-TBL-007,CMP-TBL-008,CMP-TBL-010,CMP-TBL-011,CMP-TBL-012",
		"default keys over 20 rows in a 6-row body: cursor and stripped view after each key")

	t = table.New(table.WithColumns(cols), table.WithRows(rows[:5]), table.WithHeight(5), table.WithWidth(31), table.WithStyles(monokaiTableStyles()), table.WithFocused(true))
	t.MoveDown(2)
	view("table/explicit_styles", t.View(), "CMP-TBL-005,CMP-TBL-015,CMP-TBL-018", "explicit header/cell/selected styles, cursor on row 3")

	// Truncation with wide characters and ANSI-styled cells.
	t = table.New(
		table.WithColumns([]table.Column{{Title: "Wide title 世界", Width: 8}, {Title: "Hidden", Width: 0}, {Title: "Emoji", Width: 5}}),
		table.WithRows([]table.Row{{"日本語のテキスト", "never shown", "😀😀😀"}, {lipgloss.NewStyle().Foreground(lipgloss.Color("#fc618d")).Render("styled red value"), "x", "ok"}}),
		table.WithHeight(4), table.WithWidth(20))
	viewPlain("table/truncation_wide_ansi", t.View(), "CMP-TBL-014,CMP-TBL-015,CMP-CORE-009", "titles/cells truncated with … by cell width (CJK, emoji, ANSI-styled value); zero-width column skipped")

	// FromValues, empty rows, zero width, help.
	t = table.New(table.WithColumns([]table.Column{{Title: "A", Width: 4}, {Title: "B", Width: 4}}), table.WithHeight(5), table.WithWidth(12))
	t.FromValues("a1,b1\na2,b2\na3,b3", ",")
	viewPlain("table/from_values", t.View(), "CMP-TBL-013", "FromValues with ',' separator")
	t.SetRows(nil)
	putJSON("table/empty_rows", map[string]any{"cursor": t.Cursor(), "selected_row_nil": t.SelectedRow() == nil, "view": stripANSI(t.View())}, "CMP-TBL-011",
		"SetRows(nil): cursor becomes -1, SelectedRow nil")
	t = table.New(table.WithColumns(cols), table.WithRows(rows[:3]), table.WithHeight(4))
	putJSON("table/zero_viewport_width", map[string]any{"view": t.View(), "height": t.Height(), "width": t.Width()}, "CMP-TBL-006,CMP-TBL-009",
		"table without WithWidth: viewport width 0 renders the header and an empty body")
	t = table.New(table.WithHeight(10))
	putJSON("table/height_no_columns", map[string]any{"height": t.Height()}, "CMP-TBL-006", "WithHeight(10) with no columns gives viewport height 9")
	t = table.New(table.WithColumns(cols), table.WithRows(rows[:3]), table.WithHeight(4), table.WithWidth(31))
	viewPlain("table/help_short", t.HelpView(), "CMP-TBL-003", "table HelpView() short (upstream default help styles)")
	t.Help.ShowAll = true
	viewPlain("table/help_full", t.HelpView(), "CMP-TBL-003", "table HelpView() full")
}
