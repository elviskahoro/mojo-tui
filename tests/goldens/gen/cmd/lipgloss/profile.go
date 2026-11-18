package main

import (
	"bytes"
	"fmt"
	"image/color"

	"charm.land/lipgloss/v2"
	"charm.land/lipgloss/v2/table"
	"github.com/charmbracelet/colorprofile"
)

// downsample writes s through a colorprofile.Writer with an explicit profile
// (never detected from the environment).
func downsample(p colorprofile.Profile, s string) string {
	var buf bytes.Buffer
	w := &colorprofile.Writer{Forward: &buf, Profile: p}
	if _, err := w.WriteString(s); err != nil {
		panic(err)
	}
	return buf.String()
}

func genProfile() {
	// Profile.Convert over a grid of colors.
	type conv struct {
		Input   *colorJSON            `json:"input"`
		Results map[string]*colorJSON `json:"results"`
	}
	var inputs []color.Color
	for r := 0; r < 256; r += 0x33 {
		for g := 0; g < 256; g += 0x33 {
			for b := 0; b < 256; b += 0x33 {
				inputs = append(inputs, lipgloss.Color(fmt.Sprintf("#%02X%02X%02X", r, g, b)))
			}
		}
	}
	for v := 0; v < 256; v += 8 {
		inputs = append(inputs, lipgloss.Color(fmt.Sprintf("#%02X%02X%02X", v, v, v)))
	}
	for _, s := range []string{"#fc618d", "#fd9353", "#fce566", "#7bd88f", "#5ad4e6", "#948ae3", "#8b888f", "#69676c", "#222222", "#f7f1ff", "#6B50FF", "#FF5F87", "#7D56F4"} {
		inputs = append(inputs, lipgloss.Color(s))
	}
	for i := 0; i < 256; i++ {
		inputs = append(inputs, lipgloss.Color(fmt.Sprint(i)))
	}
	var cs []conv
	for _, c := range inputs {
		res := map[string]*colorJSON{}
		for _, p := range profiles {
			res[p.name] = cj(p.p.Convert(c))
		}
		cs = append(cs, conv{cj(c), res})
	}
	addJSON("profile/convert.json", "STY-050", "colorprofile.Profile.Convert for an RGB grid, grays, palette colors and all 256 indexed colors, per profile", cs)

	// Writer downsampling of rendered output.
	red := lipgloss.Color("#FF0000")
	scenarios := []struct {
		name, reqs, desc, s string
	}{
		{"fg_truecolor", "STY-048,STY-050", "foreground #fc618d", lipgloss.NewStyle().Foreground(lipgloss.Color("#fc618d")).Render("hello")},
		{"bg_truecolor", "STY-048,STY-050", "background #5ad4e6", lipgloss.NewStyle().Background(lipgloss.Color("#5ad4e6")).Render("hello")},
		{"fg_bg_bold", "STY-048,STY-050", "bold + fg #7bd88f + bg #222222", lipgloss.NewStyle().Bold(true).Foreground(lipgloss.Color("#7bd88f")).Background(lipgloss.Color("#222222")).Render("hello")},
		{"indexed", "STY-048,STY-050", "fg 234 bg 196", lipgloss.NewStyle().Foreground(lipgloss.Color("234")).Background(lipgloss.Color("196")).Render("hello")},
		{"basic", "STY-048,STY-050", "fg 1 bg 9 (basic)", lipgloss.NewStyle().Foreground(lipgloss.Color("1")).Background(lipgloss.Color("9")).Render("hello")},
		{"underline_color_curly", "STY-048,STY-050", "curly underline with red underline color", lipgloss.NewStyle().UnderlineStyle(lipgloss.UnderlineCurly).UnderlineColor(red).Render("hi")},
		{"attrs_all", "STY-048,STY-050", "bold italic underline reverse blink faint strikethrough + colors", lipgloss.NewStyle().Bold(true).Italic(true).Underline(true).Reverse(true).Blink(true).Faint(true).Strikethrough(true).Foreground(red).Background(lipgloss.Color("#0000FF")).Render("a b")},
		{"hyperlink", "STY-048,STY-050,STY-129", "hyperlink with fg color", lipgloss.NewStyle().Hyperlink("https://example.com").Foreground(red).Render("link")},
		{"border_blend", "STY-048,STY-050,STY-143", "rounded border with blended foreground", lipgloss.NewStyle().Border(lipgloss.RoundedBorder()).BorderForegroundBlend(lipgloss.Color("#fc618d"), lipgloss.Color("#948ae3")).Render("blend")},
		{"padding_margin_bg", "STY-048,STY-050", "padding + margin background", lipgloss.NewStyle().Padding(1, 2).Margin(1).Background(lipgloss.Color("#fce566")).MarginBackground(lipgloss.Color("#948ae3")).Render("x")},
		{"table", "STY-048,STY-050", "table with colored border and header style", table.New().Border(lipgloss.NormalBorder()).BorderStyle(lipgloss.NewStyle().Foreground(lipgloss.Color("#5ad4e6"))).StyleFunc(func(row, col int) lipgloss.Style {
			if row == table.HeaderRow {
				return lipgloss.NewStyle().Bold(true).Foreground(lipgloss.Color("#fc618d"))
			}
			return lipgloss.NewStyle()
		}).Headers("A", "B").Row("1", "2").String()},
		{"raw_sgr_reset_variants", "STY-050", "raw SGR input: 0, 39, 49, 59 defaults, 38;5, 48;2 and plain text", "\x1b[0;1;38;5;202mX\x1b[39mY\x1b[48;2;1;2;3mZ\x1b[49;59m\x1b[mW"},
		{"non_sgr_sequences", "STY-050", "cursor movement, OSC title and OSC 8 pass through unchanged except NoTTY", "\x1b[2J\x1b[H\x1b]0;title\x07\x1b]8;;http://x\x07L\x1b]8;;\x07\x1b[31mR\x1b[m"},
	}
	for _, sc := range scenarios {
		for _, p := range profiles {
			addS(fmt.Sprintf("profile/writer/%s.%s.golden", sc.name, p.name), sc.reqs, sc.desc+" rendered then written through colorprofile.Writer{Profile: "+p.p.String()+"}", downsample(p.p, sc.s))
		}
	}
}
