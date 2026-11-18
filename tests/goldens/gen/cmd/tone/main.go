// Command tone generates golden files for spec/07-tone.md (TONE-*) from
// charm.land/tone at the version pinned in go.mod.
//
// Usage: go run ./cmd/tone -out ../tone
package main

import (
	"bytes"
	"flag"
	"fmt"
	"image/color"
	"log"
	"strings"

	"charm.land/lipgloss/v2"
	"charm.land/tone"
	"github.com/charmbracelet/colorprofile"
)

type namedProfile struct {
	name string
	p    colorprofile.Profile
}

var profiles = []namedProfile{
	{"truecolor", colorprofile.TrueColor},
	{"ansi256", colorprofile.ANSI256},
	{"ansi", colorprofile.ANSI},
	{"ascii", colorprofile.ASCII},
	{"notty", colorprofile.NoTTY},
}

// downsample passes s through a colorprofile.Writer with a fixed profile.
func downsample(p colorprofile.Profile, s string) string {
	var buf bytes.Buffer
	w := &colorprofile.Writer{Forward: &buf, Profile: p}
	if _, err := w.Write([]byte(s)); err != nil {
		log.Fatal(err)
	}
	return buf.String()
}

// catch runs f and returns the panic message ("" if f did not panic).
func catch(f func()) (msg string) {
	defer func() {
		if r := recover(); r != nil {
			msg = fmt.Sprint(r)
		}
	}()
	f()
	return ""
}

func names(keys []tone.Key) []string {
	out := make([]string, len(keys))
	for i, k := range keys {
		out[i] = k.String()
	}
	return out
}

func values(keys []tone.Key) []int {
	out := make([]int, len(keys))
	for i, k := range keys {
		out[i] = int(k)
	}
	return out
}

func hexOf(c color.Color) string {
	if c == nil {
		return ""
	}
	r, g, b, _ := c.RGBA()
	return fmt.Sprintf("#%02X%02X%02X", r>>8, g>>8, b>>8)
}

func main() {
	out := flag.String("out", "../tone", "output directory (recreated from scratch)")
	flag.Parse()

	genPalette()
	genGroups()
	genPredicates()
	genInvalid()
	genAliases()
	genNameFromHex()
	genStyle()
	genBlend()
	genCLI()

	writeAll(*out)
}

func genPalette() {
	var tsv strings.Builder
	type row struct {
		Value int       `json:"value"`
		Name  string    `json:"name"`
		Hex   string    `json:"hex"`
		RGBA  [4]uint32 `json:"rgba16"`
	}
	var rows []row
	seenHex := map[string]string{}
	for _, k := range tone.Keys() {
		fmt.Fprintf(&tsv, "%d\t%s\t%s\n", k, k, k.Hex())
		r, g, b, a := k.RGBA()
		rows = append(rows, row{int(k), k.String(), k.Hex(), [4]uint32{r, g, b, a}})
		if prev, dup := seenHex[k.Hex()]; dup {
			log.Fatalf("duplicate hex %s: %s and %s (TONE-043)", k.Hex(), prev, k)
		}
		seenHex[k.Hex()] = k.String()
	}
	if len(rows) != 79 {
		log.Fatalf("expected 79 keys, got %d", len(rows))
	}
	addS("palette.tsv", "TONE-001,TONE-002,TONE-003,TONE-011,TONE-013,TONE-020",
		"value<TAB>name<TAB>hex for every key in Keys() order (spec 5 item 2)", tsv.String())
	addJSON("palette.json", "TONE-001,TONE-002,TONE-003,TONE-011,TONE-012,TONE-043",
		"per key: numeric value, name, Hex(), RGBA() 16-bit channels", rows)
}

func genGroups() {
	type group struct {
		Names  []string `json:"names"`
		Values []int    `json:"values"`
	}
	g := func(k []tone.Key) group { return group{names(k), values(k)} }
	addJSON("groups.json", "TONE-020,TONE-021,TONE-022,TONE-023,TONE-024,TONE-025",
		"exact sequences of Keys/Spectrum/Neutrals/Charples/Additions/Deletions", map[string]group{
			"keys":      g(tone.Keys()),
			"spectrum":  g(tone.Spectrum()),
			"neutrals":  g(tone.Neutrals()),
			"charples":  g(tone.Charples()),
			"additions": g(tone.Additions()),
			"deletions": g(tone.Deletions()),
		})
}

var predicateNames = []string{"IsSpectrum", "IsNeutral", "IsCharple", "IsAddition", "IsDeletion", "IsPrimary", "IsSecondary", "IsTertiary"}

func predicates(k tone.Key) []bool {
	return []bool{k.IsSpectrum(), k.IsNeutral(), k.IsCharple(), k.IsAddition(), k.IsDeletion(), k.IsPrimary(), k.IsSecondary(), k.IsTertiary()}
}

