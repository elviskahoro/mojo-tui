package main

import (
	"fmt"
	"strings"

	"charm.land/lipgloss/v2"
	uv "github.com/charmbracelet/ultraviolet"
)

func box(s string, fg string) string {
	return ns().Border(lipgloss.RoundedBorder()).BorderForeground(lipgloss.Color(fg)).Padding(0, 1).Render(s)
}

func genCanvas() {
	// TestCanvasRender.
	c := lipgloss.NewCanvas(5, 3)
	for y := 0; y < c.Height(); y++ {
		for x := 0; x < c.Width(); x++ {
			c.CellAt(x, y).Content = "."
		}
	}
	for x := 1; x < 4; x++ {
		c.CellAt(x, 1).Content = "#"
	}
	addS("canvas/render_dots.golden", "STY-185,STY-186", "TestCanvasRender: 5x3 dots with a # rectangle", c.Render())

	c = lipgloss.NewCanvas(5, 2)
	for y := 0; y < c.Height(); y++ {
		for x := 0; x < c.Width(); x++ {
			if x < 3 {
				c.CellAt(x, y).Content = "A"
			} else {
				c.CellAt(x, y).Content = " "
			}
		}
	}
	addS("canvas/render_trailing_spaces.golden", "STY-186", "TestCanvasRenderWithTrailingSpaces", c.Render())

	c = lipgloss.NewCanvas(4, 2)
	addS("canvas/empty.golden", "STY-185,STY-186", "empty 4x2 canvas renders blank lines", c.Render())

	c = lipgloss.NewCanvas(12, 4)
	c.Compose(lipgloss.NewLayer(ns().Bold(true).Foreground(lipgloss.Color("#FF0000")).Render("red") + " " + ns().Background(lipgloss.Color("4")).Render("bg")))
	addS("canvas/compose_styled.golden", "STY-186,STY-187", "Compose styled string onto a 12x4 canvas (cell-buffer SGR serialization)", c.Render())

	c = lipgloss.NewCanvas(6, 2)
	c.Compose(lipgloss.NewLayer("你好世界!\nab"))
	addS("canvas/compose_wide_clip.golden", "STY-185,STY-187", "wide chars clipped by a 6-wide canvas", c.Render())

	c = lipgloss.NewCanvas(8, 3)
	c.Compose(lipgloss.NewLayer("aaaaaaaa\naaaaaaaa\naaaaaaaa"))
	c.Compose(lipgloss.NewLayer("BB\nBB").X(3).Y(1))
	addS("canvas/compose_later_on_top.golden", "STY-187", "later Compose draws on top (layer X/Y ignored by Canvas.Compose)", c.Render())

	c = lipgloss.NewCanvas(3, 2)
	c.CellAt(0, 0).Content = "x"
	c.Resize(5, 3)
	c.CellAt(4, 2).Content = "y"
	addS("canvas/resize.golden", "STY-185", "Resize 3x2 -> 5x3 keeps content", c.Render())
	c.Clear()
	addS("canvas/clear.golden", "STY-185", "Clear after resize", c.Render())

	c = lipgloss.NewCanvas(4, 1)
	c.SetCell(0, 0, &uv.Cell{Content: "語", Width: 2})
	c.SetCell(2, 0, &uv.Cell{Content: "z", Width: 1})
	addS("canvas/set_cell_wide.golden", "STY-185", "SetCell with a wide cell", c.Render())

	// Compositor scenes.
	sceneRender := func(name, reqs, desc, render string, comp *lipgloss.Compositor) *lipgloss.Compositor {
		addS("layer/"+name+".golden", reqs, desc, render)
		return comp
	}
	scene := func(name, reqs, desc string, layers ...*lipgloss.Layer) *lipgloss.Compositor {
		comp := lipgloss.NewCompositor(layers...)
		return sceneRender(name, reqs, desc, comp.Render(), comp)
	}
	scene("single", "STY-191,STY-194", "one layer", lipgloss.NewLayer(box("hi", "#FF0000")))
	scene("overlap_z", "STY-191,STY-192,STY-194", "two overlapping boxes, second has higher z",
		lipgloss.NewLayer(box("back\nlayer", "#FF0000")).ID("a"),
		lipgloss.NewLayer(box("front", "#0000FF")).X(4).Y(2).Z(1).ID("b"))
	scene("overlap_z_reversed", "STY-191,STY-192", "same boxes, first has higher z",
		lipgloss.NewLayer(box("back\nlayer", "#FF0000")).Z(1),
		lipgloss.NewLayer(box("front", "#0000FF")).X(4).Y(2))
	scene("children_offsets", "STY-188,STY-191", "nested children: offsets summed, z not summed",
		lipgloss.NewLayer(box("parent", "1")).X(2).Y(1).Z(5).AddLayers(
			lipgloss.NewLayer("child").X(3).Y(3).Z(0),
			lipgloss.NewLayer("grandparent-of").X(1).Y(5).AddLayers(lipgloss.NewLayer("GC").X(4).Y(1).Z(9)),
		))
	scene("negative_offset", "STY-195", "layer at negative offset (canvas origin 0,0 clips)",
		lipgloss.NewLayer("ABCDE\nFGHIJ\nKLMNO"),
		lipgloss.NewLayer("xx\nyy").X(-1).Y(-1).Z(1))
	scene("only_negative", "STY-195", "only layer at negative offset",
		lipgloss.NewLayer("abc\ndef").X(-2).Y(-1))
	scene("wide_overlap", "STY-192", "narrow layer covering half of a wide char",
		lipgloss.NewLayer("你好世界\n你好世界"),
		lipgloss.NewLayer("|").X(1).Z(1),
		lipgloss.NewLayer("|").X(4).Y(1).Z(1))
	scene("styled_overlap", "STY-192", "styled layer over styled layer",
		lipgloss.NewLayer(ns().Background(lipgloss.Color("#222222")).Width(10).Height(3).Render("")),
		lipgloss.NewLayer(ns().Foreground(lipgloss.Color("#fce566")).Bold(true).Render("hey")).X(2).Y(1).Z(1))
	scene("transparent_spaces", "STY-192", "spaces in upper layer overwrite lower cells",
		lipgloss.NewLayer("#########\n#########"),
		lipgloss.NewLayer("a   b").X(2).Z(1))

	scene("positive_offset_only", "STY-191,STY-194", "only layer at X(3).Y(2): canvas is bounds-sized but layers draw at absolute coords so content is lost",
		lipgloss.NewLayer("abc\ndef").X(3).Y(2))

	// Stability of equal-z ordering with many layers.
	var many []*lipgloss.Layer
	for i := 0; i < 30; i++ {
		many = append(many, lipgloss.NewLayer(fmt.Sprintf("%c", 'A'+rune(i%26))).ID(fmt.Sprintf("L%02d", i)))
	}
	compMany := scene("equal_z_many", "STY-191,STY-193", "30 layers at (0,0) with equal z; stable sort shows the last added (D)", many...)
	hitMany := compMany.Hit(0, 0)
	var mixed []*lipgloss.Layer
	for i := 0; i < 40; i++ {
		mixed = append(mixed, lipgloss.NewLayer(fmt.Sprintf("%c", 'A'+rune(i%26))).ID(fmt.Sprintf("M%02d", i)).Z(i%3))
	}
	// D6 deviation (decided in tui W2.8): upstream's slices.SortFunc is unstable
	// and shows R (M17); STY-191 MUSTs a stable sort, so the golden holds the
	// stable expectation: the last layer with the highest z. Computed here, not
	// taken from upstream's output.
	stableID, stableRender := "", ""
	for i := range mixed {
		if i%3 == 2 {
			stableID = fmt.Sprintf("M%02d", i)
			stableRender = fmt.Sprintf("%c", 'A'+rune(i%26))
		}
	}
	sceneRender("mixed_z_many", "STY-191,STY-193",
		"40 layers at (0,0) with z=i%3. DEVIATION (D6, decided in tui W2.8): upstream slices.SortFunc is unstable and showed R (M17); STY-191 MUSTs a stable sort, so the port draws M (M38, the last z=2 layer in flatten order) and this golden holds the fixed expectation",
		stableRender, lipgloss.NewCompositor(mixed...))

	// Hit testing + layer queries.
	root := lipgloss.NewLayer("root").ID("root")
	a := lipgloss.NewLayer("AAAA\nAAAA").X(1).Y(1).Z(1).ID("a")
	b := lipgloss.NewLayer("BB\nBB").X(2).Y(2).Z(2).ID("b")
	anon := lipgloss.NewLayer("????").X(0).Y(0).Z(10)
	child := lipgloss.NewLayer("c").X(1).Y(1).Z(0).ID("child")
	b.AddLayers(child)
	root.AddLayers(a, b)
	comp := lipgloss.NewCompositor(root, anon)
	addS("layer/hit_scene.golden", "STY-192,STY-194", "scene used by layer/hit.json", comp.Render())

	type hitOut struct {
		X, Y   int
		ID     string
		Empty  bool
		Bounds [4]int
	}
	var hits []hitOut
	for y := -1; y < 6; y++ {
		for x := -1; x < 7; x++ {
			h := comp.Hit(x, y)
			r := h.Bounds()
			hits = append(hits, hitOut{x, y, h.ID(), h.Empty(), [4]int{r.Min.X, r.Min.Y, r.Max.X, r.Max.Y}})
		}
	}
	bd := comp.Bounds()
	type layerInfo struct {
		ID            string
		Width, Height int
		X, Y, Z       int
		MaxZ          int
	}
	li := func(l *lipgloss.Layer) layerInfo {
		return layerInfo{l.GetID(), l.Width(), l.Height(), l.GetX(), l.GetY(), l.GetZ(), l.MaxZ()}
	}
	getID := func(l *lipgloss.Layer) string {
		if l == nil {
			return "<nil>"
		}
		return l.GetID()
	}
	nilPanic := func() (msg string) {
		defer func() {
			if r := recover(); r != nil {
				msg = fmt.Sprint(r)
			}
		}()
		lipgloss.NewLayer("x").AddLayers(lipgloss.NewLayer("y"), nil)
		return ""
	}()
	addJSON("layer/hit.json", "STY-188,STY-189,STY-190,STY-191,STY-193", "Compositor.Hit over a grid, bounds, layer sizes, GetLayer, MaxZ, nil-child panic. DEVIATION (D6, decided in tui W2.8): mixed_z_many_hit_0_0 is the fixed stable-sort expectation M38 (upstream's unstable sort hit M17); every other field is upstream behaviour", map[string]any{
		"bounds":                          []int{bd.Min.X, bd.Min.Y, bd.Max.X, bd.Max.Y},
		"hits":                            hits,
		"layers":                          []layerInfo{li(root), li(a), li(b), li(child), li(anon)},
		"root_get_layer_child":            getID(root.GetLayer("child")),
		"root_get_layer_empty":            getID(root.GetLayer("")),
		"root_get_layer_none":             getID(root.GetLayer("nope")),
		"comp_get_layer_b":                getID(comp.GetLayer("b")),
		"comp_get_layer_empty":            getID(comp.GetLayer("")),
		"add_nil_layer_panic":             nilPanic,
		"equal_z_many_hit_0_0":            hitMany.ID(),
		"equal_z_many_render":             compMany.Render(),
		"mixed_z_many_hit_0_0":            stableID,
		"mixed_z_many_stable_expectation": stableID,
	})

	// Refresh after mutation.
	l1 := lipgloss.NewLayer("one").ID("one")
	l2 := lipgloss.NewLayer("two").ID("two").Y(1)
	comp = lipgloss.NewCompositor(l1, l2)
	before := comp.Render()
	l2.X(5).Z(-1)
	notRefreshed := comp.Render()
	comp.Refresh()
	after := comp.Render()
	addS("layer/refresh.golden", "STY-194", "render before mutation / after mutation without Refresh / after Refresh, separated by ---", strings.Join([]string{before, notRefreshed, after}, "\n---\n"))
}
