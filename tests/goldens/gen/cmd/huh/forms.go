package main

import (
	"fmt"
	"strings"
	"time"

	tea "charm.land/bubbletea/v2"
	"charm.land/huh/v2"
)

func genNavigation(g *gen) {
	// TestSkip: notes between inputs are skipped.
	f := huh.NewForm(huh.NewGroup(
		huh.NewInput().Title("First"),
		huh.NewNote().Title("Skipped"),
		huh.NewNote().Title("Skipped"),
		huh.NewInput().Title("Second"),
	)).WithWidth(25)
	d := start(f)
	g.view("navigation/skip_01_first", d.view(), "FORM-041,FORM-042,FORM-156", "TestSkip: First focused at width 25")
	d.send(huh.NextField())
	g.view("navigation/skip_02_second", d.view(), "FORM-042", "TestSkip: NextField skips both notes")
	d.send(huh.PrevField())
	g.view("navigation/skip_03_first_again", d.view(), "FORM-042", "TestSkip: PrevField skips back to First")

	// TestDynamicHelp.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("Dynamic Help"), huh.NewInput().Title("Dynamic Help"), huh.NewInput().Title("Dynamic Help")))
	d = start(f)
	g.view("navigation/dynamic_help_first", d.view(), "FORM-047", "TestDynamicHelp: first field shows neither back nor submit")
	d.keys("enter")
	g.view("navigation/dynamic_help_middle", d.view(), "FORM-047", "middle field shows next and back")
	d.keys("enter")
	g.view("navigation/dynamic_help_last", d.view(), "FORM-047", "last field shows submit and back")

	// Multi-group help: Prev across groups.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("Group 1")), huh.NewGroup(huh.NewInput().Title("Group 2")))
	d = start(f)
	d.keys("enter")
	g.view("navigation/second_group", d.view(), "FORM-036,FORM-047", "second group's only field: back and submit")
	d.keys("shift+tab")
	g.view("navigation/back_to_first_group", d.view(), "FORM-037", "shift+tab returns to the first group")

	// TestHideGroup.
	f = huh.NewForm(
		huh.NewGroup(huh.NewNote().Description("Foo")).WithHide(true),
		huh.NewGroup(huh.NewNote().Description("Bar")),
		huh.NewGroup(huh.NewNote().Description("Baz")),
		huh.NewGroup(huh.NewNote().Description("Qux")).WithHideFunc(func() bool { return false }).WithHide(true),
	)
	d = start(f)
	g.view("navigation/hide_group_01_init", d.view(), "FORM-019,FORM-035,FORM-038", "TestHideGroup: hidden first group skipped on init, Bar shown")
	d.run(f.PrevGroup())
	g.view("navigation/hide_group_02_prev", d.view(), "FORM-037", "TestHideGroup: prevGroup has no effect because the earlier group is hidden")
	d.run(f.NextGroup())
	g.view("navigation/hide_group_03_next", d.view(), "FORM-035", "TestHideGroup: nextGroup shows Baz")
	d.run(f.NextGroup())
	g.json("navigation/hide_group_04_completed", map[string]any{"state": int(f.State), "view": f.View()}, "FORM-035,FORM-038", "TestHideGroup: last group hidden (last WithHide wins) so nextGroup submits")

	// TestHideGroupLastAndFirstGroupsNotHidden.
	f = huh.NewForm(
		huh.NewGroup(huh.NewNote().Description("Bar")),
		huh.NewGroup(huh.NewNote().Description("Foo")).WithHide(true),
		huh.NewGroup(huh.NewNote().Description("Baz")),
	)
	d = start(f)
	g.view("navigation/hide_middle_01_init", d.view(), "FORM-037", "TestHideGroupLastAndFirstGroupsNotHidden: Bar")
	d.run(f.NextGroup())
	g.view("navigation/hide_middle_02_next", d.view(), "FORM-035", "nextGroup skips hidden Foo and shows Baz")

	// TestEmptyGroup / TestEmptyForm / TestEmptyGroupIsSkipped.
	f = huh.NewForm(huh.NewGroup())
	d = start(f)
	g.json("navigation/empty_group", map[string]any{"view": f.View(), "focused_nil": f.GetFocusedField() == nil, "state": int(f.State)}, "FORM-040", "TestEmptyGroup: a form with one empty group renders nothing")
	f = huh.NewForm()
	d = start(f)
	g.json("navigation/empty_form", map[string]any{"view": f.View(), "state": int(f.State), "keybinds_nil": f.KeyBinds() == nil, "errors_nil": f.Errors() == nil}, "FORM-015,FORM-016,FORM-018", "TestEmptyForm: completed at init, empty view")
	f = huh.NewForm(huh.NewGroup(), huh.NewGroup(huh.NewNote().Description("Bar")))
	d = start(f)
	g.view("navigation/empty_group_skipped", d.view(), "FORM-040", "TestEmptyGroupIsSkipped: Bar shown")

	// TestPrevGroup.
	f = huh.NewForm(huh.NewGroup(huh.NewNote().Description("Bar")), huh.NewGroup(huh.NewNote().Description("Foo")), huh.NewGroup(huh.NewNote().Description("Baz")))
	d = start(f)
	d.run(f.NextGroup())
	d.run(f.NextGroup())
	g.view("navigation/prev_group_01_on_baz", d.view(), "FORM-035", "TestPrevGroup: after two nextGroup")
	d.run(f.PrevGroup())
	d.run(f.PrevGroup())
	g.view("navigation/prev_group_02_back_on_bar", d.view(), "FORM-037", "TestPrevGroup: after two prevGroup")

	// Group title/description header and WithShowHelp/WithShowErrors.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("Email").Validate(huh.ValidateNotEmpty())).Title("Account").Description("Create your account."))
	d = start(f)
	g.view("navigation/group_header", d.view(), "FORM-051,FORM-055", "group title and description header")
	d.keys("enter")
	g.view("navigation/group_header_error", d.view(), "FORM-052", "group with an error: help hidden, error shown")
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("Email").Validate(huh.ValidateNotEmpty()))).WithShowHelp(false)
	d = start(f)
	g.view("navigation/show_help_false", d.view(), "FORM-008,FORM-052", "WithShowHelp(false)")
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("Email").Validate(huh.ValidateNotEmpty()))).WithShowErrors(false)
	d = start(f)
	d.keys("enter")
	g.view("navigation/show_errors_false", d.view(), "FORM-008,FORM-052", "WithShowErrors(false) with an error: no help, no error")

	// Quit aborts.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("Quit me")))
	d = start(f)
	d.keys("ctrl+c")
	g.json("navigation/ctrl_c_aborts", map[string]any{"state": int(f.State), "view": f.View()}, "FORM-025,FORM-028", "ctrl+c sets State=Aborted (1) and the view becomes empty")

	// Results map: stored on next only.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Key("a").Title("A"), huh.NewInput().Key("b").Title("B"), huh.NewInput().Key("c").Title("C")))
	d = start(f)
	d.keys("type:one", "enter", "type:two", "shift+tab", "type:!")
	g.json("navigation/results_map", map[string]any{
		"a": f.Get("a"), "b": f.Get("b"), "c": f.Get("c"),
		"get_string_a": f.GetString("a"), "get_int_a": f.GetInt("a"), "get_bool_missing": f.GetBool("zzz"),
	}, "FORM-012,FORM-013", "results: a stored on next, b not stored because we moved back, c never visited")

	// Tall group with WindowSize-limited height: focused field scrolled into view.
	fields := []huh.Field{}
	for i := 1; i <= 8; i++ {
		fields = append(fields, huh.NewInput().Title(fmt.Sprintf("Field %d", i)))
	}
	f = huh.NewForm(huh.NewGroup(fields...))
	d = start(f)
	d.send(winsize(60, 12))
	g.view("navigation/scroll_01_top", d.view(), "FORM-030,FORM-054,FORM-056", "8 inputs in a 12-row window")
	for i := 0; i < 6; i++ {
		d.keys("enter")
	}
	g.view("navigation/scroll_02_field7", d.view(), "FORM-054", "focus on field 7: viewport scrolled so the focused field is visible")
}

