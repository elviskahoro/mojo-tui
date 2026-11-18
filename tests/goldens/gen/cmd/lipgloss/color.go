package main

import (
	"fmt"
	"image/color"
	_ "unsafe" // for go:linkname

	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/colorprofile"
	"github.com/charmbracelet/x/ansi"
	"github.com/lucasb-eyer/go-colorful"
)

//go:linkname isDarkColor charm.land/lipgloss/v2.isDarkColor
func isDarkColor(c color.Color) bool

// colorJSON is the structured form of a color.Color in goldens.
type colorJSON struct {
	Type   string    `json:"type"`
	Index  *int      `json:"index,omitempty"`
	Fields *[4]uint8 `json:"fields,omitempty"` // raw R,G,B,A struct fields for RGBA/RGBColor types
	Hex    string    `json:"hex"`              // #rrggbb from RGBA()>>8
	RGBA16 [4]uint32 `json:"rgba16"`           // Go color.Color RGBA() result
}

func cj(c color.Color) *colorJSON {
	if c == nil {
		return nil
	}
	r, g, b, a := c.RGBA()
	out := &colorJSON{
		Hex:    fmt.Sprintf("#%02x%02x%02x", r>>8, g>>8, b>>8),
		RGBA16: [4]uint32{r, g, b, a},
	}
	switch v := c.(type) {
	case lipgloss.NoColor:
		out.Type = "NoColor"
	case ansi.BasicColor:
		out.Type = "BasicColor"
		i := int(v)
		out.Index = &i
	case ansi.IndexedColor:
		out.Type = "IndexedColor"
		i := int(v)
		out.Index = &i
	case lipgloss.RGBColor:
		out.Type = "RGBColor"
		out.Fields = &[4]uint8{v.R, v.G, v.B, 255}
	case color.RGBA:
		out.Type = "RGBA"
		out.Fields = &[4]uint8{v.R, v.G, v.B, v.A}
	case color.NRGBA:
		out.Type = "NRGBA"
		out.Fields = &[4]uint8{v.R, v.G, v.B, v.A}
	case colorful.Color:
		out.Type = "colorful.Color"
	default:
		out.Type = fmt.Sprintf("%T", c)
	}
	return out
}

func cjs(cs []color.Color) []*colorJSON {
	out := make([]*colorJSON, len(cs))
	for i, c := range cs {
		out[i] = cj(c)
	}
	return out
}

func hexes(cs []color.Color) []string {
	if cs == nil {
		return nil
	}
	out := make([]string, len(cs))
	for i, c := range cs {
		if c == nil {
			out[i] = "nil"
			continue
		}
		r, g, b, _ := c.RGBA()
		out[i] = fmt.Sprintf("#%02X%02X%02X", r>>8, g>>8, b>>8)
	}
	return out
}

func hx(s string) color.Color { return lipgloss.Color(s) }

var profiles = []struct {
	name string
	p    colorprofile.Profile
}{
	{"truecolor", colorprofile.TrueColor},
	{"ansi256", colorprofile.ANSI256},
	{"ansi", colorprofile.ANSI},
	{"ascii", colorprofile.ASCII},
	{"notty", colorprofile.NoTTY},
}

