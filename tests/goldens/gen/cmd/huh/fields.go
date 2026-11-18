package main

import (
	"errors"
	"fmt"
	"strings"

	"charm.land/huh/v2"
	"charm.land/lipgloss/v2"
)

const (
	tdTitle = "A Title"
	tdDesc  = "A Description"
)

// genTitleDesc mirrors huh_test.go titleAndDescTests: View() of a bare field
// (never initialised, not in a form) in the empty / title / description
// variants.
func genTitleDesc(g *gen) {
	type variant struct {
		name  string
		empty interface{ View() string }
		title interface{ View() string }
		desc  interface{ View() string }
		ids   string
	}
	vs := []variant{
		{"group", huh.NewGroup(huh.NewInput()), huh.NewGroup(huh.NewInput()).Title(tdTitle), huh.NewGroup(huh.NewInput()).Description(tdDesc), "FORM-051,FORM-218,FORM-219"},
		{"confirm", huh.NewConfirm(), huh.NewConfirm().Title(tdTitle), huh.NewConfirm().Description(tdDesc), "FORM-152,FORM-218,FORM-219"},
		{"filepicker", huh.NewFilePicker(), huh.NewFilePicker().Title(tdTitle), huh.NewFilePicker().Description(tdDesc), "FORM-165,FORM-218,FORM-219"},
		{"input", huh.NewInput(), huh.NewInput().Title(tdTitle), huh.NewInput().Description(tdDesc), "FORM-080,FORM-218,FORM-219"},
		{"note", huh.NewNote(), huh.NewNote().Title(tdTitle), huh.NewNote().Description(tdDesc), "FORM-159,FORM-218,FORM-219"},
		{"text", huh.NewText(), huh.NewText().Title(tdTitle), huh.NewText().Description(tdDesc), "FORM-099,FORM-218,FORM-219"},
		{"select", huh.NewSelect[string](), huh.NewSelect[string]().Title(tdTitle), huh.NewSelect[string]().Description(tdDesc), "FORM-113,FORM-218,FORM-219"},
		{"multiselect", huh.NewMultiSelect[string](), huh.NewMultiSelect[string]().Title(tdTitle), huh.NewMultiSelect[string]().Description(tdDesc), "FORM-141,FORM-218,FORM-219"},
	}
	for _, v := range vs {
		g.view("titledesc/"+v.name+"_empty", v.empty.View(), v.ids, "bare "+v.name+" View() with no title or description (titleAndDescTests)")
		g.view("titledesc/"+v.name+"_title", v.title.View(), v.ids, "bare "+v.name+" View() with Title(\"A Title\")")
		g.view("titledesc/"+v.name+"_description", v.desc.View(), v.ids, "bare "+v.name+" View() with Description(\"A Description\")")
	}
}