func genDynamic(g *gen) {
	trigger := "initial"
	mk := func(n string) *huh.Select[string] {
		s := huh.NewSelect[string]().
			TitleFunc(func() string { return n + " title " + trigger }, &trigger).
			DescriptionFunc(func() string { return n + " desc " + trigger }, &trigger).
			OptionsFunc(func() []huh.Option[string] {
				return []huh.Option[string]{huh.NewOption(n+" opt "+trigger, n+" opt "+trigger)}
			}, &trigger)
		s.WithHeight(5)
		return s
	}
	f1, f2 := mk("field1"), mk("field2")
	f := huh.NewForm(huh.NewGroup(f1, f2)).WithHeight(10)
	d := start(f)
	g.view("dynamic/select_dynamic_01_initial", d.view(), "FORM-059,FORM-063,FORM-065,FORM-068,FORM-078", "TestSelectDynamic: initial dynamic titles, descriptions and options")
	trigger = "updated"
	d.nudge()
	g.view("dynamic/select_dynamic_02_updated", d.view(), "FORM-060,FORM-071,FORM-078", "TestSelectDynamic: after the binding changed and the form got a message")
	g.json("dynamic/select_dynamic_values", map[string]any{"field1": f1.GetValue(), "field2": f2.GetValue()}, "FORM-071,FORM-078", "Select values follow the new first option")

	// Loading spinner: options fetch result is withheld, view after > 25 ms.
	b := "x"
	sel := huh.NewSelect[string]().Title("Loading example").
		OptionsFunc(func() []huh.Option[string] { return huh.NewOptions("a", "b") }, &b)
	f = huh.NewForm(huh.NewGroup(sel))
	d = drive(f)
	d.drop = func(m tea.Msg) bool { return strings.Contains(typeName(m), "updateOptionsMsg") }
	d.run(f.Init())
	time.Sleep(40 * time.Millisecond)
	d.nudge() // the viewport content is rebuilt on Update, as a spinner tick would do
	g.view("dynamic/loading_spinner", d.view(), "FORM-069,FORM-072,FORM-073", "options still loading after > 25 ms: Line spinner + Loading...")

	ms := huh.NewMultiSelect[string]().Title("Loading multi").
		OptionsFunc(func() []huh.Option[string] { return huh.NewOptions("a", "b") }, &b)
	f = huh.NewForm(huh.NewGroup(ms))
	d = drive(f)
	d.drop = func(m tea.Msg) bool { return strings.Contains(typeName(m), "updateOptionsMsg") }
	d.run(f.Init())
	time.Sleep(40 * time.Millisecond)
	d.nudge()
	g.view("dynamic/loading_spinner_multiselect", d.view(), "FORM-069,FORM-072", "MultiSelect options loading after > 25 ms (height 10, width 20 defaults)")

	// Input dynamic placeholder and suggestions; Note dynamic title.
	name := "Ada"
	in := huh.NewInput().TitleFunc(func() string { return "Hello, " + name }, &name).
		PlaceholderFunc(func() string { return "placeholder for " + name }, &name).
		SuggestionsFunc(func() []string { return []string{name + " Lovelace", name + " Byron"} }, &name)
	note := huh.NewNote().TitleFunc(func() string { return "Note for " + name }, &name).DescriptionFunc(func() string { return "about *" + name + "*" }, &name)
	f = huh.NewForm(huh.NewGroup(in, note))
	d = start(f)
	g.view("dynamic/input_note_initial", d.view(), "FORM-074,FORM-075,FORM-077", "Input with TitleFunc/PlaceholderFunc/SuggestionsFunc and Note with TitleFunc/DescriptionFunc")
	d.keys("type:Ad")
	g.view("dynamic/input_suggestion_prefix", d.view(), "FORM-074,FORM-089", "typing a prefix shows the dynamic suggestion")
	name = "Grace"
	d.nudge()
	g.view("dynamic/input_note_updated", d.view(), "FORM-059,FORM-074,FORM-077", "binding changed: titles and placeholders recomputed")
}

