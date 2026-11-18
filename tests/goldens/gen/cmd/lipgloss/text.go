package main

import (
	"bytes"

	"charm.land/lipgloss/v2"
)

func genText() {
	// Width / Height / Size.
	type sizeCase struct {
		Input  string `json:"input"`
		Width  int    `json:"width"`
		Height int    `json:"height"`
	}
	var sc []sizeCase
	for _, s := range []string{
		"", "a", "hello", "a\nbbb\ncc", "\n", "\n\n", "a\n",
		"こんにちは", "Nǐn hǎo", "你好世界", "é", "à́̂", "👍", "👍🏽", "👩‍💻", "👨‍👩‍👧‍👦", "🇯🇵", "❤", "❤️", "☀️x",
		"\x1b[1mbold\x1b[m", "\x1b]8;;https://x\x07link\x1b]8;;\x07", "\x1b[38;2;1;2;3m你\x1b[m",
		"a\tb", "a\r\nb", "a\rb", "​", "‍", "­", "ｆｕｌｌ", "한국어", "ﾊﾝｶｸ", "Ω≈ç√", "ā̈", "ॐ", "நி", "\x00", "\x07bell",
	} {
		w, h := lipgloss.Size(s)
		if w != lipgloss.Width(s) || h != lipgloss.Height(s) {
			panic("size mismatch")
		}
		sc = append(sc, sizeCase{s, w, h})
	}
	addJSON("text/size.json", "STY-147,STY-175,STY-176", "Width/Height/Size for ASCII, wide, combining, emoji, ZWJ, flags, escapes, tabs", sc)

	// Wrap.
	type wrapCase struct {
		Input       string `json:"input"`
		Width       int    `json:"width"`
		Breakpoints string `json:"breakpoints"`
		Output      string `json:"output"`
	}
	red := ns().Foreground(lipgloss.Color("#FF0000"))
	link := ns().Hyperlink("https://example.com")
	inputs := []string{
		"The quick brown fox jumps over the lazy dog",
		"supercalifragilisticexpialidocious",
		"well-known hyphen-separated words",
		"こんにちは世界、元気ですか",
		"👩‍💻 coder 👨‍👩‍👧‍👦 family ééé",
		"  leading and trailing spaces  ",
		"line one\nline two is longer\n\nfour",
		"tab\tseparated\twords",
		red.Render("red text that wraps across lines") + " plain",
		"\x1b[1;4mbold underline across many words\x1b[m tail",
		link.Render("a long hyperlink label that wraps"),
		"pre " + ns().Hyperlink("https://example.com", "id=7").Bold(true).Render("bold link text here") + " post",
		"\x1b[31mopen style never closed and wrapped",
	}
	var wc []wrapCase
	for _, in := range inputs {
		for _, w := range []int{1, 5, 10, 20} {
			for _, bp := range []string{"", "-"} {
				wc = append(wc, wrapCase{in, w, bp, lipgloss.Wrap(in, w, bp)})
			}
		}
	}
	addJSON("text/wrap.json", "STY-107,STY-178", "lipgloss.Wrap(s, width, breakpoints) incl. SGR/hyperlink re-open per line", wc)
	addS("text/wrap_hyperlink_styled.golden", "STY-178", "Wrap of bold hyperlinked text at width 8 (raw bytes)", lipgloss.Wrap("pre "+ns().Hyperlink("https://example.com", "id=7").Bold(true).Render("bold link text here")+" post", 8, ""))
	addS("text/wrap_sgr_open.golden", "STY-178", "Wrap of an unterminated SGR at width 10 (raw bytes)", lipgloss.Wrap("\x1b[31mopen style never closed and wrapped", 10, ""))

	// WrapWriter.
	var buf bytes.Buffer
	w := lipgloss.NewWrapWriter(&buf)
	_, _ = w.Write([]byte("\x1b[1mab"))
	_, _ = w.Write([]byte("c\nd\x1b]8;;http://x\x07e\nf"))
	errClose := w.Close()
	n, errAfter := w.Write([]byte("after close"))
	type wwOut struct {
		Output        string `json:"output"`
		CloseErr      string `json:"close_err"`
		AfterCloseN   int    `json:"after_close_n"`
		AfterCloseErr string `json:"after_close_err"`
	}
	es := func(e error) string {
		if e == nil {
			return ""
		}
		return e.Error()
	}
	addJSON("text/wrap_writer.json", "STY-178,STY-179", "WrapWriter across split writes, then Write after Close", wwOut{buf.String(), es(errClose), n, es(errAfter)})

	// StyleRunes.
	type runesCase struct {
		Input   string `json:"input"`
		Indices []int  `json:"indices"`
		Output  string `json:"output"`
	}
	matched := ns().Reverse(true)
	var rc []runesCase
	for _, c := range []struct {
		in  string
		idx []int
	}{
		{"hello", []int{0}}, {"你好", []int{1}}, {"hello 你好", []int{6, 7}}, {"hello", []int{1, 3}}, {"你好", []int{0, 1}},
		{"hello", nil}, {"hello", []int{0, 1, 2, 3, 4}}, {"hello", []int{4, 0}}, {"hello", []int{9}},
		{"éx", []int{0}}, {"éx", []int{1}}, {"👩‍💻!", []int{0}}, {"👩‍💻!", []int{1, 2}},
	} {
		rc = append(rc, runesCase{c.in, c.idx, lipgloss.StyleRunes(c.in, c.idx, matched, ns())})
	}
	rc = append(rc, runesCase{"hello", []int{1}, lipgloss.StyleRunes("hello", []int{1}, ns().Bold(true), ns().Faint(true))})
	addJSON("text/style_runes.json", "STY-181", "StyleRunes with Reverse matched / empty unmatched (last case: Bold/Faint)", rc)

	// StyleRanges.
	type rng struct {
		Start int    `json:"start"`
		End   int    `json:"end"`
		Style string `json:"style"`
	}
	type rangesCase struct {
		Input  string `json:"input"`
		Ranges []rng  `json:"ranges"`
		Output string `json:"output"`
	}
	styles := map[string]lipgloss.Style{"bold": ns().Bold(true), "italic": ns().Italic(true), "fg2": ns().Foreground(lipgloss.Color("2")), "reverse": ns().Reverse(true)}
	var rcs []rangesCase
	for _, c := range []struct {
		in string
		rs []rng
	}{
		{"hello world", nil},
		{"hello world", []rng{{6, 11, "bold"}}},
		{"hello world", []rng{{0, 5, "bold"}, {6, 11, "italic"}}},
		{"hello \x1b[32mworld\x1b[m", []rng{{0, 5, "bold"}}},
		{"hello world", []rng{{0, 5, "bold"}}},
		{"hello beautiful world", []rng{{0, 5, "bold"}, {16, 23, "italic"}}},
		{"Hello 你好 世界", []rng{{0, 5, "bold"}, {7, 10, "italic"}, {11, 50, "bold"}}},
		{"\x1b[90m\x1b[39m \x1b[3mDownloads", []rng{{2, 5, "fg2"}}},
		{"hello world", []rng{{3, 3, "bold"}}},
		{"abcdef", []rng{{1, 2, "reverse"}, {2, 4, "bold"}}},
		{"你好世界", []rng{{1, 3, "bold"}}},
		{"\x1b[1mbold\x1b[m plain", []rng{{2, 7, "italic"}}},
	} {
		var rs []lipgloss.Range
		for _, r := range c.rs {
			rs = append(rs, lipgloss.NewRange(r.Start, r.End, styles[r.Style]))
		}
		rcs = append(rcs, rangesCase{c.in, c.rs, lipgloss.StyleRanges(c.in, rs...)})
	}
	addJSON("text/style_ranges.json", "STY-182", "StyleRanges with named styles (bold, italic, fg2=Color(\"2\"), reverse)", rcs)
}