// genForm reproduces the TestForm checkpoints (huh_test.go#L28-L278).
func genForm(g *gen) {
	type taco struct {
		Shell, Base string
		Toppings    []string
	}
	var order struct {
		Taco               taco
		Name, Instructions string
		Discount           bool
	}
	f := huh.NewForm(
		huh.NewGroup(
			huh.NewSelect[string]().
				Options(huh.NewOptions("Soft", "Hard")...).
				Title("Shell?").
				Description("Our tortillas are made fresh in-house every day.").
				Validate(func(t string) error {
					if t == "Hard" {
						return fmt.Errorf("we're out of hard shells, sorry")
					}
					return nil
				}).
				Value(&order.Taco.Shell),
			huh.NewSelect[string]().
				Options(huh.NewOptions("Chicken", "Beef", "Fish", "Beans")...).
				Value(&order.Taco.Base).
				Title("Base"),
		),
		huh.NewGroup(
			huh.NewMultiSelect[string]().
				Title("Toppings").
				Description("Choose up to 4.").
				Options(
					huh.NewOption("Lettuce", "lettuce").Selected(true),
					huh.NewOption("Tomatoes", "tomatoes").Selected(true),
					huh.NewOption("Corn", "corn"),
					huh.NewOption("Salsa", "salsa"),
					huh.NewOption("Sour Cream", "sour cream"),
					huh.NewOption("Cheese", "cheese"),
				).
				Validate(func(t []string) error {
					if len(t) <= 0 {
						return fmt.Errorf("at least one topping is required")
					}
					return nil
				}).
				Value(&order.Taco.Toppings).
				Filterable(true).
				Limit(4),
		),
		huh.NewGroup(
			huh.NewInput().
				Value(&order.Name).
				Title("What's your name?").
				Placeholder("Margaret Thatcher").
				Description("For when your order is ready."),
			huh.NewText().
				Value(&order.Instructions).
				Placeholder("Just put it in the mailbox please").
				Title("Special Instructions").
				Description("Anything we should know?").
				CharLimit(400),
			huh.NewConfirm().
				Title("Would you like 15% off?").
				Value(&order.Discount).
				Affirmative("Yes!").
				Negative("No."),
		),
	)
	d := start(f)
	g.view("form/taco_01_initial", d.view(), "FORM-019,FORM-053,FORM-104,FORM-122,FORM-193", "TestForm: initial view, Shell? focused, Base blurred")
	d.keys("j", "tab")
	g.view("form/taco_02_hard_shell_error", d.view(), "FORM-033,FORM-052,FORM-109", "TestForm: j then tab on Hard shows the validation error and blocks")
	d.keys("k", "enter")
	g.view("form/taco_03_base_focused", d.view(), "FORM-042,FORM-109", "TestForm: k, enter moves focus to Base")
	d.keys("enter")
	g.view("form/taco_04_toppings", d.view(), "FORM-034,FORM-036,FORM-130,FORM-140,FORM-144", "TestForm: second group, Lettuce and Tomatoes preselected")
	d.keys("j", "j")
	g.view("form/taco_05_toppings_cursor_corn", d.view(), "FORM-131", "TestForm: cursor moved to Corn")
	d.keys("x")
	g.view("form/taco_06_toppings_corn_toggled", d.view(), "FORM-132", "TestForm: Corn toggled on")
	d.keys("enter")
	g.view("form/taco_07_details", d.view(), "FORM-036,FORM-080,FORM-147", "TestForm: third group with Input, Text and Confirm")
	d.keys("type:Glen")
	g.view("form/taco_08_name_typed", d.view(), "FORM-082", "TestForm: typed Glen into name")
	d.keys("enter")
	g.view("form/taco_09_text_focused", d.view(), "FORM-042,FORM-098", "name submitted, Special Instructions focused")
	d.keys("type:Ring twice", "tab")
	g.view("form/taco_10_confirm_focused", d.view(), "FORM-042,FORM-047,FORM-155", "Text submitted with tab, Confirm focused (last field shows submit)")
	d.keys("left")
	g.view("form/taco_11_confirm_yes", d.view(), "FORM-148,FORM-150", "Confirm toggled to Yes!")
	g.json("form/taco_values_before_submit", map[string]any{
		"shell": order.Taco.Shell, "base": order.Taco.Base, "toppings": order.Taco.Toppings,
		"name": order.Name, "instructions": order.Instructions, "discount": order.Discount,
		"state": int(f.State), "results": resultsOf(f, "", ""),
	}, "FORM-012,FORM-013,FORM-082,FORM-136", "TestForm values bound through accessors before the final submit; results holds only fields that saw nextFieldMsg (keys are all \"\")")
	d.keys("enter")
	g.view("form/taco_12_completed", d.view(), "FORM-028,FORM-034", "after final enter the form is completed and View() is empty")
	g.json("form/taco_values_completed", map[string]any{
		"shell": order.Taco.Shell, "base": order.Taco.Base, "toppings": order.Taco.Toppings,
		"name": order.Name, "instructions": order.Instructions, "discount": order.Discount,
		"state": int(f.State),
	}, "FORM-034,FORM-136", "values and State (2=Completed) after submit")
}

func resultsOf(f *huh.Form, keys ...string) map[string]any {
	m := map[string]any{}
	for _, k := range keys {
		if v := f.Get(k); v != nil {
			m[k] = v
		}
	}
	return m
}

