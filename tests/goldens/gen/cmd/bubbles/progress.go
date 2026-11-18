package main

import (
	"fmt"
	"image/color"
	"strconv"

	"charm.land/bubbles/v2/progress"
	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/harmonica"
)

func g17(f float64) string { return strconv.FormatFloat(f, 'g', 17, 64) }

func genProgress() {
	pcts := []float64{0, 0.333, 0.5, 0.999, 1.0}
	for _, p := range pcts {
		m := progress.New()
		viewPlain(fmt.Sprintf("progress/solid_default_%s", pctName(p)), m.ViewAs(p), "CMP-PRG-001,CMP-PRG-002,CMP-PRG-003,CMP-PRG-010,CMP-PRG-011,CMP-PRG-012,CMP-PRG-016",
			fmt.Sprintf("progress.New() solid half-block bar, width 40, ViewAs(%v)", p))
	}
	for _, p := range []float64{-0.25, 1.5} {
		m := progress.New()
		viewPlain("progress/solid_default_out_of_range_"+pctName(p), m.ViewAs(p), "CMP-PRG-011,CMP-PRG-012",
			fmt.Sprintf("ViewAs(%v): filled cells and percentage text clamp to [0,1]", p))
	}
	// Explicit colours and fill characters: style-independent of the default theme.
	explicit := []progress.Option{progress.WithColors(lipgloss.Color("#7bd88f")), progress.WithWidth(30)}
	m := progress.New(explicit...)
	m.EmptyColor = lipgloss.Color("#69676c")
	m.PercentageStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("#fce566"))
	view("progress/solid_explicit_0p5", m.ViewAs(0.5), "CMP-PRG-004,CMP-PRG-011,CMP-PRG-016", "single explicit colour (WithColors(1)), width 30, styled percentage, ViewAs(0.5)")
	m = progress.New(progress.WithWidth(20), progress.WithFillCharacters('#', '.'), progress.WithoutPercentage())
	for _, p := range []float64{0, 0.024, 0.025, 0.026, 0.074, 0.075, 0.5, 0.975, 1} {
		view("progress/ascii_nopct_w20_"+pctName(p), m.ViewAs(p), "CMP-PRG-005,CMP-PRG-012,CMP-PRG-016",
			fmt.Sprintf("WithFillCharacters('#','.') WithoutPercentage width 20 ViewAs(%v): round half away from zero", p))
	}
	for _, w := range []int{0, 3, 4, 5, 6} {
		m := progress.New(progress.WithWidth(w))
		viewPlain(fmt.Sprintf("progress/narrow_width_%d_0p5", w), m.ViewAs(0.5), "CMP-PRG-010,CMP-PRG-018",
			fmt.Sprintf("width %d smaller than or near the percentage text: bar width never negative", w))
	}
	m = progress.New(progress.WithWidth(20))
	m.PercentFormat = " %5.1f%%"
	viewPlain("progress/custom_percent_format", m.ViewAs(0.4567), "CMP-PRG-011", "PercentFormat \" %5.1f%%\" at 0.4567")

	// Blends.
	blends := []struct {
		name string
		opts []progress.Option
		reqs string
		desc string
	}{
		{"default_blend_halfblock", []progress.Option{progress.WithDefaultBlend()}, "CMP-PRG-005,CMP-PRG-015", "WithDefaultBlend half block width 40"},
		{"default_blend_fullblock", []progress.Option{progress.WithDefaultBlend(), progress.WithFillCharacters(progress.DefaultFullCharFullBlock, progress.DefaultEmptyCharBlock)}, "CMP-PRG-015", "WithDefaultBlend full block width 40"},
		{"default_blend_scaled", []progress.Option{progress.WithDefaultBlend(), progress.WithScaled(true)}, "CMP-PRG-005,CMP-PRG-015", "WithDefaultBlend scaled half block width 40"},
		{"three_colour_blend_w24", []progress.Option{progress.WithColors(lipgloss.Color("#fc618d"), lipgloss.Color("#fce566"), lipgloss.Color("#7bd88f")), progress.WithWidth(24), progress.WithoutPercentage()}, "CMP-PRG-004,CMP-PRG-015", "three-colour blend half block width 24 no percentage"},
		{"colorfunc_halfblock_w20", []progress.Option{progress.WithColorFunc(rgbFunc), progress.WithWidth(20)}, "CMP-PRG-005,CMP-PRG-013,CMP-PRG-014", "WithColorFunc half block (fg+bg per cell) width 20"},
		{"colorfunc_fullblock_w20", []progress.Option{progress.WithColorFunc(rgbFunc), progress.WithWidth(20), progress.WithFillCharacters('█', '░')}, "CMP-PRG-014", "WithColorFunc full block (fg only) width 20"},
		{"colorfunc_then_blend", []progress.Option{progress.WithColorFunc(rgbFunc), progress.WithColors(lipgloss.Color("#ff0000"), lipgloss.Color("#0000ff")), progress.WithWidth(20)}, "CMP-PRG-004,CMP-PRG-013", "WithColorFunc then WithColors(2): colour func not cleared and takes precedence"},
		{"blend_then_one_colour", []progress.Option{progress.WithDefaultBlend(), progress.WithColors(lipgloss.Color("#5ad4e6")), progress.WithWidth(20)}, "CMP-PRG-004,CMP-PRG-016", "WithDefaultBlend then WithColors(1): solid"},
		{"blend_then_zero_colours", []progress.Option{progress.WithDefaultBlend(), progress.WithColors(), progress.WithWidth(20)}, "CMP-PRG-004,CMP-PRG-016", "WithDefaultBlend then WithColors(): solid default colour"},
	}
	for _, b := range blends {
		for _, p := range []float64{0.25, 0.5, 1} {
			m := progress.New(b.opts...)
			view(fmt.Sprintf("progress/%s_%s", b.name, pctName(p)), m.ViewAs(p), b.reqs, fmt.Sprintf("%s, ViewAs(%v)", b.desc, p))
		}
	}

	// Harmonica spring reference (CMP-PRG-009): positions/velocities per frame.
	type sstep struct {
		Frame int    `json:"frame"`
		Pos   string `json:"pos"`
		Vel   string `json:"vel"`
	}
	springs := []struct {
		name       string
		freq, damp float64
	}{{"default_f18_d1_critical", 18, 1}, {"under_f18_d0p3", 18, 0.3}, {"over_f18_d2", 18, 2}, {"under_f6_d0p1", 6, 0.1}}
	for _, s := range springs {
		sp := harmonica.NewSpring(harmonica.FPS(60), s.freq, s.damp)
		pos, vel := 0.0, 0.0
		var steps []sstep
		for i := 1; i <= 60; i++ {
			pos, vel = sp.Update(pos, vel, 1.0)
			steps = append(steps, sstep{i, g17(pos), g17(vel)})
		}
		putJSON("progress/spring_"+s.name, steps, "CMP-PRG-009",
			fmt.Sprintf("harmonica v0.2.0 NewSpring(FPS(60), %v, %v).Update from (0,0) toward 1.0: 60 frames, %%.17g", s.freq, s.damp))
	}

	// Real animation through Update/FrameMsg (each frame waits for the 1/60 s tick).
	type astep struct {
		Frame     int    `json:"frame"`
		View      string `json:"view"`
		Animating bool   `json:"is_animating"`
	}
	animate := func(name string, from, to float64) {
		m := progress.New(progress.WithWidth(50), progress.WithFillCharacters('#', '.'))
		if from > 0 {
			// jump the shown value: animate fully to `from` first.
			cmd := m.SetPercent(from)
			for i := 0; cmd != nil && i < 200; i++ {
				m, cmd = m.Update(cmd())
			}
		}
		cmd := m.SetPercent(to)
		steps := []astep{{0, m.View(), m.IsAnimating()}}
		for i := 1; cmd != nil && i <= 200; i++ {
			var msg tea.Msg = cmd()
			m, cmd = m.Update(msg)
			steps = append(steps, astep{i, m.View(), m.IsAnimating()})
		}
		putJSON("progress/animate_"+name, steps, "CMP-PRG-006,CMP-PRG-007,CMP-PRG-008,CMP-PRG-009,CMP-PRG-010",
			"SetPercent then FrameMsgs delivered through Update until no command: View() per frame (width 50, '#'/'.')")
	}
	animate("0_to_1", 0, 1)
	animate("1_to_0p25", 1, 0.25)

	// Stale frame and percent accessors.
	m = progress.New()
	cmd1 := m.SetPercent(0.5)
	_ = m.SetPercent(0.6) // supersedes cmd1
	before := m.View()
	m2, next := m.Update(cmd1())
	type stale struct {
		Percent     float64 `json:"percent_target"`
		ViewBefore  string  `json:"view_before"`
		ViewAfter   string  `json:"view_after_stale_frame"`
		ReturnedCmd bool    `json:"returned_cmd"`
		IncrFrom0p6 float64 `json:"incr_0p7_then_percent"`
		DecrToNeg   float64 `json:"decr_5_then_percent"`
	}
	m3 := m2
	m3.IncrPercent(0.7)
	incr := m3.Percent()
	m3.DecrPercent(5)
	putJSON("progress/stale_frame_and_clamp", stale{m.Percent(), ansiFree(before), ansiFree(m2.View()), next != nil, incr, m3.Percent()},
		"CMP-PRG-006,CMP-PRG-007,CMP-CORE-004", "a FrameMsg from a superseded SetPercent is ignored; IncrPercent/DecrPercent clamp the target")
}

func ansiFree(s string) string { return stripANSI(s) }

func pctName(p float64) string {
	s := strconv.FormatFloat(p, 'f', -1, 64)
	out := []rune{}
	for _, r := range s {
		switch r {
		case '.':
			out = append(out, 'p')
		case '-':
			out = append(out, 'm')
		default:
			out = append(out, r)
		}
	}
	return string(out)
}

func rgbFunc(total, current float64) color.Color {
	if current <= 0.3 {
		return lipgloss.Color("#FF0000")
	}
	if current <= 0.7 {
		return lipgloss.Color("#00FF00")
	}
	return lipgloss.Color("#0000FF")
}