func genColor() {
	// Parsing.
	inputs := []string{
		"#FF0000", "#ff0000", "#00FF00", "#0000ff", "#123456", "#abcdef", "#ABCDEF",
		"#F00", "#f00", "#0F0", "#00f", "#fa0", "#FFF", "#000", "#808080",
		"", "#", "#F0", "#FF000", "#FF00000", "#FF000000", "#FG0000", "#fg0000", "#FG0", "#GGG",
		"FF0000", "red", "invalid color", " 1", "1 ", "1.5", "+5", "0x10", "1e3",
		"0", "1", "7", "8", "9", "15", "16", "21", "100", "231", "232", "234", "255",
		"256", "257", "65535", "16711680", "65280", "255255", "16777215", "16777216", "4294967295",
		"-1", "-9", "-15", "-16", "-21", "-255", "-256", "-16711680",
	}
	type parseCase struct {
		Input string     `json:"input"`
		Color *colorJSON `json:"color"`
	}
	var pcs []parseCase
	for _, in := range inputs {
		pcs = append(pcs, parseCase{in, cj(lipgloss.Color(in))})
	}
	addJSON("color/parse.json", "STY-001,STY-002,STY-003,STY-004,STY-005,STY-006,STY-007", "lipgloss.Color(s) for hex, numeric, negative and invalid inputs", pcs)

	type named struct {
		Name  string     `json:"name"`
		Color *colorJSON `json:"color"`
	}
	consts := []named{
		{"Black", cj(lipgloss.Black)}, {"Red", cj(lipgloss.Red)}, {"Green", cj(lipgloss.Green)},
		{"Yellow", cj(lipgloss.Yellow)}, {"Blue", cj(lipgloss.Blue)}, {"Magenta", cj(lipgloss.Magenta)},
		{"Cyan", cj(lipgloss.Cyan)}, {"White", cj(lipgloss.White)}, {"BrightBlack", cj(lipgloss.BrightBlack)},
		{"BrightRed", cj(lipgloss.BrightRed)}, {"BrightGreen", cj(lipgloss.BrightGreen)},
		{"BrightYellow", cj(lipgloss.BrightYellow)}, {"BrightBlue", cj(lipgloss.BrightBlue)},
		{"BrightMagenta", cj(lipgloss.BrightMagenta)}, {"BrightCyan", cj(lipgloss.BrightCyan)},
		{"BrightWhite", cj(lipgloss.BrightWhite)}, {"NoColor", cj(lipgloss.NoColor{})},
	}
	addJSON("color/constants.json", "STY-007,STY-009", "basic color constants and NoColor RGBA", consts)

	// Full 256 palette as seen through RGBA().
	var pal []named
	for i := 0; i < 256; i++ {
		pal = append(pal, named{fmt.Sprint(i), cj(lipgloss.Color(fmt.Sprint(i)))})
	}
	addJSON("color/palette256.json", "STY-004,STY-005", "RGBA of Color(\"0\")..Color(\"255\") (basic 0-15 and xterm 256 palette)", pal)

	var rgbs []named
	for _, v := range [][3]uint8{{0, 0, 0}, {255, 255, 255}, {1, 2, 3}, {128, 64, 32}, {255, 0, 0}, {0x12, 0x34, 0x56}} {
		rgbs = append(rgbs, named{fmt.Sprintf("RGBColor{%d,%d,%d}", v[0], v[1], v[2]), cj(lipgloss.RGBColor{R: v[0], G: v[1], B: v[2]})})
	}
	addJSON("color/rgbcolor.json", "STY-008", "RGBColor RGBA() values (8-bit -> c*0x101)", rgbs)

	// Utilities.
	type utilCase struct {
		Input  *colorJSON `json:"input"`
		Param  float64    `json:"param"`
		Result *colorJSON `json:"result"`
	}
	utilInputs := []color.Color{
		nil, hx("#FF0000"), hx("#00FF00"), hx("#0000FF"), hx("#FFFFFF"), hx("#000000"), hx("#808080"),
		hx("#800000"), hx("#000080"), hx("#FF8000"), hx("#8000FF"), hx("#123456"), hx("9"), hx("21"),
		lipgloss.NoColor{}, lipgloss.RGBColor{R: 10, G: 200, B: 30}, color.RGBA{R: 255, G: 0, B: 0, A: 0},
		color.RGBA{R: 128, G: 0, B: 0, A: 128},
	}
	params := []float64{-0.5, 0, 0.25, 0.5, 0.75, 1, 1.5}
	var alpha, darken, lighten, comp []utilCase
	for _, c := range utilInputs {
		for _, p := range params {
			alpha = append(alpha, utilCase{cj(c), p, cj(lipgloss.Alpha(c, p))})
			darken = append(darken, utilCase{cj(c), p, cj(lipgloss.Darken(c, p))})
			lighten = append(lighten, utilCase{cj(c), p, cj(lipgloss.Lighten(c, p))})
		}
		comp = append(comp, utilCase{cj(c), 0, cj(lipgloss.Complementary(c))})
	}
	addJSON("color/alpha.json", "STY-018", "Alpha(c, a) for clamped/truncated alpha values; result is color.RGBA with raw fields", alpha)
	addJSON("color/darken.json", "STY-020", "Darken(c, p)", darken)
	addJSON("color/lighten.json", "STY-021", "Lighten(c, p)", lighten)
	addJSON("color/complementary.json", "STY-019", "Complementary(c) (HSV hue +180, colorful.Color result)", comp)

	type darkCase struct {
		Input string `json:"input"`
		Dark  bool   `json:"dark"`
	}
	var dk []darkCase
	for _, s := range []string{"#000000", "#FFFFFF", "#0000FF", "#00FF00", "#FF0000", "#808080", "#767676", "#777777",
		"#002B36", "#FDF6E3", "#282A36", "#222222", "#f7f1ff", "0", "15", "21", "234", "255"} {
		dk = append(dk, darkCase{s, isDarkColor(hx(s))})
	}
	addJSON("color/is_dark.json", "STY-017,STY-041", "isDarkColor (CIELAB L < 0.5) for pinned colors", dk)

	type ldCase struct {
		IsDark bool       `json:"is_dark"`
		Result *colorJSON `json:"result"`
	}
	addJSON("color/light_dark.json", "STY-015", "LightDark(isDark)(light=#FFFFFF, dark=#000000)", []ldCase{
		{false, cj(lipgloss.LightDark(false)(hx("#FFFFFF"), hx("#000000")))},
		{true, cj(lipgloss.LightDark(true)(hx("#FFFFFF"), hx("#000000")))},
	})
	type compCase struct {
		Profile string     `json:"profile"`
		Result  *colorJSON `json:"result"`
	}
	var cc []compCase
	for _, p := range append(profiles, struct {
		name string
		p    colorprofile.Profile
	}{"unknown", colorprofile.Unknown}) {
		cc = append(cc, compCase{p.name, cj(lipgloss.Complete(p.p)(hx("1"), hx("124"), hx("#FF0000")))})
	}
	addJSON("color/complete.json", "STY-016", "Complete(profile)(ansi=1, ansi256=124, truecolor=#FF0000)", cc)

	// Blending.
	type b1 struct {
		Steps  int      `json:"steps"`
		Stops  []string `json:"stops"`
		Result []string `json:"result"`
	}
	stopSets := [][]string{
		{"#FF0000", "#0000FF"},
		{"#FF0000", "#00FF00", "#0000FF"},
		{"#000000", "#FFFFFF"},
		{"#FF0000", "nil", "#0000FF"},
		{"nil", "nil"},
		{"#FFAA00"},
		{"nil", "#00FF00"},
		{"#fc618d", "#fd9353", "#fce566", "#7bd88f", "#5ad4e6", "#948ae3"},
		{"9", "21"},
		{"#FF000000", "#0000FF"},
	}
	mk := func(ss []string) []color.Color {
		var out []color.Color
		for _, s := range ss {
			switch s {
			case "nil":
				out = append(out, nil)
			case "#FF000000": // transparent red
				out = append(out, color.RGBA{R: 255, A: 0})
			default:
				out = append(out, hx(s))
			}
		}
		return out
	}
	var bs []b1
	for _, ss := range stopSets {
		for _, steps := range []int{-1, 0, 1, 2, 3, 4, 5, 7, 10, 16} {
			bs = append(bs, b1{steps, ss, hexes(lipgloss.Blend1D(steps, mk(ss)...))})
		}
	}
	addJSON("blend/blend1d.json", "STY-025,STY-026,STY-027,STY-028", "Blend1D(steps, stops...) as #RRGGBB lists (nil = absent)", bs)

	type b2 struct {
		Width  int      `json:"width"`
		Height int      `json:"height"`
		Angle  float64  `json:"angle"`
		Stops  []string `json:"stops"`
		Result []string `json:"result"`
	}
	var b2s []b2
	for _, ss := range [][]string{{"#FF0000", "#0000FF"}, {"#FF0000", "#00FF00", "#0000FF"}, {"#FF0000", "nil", "#0000FF"}, {"nil", "nil"}, {}, {"#FFAA00"}} {
		for _, sz := range [][2]int{{2, 2}, {4, 3}, {8, 1}, {1, 5}, {0, 0}, {-1, 3}} {
			for _, ang := range []float64{0, 45, 90, 180, 270, -90, 405} {
				b2s = append(b2s, b2{sz[0], sz[1], ang, ss, hexes(lipgloss.Blend2D(sz[0], sz[1], ang, mk(ss)...))})
			}
		}
	}
	addJSON("blend/blend2d.json", "STY-029,STY-030", "Blend2D(w, h, angle, stops...) row-major #RRGGBB lists (null = nil result)", b2s)
}