func genInput(g *gen) {
	one := func(name, ids, desc string, fld *huh.Input, keys ...string) {
		f := huh.NewForm(huh.NewGroup(fld))
		d := start(f)
		d.keys(keys...)
		g.view("input/"+name, d.view(), ids, desc)
	}
	one("default_focused", "FORM-080,FORM-089", "NewInput() alone in a form, focused, help shows enter submit", huh.NewInput())
	one("typed_huh", "FORM-082", "TestInput: typed Huh", huh.NewInput(), "type:Huh")
	one("title_desc_placeholder", "FORM-091,FORM-092", "title, description and placeholder, empty value", huh.NewInput().Title("Name").Description("Your full name.").Placeholder("Jane Doe"))
	one("title_desc_typed", "FORM-082", "title and description with typed text", huh.NewInput().Title("Name").Description("Your full name.").Placeholder("Jane Doe"), "type:Ada Lovelace")
	one("password", "FORM-085", "EchoModePassword masks typed text", huh.NewInput().Title("Password").EchoMode(huh.EchoModePassword), "type:secret")
	one("password_bool", "FORM-085", "Password(true) masks typed text", huh.NewInput().Title("Password").Password(true), "type:secret")
	one("echo_none", "FORM-085", "EchoModeNone hides typed text", huh.NewInput().Title("Hidden").EchoMode(huh.EchoModeNone), "type:secret")
	one("charlimit_5", "FORM-086", "CharLimit(5) truncates typing and narrows the textinput", huh.NewInput().Title("Code").CharLimit(5), "type:abcdefgh")
	one("custom_prompt", "FORM-080", "Prompt(\"$ \") replaces the default prompt", huh.NewInput().Title("Shell").Prompt("$ "), "type:ls -la")
	one("cursor_moved_left", "FORM-082", "typed text then cursor moved left twice", huh.NewInput().Title("Edit"), "type:hello", "left", "left")
	one("backspace", "FORM-082", "typed then backspace", huh.NewInput().Title("Edit"), "type:hello", "backspace", "backspace")
	one("validation_error", "FORM-052,FORM-083,FORM-173", "ValidateNotEmpty on enter with empty text shows the error in the footer", huh.NewInput().Title("Name").Validate(huh.ValidateNotEmpty()), "enter")
	one("validation_error_cleared_on_key", "FORM-083", "error cleared by the next key press", huh.NewInput().Title("Name").Validate(huh.ValidateNotEmpty()), "enter", "type:a")
	one("validation_minlength", "FORM-052,FORM-174", "ValidateMinLength(5) error after typing 'héllo' minus one rune", huh.NewInput().Title("Word").Validate(huh.ValidateMinLength(5)), "type:héll", "enter")
	one("suggestions", "FORM-075,FORM-089", "Suggestions shown after typing a prefix; help includes the AcceptSuggestion binding", huh.NewInput().Title("Fruit").Suggestions([]string{"apple", "apricot", "banana"}), "type:ap")
	one("suggestion_accepted", "FORM-075,FORM-090", "ctrl+e accepts the suggestion", huh.NewInput().Title("Fruit").Suggestions([]string{"apple", "apricot", "banana"}), "type:ap", "ctrl+e")

	// TestInlineInput, at width 40.
	for _, st := range []struct {
		n    string
		keys []string
	}{{"inline_w40_empty", nil}, {"inline_w40_typed", []string{"type:Huh"}}} {
		fld := huh.NewInput().Title("Input ").Prompt(": ").Description("Description").Inline(true)
		f := huh.NewForm(huh.NewGroup(fld)).WithWidth(40)
		d := start(f)
		d.keys(st.keys...)
		g.view("input/"+st.n, d.view(), "FORM-087,FORM-088", "TestInlineInput: inline Input at form width 40")
	}
	// Width math: explicit widths.
	for _, w := range []int{20, 40, 80} {
		f := huh.NewForm(huh.NewGroup(huh.NewInput().Title("Width").Placeholder("placeholder text that is quite long indeed"))).WithWidth(w)
		d := start(f)
		g.view(fmt.Sprintf("input/width_%d", w), d.view(), "FORM-007,FORM-088", fmt.Sprintf("Input with a long placeholder at form width %d", w))
	}
	// Blurred input with value (second field focused).
	v := "Bound value"
	f := huh.NewForm(huh.NewGroup(huh.NewInput().Title("First").Value(&v), huh.NewInput().Title("Second")))
	d := start(f)
	d.keys("enter")
	g.view("input/blurred_with_value", d.view(), "FORM-042,FORM-081,FORM-189", "first Input blurred holding a bound value, second focused")
}

