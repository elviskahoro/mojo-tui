package main

import (
	"fmt"

	"charm.land/lipgloss/v2"
)

var presets = []struct {
	name string
	b    lipgloss.Border
}{
	{"normal", lipgloss.NormalBorder()},
	{"rounded", lipgloss.RoundedBorder()},
	{"block", lipgloss.BlockBorder()},
	{"outer_half_block", lipgloss.OuterHalfBlockBorder()},
	{"inner_half_block", lipgloss.InnerHalfBlockBorder()},
	{"thick", lipgloss.ThickBorder()},
	{"double", lipgloss.DoubleBorder()},
	{"hidden", lipgloss.HiddenBorder()},
	{"markdown", lipgloss.MarkdownBorder()},
	{"ascii", lipgloss.ASCIIBorder()},
}

func b01(b bool) int {
	if b {
		return 1
	}
	return 0
}

func genBorders() {
	type presetJSON struct {
		Name   string            `json:"name"`
		Glyphs map[string]string `json:"glyphs"`
		Sizes  [4]int            `json:"sizes_trbl"`
	}
	var pj []presetJSON
	for _, p := range presets {
		pj = append(pj, presetJSON{p.name, borderJSON(p.b), [4]int{p.b.GetTopSize(), p.b.GetRightSize(), p.b.GetBottomSize(), p.b.GetLeftSize()}})
	}
	addJSON("border/presets.json", "STY-135,STY-145", "glyphs and edge sizes of the 10 border presets", pj)

	content := "Hello\nWorld!"
	for _, p := range presets {
		for m := 0; m < 16; m++ {
			t, r, bo, l := m&8 != 0, m&4 != 0, m&2 != 0, m&1 != 0
			name := fmt.Sprintf("border/sides/%s/t%dr%db%dl%d.golden", p.name, b01(t), b01(r), b01(bo), b01(l))
			addS(name, "STY-135,STY-137,STY-139,STY-140,STY-141,STY-144", "Border("+p.name+", top,right,bottom,left) around two lines", ns().Border(p.b, t, r, bo, l).Render(content))
		}
		addS("border/default_sides/"+p.name+".golden", "STY-136", "BorderStyle("+p.name+") with no side flags renders all four sides", ns().BorderStyle(p.b).Render(content))
		addS("border/wide_content/"+p.name+".golden", "STY-138,STY-176", "Border("+p.name+") around wide chars and emoji", ns().Border(p.b).Render("こんにちは\n👩‍💻 ok\né"))
	}

	red, blue, green, yellow := lipgloss.Color("#FF0000"), lipgloss.Color("#0000FF"), lipgloss.Color("#00FF00"), lipgloss.Color("#FFFF00")
	nb := lipgloss.NormalBorder()
	rb := lipgloss.RoundedBorder()
	cases := []renderCase{
		{"color/fg_all", "STY-063,STY-142", "BorderForeground(red)", ns().Border(nb).BorderForeground(red), []string{content}},
		{"color/fg_2", "STY-063,STY-142", "BorderForeground(red, blue)", ns().Border(nb).BorderForeground(red, blue), []string{content}},
		{"color/fg_3", "STY-063,STY-142", "BorderForeground(red, blue, green)", ns().Border(nb).BorderForeground(red, blue, green), []string{content}},
		{"color/fg_4", "STY-063,STY-142", "BorderForeground(red, blue, green, yellow)", ns().Border(nb).BorderForeground(red, blue, green, yellow), []string{content}},
		{"color/bg_all", "STY-063,STY-142", "BorderBackground(9)", ns().Border(nb).BorderBackground(lipgloss.Color("9")), []string{content}},
		{"color/fg_bg_per_side", "STY-142", "per-side fg and bg", ns().Border(rb).BorderTopForeground(red).BorderRightForeground(blue).BorderBottomBackground(green).BorderLeftBackground(lipgloss.Color("234")), []string{content}},
		{"color/fg_indexed_basic", "STY-142", "border fg indexed + content fg basic", ns().Border(rb).BorderForeground(lipgloss.Color("201")).Foreground(lipgloss.Color("2")), []string{content}},
		{"color/content_bg_border_none", "STY-142", "content background does not color the border", ns().Border(nb).Background(lipgloss.Color("4")).Padding(0, 1), []string{content}},

		{"blend/two", "STY-064,STY-143", "BorderForegroundBlend(red, blue)", ns().Border(rb).BorderForegroundBlend(red, blue), []string{content}},
		{"blend/three", "STY-143", "BorderForegroundBlend(red, green, blue)", ns().Border(rb).BorderForegroundBlend(red, green, blue), []string{content}},
		{"blend/one_is_fg", "STY-064", "BorderForegroundBlend(red) == BorderForeground(red)", ns().Border(rb).BorderForegroundBlend(red), []string{content}},
		{"blend/offset_5", "STY-143", "blend offset 5", ns().Border(rb).BorderForegroundBlend(red, blue).BorderForegroundBlendOffset(5), []string{content}},
		{"blend/offset_neg3", "STY-143", "blend offset -3", ns().Border(rb).BorderForegroundBlend(red, blue).BorderForegroundBlendOffset(-3), []string{content}},
		{"blend/offset_100", "STY-143", "blend offset larger than perimeter", ns().Border(rb).BorderForegroundBlend(red, blue).BorderForegroundBlendOffset(100), []string{content}},
		{"blend/overrides_fg", "STY-143", "blend overrides per-side fg; bg kept", ns().Border(nb).BorderForeground(yellow).BorderBackground(lipgloss.Color("0")).BorderForegroundBlend(red, blue), []string{content}},
		{"blend/top_bottom_only", "STY-143", "blend with only top and bottom sides", ns().Border(nb, true, false).BorderForegroundBlend(red, blue), []string{content}},
		{"blend/left_only", "STY-143", "blend with only left side", ns().Border(nb, false, false, false, true).BorderForegroundBlend(red, blue), []string{content}},
		{"blend/width_padding", "STY-143", "blend with width and padding", ns().Border(rb).Width(14).Padding(1, 2).BorderForegroundBlend(lipgloss.Color("#fc618d"), lipgloss.Color("#948ae3")), []string{"blend"}},
		{"blend/wide_content", "STY-143", "blend around wide content", ns().Border(nb).BorderForegroundBlend(red, blue), []string{"你好世界"}},
		{"blend/empty", "STY-143", "blend around empty string", ns().Border(nb).BorderForegroundBlend(red, blue), []string{""}},

		{"custom/multi_rune_top", "STY-140,STY-147", "Top \"ab\" cycled, Left \"<>\" alternates per line", ns().Border(lipgloss.Border{Top: "ab", Bottom: "xyz", Left: "<>", Right: "][", TopLeft: "1", TopRight: "2", BottomLeft: "3", BottomRight: "4"}), []string{"line1\nline2\nline3"}},
		{"custom/wide_glyphs", "STY-140,STY-145,STY-147", "wide top glyph overshoots odd widths", ns().Border(lipgloss.Border{Top: "語", Bottom: "語", Left: "語", Right: "語", TopLeft: "語", TopRight: "語", BottomLeft: "語", BottomRight: "語"}), []string{"abc\nde"}},
		{"custom/wide_glyphs_even", "STY-140,STY-147", "wide glyphs with even width", ns().Border(lipgloss.Border{Top: "語", Bottom: "語", Left: "語", Right: "語", TopLeft: "語", TopRight: "語", BottomLeft: "語", BottomRight: "語"}), []string{"abcd"}},
		{"custom/emoji", "STY-146,STY-147", "emoji glyphs", ns().Border(lipgloss.Border{Top: "🟥", Bottom: "🟦", Left: "👉", Right: "👈", TopLeft: "✨", TopRight: "✨", BottomLeft: "✨", BottomRight: "✨"}), []string{"hey"}},
		{"custom/empty_glyphs", "STY-138,STY-139,STY-140", "empty side and corner glyphs become spaces", ns().Border(lipgloss.Border{Top: "-"}), []string{"ab\ncd"}},
		{"custom/multi_rune_corners", "STY-139", "corners truncated to first rune", ns().Border(lipgloss.Border{Top: "-", Bottom: "-", Left: "|", Right: "|", TopLeft: "<<", TopRight: ">>", BottomLeft: "[[", BottomRight: "]]"}), []string{"ab"}},
		{"custom/zero_border", "STY-137", "zero Border{} with sides on: unchanged", ns().Border(lipgloss.Border{}), []string{"ab"}},
		{"custom/combining_glyph", "STY-146", "glyph with combining mark", ns().Border(lipgloss.Border{Top: "é", Bottom: "-", Left: "|", Right: "|", TopLeft: "+", TopRight: "+", BottomLeft: "+", BottomRight: "+"}), []string{"abc"}},
		{"custom/top_only_corner_dropped", "STY-139", "top only: corners dropped when vertical side off", ns().Border(nb, true, false, false, false), []string{"ab"}},
		{"custom/left_top", "STY-139", "top + left only", ns().Border(nb, true, false, false, true), []string{"ab\ncd"}},

		{"box/padding_margin", "STY-109,STY-112,STY-144", "border + padding + margin", ns().Border(rb).Padding(1, 2).Margin(1, 2), []string{"box"}},
		{"box/width_center", "STY-106,STY-111", "border + Width(12) + Align(Center)", ns().Border(nb).Width(12).Align(lipgloss.Center), []string{"hi\nthere"}},
		{"box/height_bottom", "STY-110", "border + Height(5) + AlignVertical(Bottom)", ns().Border(nb).Height(5).AlignVertical(lipgloss.Bottom), []string{"hi"}},
		{"box/margin_bg", "STY-152,STY-153", "border + margin background", ns().Border(nb).Margin(1, 2).MarginBackground(lipgloss.Color("9")), []string{"hi"}},
		{"box/all_colors", "STY-128,STY-142,STY-152", "everything colored", ns().Border(rb).BorderForeground(red).BorderBackground(lipgloss.Color("0")).Background(blue).Foreground(yellow).Padding(1).Margin(1).MarginBackground(green), []string{"x"}},
	}
	emitRender("border", cases)
}
