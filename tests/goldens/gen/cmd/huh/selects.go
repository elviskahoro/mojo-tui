package main

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"

	"charm.land/huh/v2"
)

var pageOpts = []string{
	"Qux", "Quux", "Foo", "Bar", "Baz", "Corge", "Grault", "Garply", "Waldo", "Fred",
	"Plugh", "Xyzzy", "Thud", "Norf", "Blip", "Flob", "Zorp", "Smurf", "Bloop", "Ping",
}

type navStep struct {
	name string
	keys []string
}

// TestSelectPageNavigation key sequence.
var pageNav = []navStep{
	{"01_initial", nil},
	{"02_G_bottom", []string{"G"}},
	{"03_g_top", []string{"g"}},
	{"04_ctrl_d", []string{"ctrl+d"}},
	{"05_ctrl_u_x10", []string{"ctrl+u", "ctrl+u", "ctrl+u", "ctrl+u", "ctrl+u", "ctrl+u", "ctrl+u", "ctrl+u", "ctrl+u", "ctrl+u"}},
	{"06_ctrl_d_x10", []string{"ctrl+d", "ctrl+d", "ctrl+d", "ctrl+d", "ctrl+d", "ctrl+d", "ctrl+d", "ctrl+d", "ctrl+d", "ctrl+d"}},
	{"07_end", []string{"end"}},
	{"08_home", []string{"home"}},
}

