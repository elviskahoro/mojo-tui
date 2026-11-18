package main

import (
	"fmt"
	"strings"

	"charm.land/lipgloss/v2"
	"charm.land/lipgloss/v2/list"
	"charm.land/lipgloss/v2/table"
	"charm.land/lipgloss/v2/tree"
)

var (
	langHeaders = []string{"LANGUAGE", "FORMAL", "INFORMAL"}
	langRows    = [][]string{
		{"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
		{"French", "Bonjour", "Salut"},
		{"Japanese", "こんにちは", "やあ"},
		{"Russian", "Zdravstvuyte", "Privet"},
		{"Spanish", "Hola", "¿Qué tal?"},
		{"Emoji", "👋 👩‍💻", "✌️"},
	}
)

func langTable() *table.Table {
	return table.New().Headers(langHeaders...).Rows(langRows...)
}

// customData is a non-StringData table.Data implementation.
type customData struct{ rows [][]string }

func (d customData) At(r, c int) string {
	if r >= len(d.rows) || c >= len(d.rows[r]) {
		return ""
	}
	return d.rows[r][c]
}
func (d customData) Rows() int    { return len(d.rows) }
func (d customData) Columns() int { return 2 }

func genTable() {
	t := func(name, reqs, desc string, tb *table.Table) {
		addS("table/"+name+".golden", reqs, desc, tb.String())
	}
	pad := ns().Padding(0, 1)
	t("lang_default", "STY-TBL-001,STY-TBL-006,STY-176", "default table with wide chars and emoji", langTable())
	t("lang_padded", "STY-TBL-007,STY-TBL-011", "StyleFunc Padding(0,1)", langTable().StyleFunc(func(r, c int) lipgloss.Style { return pad }))
	t("empty", "STY-TBL-002", "no headers no rows", table.New())
	t("headers_only", "STY-TBL-003", "headers, no rows", table.New().Headers("A", "B"))
	t("headers_padded", "STY-TBL-003", "rows wider than headers: headers padded with \"\"", table.New().Headers("A").Row("1", "2", "3"))
	t("rows_only", "STY-TBL-001", "no headers", table.New().Row("a", "b").Row("ccc", "d"))
	t("ragged_rows", "STY-TBL-020", "ragged rows: missing cells empty", table.New().Headers("X", "Y", "Z").Row("1").Row("1", "2", "3", "4"))
	for _, p := range presets {
		t("border/"+p.name, "STY-TBL-006", "table with "+p.name+" border, row separators on", langTable().Border(p.b).BorderRow(true))
	}
	t("border/none_inner", "STY-TBL-006", "outer borders off, column+header on", langTable().BorderTop(false).BorderBottom(false).BorderLeft(false).BorderRight(false))
	t("border/no_column_no_header", "STY-TBL-006", "column and header separators off", langTable().BorderColumn(false).BorderHeader(false))
	t("border/style_colored", "STY-TBL-005,STY-TBL-006", "BorderStyle fg color", langTable().BorderStyle(ns().Foreground(lipgloss.Color("#5ad4e6"))))
	t("base_then_border", "STY-TBL-005", "BaseStyle(bg) then BorderStyle(fg): border inherits bg", langTable().BaseStyle(ns().Background(lipgloss.Color("#222222"))).BorderStyle(ns().Foreground(lipgloss.Color("#fc618d"))))
	t("border_then_base", "STY-TBL-005", "BorderStyle(fg) then BaseStyle(bg): call order matters", langTable().BorderStyle(ns().Foreground(lipgloss.Color("#fc618d"))).BaseStyle(ns().Background(lipgloss.Color("#222222"))))
	t("stylefunc_colors", "STY-TBL-004", "StyleFunc: header bold purple, zebra rows, column alignment", langTable().StyleFunc(func(r, c int) lipgloss.Style {
		s := ns().Padding(0, 1)
		switch {
		case r == table.HeaderRow:
			return s.Bold(true).Foreground(lipgloss.Color("#948ae3"))
		case r%2 == 0:
			s = s.Foreground(lipgloss.Color("#f7f1ff"))
		default:
			s = s.Foreground(lipgloss.Color("#8b888f"))
		}
		if c == 1 {
			s = s.Align(lipgloss.Right)
		}
		return s
	}))
	t("stylefunc_margins", "STY-TBL-007,STY-TBL-011", "cell margins and vertical padding", langTable().StyleFunc(func(r, c int) lipgloss.Style { return ns().Margin(0, 1).Padding(1, 0) }))
	t("stylefunc_fixed_width", "STY-TBL-011,STY-TBL-013", "column 0 fixed width 14 within table width 50", langTable().Width(50).StyleFunc(func(r, c int) lipgloss.Style {
		if c == 0 {
			return ns().Width(14)
		}
		return ns()
	}))
	for _, w := range []int{1, 5, 10, 20, 30, 40, 60, 80} {
		t(fmt.Sprintf("width/%d", w), "STY-TBL-012,STY-TBL-013,STY-TBL-014,STY-TBL-015", fmt.Sprintf("table Width(%d)", w), langTable().Width(w).StyleFunc(func(r, c int) lipgloss.Style { return pad }))
		t(fmt.Sprintf("width_nowrap/%d", w), "STY-TBL-008,STY-TBL-014", fmt.Sprintf("table Width(%d) Wrap(false)", w), langTable().Width(w).Wrap(false).StyleFunc(func(r, c int) lipgloss.Style { return pad }))
	}
	t("fit_content_wide", "STY-TBL-012", "FitContent with Width(200)", langTable().Width(200).FitContent())
	t("fit_content_narrow", "STY-TBL-012", "FitContent with Width(30)", langTable().Width(30).FitContent())
	long := [][]string{
		{"1", "A fairly long description that will need to wrap inside its column", "ok"},
		{"2", "short", "a\nmulti\nline"},
		{"3", "carriage\r\nreturn", "x"},
	}
	t("wrap/long", "STY-TBL-015,STY-TBL-022", "wrapping long cells, multiline and \\r\\n at width 40", table.New().Headers("ID", "DESCRIPTION", "STATUS").Rows(long...).Width(40))
	t("wrap/long_nowrap", "STY-TBL-008", "same with Wrap(false)", table.New().Headers("ID", "DESCRIPTION", "STATUS").Rows(long...).Width(40).Wrap(false))
	t("wrap/header_truncated", "STY-TBL-008", "long header truncated with ellipsis", table.New().Headers("AN EXTREMELY LONG HEADER", "B").Row("x", "y").Width(14))
	t("wrap/row_separators", "STY-TBL-006,STY-TBL-015", "multi-line rows with row separators", table.New().Headers("ID", "DESCRIPTION", "STATUS").Rows(long...).Width(40).BorderRow(true))

	// Height / YOffset / overflow.
	var many [][]string
	for i := 0; i < 20; i++ {
		many = append(many, []string{fmt.Sprint(i), strings.Repeat("x", i%7+1)})
	}
	type vis struct {
		Height, YOffset, BorderRow   int
		First, Last, Visible, Offset int
	}
	var vj []vis
	for _, h := range []int{-1, 0, 3, 5, 8, 12, 30} { // -1: Height never called
		for _, off := range []int{-2, 0, 5, 18, 25} {
			for _, br := range []bool{false, true} {
				tb := table.New().Headers("N", "VAL").Rows(many...).YOffset(off).BorderRow(br)
				hName, hDesc := fmt.Sprintf("h%d", h), fmt.Sprintf("Height(%d)", h)
				if h >= 0 {
					tb = tb.Height(h)
				} else {
					hName, hDesc = "hunset", "Height unset"
				}
				s := tb.String()
				name := fmt.Sprintf("height/%s_off%d_row%d", hName, off, b01(br))
				addS("table/"+name+".golden", "STY-TBL-009,STY-TBL-016,STY-TBL-017,STY-TBL-018", fmt.Sprintf("%s YOffset(%d) BorderRow(%v) over 20 rows", hDesc, off, br), s)
				vj = append(vj, vis{h, off, b01(br), tb.FirstVisibleRowIndex(), tb.LastVisibleRowIndex(), tb.VisibleRows(), tb.GetYOffset()})
			}
		}
	}
	addJSON("table/height/visible_rows.json", "STY-TBL-016,STY-TBL-018", "FirstVisibleRowIndex/LastVisibleRowIndex/VisibleRows/GetYOffset after each height/* render (Height -1 = never called)", vj)

	// Data implementations.
	cd := customData{rows: [][]string{{"a", "b"}, {"c", "d"}}}
	t("data/custom_row_noop", "STY-TBL-019", "Row/Rows on non-StringData are no-ops", table.New().Data(cd).Row("ignored", "row").Rows([]string{"also", "ignored"}))
	t("data/clear_rows", "STY-TBL-019", "ClearRows then Row", langTable().ClearRows().Row("only", "row", "left"))
	sd := table.NewStringData(langRows...)
	f := table.NewFilter(sd).Filter(func(r int) bool { return r%2 == 1 })
	t("data/filter_odd", "STY-TBL-021", "Filter keeping odd rows", table.New().Headers(langHeaders...).Data(f))
	type at struct {
		Row, Col int
		Value    string
	}
	var ats []at
	for r := -1; r < 3; r++ {
		for c := -1; c < 4; c++ {
			ats = append(ats, at{r, c, safeAt(table.NewStringData([]string{"a", "b"}, []string{"c", "d", "e"}), r, c)})
		}
	}
	addJSON("table/data/string_data_at.json", "STY-TBL-020", "StringData.At in and out of range (\"<panic>\" if it panics); Columns=3", map[string]any{
		"at":      ats,
		"columns": table.NewStringData([]string{"a", "b"}, []string{"c", "d", "e"}).Columns(),
		"rows":    table.NewStringData([]string{"a", "b"}, []string{"c", "d", "e"}).Rows(),
	})
	t("ansi_cells", "STY-TBL-023", "pre-styled cells keep width", table.New().Headers("A", "B").Row(ns().Foreground(lipgloss.Color("1")).Render("red"), ns().Bold(true).Underline(true).Render("bold underlined words")).Width(20))
	t("max_width_border", "STY-TBL-009", "table rendered then cut by Width", langTable().Width(25).Wrap(false))
}

func safeAt(d table.Data, r, c int) (s string) {
	defer func() {
		if recover() != nil {
			s = "<panic>"
		}
	}()
	return d.At(r, c)
}

func genList() {
	type enumOut struct {
		Index                                           int
		Alphabet, Arabic, Roman, Bullet, Asterisk, Dash string
	}
	var eo []enumOut
	for _, i := range []int{0, 1, 2, 3, 8, 9, 25, 26, 27, 51, 52, 99, 701, 702, 999, 1000, 3999, 18277, 18278} {
		eo = append(eo, enumOut{i, list.Alphabet(nil, i), list.Arabic(nil, i), list.Roman(nil, i), list.Bullet(nil, i), list.Asterisk(nil, i), list.Dash(nil, i)})
	}
	addJSON("list/enumerators.json", "STY-LST-003", "built-in enumerator strings for selected indices", eo)

	l := func(name, reqs, desc string, li *list.List) { addS("list/"+name+".golden", reqs, desc, li.String()) }
	items := []any{"Foo", "Bar", "Baz"}
	enums := []struct {
		name string
		e    list.Enumerator
	}{{"alphabet", list.Alphabet}, {"arabic", list.Arabic}, {"roman", list.Roman}, {"bullet", list.Bullet}, {"asterisk", list.Asterisk}, {"dash", list.Dash}}
	for _, e := range enums {
		l("enum/"+e.name, "STY-LST-001,STY-LST-003", e.name+" enumerator", list.New(items...).Enumerator(e.e))
		var many []any
		for i := 0; i < 30; i++ {
			many = append(many, fmt.Sprintf("item %d", i))
		}
		l("align/"+e.name+"_30", "STY-LST-004", e.name+" enumerator right-aligned over 30 items", list.New(many...).Enumerator(e.e))
	}
	l("nested", "STY-LST-002,STY-TREE-012", "nested lists with different enumerators", list.New("A", list.New("B1", "B2", list.New("C1").Enumerator(list.Dash)).Enumerator(list.Roman), "D").Enumerator(list.Arabic))
	l("styled", "STY-LST-005", "enumerator/item styles with colors", list.New(items...).Enumerator(list.Arabic).EnumeratorStyle(ns().Foreground(lipgloss.Color("#948ae3")).MarginRight(1)).ItemStyle(ns().Foreground(lipgloss.Color("#f7f1ff"))))
	l("style_func", "STY-LST-005", "ItemStyleFunc highlights index 1", list.New(items...).ItemStyleFunc(func(_ list.Items, i int) lipgloss.Style {
		if i == 1 {
			return ns().Bold(true).Foreground(lipgloss.Color("#fce566"))
		}
		return ns()
	}))
	l("multiline", "STY-TREE-010", "multiline items", list.New("one\nline two", "three", "four\nfive\nsix").Enumerator(list.Roman))
	l("wide_items", "STY-176", "wide and emoji items", list.New("こんにちは", "👩‍💻 dev", "é").Enumerator(list.Alphabet))
	l("hidden", "STY-LST-005,STY-TREE-005", "hidden list renders empty", list.New(items...).Hide(true))
	l("offset", "STY-LST-005,STY-TREE-004", "Offset(1,1) shows the middle item", list.New("a", "b", "c").Offset(1, 1))
	l("custom_indenter", "STY-LST-005", "custom indenter on nested list", list.New("a", list.New("b", "c"), "d").Indenter(func(list.Items, int) string { return "→ " }))
}

func genTree() {
	tr := func(name, reqs, desc string, t *tree.Tree) { addS("tree/"+name+".golden", reqs, desc, t.String()) }
	base := func() *tree.Tree {
		return tree.New().Root(".").Child("macOS", tree.New().Root("Linux").Child("NixOS", "Arch Linux (btw)", "Void Linux"),
			tree.New().Root("BSD").Child("FreeBSD", "OpenBSD"))
	}
	tr("basic", "STY-TREE-006,STY-TREE-007", "default enumerator/indenter", base())
	tr("rounded", "STY-TREE-006", "RoundedEnumerator", base().Enumerator(tree.RoundedEnumerator))
	tr("styled", "STY-TREE-009,STY-TREE-012", "enumerator/root/item styles with colors", base().
		EnumeratorStyle(ns().Foreground(lipgloss.Color("#948ae3")).MarginRight(1)).
		RootStyle(ns().Bold(true).Foreground(lipgloss.Color("#5ad4e6"))).
		ItemStyle(ns().Foreground(lipgloss.Color("#f7f1ff"))))
	tr("width_padding", "STY-TREE-011", "Width(20) pads lines with item-styled spaces", base().Width(20).ItemStyle(ns().Background(lipgloss.Color("#222222"))))
	tr("no_root", "STY-TREE-007", "tree without root", tree.New().Child("a", "b", tree.New().Root("c").Child("d")))
	tr("unnamed_after_leaf", "STY-TREE-002", "unnamed subtree after a leaf replaces it", tree.New().Child("parent", tree.New().Child("x", "y"), "z"))
	tr("unnamed_after_tree", "STY-TREE-002", "unnamed subtree after a tree appends children", tree.New().Child(tree.New().Root("p").Child("a"), tree.New().Child("b", "c")))
	tr("hidden_children", "STY-TREE-005,STY-TREE-008", "hidden middle and last children", tree.New().Root("r").Child("a", tree.NewLeaf("hidden", true), "b", tree.New().Root("h").Child("x").Hide(true)))
	tr("all_hidden", "STY-TREE-005", "hidden tree", tree.New().Root("r").Child("a").Hide(true))
	tr("offset", "STY-TREE-004", "Offset(2,1) on 5 children", tree.New().Root("r").Child("0", "1", "2", "3", "4").Offset(2, 1))
	tr("offset_clamped", "STY-TREE-004", "Offset(-3, 10) clamps", tree.New().Root("r").Child("0", "1", "2").Offset(-3, 10))
	tr("multiline", "STY-TREE-010", "multiline items and multiline root", tree.New().Root("Root\nline 2").Child("one\ntwo", tree.New().Root("sub\nroot").Child("x\ny"), "last"))
	tr("types_variadic", "STY-TREE-001,STY-TREE-003", "Child(1, 2.5, true, nil, []string, []any) in ONE call: upstream returns after the first non-string/non-Node arg, dropping the rest", tree.New().Root(42).Child(1, 2.5, true, nil, []string{"s1", "s2"}, []any{"a1", 3}))
	tr("types_separate", "STY-TREE-001,STY-TREE-003", "same values passed in separate Child calls", tree.New().Root(42).Child(1).Child(2.5).Child(true).Child(nil).Child([]string{"s1", "s2"}).Child([]any{"a1", 3}).Child("after"))
	tr("types_string_then_int", "STY-TREE-001", "Child(\"a\", 1, \"b\"): \"b\" dropped by the early return", tree.New().Child("a", 1, "b"))
	tr("wide", "STY-176", "wide and emoji items", tree.New().Root("根").Child("こんにちは", "👩‍💻", tree.New().Root("世界").Child("é")))
	tr("custom_enum", "STY-TREE-009", "custom enumerator with varying widths", tree.New().Root("r").Child("a", "b", "c").Enumerator(func(_ tree.Children, i int) string {
		return strings.Repeat("*", i+1)
	}).Indenter(func(tree.Children, int) string { return "  " }))
	tr("enum_style_func", "STY-TREE-009", "EnumeratorStyleFunc with backgrounds", tree.New().Root("r").Child("a", "bb", "ccc").EnumeratorStyleFunc(func(_ tree.Children, i int) lipgloss.Style {
		return ns().Background(lipgloss.Color(fmt.Sprint(i + 1))).PaddingRight(i)
	}))
	tr("nil_style_funcs", "STY-TREE-013", "nil style funcs fall back to empty styles", base().ItemStyleFunc(nil).EnumeratorStyleFunc(nil).IndenterStyleFunc(nil))
	tr("table_child", "STY-TREE-016", "table embedded as a child", tree.New().Root("tables").Child(table.New().Headers("A", "B").Row("1", "2"), "after"))
	tr("list_child", "STY-TREE-016", "list embedded as a child", tree.New().Root("lists").Child(list.New("x", "y").Enumerator(list.Arabic), "after"))
	tr("deep", "STY-TREE-012", "five levels deep with rounded enumerator at level 3", tree.New().Root("1").Child(tree.New().Root("2").Child(tree.New().Root("3").Enumerator(tree.RoundedEnumerator).Child(tree.New().Root("4").Child("5a", "5b")), "2b"), "1b"))

	// NodeChildren / Leaf behaviours.
	nc := tree.NodeChildren{tree.NewLeaf("a", false), tree.NewLeaf("b", false)}
	removed := nc.Remove(5).Remove(-1)
	at := func(i int) string {
		n := nc.At(i)
		if n == nil {
			return "<nil>"
		}
		return n.Value()
	}
	addJSON("tree/node_children.json", "STY-TREE-014,STY-TREE-015", "NodeChildren Remove/At out of range, nil Leaf/Tree values", map[string]any{
		"remove_out_of_range_length": removed.Length(),
		"at_0":                       at(0),
		"at_2":                       at(2),
		"at_neg1":                    at(-1),
		"nil_leaf_value":             tree.NewLeaf(nil, false).Value(),
		"nil_root_value":             tree.Root(nil).Value(),
		"int_root_value":             tree.Root(7).Value(),
	})
}
