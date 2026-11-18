package main

// Port of charm.land/tone cmd/charmtone (main.go, guide.go) at v0.2.0. The
// CLI is a package main in its own module, so it cannot be imported; the
// render functions are copied here with two changes: output goes to a string
// instead of stdout, and background detection is replaced by a parameter.

import (
	"fmt"
	"image/color"
	"io"
	"strings"

	"charm.land/lipgloss/v2"
	"charm.land/tone"
)

const (
	blackCircle = "●"
	whiteCircle = "○"
	rightArrow  = "→"
)

func renderSCSS() string {
	var b strings.Builder
	for _, k := range tone.Keys() {
		name := strings.ToLower(strings.ReplaceAll(k.String(), " ", "-"))
		fmt.Fprintf(&b, "$%s: %s;\n", name, k.Hex())
	}
	return b.String()
}

func renderVim() string {
	var b strings.Builder
	for _, k := range tone.Keys() {
		name := strings.ToLower(strings.ReplaceAll(k.String(), " ", "-"))
		fmt.Fprintf(&b, "let %s = '%s'\n", name, k.Hex())
	}
	return b.String()
}

func renderCSS() string {
	var b strings.Builder
	for _, k := range tone.Keys() {
		name := strings.ToLower(strings.ReplaceAll(k.String(), " ", "-"))
		fmt.Fprintf(&b, "--charmtone-%s: %s;\n", name, k.Hex())
	}
	return b.String()
}