func genSelect(g *gen) {
	// Paging at heights 5 and 10 (TestSelectPageNavigation and spec §5.1).
	for _, h := range []int{5, 10} {
		var sel *huh.Select[string]
		sel = huh.NewSelect[string]().Options(huh.NewOptions(pageOpts...)...).Title("Choose")
		d := start(huh.NewForm(huh.NewGroup(sel)).WithHeight(h))
		values := map[string]any{}
		for _, st := range pageNav {
			d.keys(st.keys...)
			g.view(fmt.Sprintf("select/page_h%d_%s", h, st.name), d.view(), "FORM-105,FORM-107,FORM-108,FORM-116,FORM-117", fmt.Sprintf("Select of 20 options at form height %d after %v", h, st.keys))
			v, _ := sel.Hovered()
			values[st.name] = map[string]any{"hovered": v, "value": sel.GetValue()}
		}
		ids := "FORM-107,FORM-108"
		desc := "hovered option and stored value after each step; after G/end upstream leaves the value stale (FORM-107)"
		ids += ",DEVIATION"
		desc += "; the port writes the value on GotoBottom"
		g.json(fmt.Sprintf("select/page_h%d_values", h), values, ids, desc)
	}

	// TestSelect: multi-line option keys at height 5.
	sel := huh.NewSelect[string]().Options(huh.NewOptions("Foo\nLine 2", "Bar\nLine 2", "Baz\nLine 2", "Ban\nLine 2")...).Title("Which one?")
	d := start(huh.NewForm(huh.NewGroup(sel)).WithHeight(5))
	g.view("select/multiline_h5_initial", d.view(), "FORM-114,FORM-122", "TestSelect: two-line option keys at form height 5")
	d.keys("down")
	g.view("select/multiline_h5_down", d.view(), "FORM-105,FORM-114,FORM-116,FORM-220", "TestSelect: after down, cursor on Bar")
	d.keys("down", "down")
	g.view("select/multiline_h5_last", d.view(), "FORM-116,FORM-220", "multi-line keys: cursor on the last option scrolls by real line count")

	// Wrap-around.
	small := func() *huh.Select[string] {
		return huh.NewSelect[string]().Options(huh.NewOptions("Red", "Green", "Blue", "Yellow", "Purple")...).Title("Color")
	}
	d = start(huh.NewForm(huh.NewGroup(small())))
	g.view("select/basic_initial", d.view(), "FORM-104,FORM-114,FORM-122", "five options, no height")
	d.keys("up")
	g.view("select/wrap_up_from_top", d.view(), "FORM-105", "up on the first option wraps to the last")
	d.keys("down")
	g.view("select/wrap_down_from_bottom", d.view(), "FORM-105", "down on the last option wraps to the first")
	d.keys("ctrl+n", "ctrl+n")
	g.view("select/ctrl_n_twice", d.view(), "FORM-182", "ctrl+n is a Down binding")
	d.keys("ctrl+k")
	g.view("select/ctrl_k", d.view(), "FORM-182", "ctrl+k is an Up binding for Select")

	// Filtering.
	d = start(huh.NewForm(huh.NewGroup(small())))
	d.keys("/")
	g.view("select/filter_active_empty", d.view(), "FORM-110,FORM-113", "/ enters filtering: the title row shows the filter input")
	d.keys("type:e")
	g.view("select/filter_active_e", d.view(), "FORM-111,FORM-112,FORM-115", "filter 'e' while filtering; options padded to keep height")
	d.keys("type:l")
	g.view("select/filter_active_el", d.view(), "FORM-111,FORM-112,FORM-115", "filter 'el' (Yellow)")
	d.keys("esc")
	g.view("select/filter_set", d.view(), "FORM-110,FORM-113", "esc leaves filtering; title row shows /el in Description style")
	d.keys("esc")
	g.view("select/filter_cleared", d.view(), "FORM-110", "esc again clears the filter")
	d = start(huh.NewForm(huh.NewGroup(small())))
	d.keys("/", "type:zz")
	g.view("select/filter_no_matches", d.view(), "FORM-109,FORM-115", "filter with no matches")
	d.keys("esc")
	g.view("select/filter_no_matches_esc", d.view(), "FORM-110", "esc with no matches clears the filter and restores all options")
	d = start(huh.NewForm(huh.NewGroup(small())))
	d.keys("/", "type:jk")
	g.view("select/filter_jk_typed", d.view(), "FORM-106", "j and k are typed into the filter while filtering")
	d = start(huh.NewForm(huh.NewGroup(small())))
	d.keys("/", "type:R", "enter")
	g.view("select/filter_enter_submits", d.view(), "FORM-109", "enter while filtering on a match submits (form completes, empty view)")
	d = start(huh.NewForm(huh.NewGroup(small().Filtering(true))))
	g.view("select/filtering_builder", d.view(), "FORM-124", "Filtering(true) starts in filter mode")

	// TestSelectFilteringShowsMatchesAboveTheCursor.
	d = start(huh.NewForm(huh.NewGroup(huh.NewSelect[string]().Options(huh.NewOptions("Bar", "Qux", "Quux", "Foo", "Corge", "Grault", "Garply", "Waldo", "Fred", "Baz")...).Title("Choose"))).WithHeight(6))
	d.keys("G")
	g.view("select/filter_above_cursor_01_G", d.view(), "FORM-116", "height 6, cursor at the bottom")
	d.keys("/", "type:ba")
	g.view("select/filter_above_cursor_02_ba", d.view(), "FORM-112", "filter 'ba' resets the cursor and scrolls to show Bar and Baz")

	// Validation error.
	d = start(huh.NewForm(huh.NewGroup(small().Validate(func(s string) error {
		if s != "Blue" {
			return errors.New("only Blue is in stock")
		}
		return nil
	}))))
	d.keys("enter")
	g.view("select/validation_error", d.view(), "FORM-109,FORM-113,FORM-052", "enter on an invalid option: title error indicator and footer message")
	d.keys("shift+tab")
	g.view("select/validation_error_prev", d.view(), "FORM-109", "shift+tab also validates")

	// Description and height and width.
	d = start(huh.NewForm(huh.NewGroup(small().Description("Pick your favourite colour from the list below.").Height(4))))
	g.view("select/description_height4", d.view(), "FORM-117", "Height(4) with title and description leaves a 2-row viewport")
	d.keys("down", "down", "down")
	g.view("select/description_height4_scrolled", d.view(), "FORM-116", "Height(4) scrolled to keep the cursor visible")
	d = start(huh.NewForm(huh.NewGroup(huh.NewSelect[string]().Options(huh.NewOptions("A very long option label that will need to wrap at a narrow width", "Short")...).Title("Narrow"))).WithWidth(30))
	g.view("select/narrow_wrap_w30", d.view(), "FORM-114,FORM-118,FORM-125", "form width 30: long option keys wrap after the cursor")

	// Inline select.
	inl := func() *huh.Select[string] {
		return huh.NewSelect[string]().Options(huh.NewOptions("Small", "Medium", "Large")...).Title("Size:").Inline(true)
	}
	d = start(huh.NewForm(huh.NewGroup(inl())))
	g.view("select/inline_initial", d.view(), "FORM-119,FORM-122", "inline Select: faint prev indicator at the start")
	d.keys("right")
	g.view("select/inline_right", d.view(), "FORM-119", "inline Select after right")
	d.keys("right")
	g.view("select/inline_last", d.view(), "FORM-119", "inline Select on the last option: faint next indicator")
	d.keys("right")
	g.view("select/inline_wrap", d.view(), "FORM-105,FORM-119", "right on the last option wraps")
	d = start(huh.NewForm(huh.NewGroup(inl())))
	d.keys("/", "type:zz")
	g.view("select/inline_no_matches", d.view(), "FORM-119", "inline Select filtering with no matches shows 'No matches'")
	d = start(huh.NewForm(huh.NewGroup(inl().Description("desc"), huh.NewInput().Title("Next"))))
	d.keys("right", "tab")
	g.view("select/inline_blurred", d.view(), "FORM-119,FORM-120", "inline Select blurred after choosing Medium")

	// Preselection by value and by Selected flag.
	v := "Blue"
	d = start(huh.NewForm(huh.NewGroup(small().Value(&v))))
	g.view("select/preselect_value", d.view(), "FORM-103,FORM-127", "Value(&\"Blue\") preselects Blue")
	d = start(huh.NewForm(huh.NewGroup(huh.NewSelect[string]().Options(huh.NewOption("One", "1"), huh.NewOption("Two", "2").Selected(true), huh.NewOption("Three", "3")).Title("Pick"))))
	g.view("select/preselect_flag", d.view(), "FORM-103", "Option.Selected(true) preselects Two")
	dup := "x"
	d = start(huh.NewForm(huh.NewGroup(huh.NewSelect[string]().Options(huh.NewOption("First x", "x"), huh.NewOption("Second x", "x")).Title("Dup").Value(&dup))))
	g.view("select/preselect_first_equal", d.view(), "FORM-127", "two options with equal values: the first is chosen")

	// Blurred select in a two-field group.
	d = start(huh.NewForm(huh.NewGroup(huh.NewInput().Title("Focused"), small())))
	g.view("select/blurred", d.view(), "FORM-189", "Select blurred below a focused Input")

	// Int values.
	d = start(huh.NewForm(huh.NewGroup(huh.NewSelect[int]().Options(huh.NewOptions(1, 2, 3, 10, 20)...).Title("Number"))))
	d.keys("down")
	g.view("select/int_options", d.view(), "FORM-237", "NewOptions(ints) uses fmt of the value as key")

	// FORM-067: Description does not clear DescriptionFunc on Select.
	trig := "x"
	d = start(huh.NewForm(huh.NewGroup(huh.NewSelect[string]().Options(huh.NewOptions("a", "b")...).Title("Desc").
		DescriptionFunc(func() string { return "from func " + trig }, &trig).Description("static description"))))
	g.view("select/description_does_not_clear_func", d.view(), "FORM-067,DEVIATION", "Description() after DescriptionFunc(): upstream keeps the func, so the func output replaces the static text")
}

