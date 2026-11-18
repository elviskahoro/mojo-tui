package main

import (
	"strings"

	"charm.land/lipgloss/v2"
)

type renderCase struct {
	name  string
	reqs  string
	desc  string
	style lipgloss.Style
	in    []string
}

func ns() lipgloss.Style { return lipgloss.NewStyle() }

var (
	cRed  = lipgloss.Color("#FF0000")
	cBlue = lipgloss.Color("#0000FF")
	cIdx  = lipgloss.Color("234")
	cB9   = lipgloss.Color("9")
	cB1   = lipgloss.Color("1")
)

func emitRender(area string, cases []renderCase) {
	for _, c := range cases {
		addS(area+"/"+c.name+".golden", c.reqs, c.desc, c.style.Render(c.in...))
	}
}

// styleGetters dumps every getter of a style.
func styleGetters(s lipgloss.Style) map[string]any {
	b, bt, br, bb, bl := s.GetBorder()
	pt, pr, pb, pl := s.GetPadding()
	mt, mr, mb, ml := s.GetMargin()
	link, params := s.GetHyperlink()
	fx, fy := s.GetFrameSize()
	return map[string]any{
		"Bold": s.GetBold(), "Italic": s.GetItalic(), "Underline": s.GetUnderline(),
		"UnderlineStyle": int(s.GetUnderlineStyle()), "UnderlineColor": cj(s.GetUnderlineColor()),
		"Strikethrough": s.GetStrikethrough(), "Reverse": s.GetReverse(), "Blink": s.GetBlink(), "Faint": s.GetFaint(),
		"Foreground": cj(s.GetForeground()), "Background": cj(s.GetBackground()),
		"Width": s.GetWidth(), "Height": s.GetHeight(),
		"Align": float64(s.GetAlign()), "AlignHorizontal": float64(s.GetAlignHorizontal()), "AlignVertical": float64(s.GetAlignVertical()),
		"Padding": []int{pt, pr, pb, pl}, "PaddingChar": string(s.GetPaddingChar()),
		"HorizontalPadding": s.GetHorizontalPadding(), "VerticalPadding": s.GetVerticalPadding(),
		"ColorWhitespace": s.GetColorWhitespace(),
		"Margin":          []int{mt, mr, mb, ml}, "MarginChar": string(s.GetMarginChar()),
		"HorizontalMargins": s.GetHorizontalMargins(), "VerticalMargins": s.GetVerticalMargins(),
		"Border":      borderJSON(b),
		"BorderFlags": []bool{bt, br, bb, bl},
		"BorderStyle": borderJSON(s.GetBorderStyle()),
		"BorderTop":   s.GetBorderTop(), "BorderRight": s.GetBorderRight(), "BorderBottom": s.GetBorderBottom(), "BorderLeft": s.GetBorderLeft(),
		"BorderTopForeground": cj(s.GetBorderTopForeground()), "BorderRightForeground": cj(s.GetBorderRightForeground()),
		"BorderBottomForeground": cj(s.GetBorderBottomForeground()), "BorderLeftForeground": cj(s.GetBorderLeftForeground()),
		"BorderForegroundBlend":       cjs(s.GetBorderForegroundBlend()),
		"BorderForegroundBlendOffset": s.GetBorderForegroundBlendOffset(),
		"BorderTopBackground":         cj(s.GetBorderTopBackground()), "BorderRightBackground": cj(s.GetBorderRightBackground()),
		"BorderBottomBackground": cj(s.GetBorderBottomBackground()), "BorderLeftBackground": cj(s.GetBorderLeftBackground()),
		"BorderTopWidth": s.GetBorderTopWidth(), "BorderTopSize": s.GetBorderTopSize(), "BorderRightSize": s.GetBorderRightSize(),
		"BorderBottomSize": s.GetBorderBottomSize(), "BorderLeftSize": s.GetBorderLeftSize(),
		"HorizontalBorderSize": s.GetHorizontalBorderSize(), "VerticalBorderSize": s.GetVerticalBorderSize(),
		"Inline": s.GetInline(), "MaxWidth": s.GetMaxWidth(), "MaxHeight": s.GetMaxHeight(), "TabWidth": s.GetTabWidth(),
		"UnderlineSpaces": s.GetUnderlineSpaces(), "StrikethroughSpaces": s.GetStrikethroughSpaces(),
		"HorizontalFrameSize": s.GetHorizontalFrameSize(), "VerticalFrameSize": s.GetVerticalFrameSize(),
		"FrameSize": []int{fx, fy}, "HasTransform": s.GetTransform() != nil,
		"Hyperlink": []string{link, params}, "Value": s.Value(),
	}
}