func renderGuide(hasDarkBG bool) string {
	// Find the longest key name.
	var widestKeyName int
	for _, k := range tone.Keys() {
		if w := lipgloss.Width(k.String()); w > widestKeyName {
			widestKeyName = w
		}
	}

	// Styles.
	lightDark := lipgloss.LightDark(hasDarkBG)
	logo := lipgloss.NewStyle().
		Foreground(tone.Sash).
		Background(tone.Charple).
		Padding(0, 1).
		SetString("Charm™")
	title := lipgloss.NewStyle().
		Foreground(lightDark(tone.Char, tone.Smoke))
	subdued := lipgloss.NewStyle().
		Foreground(lightDark(tone.Squid, tone.Oyster))
	fg := lipgloss.NewStyle().
		MarginLeft(2).
		Width(widestKeyName).
		Align(lipgloss.Right)
	bg := lipgloss.NewStyle().
		Width(8)
	hex := lipgloss.NewStyle().
		Foreground(lightDark(tone.Smoke, tone.Char))
	legend := subdued.
		BorderStyle(lipgloss.RoundedBorder()).
		BorderForeground(tone.Char).
		Padding(0, 2).
		MarginLeft(2)
	primaryMark := lipgloss.NewStyle().
		Foreground(lightDark(tone.Squid, tone.Smoke)).
		SetString(blackCircle)
	secondaryMark := primaryMark.
		Foreground(lightDark(tone.Squid, tone.Oyster)).
		SetString(whiteCircle)
	rightArrowMark := lipgloss.NewStyle().
		Foreground(lightDark(tone.Squid, tone.Oyster)).
		Margin(0, 1).
		SetString(rightArrow)

	var b strings.Builder

	fmt.Fprintf(
		&b,
		"\n  %s %s %s\n\n",
		logo.String(),
		title.Render("tone"),
		subdued.Render("• Formula Guide"),
	)

	renderSwatch := func(w io.Writer, k tone.Key) {
		mark := " "
		switch {
		case k.IsPrimary():
			mark = primaryMark.String()
		case k.IsSecondary():
			mark = secondaryMark.String()
		}
		_, _ = fmt.Fprintf(
			w,
			"%s %s %s %s",
			fg.Foreground(k).Render(k.String()),
			mark,
			bg.Background(k).Render(),
			hex.Render(k.Hex()),
		)
	}

	for i, k := range tone.Spectrum() {
		renderSwatch(&b, k)
		if i%3 == 2 {
			b.WriteRune('\n')
		} else {
			b.WriteRune(' ')
		}
	}

	var totalWidth int
	for l := range strings.SplitSeq(b.String(), "\n") {
		if w := lipgloss.Width(l); w > totalWidth {
			totalWidth = w
		}
	}

	var grays strings.Builder
	for i := tone.Pepper; i <= tone.Soda; i++ {
		k := tone.Keys()[i]
		renderSwatch(&grays, k)
		if i < tone.Soda {
			grays.WriteRune('\n')
		}
	}

	var grayWidth int
	for l := range strings.SplitSeq(grays.String(), "\n") {
		if w := lipgloss.Width(l); w > grayWidth {
			grayWidth = w
		}
	}

	fmt.Fprint(&b, "\n")

	legendBlock := legend.Render(
		strings.Join([]string{
			primaryMark.String() + subdued.Render(" Primary"),
			secondaryMark.String() + subdued.Render(" Secondary"),
		}, "  "),
	)

	var grads strings.Builder
	gap := "  "
	gapWidth := lipgloss.Width(gap)
	{
		fullWidth := (totalWidth - grayWidth) - lipgloss.Width(gap)
		if fullWidth%2 != 0 {
			fullWidth--
		}
		halfWidth := fullWidth / gapWidth

		block := lipgloss.NewStyle().
			Align(lipgloss.Center).
			Width(halfWidth)
		s := subdued.
			Foreground(tone.Squid)

		left := blendKeys(halfWidth, tone.Hazy, tone.Blush)
		left += "\n" + block.Render(s.Render("Hazy")+rightArrowMark.String()+s.Render("Blush"))
		right := blendKeys(halfWidth, tone.Bok, tone.Zest)
		right += "\n" + block.Render(s.Render("Bok")+rightArrowMark.String()+s.Render("Zest"))
		fmt.Fprint(&grads, "\n", lipgloss.JoinHorizontal(lipgloss.Top, gap, left, right))

		block = block.Width(fullWidth)
		buf := strings.Builder{}
		fmt.Fprint(&buf, blendKeys(
			fullWidth, tone.Uni,
			tone.Coral, tone.Tuna, tone.Violet,
			tone.Malibu, tone.Turtle,
		))
		fmt.Fprint(
			&buf, "\n",
			block.Render(
				s.Render("Uni")+rightArrowMark.String()+
					s.Render("Coral")+rightArrowMark.String()+
					s.Render("Tuna")+rightArrowMark.String()+
					s.Render("Violet")+rightArrowMark.String()+
					s.Render("Malibu")+rightArrowMark.String()+
					s.Render("Turtle"),
			),
		)
		fmt.Fprint(&grads, "\n\n", lipgloss.JoinHorizontal(lipgloss.Top, gap, buf.String()))
	}

	var charples strings.Builder
	charpleKeys := tone.Charples()
	for i, k := range charpleKeys {
		renderSwatch(&charples, k)
		if i < len(charpleKeys)-1 {
			charples.WriteRune('\n')
		}
	}
	var ends strings.Builder
	renderSwatch(&ends, tone.Butter)
	ends.WriteRune('\n')
	renderSwatch(&ends, tone.Ice)
	charplesRow := lipgloss.JoinHorizontal(lipgloss.Top, charples.String(), " ", ends.String())
	fmt.Fprint(&grads, "\n\n", charplesRow)

	fmt.Fprint(&b, lipgloss.JoinHorizontal(lipgloss.Top, grays.String(), " ", grads.String()))

	fmt.Fprint(&b, "\n\n", legendBlock, "\n\n")
	return b.String()
}

func blendKeys(size int, keys ...tone.Key) string {
	stops := make([]color.Color, len(keys))
	for i := range keys {
		stops[i] = color.Color(keys[i])
	}

	var w strings.Builder
	for _, c := range lipgloss.Blend1D(size, stops...) {
		fmt.Fprint(&w, lipgloss.NewStyle().Background(c).Render(" "))
	}
	return w.String()
}