func genText(g *gen) {
	one := func(name, ids, desc string, fld *huh.Text, keys ...string) {
		f := huh.NewForm(huh.NewGroup(fld))
		d := start(f)
		d.keys(keys...)
		g.view("text/"+name, d.view(), ids, desc)
	}
	one("default_focused", "FORM-093,FORM-098,FORM-099", "NewText() alone, focused: 6-row textarea and help with editor", huh.NewText())
	one("typed_huh", "FORM-098", "TestText: typed Huh", huh.NewText(), "type:Huh")
	one("external_editor_hidden", "FORM-098", "TestTextExternalEditorHidden: no ctrl+e in help", huh.NewText().ExternalEditor(false), "type:Huh")
	one("title_desc_placeholder", "FORM-076,FORM-099", "title, description and placeholder", huh.NewText().Title("Bio").Description("Tell us about yourself.").Placeholder("Once upon a time"))
	one("multiline", "FORM-097", "two lines entered with alt+enter / ctrl+j", huh.NewText().Title("Poem"), "type:roses are red", "alt+enter", "type:violets are blue", "ctrl+j", "type:end")
	one("lines_3", "FORM-099", "Lines(3) sets textarea height", huh.NewText().Title("Short").Lines(3))
	one("charlimit_5", "FORM-099", "CharLimit(5) truncates typing", huh.NewText().Title("Five").CharLimit(5), "type:abcdefgh")
	one("validation_error", "FORM-096,FORM-100", "ValidateNotEmpty failing on tab: title gets the error indicator, footer shows message", huh.NewText().Title("Required").Validate(huh.ValidateNotEmpty()), "tab")
	one("validation_error_prev", "FORM-096", "Text also validates on shift+tab (Prev)", huh.NewText().Title("Required").Validate(huh.ValidateNotEmpty()), "shift+tab")
	one("line_numbers", "FORM-093", "ShowLineNumbers(true)", huh.NewText().Title("Code").ShowLineNumbers(true), "type:a", "ctrl+j", "type:b")
	one("long_line_wrap", "FORM-099", "long typed line soft-wraps inside the textarea", huh.NewText().Title("Wrap"), "type:"+strings.Repeat("lorem ipsum ", 12))
}

func genConfirm(g *gen) {
	one := func(name, ids, desc string, fld *huh.Confirm, keys ...string) {
		f := huh.NewForm(huh.NewGroup(fld))
		d := start(f)
		d.keys(keys...)
		g.view("confirm/"+name, d.view(), ids, desc)
	}
	one("default", "FORM-147,FORM-150,FORM-151,FORM-155", "TestConfirm: Are you sure?, value false (No focused)", huh.NewConfirm().Title("Are you sure?"))
	one("toggle_left", "FORM-148", "left toggles to Yes", huh.NewConfirm().Title("Are you sure?"), "left")
	one("toggle_left_right", "FORM-148", "left then right back to No", huh.NewConfirm().Title("Are you sure?"), "left", "right")
	one("description", "FORM-152", "title and description", huh.NewConfirm().Title("Delete?").Description("This cannot be undone."))
	one("custom_labels", "FORM-147,FORM-151", "Affirmative/Negative labels shown in buttons and help", huh.NewConfirm().Title("Proceed?").Affirmative("Absolutely").Negative("Nope"))
	one("no_negative", "FORM-148,FORM-150", "Negative(\"\"): only the affirmative button, toggle disabled", huh.NewConfirm().Title("Acknowledge").Affirmative("OK").Negative(""), "left")
	one("inline", "FORM-152", "Inline(true): title and buttons on one line", huh.NewConfirm().Title("Inline?").Inline(true))
	one("inline_description", "FORM-152", "Inline(true) with description", huh.NewConfirm().Title("Inline?").Description("desc").Inline(true))
	one("untitled", "FORM-152,FORM-218", "no title or description in a form", huh.NewConfirm())
	for _, a := range []struct {
		n string
		p lipgloss.Position
	}{{"left", lipgloss.Left}, {"center", lipgloss.Center}, {"right", lipgloss.Right}} {
		one("align_"+a.n, "FORM-147,FORM-152", "WithButtonAlignment("+a.n+") with a title wider than the buttons", huh.NewConfirm().Title("A fairly long confirmation question here?").WithButtonAlignment(a.p))
		one("align_"+a.n+"_no_negative", "FORM-150,FORM-152", "WithButtonAlignment("+a.n+") with only the affirmative button", huh.NewConfirm().Title("A fairly long confirmation question here?").Negative("").WithButtonAlignment(a.p))
	}
	// Validation runs on blur: confirm must be true; pressing n moves on, blur validates.
	mustYes := func(b bool) error {
		if !b {
			return errors.New("you must agree")
		}
		return nil
	}
	f := huh.NewForm(huh.NewGroup(huh.NewConfirm().Title("Agree?").Validate(mustYes), huh.NewInput().Title("Next")))
	d := start(f)
	d.keys("n")
	g.view("confirm/validation_on_blur", d.view(), "FORM-149,FORM-052", "Reject (n) emits NextField without validating; blur then validates and the group shows the error")
	d.keys("enter")
	g.view("confirm/validation_on_blur_blocked", d.view(), "FORM-033", "group with an error cannot advance (enter on second field)")
	// y accepts and advances.
	f = huh.NewForm(huh.NewGroup(huh.NewConfirm().Title("First?"), huh.NewConfirm().Title("Second?")))
	d = start(f)
	d.keys("y")
	g.view("confirm/accept_y_advances", d.view(), "FORM-149", "y sets true on the first Confirm and focuses the second")
}