// referenceForm is a two-group form that exercises every field type; it is
// used for the theme matrix.
func referenceForm() *huh.Form {
	name := ""
	color := "Green"
	toppings := []string{"Cheese"}
	agree := true
	return huh.NewForm(
		huh.NewGroup(
			huh.NewNote().Title("Theme preview").Description("A _reference_ form for *every* theme."),
			huh.NewInput().Title("Name").Description("Your name.").Placeholder("Jane").Value(&name).Validate(huh.ValidateNotEmpty()),
			huh.NewSelect[string]().Title("Color").Options(huh.NewOptions("Red", "Green", "Blue")...).Value(&color),
			huh.NewMultiSelect[string]().Title("Toppings").Options(huh.NewOptions("Cheese", "Olives", "Peppers")...).Value(&toppings),
			huh.NewText().Title("Notes").Lines(2).Placeholder("Anything else?"),
			huh.NewConfirm().Title("Agree?").Value(&agree),
		).Title("Order").Description("Fill in the details."),
	).WithWidth(60)
}

var themes = []struct {
	name string
	t    huh.Theme
	ids  string
}{
	{"base", huh.ThemeFunc(huh.ThemeBase), "FORM-189"},
	{"charm", huh.ThemeFunc(huh.ThemeCharm), "FORM-188,FORM-190,FORM-191"},
	{"dracula", huh.ThemeFunc(huh.ThemeDracula), "FORM-190,FORM-191"},
	{"base16", huh.ThemeFunc(huh.ThemeBase16), "FORM-190,FORM-191,FORM-192,DEVIATION"},
	{"catppuccin", huh.ThemeFunc(huh.ThemeCatppuccin), "FORM-190,FORM-191"},
}