func genMultiSelect(g *gen) {
	for _, h := range []int{5, 10} {
		ms := huh.NewMultiSelect[string]().Options(huh.NewOptions(pageOpts...)...).Title("Choose")
		d := start(huh.NewForm(huh.NewGroup(ms)).WithHeight(h))
		for _, st := range pageNav {
			d.keys(st.keys...)
			g.view(fmt.Sprintf("multiselect/page_h%d_%s", h, st.name), d.view(), "FORM-131,FORM-143,FORM-182,FORM-183", fmt.Sprintf("MultiSelect of 20 options at form height %d after %v", h, st.keys))
		}
	}
	// TestMultiSelect.
	ms := huh.NewMultiSelect[string]().Options(huh.NewOptions("Foo\nLine2", "Bar\nLine2", "Baz\nLine2", "Ban\nLine2")...).Title("Which one?")
	d := start(huh.NewForm(huh.NewGroup(ms)).WithHeight(5))
	g.view("multiselect/multiline_h5_initial", d.view(), "FORM-140,FORM-144", "TestMultiSelect initial")
	d.keys("j")
	g.view("multiselect/multiline_h5_j", d.view(), "FORM-131", "TestMultiSelect after j")
	d.keys("x")
	g.view("multiselect/multiline_h5_x", d.view(), "FORM-132,FORM-144", "TestMultiSelect after x: Bar toggled")

	five := func() *huh.MultiSelect[string] {
		return huh.NewMultiSelect[string]().Options(huh.NewOptions("Red", "Green", "Blue", "Yellow", "Purple")...).Title("Colors")
	}
	d = start(huh.NewForm(huh.NewGroup(five())))
	g.view("multiselect/basic_initial", d.view(), "FORM-140,FORM-144", "five options, none selected")
	d.keys("up")
	g.view("multiselect/up_clamps", d.view(), "FORM-131", "up on the first option does not wrap")
	d.keys("x", "down", "space", "down", "down")
	g.view("multiselect/two_toggled", d.view(), "FORM-132,FORM-183", "Red toggled with x, Green with space")
	d.keys("ctrl+a")
	g.view("multiselect/select_all", d.view(), "FORM-135", "ctrl+a selects all; help now says select none")
	d.keys("ctrl+a")
	g.view("multiselect/select_none", d.view(), "FORM-135", "ctrl+a again deselects all")

	// Limit.
	d = start(huh.NewForm(huh.NewGroup(five().Limit(2))))
	d.keys("x", "down", "x", "down", "x")
	g.view("multiselect/limit_2_refused", d.view(), "FORM-132", "Limit(2): third toggle refused")
	d.keys("ctrl+a")
	g.view("multiselect/limit_ctrl_a_ignored", d.view(), "FORM-135", "ctrl+a does nothing when a limit is set")

	// FORM-133: limit check indexes the unfiltered list.
	d = start(huh.NewForm(huh.NewGroup(huh.NewMultiSelect[string]().Options(huh.NewOption("Alpha", "a").Selected(true), huh.NewOption("Beta", "b"), huh.NewOption("Gamma", "c")).Title("Pick one").Limit(1))))
	d.keys("/", "type:Gam", "enter", "x")
	g.view("multiselect/limit_while_filtered", d.view(), "FORM-133,DEVIATION", "Limit(1) with Alpha selected, filter Gam, toggle: upstream checks options[cursor]=Alpha and wrongly selects Gamma; the port refuses")

	// Filtering.
	d = start(huh.NewForm(huh.NewGroup(five())))
	d.keys("/", "type:e")
	g.view("multiselect/filter_active_e", d.view(), "FORM-138,FORM-111", "filtering 'e': Next/Submit/Prev disabled in help")
	d.keys("enter")
	g.view("multiselect/filter_set_e", d.view(), "FORM-138,FORM-142", "enter (SetFilter) leaves filtering; title shows Colors/e")
	d.keys("x")
	g.view("multiselect/filter_set_toggle", d.view(), "FORM-134", "toggle while a filter is set")
	d.keys("esc")
	g.view("multiselect/filter_cleared", d.view(), "FORM-110", "esc clears the filter")
	for _, on := range []bool{false, true} {
		d = start(huh.NewForm(huh.NewGroup(huh.NewMultiSelect[string]().Options(huh.NewOptions("Foo", "Bar", "Baz")...).Title("Which one?").Filterable(on))))
		g.view(fmt.Sprintf("multiselect/filterable_%v_initial", on), d.view(), "FORM-139", fmt.Sprintf("TestMultiSelectFiltering Filterable(%v) help", on))
		d.keys("/", "type:B")
		g.view(fmt.Sprintf("multiselect/filterable_%v_slash_B", on), d.view(), "FORM-139", fmt.Sprintf("TestMultiSelectFiltering Filterable(%v) after / B", on))
	}
	d = start(huh.NewForm(huh.NewGroup(huh.NewMultiSelect[string]().Options(huh.NewOptions("Foo", "Bar", "Baz")...))))
	d.keys("/", "type:Ba")
	g.view("multiselect/untitled_filter_hidden", d.view(), "FORM-141,DEVIATION", "untitled MultiSelect while filtering: upstream renders no title row so the filter input is invisible")
	d = start(huh.NewForm(huh.NewGroup(huh.NewMultiSelect[string]().Options(huh.NewOptions("Foo", "Bar", "Baz")...).Filtering(true).Title("Start filtering"))))
	g.view("multiselect/filtering_builder", d.view(), "FORM-124", "Filtering(true) starts in filter mode")

	// Preselection from accessor.
	pre := []string{"Green", "Purple"}
	d = start(huh.NewForm(huh.NewGroup(five().Value(&pre))))
	g.view("multiselect/preselect_value", d.view(), "FORM-130", "Value(&[Green Purple]) preselects; cursor on the first selected")

	// Value order is option order.
	var got []string
	ms2 := five().Value(&got)
	d = start(huh.NewForm(huh.NewGroup(ms2)))
	d.keys("down", "down", "down", "x", "up", "up", "up", "x", "down", "down", "x")
	g.json("multiselect/value_order", map[string]any{"toggled_in_order": []string{"Yellow", "Red", "Blue"}, "value": got}, "FORM-136", "value is in option order, not toggle order")

	// Validation.
	d = start(huh.NewForm(huh.NewGroup(five().Validate(func(v []string) error {
		if len(v) == 0 {
			return errors.New("pick at least one")
		}
		return nil
	}))))
	d.keys("enter")
	g.view("multiselect/validation_error", d.view(), "FORM-137,FORM-052", "enter with nothing selected shows the error")

	// Description, height, blurred.
	d = start(huh.NewForm(huh.NewGroup(five().Description("Choose as many as you like.").Height(5))))
	d.keys("G")
	g.view("multiselect/description_height5_G", d.view(), "FORM-143", "Height(5) with description, after G")
	d = start(huh.NewForm(huh.NewGroup(huh.NewInput().Title("Focused"), five())))
	g.view("multiselect/blurred", d.view(), "FORM-140,FORM-189", "blurred MultiSelect (blurred selector is two spaces)")
	// Duplicate keys toggle together.
	d = start(huh.NewForm(huh.NewGroup(huh.NewMultiSelect[string]().Options(huh.NewOption("Same", "1"), huh.NewOption("Same", "2"), huh.NewOption("Other", "3")).Title("Dups"))))
	d.keys("x")
	g.view("multiselect/duplicate_keys_toggle_together", d.view(), "FORM-134", "options are matched by key: both 'Same' rows toggle")
}