func genNote(g *gen) {
	one := func(name, ids, desc string, fld *huh.Note, keys ...string) {
		f := huh.NewForm(huh.NewGroup(fld))
		d := start(f)
		d.keys(keys...)
		g.view("note/"+name, d.view(), ids, desc)
	}
	one("taco_next", "FORM-156,FORM-159", "TestNote: title, description, Next(true); stripped height 7 including help", huh.NewNote().Title("Taco").Description("How may we take your order?").Next(true))
	one("next_label", "FORM-159", "NextLabel(\"Continue\")", huh.NewNote().Title("Welcome").Description("Read this first.").Next(true).NextLabel("Continue"))
	one("title_only", "FORM-159", "title only", huh.NewNote().Title("Just a title"))
	one("description_only", "FORM-159", "description only", huh.NewNote().Description("Just a description"))
	one("markup_bold_italic", "FORM-160", "description with *bold* and _italic_ markup", huh.NewNote().Title("Markup").Description("This is *bold*, this is _italic_ and this is *_both_*."))
	one("markup_escape", "FORM-160", "backslash escapes in markup", huh.NewNote().Title("Escape").Description(`Literal \*stars\* and \_underscores\_ and \\ backslash.`))
	one("markup_code_open", "FORM-160", "code span at the end of the description (never needs closing)", huh.NewNote().Title("Code").Description("Run `make"))
	one("markup_code_closed", "FORM-160,FORM-161,DEVIATION", "upstream bug: the closing backtick is copied literally and *bold* after the span stays literal; the port closes the span", huh.NewNote().Title("Code").Description("Run `make test` then *celebrate*."))
	one("markup_code_inside_bold", "FORM-160,FORM-161,DEVIATION", "code span inside bold; upstream never closes the span", huh.NewNote().Title("Code").Description("*Use `go vet` often* please"))
	one("multiline_description", "FORM-159", "description with explicit newlines", huh.NewNote().Title("Lines").Description("line one\nline two\nline three"))
	one("height_10", "FORM-159", "Height(10)", huh.NewNote().Title("Tall").Description("short").Height(10))
	// Note between inputs is skipped.
	f := huh.NewForm(huh.NewGroup(huh.NewInput().Title("Before"), huh.NewNote().Title("Info").Description("A note in the middle"), huh.NewInput().Title("After")))
	d := start(f)
	g.view("note/skippable_between_inputs", d.view(), "FORM-156,FORM-189", "a Note between two Inputs renders blurred")
	// Any key on a lone note emits NextField and completes.
	f = huh.NewForm(huh.NewGroup(huh.NewNote().Title("Done").Description("press any key")))
	d = start(f)
	d.keys("z")
	g.json("note/any_key_completes", map[string]any{"state": int(f.State), "view": f.View()}, "FORM-157", "any key on a lone Note emits NextField; the form completes (State 2) and View() is empty")
}