func genThemes(g *gen) {
	for _, th := range themes {
		for _, bg := range []struct {
			name string
			msg  tea.Msg
		}{{"light", light()}, {"dark", dark()}} {
			base := "themes/" + th.name + "_" + bg.name
			note := ""
			if th.name == "base16" {
				note = "; upstream Base16 discards its TextInput cursor/placeholder/prompt colours (FORM-192), the port applies them"
			}
			f := referenceForm().WithTheme(th.t)
			d := start(f)
			d.send(bg.msg)
			g.view(base+"_01_note_focused", d.view(), th.ids, "reference form, "+th.name+" theme, "+bg.name+" background: Note focused"+note)
			d.keys("enter")
			g.view(base+"_02_input_focused", d.view(), th.ids, "Input focused with placeholder"+note)
			d.keys("enter")
			g.view(base+"_03_input_error", d.view(), th.ids, "Input empty: validation error indicator and message"+note)
			d.keys("type:Jo", "enter")
			g.view(base+"_04_select_focused", d.view(), th.ids, "Select focused (Green preselected)"+note)
			d.keys("enter", "down")
			g.view(base+"_05_multiselect_focused", d.view(), th.ids, "MultiSelect focused, cursor on Olives"+note)
			d.keys("enter", "type:hi")
			g.view(base+"_06_text_focused", d.view(), th.ids, "Text focused with typed text"+note)
			d.keys("tab")
			g.view(base+"_07_confirm_focused", d.view(), th.ids, "Confirm focused, Yes selected"+note)
		}
	}
	// Default (no theme) equals Charm; dark variant of the TestForm initial view.
	f := huh.NewForm(huh.NewGroup(huh.NewInput().Title("Default theme").Placeholder("placeholder"), huh.NewSelect[string]().Title("Pick").Options(huh.NewOptions("A", "B")...)))
	d := start(f)
	d.send(dark())
	g.view("themes/default_is_charm_dark", d.view(), "FORM-188", "no WithTheme: upstream default theme is Charm (dark background). NOTE README D8 replaces the port's default theme with Monokai Pro; compare against an explicit Charm theme")
	// FORM-005: first theme a field receives wins.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("Field keeps Dracula").WithTheme(huh.ThemeFunc(huh.ThemeDracula)).(*huh.Input), huh.NewInput().Title("Form theme Base"))).WithTheme(huh.ThemeFunc(huh.ThemeBase))
	d = start(f)
	g.view("themes/field_theme_wins", d.view(), "FORM-004,FORM-005", "field themed Dracula before the form's Base theme keeps Dracula")
}

// layoutForm builds the 4-group form used for the layout matrix.
func layoutForm() *huh.Form {
	var groups []*huh.Group
	for i := 1; i <= 4; i++ {
		groups = append(groups, huh.NewGroup(
			huh.NewInput().Title(fmt.Sprintf("Group %d input", i)).Placeholder("type here"),
			huh.NewSelect[string]().Title(fmt.Sprintf("Group %d select", i)).Options(huh.NewOptions("One", "Two")...),
		).Title(fmt.Sprintf("Group %d", i)))
	}
	return huh.NewForm(groups...)
}

