package main

import (
	"fmt"
	_ "unsafe" // for go:linkname

	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/x/ansi"
)

//go:linkname alignTextVertical charm.land/lipgloss/v2.alignTextVertical
func alignTextVertical(str string, pos lipgloss.Position, height int, _ *ansi.Style) string

//go:linkname alignTextHorizontal charm.land/lipgloss/v2.alignTextHorizontal
func alignTextHorizontal(str string, pos lipgloss.Position, width int, style *ansi.Style) string

func posName(p lipgloss.Position) string { return fmt.Sprintf("%g", float64(p)) }

func genLayout() {
	// Padding / margin.
	cases := []renderCase{
		{"padding/one", "STY-061,STY-109", "Padding(1)", ns().Padding(1), []string{"ab\ncd"}},
		{"padding/two", "STY-061,STY-109", "Padding(1, 2)", ns().Padding(1, 2), []string{"ab\ncd"}},
		{"padding/three", "STY-061,STY-109", "Padding(1, 2, 3)", ns().Padding(1, 2, 3), []string{"ab\ncd"}},
		{"padding/four", "STY-061,STY-109", "Padding(1, 2, 3, 4)", ns().Padding(1, 2, 3, 4), []string{"ab\ncd"}},
		{"padding/five_noop", "STY-061", "Padding(1,2,3,4,5) is a no-op", ns().Padding(1, 2, 3, 4, 5).Bold(true), []string{"ab"}},
		{"padding/char_x", "STY-150", "Padding(0,3).PaddingChar('x')", ns().Padding(0, 3).PaddingChar('x'), []string{"TEST"}},
		{"padding/char_wide", "STY-150", "PaddingChar('語')", ns().Padding(1, 2).PaddingChar('語'), []string{"ab"}},
		{"padding/bg", "STY-109,STY-128", "padding styled with background", ns().Padding(1, 2).Background(lipgloss.Color("9")), []string{"ab"}},
		{"padding/bg_fg_bold", "STY-128", "padding styled with bg only (no fg/bold)", ns().Padding(0, 1).Background(lipgloss.Color("4")).Foreground(lipgloss.Color("#FF0000")).Bold(true), []string{"ab"}},
		{"padding/wrapped_lines", "STY-151", "padding on every wrapped line", ns().Width(10).Padding(0, 2).Background(lipgloss.Color("2")), []string{"one two three four"}},
		{"padding/underline_bg", "STY-128", "padding with underline color + bg", ns().Padding(0, 2).Background(lipgloss.Color("4")).Underline(true).UnderlineColor(lipgloss.Color("#FF0000")), []string{"a b"}},
		{"margin/one", "STY-061,STY-112", "Margin(1)", ns().Margin(1), []string{"ab\ncd"}},
		{"margin/four", "STY-061", "Margin(1, 2, 3, 4)", ns().Margin(1, 2, 3, 4), []string{"ab"}},
		{"margin/bg_vertical", "STY-153", "MarginBackground(9).Margin(1,0)", ns().MarginBackground(lipgloss.Color("9")).Margin(1, 0), []string{"hi"}},
		{"margin/bg_all", "STY-152,STY-153", "MarginBackground(9).Margin(1,2)", ns().MarginBackground(lipgloss.Color("9")).Margin(1, 2), []string{"hi\nyou"}},
		{"margin/char", "STY-152,STY-153", "MarginChar('.') only left/right, top/bottom spaces", ns().Margin(1, 2).MarginChar('.'), []string{"hi"}},
		{"margin/char_bg", "STY-152,STY-153", "MarginChar('.') with margin background", ns().Margin(1, 2).MarginChar('.').MarginBackground(lipgloss.Color("#0000FF")), []string{"hi"}},
		{"margin/fg_not_applied", "STY-152", "margin uses margin bg only, not fg", ns().Margin(0, 1).Foreground(lipgloss.Color("1")).MarginBackground(lipgloss.Color("2")), []string{"hi"}},
		{"margin/bg_from_background", "STY-090,STY-152", "Background without MarginBackground: margins unstyled", ns().Margin(1).Background(lipgloss.Color("3")), []string{"hi"}},
		{"margin/uneven_lines", "STY-152,STY-153", "margin around lines of different widths", ns().Margin(1, 1).MarginBackground(lipgloss.Color("5")), []string{"a\nbbb"}},

		// Alignment through Render.
		{"align/left_width", "STY-111,STY-160", "Width(9) Align(Left)", ns().Width(9).Align(lipgloss.Left), []string{"a\nbbb\ncc"}},
		{"align/center_width", "STY-111,STY-160", "Width(9) Align(Center)", ns().Width(9).Align(lipgloss.Center), []string{"a\nbbb\ncc"}},
		{"align/right_width", "STY-111,STY-160", "Width(9) Align(Right)", ns().Width(9).Align(lipgloss.Right), []string{"a\nbbb\ncc"}},
		{"align/quarter_width", "STY-160", "Width(9) Align(0.25) behaves as Left", ns().Width(9).Align(0.25), []string{"a\nbbb\ncc"}},
		{"align/center_multiline_nowidth", "STY-111,STY-160", "multi-line Center without Width aligns to widest", ns().Align(lipgloss.Center), []string{"a\nbbbb\ncc"}},
		{"align/center_bg", "STY-111,STY-128", "Center fill styled with bg", ns().Width(7).Align(lipgloss.Center).Background(lipgloss.Color("1")), []string{"ab"}},
		{"align/center_wide", "STY-160,STY-176", "Center of 你 in width 3", ns().Width(3).Align(lipgloss.Center), []string{"你"}},
		{"align/right_emoji", "STY-160,STY-176", "Right align of emoji lines", ns().Width(6).Align(lipgloss.Right), []string{"👩‍💻\né\nab"}},
		{"align/both_center", "STY-110,STY-111", "Width(7) Height(5) Align(Center, Center)", ns().Width(7).Height(5).Align(lipgloss.Center, lipgloss.Center).Background(lipgloss.Color("6")), []string{"x\nyyy"}},
	}
	emitRender("layout", cases)

	// alignTextVertical (TestAlignTextVertical + extra fractions).
	type alignCase struct {
		Input  string  `json:"input"`
		Pos    float64 `json:"pos"`
		Size   int     `json:"size"`
		Output string  `json:"output"`
	}
	var av []alignCase
	for _, in := range []string{"Foo", "Foo\nBar", "Foo\nBar\nBaz", "Foo\n\n\n\nBar", ""} {
		for _, pos := range []lipgloss.Position{lipgloss.Top, lipgloss.Center, lipgloss.Bottom, 0.25, 0.75, -1, 2} {
			for _, h := range []int{0, 1, 2, 3, 5, 9, 10} {
				av = append(av, alignCase{in, float64(pos), h, alignTextVertical(in, pos, h, nil)})
			}
		}
	}
	addJSON("layout/align_text_vertical.json", "STY-161", "internal alignTextVertical(str, pos, height) incl. TestAlignTextVertical cases", av)
	var ah []alignCase
	for _, in := range []string{"a", "a\nbbb\ncc", "你\nab", "", "x\x1b[1my\x1b[m"} {
		for _, pos := range []lipgloss.Position{lipgloss.Left, lipgloss.Center, lipgloss.Right, 0.25, 0.75, -1, 2} {
			for _, w := range []int{0, 1, 3, 4, 7} {
				ah = append(ah, alignCase{in, float64(pos), w, alignTextHorizontal(in, pos, w, nil)})
			}
		}
	}
	addJSON("layout/align_text_horizontal.json", "STY-160", "internal alignTextHorizontal(str, pos, width, nil style)", ah)

	// Joins.
	type joinCase struct {
		Pos    float64  `json:"pos"`
		Inputs []string `json:"inputs"`
		Output string   `json:"output"`
	}
	positions := []lipgloss.Position{0, 0.25, 0.5, 0.75, 1, -0.5, 1.5}
	hInputs := [][]string{
		{}, {"A"}, {"A", "B\nB\nB\nB"}, {"AAA\nA", "B\nBB\nB\nB\nB", "C"},
		{ns().Border(lipgloss.NormalBorder()).Render("box"), "x\ny"},
		{"你好\nab", "c"}, {"a\tb", "c"}, {"a\r\nb", "c"},
	}
	var jh []joinCase
	for _, p := range positions {
		for _, in := range hInputs {
			jh = append(jh, joinCase{float64(p), in, lipgloss.JoinHorizontal(p, in...)})
		}
	}
	addJSON("join/horizontal.json", "STY-165,STY-170,STY-177", "JoinHorizontal(pos, ...) incl. TestJoinHorizontal cases", jh)
	vInputs := [][]string{
		{}, {"A"}, {"A", "BBBB"}, {"A", "BBB", "CCCCCC"}, {"ab\nc", "defgh"},
		{ns().Border(lipgloss.NormalBorder()).Render("box"), "x"}, {"你", "abcde"}, {"a\tb", "c"},
	}
	var jv []joinCase
	for _, p := range positions {
		for _, in := range vInputs {
			jv = append(jv, joinCase{float64(p), in, lipgloss.JoinVertical(p, in...)})
		}
	}
	addJSON("join/vertical.json", "STY-166,STY-170,STY-177", "JoinVertical(pos, ...) incl. TestJoinVertical cases", jv)
	// A raw-bytes composite join for eyeballing.
	left := ns().Border(lipgloss.RoundedBorder()).Padding(0, 1).Render("left\nside")
	right := ns().Border(lipgloss.NormalBorder()).Background(lipgloss.Color("4")).Render("right")
	addS("join/boxes_horizontal_center.golden", "STY-165", "JoinHorizontal(Center) of two bordered boxes", lipgloss.JoinHorizontal(lipgloss.Center, left, right))
	addS("join/boxes_vertical_right.golden", "STY-166", "JoinVertical(Right) of two bordered boxes", lipgloss.JoinVertical(lipgloss.Right, left, right))

	// Place.
	type placeCase struct {
		Width  int     `json:"width"`
		Height int     `json:"height"`
		HPos   float64 `json:"hpos"`
		VPos   float64 `json:"vpos"`
		Input  string  `json:"input"`
		Output string  `json:"output"`
	}
	var pc []placeCase
	for _, in := range []string{"x", "ab\ncde", "你好"} {
		for _, sz := range [][2]int{{0, 0}, {1, 1}, {5, 3}, {8, 4}} {
			for _, hp := range []lipgloss.Position{0, 0.25, 0.5, 1, -1, 3} {
				for _, vp := range []lipgloss.Position{0, 0.5, 0.75, 1} {
					pc = append(pc, placeCase{sz[0], sz[1], float64(hp), float64(vp), in, lipgloss.Place(sz[0], sz[1], hp, vp, in)})
				}
			}
		}
	}
	addJSON("place/place.json", "STY-167,STY-168,STY-170", "Place(w, h, hpos, vpos, s) with default whitespace", pc)
	wsCases := []struct {
		name, reqs, desc string
		out              string
	}{
		{"chars_dots", "STY-167,STY-169", "PlaceHorizontal(10, Center) with chars \".\"", lipgloss.PlaceHorizontal(10, lipgloss.Center, "ab", lipgloss.WithWhitespaceChars("."))},
		{"chars_cycle", "STY-169", "Place(9,3) with chars \"abc\" cycled", lipgloss.Place(9, 3, lipgloss.Right, lipgloss.Bottom, "XY", lipgloss.WithWhitespaceChars("abc"))},
		{"chars_wide", "STY-169", "wide whitespace chars padded with spaces", lipgloss.PlaceHorizontal(7, lipgloss.Left, "a", lipgloss.WithWhitespaceChars("語"))},
		{"chars_tab", "STY-169", "tab as whitespace char does not loop", lipgloss.PlaceHorizontal(6, lipgloss.Left, "a", lipgloss.WithWhitespaceChars("\t"))},
		{"chars_zwj", "STY-169", "zero-width joiner as whitespace char", lipgloss.PlaceHorizontal(6, lipgloss.Left, "a", lipgloss.WithWhitespaceChars("‍"))},
		{"style_bg", "STY-169", "whitespace style background", lipgloss.Place(6, 3, lipgloss.Center, lipgloss.Center, "a", lipgloss.WithWhitespaceStyle(ns().Background(lipgloss.Color("1"))))},
		{"style_and_chars", "STY-169", "whitespace style + chars", lipgloss.Place(8, 3, lipgloss.Center, lipgloss.Center, "ab", lipgloss.WithWhitespaceStyle(ns().Foreground(lipgloss.Color("#555555"))), lipgloss.WithWhitespaceChars("/\\"))},
		{"vertical_only", "STY-168", "PlaceVertical(4, Bottom)", lipgloss.PlaceVertical(4, lipgloss.Bottom, "ab\nc", lipgloss.WithWhitespaceChars("-"))},
		{"styled_block", "STY-167,STY-168", "Place a bordered block", lipgloss.Place(14, 6, lipgloss.Center, lipgloss.Center, ns().Border(lipgloss.RoundedBorder()).Render("hi"))},
	}
	for _, c := range wsCases {
		addS("place/"+c.name+".golden", c.reqs, c.desc, c.out)
	}
}