func genPredicates() {
	var b strings.Builder
	b.WriteString("value\tname\t" + strings.Join(predicateNames, "\t") + "\n")
	for _, k := range tone.Keys() {
		fmt.Fprintf(&b, "%d\t%s", k, k)
		for _, p := range predicates(k) {
			fmt.Fprintf(&b, "\t%t", p)
		}
		b.WriteString("\n")
	}
	addS("predicates.tsv", "TONE-030,TONE-031,TONE-032,TONE-033,TONE-034,TONE-035",
		"79 keys x 8 predicates matrix with header row (spec 5 item 4)", b.String())
}

func genInvalid() {
	type inv struct {
		Value      int             `json:"value"`
		String     string          `json:"string"`
		HexPanic   string          `json:"hex_panic"`
		RGBAPanic  string          `json:"rgba_panic"`
		Predicates map[string]bool `json:"predicates"`
	}
	var rows []inv
	for _, v := range []int{-1, 79, 80, 255, 1000} {
		k := tone.Key(v)
		pm := map[string]bool{}
		for i, p := range predicates(k) {
			pm[predicateNames[i]] = p
		}
		rows = append(rows, inv{
			Value:      v,
			String:     k.String(),
			HexPanic:   catch(func() { _ = k.Hex() }),
			RGBAPanic:  catch(func() { _, _, _, _ = k.RGBA() }),
			Predicates: pm,
		})
	}
	addJSON("invalid.json", "TONE-010,TONE-011,TONE-012,TONE-036",
		"out-of-range keys: String(), Go panic text of Hex()/RGBA(), all predicates", rows)
}

func genAliases() {
	addJSON("aliases.json", "TONE-005,TONE-045", "deprecated aliases Charcoal/Ash: value, String(), Hex(), NameFromHex(Hex())", []map[string]any{
		{"alias": "Charcoal", "value": int(tone.Charcoal), "equals": "Char", "string": tone.Charcoal.String(), "hex": tone.Charcoal.Hex(), "name_from_hex": tone.NameFromHex(tone.Charcoal.Hex())},
		{"alias": "Ash", "value": int(tone.Ash), "equals": "Sash", "string": tone.Ash.String(), "hex": tone.Ash.Hex(), "name_from_hex": tone.NameFromHex(tone.Ash.Hex())},
	})
}

func genNameFromHex() {
	type c struct {
		In  string `json:"input"`
		Out string `json:"output"`
	}
	var cases []c
	ins := []string{
		// upstream TestNameFromHex_CaseInsensitive
		"#6b50ff", "#6B50FF", "#6B50Ff", "#201f26", "#ecebf0",
		// upstream TestNameFromHex_NoMatch
		"#000000", "#FFFFFF", "", "not-a-hex", "#FFF",
		// extra edge cases
		"6B50FF", "#6B50FF ", " #6B50FF", "#6B50FF00", "##6B50F", "#6B50F", "#", "#6b50fF\n",
		"#dfb3c6", "#DFB3C6", "#fffaf1", "#\u00ff6B50F",
	}
	for _, s := range ins {
		cases = append(cases, c{s, tone.NameFromHex(s)})
	}
	// round trip, upper and lower case
	for _, k := range tone.Keys() {
		cases = append(cases, c{k.Hex(), tone.NameFromHex(k.Hex())})
		lo := strings.ToLower(k.Hex())
		cases = append(cases, c{lo, tone.NameFromHex(lo)})
	}
	addJSON("name_from_hex.json", "TONE-040,TONE-041,TONE-042,TONE-043,TONE-044,TONE-045",
		"NameFromHex(input) for upstream test inputs, edge cases, and every key's hex in upper/lower case", cases)
}