func genLayouts(g *gen) {
	ls := []struct {
		name string
		l    func() huh.Layout
		ids  string
	}{
		{"default", func() huh.Layout { return huh.LayoutDefault }, "FORM-196"},
		{"stack", func() huh.Layout { return huh.LayoutStack }, "FORM-197"},
		{"columns2", func() huh.Layout { return huh.LayoutColumns(2) }, "FORM-198"},
		{"grid2x2", func() huh.Layout { return huh.LayoutGrid(2, 2) }, "FORM-199"},
		{"columns3", func() huh.Layout { return huh.LayoutColumns(3) }, "FORM-198"},
		{"grid1x3", func() huh.Layout { return huh.LayoutGrid(1, 3) }, "FORM-199"},
	}
	for _, l := range ls {
		f := layoutForm().WithLayout(l.l()).WithWidth(80)
		d := start(f)
		g.view("layouts/"+l.name+"_01_group1", d.view(), l.ids+",FORM-007", l.name+" layout, 4 groups, width 80, group 1 selected")
		d.keys("enter")
		g.view("layouts/"+l.name+"_02_group1_field2", d.view(), l.ids, l.name+" layout, second field of group 1 focused")
		d.keys("enter")
		g.view("layouts/"+l.name+"_03_group2", d.view(), l.ids, l.name+" layout, group 2 selected")
		d.keys("enter", "enter")
		g.view("layouts/"+l.name+"_04_group3", d.view(), l.ids, l.name+" layout, group 3 selected (next page for columns2/grid1x3)")
		d.keys("enter", "enter")
		g.view("layouts/"+l.name+"_05_group4", d.view(), l.ids, l.name+" layout, group 4 selected")
	}
	// WindowSize instead of WithWidth.
	f := layoutForm().WithLayout(huh.LayoutColumns(2))
	d := start(f)
	d.send(winsize(100, 30))
	g.view("layouts/columns2_windowsize_100x30", d.view(), "FORM-030,FORM-198", "Columns(2) sized by WindowSize 100x30")
	// FORM-011: layout set after width does not re-split.
	f = layoutForm().WithWidth(80).WithLayout(huh.LayoutColumns(2))
	d = start(f)
	g.view("layouts/columns2_layout_after_width", d.view(), "FORM-011", "WithWidth(80) then WithLayout(Columns(2)): groups keep width 80")
}

func genEdge(g *gen) {
	// Tiny widths.
	for _, w := range []int{1, 2, 3, 5, 10} {
		f := huh.NewForm(huh.NewGroup(
			huh.NewInput().Title("Name"),
			huh.NewSelect[string]().Title("Pick").Options(huh.NewOptions("Alpha", "Beta")...),
			huh.NewConfirm().Title("OK?"),
		)).WithWidth(w)
		d := start(f)
		g.view(fmt.Sprintf("edge/width_%d", w), d.view(), "FORM-221", fmt.Sprintf("form width %d must not crash", w))
	}
	// Height 1.
	f := huh.NewForm(huh.NewGroup(huh.NewInput().Title("Name"), huh.NewInput().Title("Other"))).WithHeight(1)
	d := start(f)
	g.view("edge/height_1", d.view(), "FORM-221", "form height 1")
	// Resize 120 -> 20.
	f = huh.NewForm(huh.NewGroup(
		huh.NewInput().Title("A long title that will wrap when the terminal becomes narrow").Description("And a description that also wraps at narrow widths."),
		huh.NewSelect[string]().Title("Options").Options(huh.NewOptions("First long option label", "Second long option label")...),
	))
	d = start(f)
	d.send(winsize(120, 30))
	g.view("edge/resize_120", d.view(), "FORM-030,FORM-222", "WindowSize 120x30")
	d.send(winsize(20, 30))
	g.view("edge/resize_20", d.view(), "FORM-030,FORM-058,FORM-222", "then WindowSize 20x30: re-flow and wrap")
	// Explicit width not overridden by resize.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("A long title that will wrap when narrow"))).WithWidth(30)
	d = start(f)
	d.send(winsize(120, 30))
	g.view("edge/explicit_width_survives_resize", d.view(), "FORM-007,FORM-222", "WithWidth(30) then WindowSize 120: width stays 30")
	// Unicode.
	f = huh.NewForm(huh.NewGroup(
		huh.NewSelect[string]().Title("言語を選択").Options(huh.NewOptions("日本語", "中文", "한국어", "emoji 🎉🚀", "café")...),
		huh.NewInput().Title("Ünïcödé").Placeholder("名前"),
	)).WithWidth(30)
	d = start(f)
	g.view("edge/unicode_select", d.view(), "FORM-220", "CJK, emoji and combining-mark option keys and titles at width 30")
	d.keys("down", "down", "down", "enter", "type:été 日本")
	g.view("edge/unicode_input", d.view(), "FORM-220", "combining marks and wide characters typed into an Input")
	f = huh.NewForm(huh.NewGroup(huh.NewNote().Title("折り返しのテスト").Description("これは非常に長い説明で、狭い幅で折り返されるはずです。emoji 🎉 も含みます。"))).WithWidth(24)
	d = start(f)
	g.view("edge/unicode_wrap_w24", d.view(), "FORM-058,FORM-220", "wide-character title and description wrapped at width 24")
	// Wrap breakpoints.
	f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("alpha,beta.gamma-delta;epsilon zeta-eta,theta.iota").Description("a-b-c-d-e-f-g-h-i-j-k-l-m-n-o-p"))).WithWidth(16)
	d = start(f)
	g.view("edge/wrap_breakpoints_w16", d.view(), "FORM-058", "wrap with breakpoints \",.-; \" at width 16")
}