func borderJSON(b lipgloss.Border) map[string]string {
	return map[string]string{
		"Top": b.Top, "Bottom": b.Bottom, "Left": b.Left, "Right": b.Right,
		"TopLeft": b.TopLeft, "TopRight": b.TopRight, "BottomLeft": b.BottomLeft, "BottomRight": b.BottomRight,
		"MiddleLeft": b.MiddleLeft, "MiddleRight": b.MiddleRight, "Middle": b.Middle, "MiddleTop": b.MiddleTop, "MiddleBottom": b.MiddleBottom,
	}
}

func genStyle() {
	hw := "hello world"
	cases := []renderCase{
		// Attributes and SGR order.
		{"attr/bold", "STY-120,STY-122,STY-123", "Bold", ns().Bold(true), []string{hw}},
		{"attr/italic", "STY-120,STY-122", "Italic", ns().Italic(true), []string{hw}},
		{"attr/faint", "STY-120,STY-122", "Faint", ns().Faint(true), []string{hw}},
		{"attr/blink", "STY-120,STY-122", "Blink", ns().Blink(true), []string{hw}},
		{"attr/reverse", "STY-120,STY-122", "Reverse", ns().Reverse(true), []string{hw}},
		{"attr/underline", "STY-120,STY-124,STY-125", "Underline (space styler, per-grapheme runs)", ns().Underline(true), []string{hw}},
		{"attr/strikethrough", "STY-120,STY-124,STY-125", "Strikethrough (space styler)", ns().Strikethrough(true), []string{hw}},
		{"attr/bold_false", "STY-058,STY-122", "Bold(false) is set but emits no SGR", ns().Bold(false), []string{hw}},
		{"attr/all_no_underline", "STY-120", "bold italic reverse blink faint + fg + bg in one SGR", ns().Bold(true).Italic(true).Reverse(true).Blink(true).Faint(true).Foreground(cRed).Background(cBlue), []string{"hi"}},
		{"attr/all", "STY-120,STY-124,STY-126", "all attributes + fg + bg + underline color, curly", ns().Bold(true).Italic(true).Reverse(true).Blink(true).Faint(true).Foreground(cRed).Background(cBlue).UnderlineStyle(lipgloss.UnderlineCurly).UnderlineColor(cRed).Strikethrough(true), []string{"a b"}},
		{"attr/multiline_bold", "STY-108,STY-123", "each line styled as its own run", ns().Bold(true), []string{"one\ntwo\nthree"}},
		{"attr/empty_input_bold", "STY-122", "Bold rendering empty string", ns().Bold(true), []string{""}},
		{"attr/no_props_tab", "STY-102", "no properties: only tab conversion", ns(), []string{"a\tb\r\nc"}},

		// Underline styles (TestUnderline, TestStrikethrough).
		{"underline/single", "STY-066,STY-120,STY-124", "UnderlineStyle(Single)", ns().UnderlineStyle(lipgloss.UnderlineSingle), []string{"ab c"}},
		{"underline/double", "STY-120,STY-124", "UnderlineStyle(Double)", ns().UnderlineStyle(lipgloss.UnderlineDouble), []string{"ab c"}},
		{"underline/curly", "STY-120,STY-124", "UnderlineStyle(Curly)", ns().UnderlineStyle(lipgloss.UnderlineCurly), []string{"ab c"}},
		{"underline/dotted", "STY-120,STY-124", "UnderlineStyle(Dotted)", ns().UnderlineStyle(lipgloss.UnderlineDotted), []string{"ab c"}},
		{"underline/dashed", "STY-120,STY-124", "UnderlineStyle(Dashed)", ns().UnderlineStyle(lipgloss.UnderlineDashed), []string{"ab c"}},
		{"underline/none", "STY-066", "UnderlineStyle(None)", ns().UnderlineStyle(lipgloss.UnderlineNone), []string{"ab c"}},
		{"underline/false", "STY-066", "Underline(false)", ns().Underline(false), []string{"ab c"}},
		{"underline/curly_red_color", "STY-120,STY-126", "curly underline + red underline color", ns().UnderlineStyle(lipgloss.UnderlineCurly).UnderlineColor(cRed), []string{"ab c"}},
		{"underline/color_only", "STY-120", "UnderlineColor without underline", ns().UnderlineColor(cRed), []string{"ab c"}},
		{"underline/spaces_false", "STY-125", "Underline + UnderlineSpaces(false)", ns().Underline(true).UnderlineSpaces(false), []string{"ab c"}},
		{"underline/spaces_true_only", "STY-125", "UnderlineSpaces(true) alone", ns().UnderlineSpaces(true), []string{"ab c"}},
		{"underline/fg_bg", "STY-126", "underline with fg/bg: space run carries colors", ns().Underline(true).Foreground(cRed).Background(cIdx), []string{"ab c"}},
		{"underline/wide_and_emoji", "STY-124", "underline over wide chars, emoji ZWJ and combining marks", ns().Underline(true), []string{"你好 👩‍💻 é"}},
		{"underline/embedded_ansi", "STY-124,STY-127", "Underline over pre-rendered bold text", ns().Underline(true), []string{ns().Bold(true).Render("hi") + " there"}},
		{"strikethrough/plain", "STY-124,STY-125", "Strikethrough", ns().Strikethrough(true), []string{"ab c"}},
		{"strikethrough/spaces_false", "STY-125", "Strikethrough + StrikethroughSpaces(false)", ns().Strikethrough(true).StrikethroughSpaces(false), []string{"ab c"}},
		{"strikethrough/spaces_true_only", "STY-125", "StrikethroughSpaces(true) alone", ns().StrikethroughSpaces(true), []string{"ab c"}},
		{"strikethrough/with_underline", "STY-124,STY-126", "Strikethrough + Underline", ns().Strikethrough(true).Underline(true), []string{"ab c"}},

		// Colors.
		{"color/fg_rgb", "STY-121", "fg #FF0000", ns().Foreground(cRed), []string{"x"}},
		{"color/bg_rgb", "STY-121", "bg #0000FF", ns().Background(cBlue), []string{"x"}},
		{"color/fg_indexed", "STY-121", "fg 234", ns().Foreground(cIdx), []string{"x"}},
		{"color/bg_indexed", "STY-121", "bg 234", ns().Background(cIdx), []string{"x"}},
		{"color/fg_basic_1", "STY-121", "fg 1", ns().Foreground(cB1), []string{"x"}},
		{"color/bg_basic_1", "STY-121", "bg 1", ns().Background(cB1), []string{"x"}},
		{"color/fg_basic_9", "STY-121", "fg 9", ns().Foreground(cB9), []string{"x"}},
		{"color/bg_basic_9", "STY-121", "bg 9", ns().Background(cB9), []string{"x"}},
		{"color/fg_rgbcolor", "STY-121", "fg RGBColor{1,2,3}", ns().Foreground(lipgloss.RGBColor{R: 1, G: 2, B: 3}), []string{"x"}},
		{"color/fg_nocolor", "STY-007,STY-122", "fg NoColor emits nothing", ns().Foreground(lipgloss.NoColor{}), []string{"x"}},
		{"color/fg_nil", "STY-010", "fg nil emits nothing", ns().Foreground(nil), []string{"x"}},
		{"color/fg_invalid", "STY-006,STY-007", "fg Color(\"invalid\") emits nothing", ns().Foreground(lipgloss.Color("invalid")), []string{"x"}},
		{"color/fg_alpha_half", "STY-018,STY-121", "fg Alpha(#FF0000, 0.5)", ns().Foreground(lipgloss.Alpha(cRed, 0.5)), []string{"x"}},
		{"color/bg_padding_width", "STY-109,STY-111,STY-128", "bg with padding and width: fill styled", ns().Background(cB9).Padding(0, 1).Width(8), []string{"ab"}},
		{"color/colorwhitespace_false", "STY-128,STY-154", "ColorWhitespace(false): fill unstyled", ns().Background(cB9).Padding(0, 1).Width(8).ColorWhitespace(false), []string{"ab"}},
		{"color/reverse_fill", "STY-128,STY-154", "Reverse + fg: fill gets fg+reverse even with ColorWhitespace(false)", ns().Reverse(true).Foreground(cRed).Padding(0, 1).Width(8).ColorWhitespace(false), []string{"ab"}},

		// Hyperlinks.
		{"hyperlink/plain", "STY-108,STY-129", "Hyperlink", ns().Hyperlink("https://example.com"), []string{"link"}},
		{"hyperlink/params", "STY-067,STY-129", "Hyperlink with id param", ns().Hyperlink("https://example.com", "id=123"), []string{"link"}},
		{"hyperlink/two_params", "STY-067", "Hyperlink with two params joined by :", ns().Hyperlink("https://example.com", "id=1", "foo=bar"), []string{"link"}},
		{"hyperlink/bold", "STY-129", "SGR sits inside the link", ns().Hyperlink("https://example.com").Bold(true).Foreground(cRed), []string{"link"}},
		{"hyperlink/multiline_border", "STY-108,STY-129", "link wraps whole block before padding and border", ns().Hyperlink("https://example.com").Border(lipgloss.NormalBorder()).Padding(0, 1), []string{"a\nb"}},

		// Value / SetString.
		{"value/setstring_render", "STY-068,STY-100", "SetString(\"bar\").Render(\"foo\")", ns().SetString("bar"), []string{"foo"}},
		{"value/setstring_multi", "STY-068,STY-100", "SetString(\"a\",\"b\").Render(\"c\",\"d\") joined by spaces", ns().SetString("a", "b").Bold(true), []string{"c", "d"}},
		{"value/no_args", "STY-100", "Render() with nothing", ns().Bold(true), nil},
		{"value/margin_right", "STY-117", "MarginRight(1).Render(\"foo\")", ns().MarginRight(1), []string{"foo"}},
		{"value/margin_left_empty", "STY-117", "MarginLeft(1).Render(\"\")", ns().MarginLeft(1), []string{""}},

		// Tabs.
		{"tabs/default", "STY-103", "default tab width 4", ns().Bold(true), []string{"[\t]"}},
		{"tabs/width2", "STY-103", "TabWidth(2)", ns().TabWidth(2), []string{"[\t]"}},
		{"tabs/width0", "STY-103", "TabWidth(0) deletes tabs", ns().TabWidth(0), []string{"[\t]"}},
		{"tabs/width_minus1", "STY-060,STY-103", "TabWidth(-1) keeps tabs", ns().TabWidth(-1), []string{"[\t]"}},
		{"tabs/width_minus5", "STY-060", "TabWidth(-5) clamps to -1", ns().TabWidth(-5), []string{"[\t]"}},
		{"tabs/multiline", "STY-103", "tabs in several lines with border", ns().Border(lipgloss.NormalBorder()), []string{"\ta\nb\t\tc"}},

		// Transform.
		{"transform/upper", "STY-101", "Transform(ToUpper)", ns().Transform(strings.ToUpper), []string{"hello"}},
		{"transform/upper_bold_width", "STY-101", "Transform runs before wrapping", ns().Transform(strings.ToUpper).Bold(true).Width(5), []string{"hello world"}},
		{"transform/add_tab", "STY-101,STY-103", "Transform output containing a tab gets converted", ns().Transform(func(s string) string { return s + "\t!" }).Bold(true), []string{"x"}},

		// Inline.
		{"inline/newlines", "STY-105", "Inline replaces newlines with spaces", ns().Inline(true), []string{"a\n\nb"}},
		{"inline/bold_newlines", "STY-105", "Inline + Bold", ns().Inline(true).Bold(true), []string{"hello\nworld"}},
		{"inline/ignores_box", "STY-112", "Inline ignores padding, border, margin", ns().Inline(true).Padding(1).Border(lipgloss.NormalBorder()).Margin(1), []string{"a\nb"}},
		{"inline/width", "STY-106,STY-111", "Inline with Width still aligns", ns().Inline(true).Width(10).Align(lipgloss.Right), []string{"a\nb"}},

		// CR/LF.
		{"crlf/crlf_bold", "STY-104", "\\r\\n normalised to \\n", ns().Bold(true), []string{"a\r\nb\r\n"}},
		{"crlf/lf_bold", "STY-104", "same input with \\n", ns().Bold(true), []string{"a\nb\n"}},
		{"crlf/lone_cr", "STY-104", "lone \\r untouched", ns().Bold(true), []string{"a\rb"}},
		{"crlf/crlf_border", "STY-104,STY-177", "\\r\\n with border", ns().Border(lipgloss.RoundedBorder()), []string{"ab\r\ncd"}},

		// Max width / height.
		{"max/width", "STY-113", "MaxWidth(5)", ns().MaxWidth(5), []string{"hello world\nhi"}},
		{"max/width_styled", "STY-113,STY-180", "MaxWidth(3) of bold text keeps escape sequences", ns().Bold(true).MaxWidth(3), []string{"hello"}},
		{"max/width_wide", "STY-180", "MaxWidth(3) through wide chars", ns().MaxWidth(3), []string{"你好"}},
		{"max/width_wide_odd", "STY-180", "MaxWidth(1) through wide chars", ns().MaxWidth(1), []string{"你好"}},
		{"max/width_emoji", "STY-180", "MaxWidth(3) through emoji ZWJ", ns().MaxWidth(3), []string{"a👩‍💻b"}},
		{"max/width_border", "STY-113", "MaxWidth truncates after border", ns().Border(lipgloss.NormalBorder()).MaxWidth(4), []string{"hello"}},
		{"max/height", "STY-114", "MaxHeight(2)", ns().MaxHeight(2), []string{"a\nb\nc"}},
		{"max/height_border", "STY-114", "MaxHeight cuts border", ns().Border(lipgloss.NormalBorder()).MaxHeight(2), []string{"a\nb"}},
		{"max/zero", "STY-113,STY-114", "MaxWidth(0)/MaxHeight(0) = no limit", ns().MaxWidth(0).MaxHeight(0).Bold(true), []string{"abc\ndef"}},

		// Width / height sizing.
		{"size/width_wrap", "STY-106,STY-107", "Width(10) wraps", ns().Width(10), []string{"The quick brown fox jumps over the lazy dog"}},
		{"size/width_wrap_padding", "STY-107,STY-151", "Width(12) + padding 0,2 wraps at 8", ns().Width(12).Padding(0, 2), []string{"The quick brown fox jumps"}},
		{"size/width_wrap_border", "STY-106", "Width(12) + border: content 10", ns().Width(12).Border(lipgloss.NormalBorder()), []string{"The quick brown fox jumps"}},
		{"size/width_long_word", "STY-107", "hard break of long word", ns().Width(5), []string{"abcdefghijkl"}},
		{"size/width_wide_wrap", "STY-107,STY-176", "wrapping wide chars", ns().Width(5), []string{"こんにちは世界"}},
		{"size/width_smaller_than_frame", "STY-106,STY-107", "Width(2) with border + padding 2", ns().Width(2).Border(lipgloss.NormalBorder()).Padding(0, 2), []string{"hello"}},
		{"size/height_top", "STY-110,STY-161", "Height(4)", ns().Height(4), []string{"a\nb"}},
		{"size/height_center", "STY-110,STY-161", "Height(5) AlignVertical(Center)", ns().Height(5).AlignVertical(lipgloss.Center), []string{"a\nb"}},
		{"size/height_bottom_bg", "STY-110,STY-161", "Height(4) AlignVertical(Bottom) with bg", ns().Height(4).Width(3).AlignVertical(lipgloss.Bottom).Background(cB9), []string{"a"}},
		{"size/height_border", "STY-106", "Height(4) + border: content height 2", ns().Height(4).Border(lipgloss.NormalBorder()), []string{"a"}},
		{"size/zero", "STY-106", "Width(0) Height(0) = unset", ns().Width(0).Height(0).Bold(true), []string{"abc"}},
		{"size/empty_border", "STY-137", "Render(\"\") with border", ns().Border(lipgloss.NormalBorder()), []string{""}},
		{"size/negative_clamped", "STY-059", "negative Width/Padding/Margin clamp to 0", ns().Width(-5).Padding(-1).Margin(-2).Bold(true), []string{"abc"}},

		// Embedded ANSI.
		{"embedded/border_around_styled", "STY-138", "border around pre-styled text", ns().Border(lipgloss.RoundedBorder()), []string{ns().Foreground(cRed).Render("red") + " plain"}},
		{"embedded/width_wrap_styled", "STY-107,STY-178", "wrap pre-styled text", ns().Width(6), []string{ns().Bold(true).Render("bold words here") + " and"}},
	}

	// TestWidth / TestHeight parity.
	longText := "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat."
	frames := []struct {
		name string
		s    lipgloss.Style
	}{
		{"padding", ns().Padding(0, 2)},
		{"border", ns().Border(lipgloss.NormalBorder())},
		{"padding_border", ns().Padding(0, 2).Border(lipgloss.NormalBorder())},
		{"padding_border_tb", ns().Padding(0, 2).Border(lipgloss.NormalBorder(), true, false)},
		{"padding_border_left", ns().Padding(0, 2).Border(lipgloss.NormalBorder(), false, false, false, true)},
	}
	for _, f := range frames {
		cases = append(cases, renderCase{"testwidth/" + f.name, "STY-106,STY-115", "Width(80-frame) of long text", f.s.Width(80 - f.s.GetHorizontalFrameSize()), []string{longText}})
		cases = append(cases, renderCase{"testheight/" + f.name, "STY-106,STY-116", "Height(20-frame) of short text", f.s.Height(20 - f.s.GetVerticalFrameSize()), []string{"hello"}})
	}
	emitRender("style", cases)

	// Inherit.
	inh := []struct {
		name, reqs, desc string
		s                lipgloss.Style
	}{
		{"bold_from_parent", "STY-088,STY-092", "child inherits Bold+fg", ns().Inherit(ns().Bold(true).Foreground(cRed))},
		{"bold_false_blocks", "STY-058,STY-092", "Bold(false) on child blocks parent Bold", ns().Bold(false).Inherit(ns().Bold(true))},
		{"no_padding_margin", "STY-089", "padding/margin not inherited", ns().Inherit(ns().Padding(1).Margin(1).Bold(true))},
		{"bg_to_margin_bg", "STY-090", "parent background becomes margin background", ns().Margin(1).Inherit(ns().Background(cB9))},
		{"bg_to_margin_bg_own_bg", "STY-090", "margin bg set from parent bg even when child has its own bg", ns().Margin(1).Background(cBlue).Inherit(ns().Background(cB9))},
		{"no_link", "STY-091", "hyperlink not inherited", ns().Inherit(ns().Hyperlink("https://example.com").Bold(true))},
		{"no_value", "STY-091", "SetString value not inherited", ns().Inherit(ns().SetString("parent").Bold(true))},
		{"underline_false_blocks", "STY-093", "Underline(false) blocks inheriting underline", ns().Underline(false).Inherit(ns().Underline(true))},
		{"unset_underline_allows", "STY-069,STY-093", "UnsetUnderline allows inheriting", ns().Underline(false).UnsetUnderline().Inherit(ns().Underline(true))},
		{"border_and_align", "STY-088", "border, border colors and align inherited", ns().Width(9).Inherit(ns().Border(lipgloss.RoundedBorder()).BorderForeground(cRed).Align(lipgloss.Center))},
		{"transform", "STY-088", "transform inherited", ns().Inherit(ns().Transform(strings.ToUpper))},
	}
	type inhOut struct {
		Name    string         `json:"name"`
		Getters map[string]any `json:"getters"`
	}
	var inhJSON []inhOut
	for _, c := range inh {
		addS("inherit/"+c.name+".golden", c.reqs, c.desc+" (render of \"in\")", c.s.Render("in"))
		inhJSON = append(inhJSON, inhOut{c.name, styleGetters(c.s)})
	}
	addJSON("inherit/getters.json", "STY-088,STY-089,STY-090,STY-091,STY-092,STY-093", "getters of each inherit/* style", inhJSON)

	// Getters and setter semantics.
	custom := lipgloss.Border{Top: "語", Bottom: "ab", Left: "", Right: "|", TopLeft: "", TopRight: "+", BottomLeft: "", BottomRight: ""}
	gs := []struct {
		name string
		s    lipgloss.Style
	}{
		{"empty", ns()},
		{"bold_false", ns().Bold(false)},
		{"underline_true", ns().Underline(true)},
		{"underline_false", ns().Underline(false)},
		{"underline_curly_then_unset", ns().UnderlineStyle(lipgloss.UnderlineCurly).UnsetUnderline()},
		{"width_neg", ns().Width(-5).Height(-1).MaxWidth(-2).MaxHeight(-3)},
		{"tab_neg", ns().TabWidth(-3)},
		{"tab_zero", ns().TabWidth(0)},
		{"padding_1", ns().Padding(1)},
		{"padding_2", ns().Padding(1, 2)},
		{"padding_3", ns().Padding(1, 2, 3)},
		{"padding_4", ns().Padding(1, 2, 3, 4)},
		{"padding_0args", ns().Padding()},
		{"padding_5args", ns().Padding(1, 2, 3, 4, 5)},
		{"padding_neg", ns().Padding(-1, 2)},
		{"padding_char", ns().PaddingChar('x').MarginChar('y')},
		{"padding_char_zero", ns().PaddingChar(0).MarginChar(0)},
		{"margin_3", ns().Margin(1, 2, 3)},
		{"margin_5args", ns().Margin(1, 2, 3, 4, 5)},
		{"border_no_sides", ns().Border(lipgloss.NormalBorder())},
		{"border_style_only", ns().BorderStyle(lipgloss.NormalBorder())},
		{"border_2sides", ns().Border(lipgloss.NormalBorder(), true, false)},
		{"border_3sides", ns().Border(lipgloss.NormalBorder(), true, false, true)},
		{"border_4sides", ns().Border(lipgloss.NormalBorder(), true, false, false, true)},
		{"border_5sides", ns().Border(lipgloss.NormalBorder(), true, false, false, true, false)},
		{"border_top_only_flag", ns().BorderTop(true)},
		{"border_style_custom_wide", ns().BorderStyle(custom)},
		{"border_custom_wide_all", ns().Border(custom, true)},
		{"border_style_hidden_left_only", ns().BorderStyle(lipgloss.HiddenBorder()).BorderLeft(true)},
		{"border_fg_1", ns().BorderForeground(cRed)},
		{"border_fg_2", ns().BorderForeground(cRed, cBlue)},
		{"border_fg_3", ns().BorderForeground(cRed, cBlue, cB9)},
		{"border_fg_4", ns().BorderForeground(cRed, cBlue, cB9, cIdx)},
		{"border_fg_0", ns().BorderForeground()},
		{"border_fg_5", ns().BorderForeground(cRed, cBlue, cB9, cIdx, cB1)},
		{"border_bg_2", ns().BorderBackground(cRed, cBlue)},
		{"border_blend_0", ns().BorderForegroundBlend()},
		{"border_blend_1", ns().BorderForegroundBlend(cRed)},
		{"border_blend_2", ns().BorderForegroundBlend(cRed, cBlue).BorderForegroundBlendOffset(3)},
		{"align_none", ns().Align()},
		{"align_1", ns().Align(lipgloss.Right)},
		{"align_3", ns().Align(lipgloss.Center, lipgloss.Bottom, lipgloss.Right)},
		{"align_fraction", ns().Align(0.25, 0.75)},
		{"hyperlink_params", ns().Hyperlink("https://x", "a=1", "b=2")},
		{"hyperlink_unset", ns().Hyperlink("https://x", "a=1").UnsetHyperlink()},
		{"setstring", ns().SetString("a", "b", "c")},
		{"setstring_unset", ns().SetString("a").UnsetString()},
		{"colorwhitespace_unset", ns().Background(cRed)},
		{"colorwhitespace_false", ns().ColorWhitespace(false)},
		{"fg_nil", ns().Foreground(nil)},
		{"unset_padding", ns().Padding(1, 2, 3, 4).UnsetPadding()},
		{"unset_margins", ns().Margin(1, 2, 3, 4).UnsetMargins()},
		{"unset_border_fg", ns().BorderForeground(cRed).UnsetBorderForeground()},
		{"unset_border_bg", ns().BorderBackground(cRed).UnsetBorderBackground()},
		{"unset_align", ns().Align(lipgloss.Right, lipgloss.Bottom).UnsetAlign()},
		{"inline_border_left", ns().Inline(true).BorderLeft(true)},
		{"frame_full", ns().Padding(1, 2).Margin(3, 4).Border(lipgloss.ThickBorder())},
	}
	type gOut struct {
		Name    string         `json:"name"`
		Getters map[string]any `json:"getters"`
	}
	var gj []gOut
	for _, g := range gs {
		gj = append(gj, gOut{g.name, styleGetters(g.s)})
	}
	addJSON("getters/getters.json", "STY-055,STY-057,STY-058,STY-059,STY-060,STY-061,STY-062,STY-063,STY-064,STY-065,STY-066,STY-067,STY-068,STY-069,STY-075,STY-076,STY-077,STY-078,STY-079,STY-080,STY-081,STY-082,STY-083,STY-084", "all getters for setter/unsetter edge cases", gj)
}