// fixtureDir builds a small directory tree with fixed names and modes for the
// FilePicker scenarios and returns its path.
func fixtureDir() string {
	dir, err := os.MkdirTemp("", "huh-goldens-")
	if err != nil {
		panic(err)
	}
	must := func(err error) {
		if err != nil {
			panic(err)
		}
	}
	must(os.Mkdir(filepath.Join(dir, "docs"), 0o755))
	must(os.Mkdir(filepath.Join(dir, "src"), 0o755))
	for _, f := range []string{"README.md", "main.go", "notes.txt", ".hidden", "docs/guide.md", "src/app.go"} {
		must(os.WriteFile(filepath.Join(dir, f), []byte("x\n"), 0o644))
	}
	for _, p := range []string{"docs", "src"} {
		must(os.Chmod(filepath.Join(dir, p), 0o755))
	}
	for _, f := range []string{"README.md", "main.go", "notes.txt", ".hidden", "docs/guide.md", "src/app.go"} {
		must(os.Chmod(filepath.Join(dir, f), 0o644))
	}
	return dir
}

// inDir runs fn with the working directory set to dir.
func inDir(dir string, fn func()) {
	old, err := os.Getwd()
	if err != nil {
		panic(err)
	}
	if err := os.Chdir(dir); err != nil {
		panic(err)
	}
	defer func() { _ = os.Chdir(old) }()
	fn()
}