func genStyle() {
	// TONE-051: Key renders exactly like Color(hex).
	base := lipgloss.NewStyle().Foreground(tone.Charple).Background(tone.Sash).Render("x")
	ref := lipgloss.NewStyle().Foreground(lipgloss.Color(tone.Charple.Hex())).Background(lipgloss.Color(tone.Sash.Hex())).Render("x")
	if base != ref {
		log.Fatalf("TONE-051: key render %q != hex render %q", base, ref)
	}
	for _, np := range profiles {
		addS("style/fg_charple_bg_sash."+np.name+".golden", "TONE-050,TONE-051,TONE-052",
			"Style.Foreground(Charple).Background(Sash).Render(\"x\") through a "+np.name+" profile writer",
			downsample(np.p, base))
		addS("style/fg_charple."+np.name+".golden", "TONE-051,TONE-052",
			"Style.Foreground(Charple).Render(\"x\") through a "+np.name+" profile writer",
			downsample(np.p, lipgloss.NewStyle().Foreground(tone.Charple).Render("x")))

		// Every key as foreground and as background, one line each.
		var b strings.Builder
		for _, k := range tone.Keys() {
			fg := lipgloss.NewStyle().Foreground(k).Render(k.String())
			bg := lipgloss.NewStyle().Background(k).Render(k.Hex())
			if fg != lipgloss.NewStyle().Foreground(lipgloss.Color(k.Hex())).Render(k.String()) {
				log.Fatalf("TONE-051 mismatch for %s", k)
			}
			fmt.Fprintf(&b, "%d %s %s\n", k, fg, bg)
		}
		addS("style/all_keys."+np.name+".golden", "TONE-050,TONE-051,TONE-052",
			"each key rendered as foreground (name) and background (hex), one line per key, "+np.name+" profile",
			downsample(np.p, b.String()))
	}

	// Other colour slots (TONE-050): underline colour, border colours, margin background.
	s := lipgloss.NewStyle().
		Underline(true).UnderlineColor(tone.Julep).
		Border(lipgloss.RoundedBorder()).
		BorderForeground(tone.Charple).BorderBackground(tone.Pepper).
		Margin(1, 2).MarginBackground(tone.Sash).
		Padding(0, 1).
		Foreground(tone.Butter).Background(tone.Char)
	for _, np := range profiles[:3] {
		addS("style/all_slots."+np.name+".golden", "TONE-050,TONE-052",
			"key as fg, bg, underline colour, border fg/bg and margin background, "+np.name+" profile",
			downsample(np.p, s.Render("tone")))
	}
}

func genBlend() {
	type bl struct {
		Steps int      `json:"steps"`
		Stops []string `json:"stops"`
		Hex   []string `json:"hex"`
	}
	var rows []bl
	cases := []struct {
		n    int
		keys []tone.Key
	}{
		{4, []tone.Key{tone.Hazy, tone.Blush}},
		{1, []tone.Key{tone.Hazy, tone.Blush}},
		{2, []tone.Key{tone.Hazy, tone.Blush}},
		{10, []tone.Key{tone.Hazy, tone.Blush}},
		{10, []tone.Key{tone.Bok, tone.Zest}},
		{20, []tone.Key{tone.Uni, tone.Coral, tone.Tuna, tone.Violet, tone.Malibu, tone.Turtle}},
		{7, []tone.Key{tone.Charple}},
	}
	for _, c := range cases {
		stops := make([]color.Color, len(c.keys))
		for i, k := range c.keys {
			stops[i] = k
		}
		var hx []string
		for _, col := range lipgloss.Blend1D(c.n, stops...) {
			hx = append(hx, hexOf(col))
		}
		rows = append(rows, bl{c.n, names(c.keys), hx})
	}
	addJSON("blend/blend1d.json", "TONE-053", "lipgloss.Blend1D(steps, keys...) results as #RRGGBB (includes spec 5 item 7: 4 steps Hazy->Blush)", rows)

	var b strings.Builder
	for _, c := range cases {
		stops := make([]color.Color, len(c.keys))
		for i, k := range c.keys {
			stops[i] = k
		}
		for _, col := range lipgloss.Blend1D(c.n, stops...) {
			b.WriteString(lipgloss.NewStyle().Background(col).Render(" "))
		}
		b.WriteString("\n")
	}
	addS("blend/bars.truecolor.golden", "TONE-053", "blend1d.json cases rendered as background-coloured spaces, truecolor", b.String())
	addS("blend/bars.ansi256.golden", "TONE-052,TONE-053", "blend1d.json cases rendered as background-coloured spaces, ansi256", downsample(colorprofile.ANSI256, b.String()))
}

func genCLI() {
	addS("cli/css.golden", "TONE-060", "charmtone css stdout (renderCSS ported verbatim from cmd/charmtone/main.go)", renderCSS())
	addS("cli/scss.golden", "TONE-061", "charmtone scss stdout (renderSCSS ported verbatim)", renderSCSS())
	addS("cli/vim.golden", "TONE-061", "charmtone vim stdout (renderVim ported verbatim)", renderVim())
	for _, dark := range []bool{true, false} {
		bg := "light"
		if dark {
			bg = "dark"
		}
		g := renderGuide(dark)
		for _, np := range profiles {
			addS("cli/guide."+bg+"."+np.name+".golden", "TONE-062,TONE-053",
				"charmtone default command palette guide, HasDarkBackground="+fmt.Sprint(dark)+", "+np.name+
					" profile (guide.go ported; rendered with this module's lipgloss v2.1.1, the CLI module pins v2.0.6)",
				downsample(np.p, g))
		}
	}
}