func genFilePicker(g *gen) {
	dir := fixtureDir()
	defer os.RemoveAll(dir)
	inDir(dir, func() {
		// TestFile: field driven directly.
		fp := huh.NewFilePicker().Title("Which file?")
		dd := drive(fp)
		dd.run(fp.Init())
		g.view("filepicker/no_file_selected", dd.view(), "FORM-165", "TestFile: bare FilePicker, not picking")

		one := func(name, ids, desc string, fld *huh.FilePicker, keys ...string) *driver {
			d := start(huh.NewForm(huh.NewGroup(fld, huh.NewInput().Title("After"))).WithHeight(14))
			d.keys(keys...)
			g.view("filepicker/"+name, d.view(), ids, desc)
			return d
		}
		one("focused", "FORM-165", "focused FilePicker in a form (not picking)", huh.NewFilePicker().Title("Pick a file").Description("Fixture directory"))
		one("picking", "FORM-166,FORM-170,FORM-171", "enter opens picking mode; zoomed to full group height", huh.NewFilePicker().Title("Pick a file").Description("Fixture directory").CurrentDirectory("."), "enter")
		one("picking_down2", "FORM-166", "picking, cursor moved down twice", huh.NewFilePicker().Title("Pick a file").CurrentDirectory("."), "enter", "down", "down")
		one("picking_show_hidden", "FORM-164", "ShowHidden(true)", huh.NewFilePicker().Title("Pick a file").CurrentDirectory(".").ShowHidden(true), "enter")
		one("picking_no_permissions", "FORM-164", "ShowPermissions(false)", huh.NewFilePicker().Title("Pick a file").CurrentDirectory(".").ShowPermissions(false), "enter")
		one("picking_custom_cursor", "FORM-164", "Cursor(\"→\")", huh.NewFilePicker().Title("Pick a file").CurrentDirectory(".").Cursor("→"), "enter")
		one("picking_into_dir", "FORM-166", "enter docs/ directory", huh.NewFilePicker().Title("Pick a file").CurrentDirectory("."), "enter", "enter")
		one("selected_file", "FORM-165,FORM-168", "selecting main.go sets the value and moves on", huh.NewFilePicker().Title("Pick a file").CurrentDirectory("."), "enter", "down", "down", "down", "enter")
		one("selected_file_shift_tab_back", "FORM-165", "back on the FilePicker showing the selected path", huh.NewFilePicker().Title("Pick a file").CurrentDirectory("."), "enter", "down", "down", "down", "enter", "shift+tab")
		one("disallowed_type", "FORM-168,FORM-169", "AllowedTypes .go/.mod/.sum: notes.txt is greyed out", huh.NewFilePicker().Title("Go files only").CurrentDirectory(".").AllowedTypes([]string{".go", ".mod", ".sum"}), "enter", "down", "down", "down", "down")
		one("disallowed_type_enter", "FORM-168,FORM-169", "enter on the disallowed notes.txt: the error is set, then cleared by the updateFieldMsg the group sends right after (FORM-169), so it never renders", huh.NewFilePicker().Title("Go files only").CurrentDirectory(".").AllowedTypes([]string{".go", ".mod", ".sum"}), "enter", "down", "down", "down", "down", "enter")
		one("esc_closes", "FORM-167", "esc while picking closes the picker and emits NextField", huh.NewFilePicker().Title("Pick a file").CurrentDirectory("."), "enter", "esc")
	})
}
