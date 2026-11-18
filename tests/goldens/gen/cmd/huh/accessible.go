package main

import (
	"bytes"
	"context"
	"errors"
	"io"
	"os"
	"reflect"
	"strings"

	"charm.land/bubbles/v2/key"
	bspinner "charm.land/bubbles/v2/spinner"
	tea "charm.land/bubbletea/v2"
	"charm.land/huh/v2"
	"charm.land/huh/v2/spinner"
	"time"
)

// lineReader returns at most one line per Read call, like a terminal in
// canonical mode. Upstream creates a new bufio.Scanner per prompt, so a
// reader that hands over everything at once would let the first prompt
// swallow the answers meant for later prompts.
type lineReader struct{ rest []byte }

func (l *lineReader) Read(p []byte) (int, error) {
	if len(l.rest) == 0 {
		return 0, io.EOF
	}
	n := bytes.IndexByte(l.rest, '\n')
	if n < 0 {
		n = len(l.rest)
	} else {
		n++
	}
	if n > len(p) {
		n = len(p)
	}
	copy(p, l.rest[:n])
	l.rest = l.rest[n:]
	return n, nil
}

func errString(err error) any {
	if err == nil {
		return nil
	}
	return err.Error()
}

type accCase struct {
	name  string
	ids   string
	desc  string
	field func() huh.Field
	input string
}

func genAccessible(g *gen) {
	dir := fixtureDir()
	defer os.RemoveAll(dir)

	sv := func(s string) *string { return &s }
	bv := func(b bool) *bool { return &b }
	cases := []accCase{
		// TestAccessibleFields, one to one.
		{"input", "FORM-205,FORM-209", "TestAccessibleFields input", func() huh.Field { return huh.NewInput() }, "Hello"},
		{"input_with_charlimit", "FORM-177", "TestAccessibleFields input with charlimit (limit 2, then EOF keeps the default)", func() huh.Field { return huh.NewInput().CharLimit(2) }, "Hello"},
		{"input_with_default", "FORM-205", "TestAccessibleFields input with default", func() huh.Field { return huh.NewInput().Value(sv("hi")) }, "\n"},
		{"confirm", "FORM-154", "TestAccessibleFields confirm", func() huh.Field { return huh.NewConfirm() }, "Y"},
		{"confirm_with_default", "FORM-154,FORM-206", "TestAccessibleFields confirm with default (EOF)", func() huh.Field { return huh.NewConfirm().Value(bv(true)) }, ""},
		{"confirm_with_default_choose", "FORM-154", "TestAccessibleFields confirm with default choose", func() huh.Field { return huh.NewConfirm().Value(bv(true)) }, "n"},
		{"filepicker", "FORM-172", "TestAccessibleFields filepicker (fixture dir, main.go)", func() huh.Field { return huh.NewFilePicker() }, "main.go"},
		{"filepicker_with_default", "FORM-172", "TestAccessibleFields filepicker with default", func() huh.Field { return huh.NewFilePicker().Value(sv("main.go")) }, "\n"},
		{"multiselect", "FORM-146", "TestAccessibleFields multiselect", func() huh.Field { return huh.NewMultiSelect[string]().Options(huh.NewOptions("a", "b")...) }, "2"},
		{"multiselect_default_value", "FORM-146", "TestAccessibleFields multiselect default value", func() huh.Field {
			v := []string{"b", "c"}
			return huh.NewMultiSelect[string]().Options(huh.NewOptions("a", "b", "c", "d")...).Value(&v)
		}, "\n"},
		{"select", "FORM-128", "TestAccessibleFields select", func() huh.Field { return huh.NewSelect[string]().Options(huh.NewOptions("a", "b")...) }, "2"},
		{"select_default_value", "FORM-128", "TestAccessibleFields select default value", func() huh.Field {
			return huh.NewSelect[string]().Options(huh.NewOptions("a", "b", "c", "d")...).Value(sv("c"))
		}, "\n"},
		{"select_no_input", "FORM-128,FORM-207", "TestAccessibleFields select no input", func() huh.Field { return huh.NewSelect[string]().Options(huh.NewOptions("a", "b")...) }, "\n2\n"},
		{"select_single_option", "FORM-128,FORM-207", "TestAccessibleFields select single option", func() huh.Field { return huh.NewSelect[string]().Options(huh.NewOptions("a")...) }, "\n1\n"},
		{"note", "FORM-162", "TestAccessibleFields note", func() huh.Field { return huh.NewNote().Title("Hi").Description("there") }, ""},
		{"text", "FORM-205", "TestAccessibleFields text", func() huh.Field { return huh.NewText().Title("Text:") }, "hello world"},
		{"text_with_limit", "FORM-177", "TestAccessibleFields text with limit", func() huh.Field { return huh.NewText().CharLimit(2).Title("Text") }, "hello world"},
		{"text_default_value", "FORM-205", "TestAccessibleFields text default value", func() huh.Field { return huh.NewText().Title("Text:").Value(sv("test")) }, "\n"},

		// Extra transcripts.
		{"input_titled_validate_retry", "FORM-205,FORM-209,FORM-173", "titled Input: empty line fails ValidateNotEmpty, then a value is accepted", func() huh.Field {
			return huh.NewInput().Title("Name").Validate(huh.ValidateNotEmpty())
		}, "\n  Ada  \n"},
		{"input_validate_raw_line", "FORM-205", "the validator sees the raw line (with spaces); the returned value is trimmed", func() huh.Field {
			return huh.NewInput().Title("Word").Validate(huh.ValidateMaxLength(3))
		}, "  ab  \n ab\n"},
		{"input_eof_no_default", "FORM-206", "EOF with no default prints a newline and returns \"\" without validating", func() huh.Field {
			return huh.NewInput().Title("Never answered").Validate(huh.ValidateNotEmpty())
		}, ""},
		{"input_charlimit_runes", "FORM-177,DEVIATION", "CharLimit(5) with 'héllo' (5 runes, 6 bytes): upstream counts bytes and rejects; the port counts runes and accepts", func() huh.Field {
			return huh.NewInput().Title("Word").CharLimit(5)
		}, "héllo\nhello\n"},
		{"text_charlimit_runes", "FORM-177,DEVIATION", "Text CharLimit(5) with 'héllo': upstream byte count rejects; the port accepts", func() huh.Field {
			return huh.NewText().Title("Word").CharLimit(5)
		}, "héllo\nhello\n"},
		{"text_charlimit_after_validator", "FORM-177", "Text runs the user validator before the CharLimit check", func() huh.Field {
			return huh.NewText().Title("T").CharLimit(3).Validate(huh.ValidateMinLength(5))
		}, "toolongvalue\nabcdef\nabc\n"},
		{"password_not_tty", "FORM-208", "EchoModePassword with a non-tty reader errors", func() huh.Field { return huh.NewInput().EchoMode(huh.EchoModePassword) }, "secret\n"},
		{"echo_none_not_tty", "FORM-208", "EchoModeNone with a non-tty reader errors", func() huh.Field { return huh.NewInput().Title("Token").EchoMode(huh.EchoModeNone) }, "secret\n"},
		{"confirm_titled_invalid", "FORM-154,FORM-209", "titled Confirm: invalid answer re-prompts, then 'yes'", func() huh.Field { return huh.NewConfirm().Title("Continue?") }, "maybe\nYES\n"},
		{"confirm_no", "FORM-154", "Confirm 'no'", func() huh.Field { return huh.NewConfirm().Title("Continue?").Value(bv(true)) }, "No\n"},
		{"select_titled_invalid", "FORM-128,FORM-207", "titled Select: non-number and out-of-range answers re-prompt", func() huh.Field {
			return huh.NewSelect[string]().Title("Pick a color").Options(huh.NewOptions("Red", "Green", "Blue")...)
		}, "abc\n0\n4\n3\n"},
		{"select_validation_error", "FORM-128", "Select validator rejects the first choice", func() huh.Field {
			return huh.NewSelect[string]().Title("Pick").Options(huh.NewOptions("bad", "good")...).Validate(func(s string) error {
				if s == "bad" {
					return errors.New("that one is bad")
				}
				return nil
			})
		}, "1\n2\n"},
		{"multiselect_titled_limit", "FORM-146", "titled MultiSelect with Limit(1): a second selection is refused", func() huh.Field {
			return huh.NewMultiSelect[string]().Title("Toppings").Options(huh.NewOptions("Cheese", "Olives", "Peppers")...).Limit(1)
		}, "1\n2\n1\n2\n0\n"},
		{"multiselect_validation", "FORM-146", "MultiSelect confirm with nothing selected fails validation, then succeeds", func() huh.Field {
			return huh.NewMultiSelect[string]().Title("At least one").Options(huh.NewOptions("x", "y")...).Validate(func(v []string) error {
				if len(v) == 0 {
					return errors.New("select something")
				}
				return nil
			})
		}, "0\n2\n\n"},
		{"multiselect_toggle_off", "FORM-146", "toggling an option twice deselects it", func() huh.Field {
			return huh.NewMultiSelect[string]().Options(huh.NewOptions("a", "b", "c")...)
		}, "1\n1\n3\n\n"},
		{"filepicker_missing_then_ok", "FORM-172", "a path that cannot be opened re-prompts", func() huh.Field { return huh.NewFilePicker().Title("File:") }, "nope.txt\nREADME.md\n"},
		{"filepicker_allowed_types", "FORM-172", "AllowedTypes(.go): notes.txt rejected with cannot select", func() huh.Field {
			return huh.NewFilePicker().AllowedTypes([]string{".go"})
		}, "notes.txt\nmain.go\n"},
		{"filepicker_validator_last", "FORM-172", "user validator runs after the open/type checks", func() huh.Field {
			return huh.NewFilePicker().Validate(func(s string) error {
				if s != "main.go" {
					return errors.New("only main.go")
				}
				return nil
			})
		}, "README.md\nmain.go\n"},
		{"note_title_only", "FORM-162", "Note with a title only", func() huh.Field { return huh.NewNote().Title("Heads up") }, ""},
		{"note_description_markup_raw", "FORM-162", "accessible Note prints the raw description (no markup rendering)", func() huh.Field {
			return huh.NewNote().Title("Info").Description("*bold* and _italic_")
		}, ""},
	}

	inDir(dir, func() {
		for _, c := range cases {
			fld := c.field()
			var out bytes.Buffer
			err := fld.RunAccessible(&out, &lineReader{rest: []byte(c.input)})
			g.view("accessible/"+c.name, out.String(), c.ids, "accessible transcript: "+c.desc)
			g.json("accessible/"+c.name+".result", map[string]any{
				"stdin": c.input, "value": fld.GetValue(), "error": errString(err),
			}, c.ids, "stdin, resulting value and error for accessible/"+c.name)
		}

		// TestAccessibleForm and a multi-group form (FORM-202..204).
		var out bytes.Buffer
		f := huh.NewForm(huh.NewGroup(huh.NewInput().Title("Hello:"))).
			WithAccessible(true).WithOutput(&out).WithInput(&lineReader{rest: []byte("carlos\n")})
		err := f.Run()
		g.view("accessible/form_hello", out.String(), "FORM-021,FORM-202", "TestAccessibleForm transcript")
		g.json("accessible/form_hello.result", map[string]any{"error": errString(err), "results_hello": f.Get("")}, "FORM-204", "TestAccessibleForm: no error; results map not filled")

		out.Reset()
		var name, color string
		var toppings []string
		var ok bool
		f = huh.NewForm(
			huh.NewGroup(
				huh.NewNote().Title("Welcome").Description("Accessible mode asks every field."),
				huh.NewInput().Key("name").Title("Name").Value(&name),
			),
			huh.NewGroup(huh.NewSelect[string]().Key("color").Title("Color").Options(huh.NewOptions("Red", "Blue")...).Value(&color)).WithHide(true),
			huh.NewGroup(
				huh.NewMultiSelect[string]().Key("toppings").Title("Toppings").Options(huh.NewOptions("Cheese", "Olives")...).Value(&toppings),
				huh.NewConfirm().Key("ok").Title("Done?").Value(&ok),
			),
		).WithAccessible(true).WithOutput(&out).WithInput(&lineReader{rest: []byte("Ada\n2\n1\n0\ny\n")})
		err = f.Run()
		g.view("accessible/form_multi_group", out.String(), "FORM-202,FORM-203", "multi-group accessible run: every field of every group in order, hidden group still asked, blank line after each field")
		g.json("accessible/form_multi_group.result", map[string]any{
			"error": errString(err), "name": name, "color": color, "toppings": toppings, "ok": ok,
			"results": map[string]any{"name": f.Get("name"), "color": f.Get("color"), "toppings": f.Get("toppings"), "ok": f.Get("ok")},
		}, "FORM-203,FORM-204", "values written through accessors; hidden group asked; results map stays empty (upstream; Q5 open)")

		out.Reset()
		f = huh.NewForm(huh.NewGroup(huh.NewInput().Title("x"))).WithAccessible(true).WithOutput(&out).WithInput(&lineReader{}).WithTimeout(time.Second)
		err = f.Run()
		g.json("accessible/form_timeout_unsupported", map[string]any{"error": errString(err), "output": out.String()}, "FORM-022", "a timeout in accessible mode errors before any prompt")
	})
}

func genValidate(g *gen) {
	type row struct {
		Validator string `json:"validator"`
		Input     string `json:"input"`
		Error     any    `json:"error"`
	}
	var rows []row
	add := func(name string, fn func(string) error, inputs ...string) {
		for _, in := range inputs {
			rows = append(rows, row{name, in, errString(fn(in))})
		}
	}
	add("ValidateNotEmpty()", huh.ValidateNotEmpty(), "", " ", "a", "日")
	add("ValidateMinLength(3)", huh.ValidateMinLength(3), "", "ab", "abc", "héé", "日本", "日本語", "🎉🎉", "ée")
	add("ValidateMaxLength(3)", huh.ValidateMaxLength(3), "", "abc", "abcd", "héé", "日本語", "日本語x", "éé")
	add("ValidateLength(2,4)", huh.ValidateLength(2, 4), "", "a", "ab", "abcd", "abcde")
	add("ValidateOneOf(red,green)", huh.ValidateOneOf("red", "green"), "red", "green", "blue", "", "Red")
	g.json("validation/helpers", rows, "FORM-173,FORM-174,FORM-175,FORM-176", "validation helper error strings; lengths count runes")
}

func genKeymap(g *gen) {
	type binding struct {
		Name    string   `json:"name"`
		Keys    []string `json:"keys"`
		HelpKey string   `json:"help_key"`
		Help    string   `json:"help_desc"`
		Enabled bool     `json:"enabled"`
	}
	type section struct {
		Section  string    `json:"section"`
		Bindings []binding `json:"bindings"`
	}
	km := huh.NewDefaultKeyMap()
	var out []section
	bt := reflect.TypeOf(key.Binding{})
	conv := func(name string, b key.Binding) binding {
		return binding{name, b.Keys(), b.Help().Key, b.Help().Desc, b.Enabled()}
	}
	rv := reflect.ValueOf(km).Elem()
	for i := 0; i < rv.NumField(); i++ {
		f := rv.Type().Field(i)
		v := rv.Field(i)
		if f.Type == bt {
			out = append(out, section{"Form", []binding{conv(f.Name, v.Interface().(key.Binding))}})
			continue
		}
		s := section{Section: f.Name}
		for j := 0; j < v.NumField(); j++ {
			if v.Type().Field(j).Type == bt {
				s.Bindings = append(s.Bindings, conv(v.Type().Field(j).Name, v.Field(j).Interface().(key.Binding)))
			}
		}
		out = append(out, s)
	}
	g.json("keymap/default", out, "FORM-179,FORM-180,FORM-181,FORM-182,FORM-183,FORM-184,FORM-185", "NewDefaultKeyMap(): keys, help text and enabled state of every binding, in struct order")
}

var spinnerTypes = []struct {
	name string
	t    spinner.Type
}{
	{"line", spinner.Line}, {"dots", spinner.Dots}, {"minidot", spinner.MiniDot}, {"jump", spinner.Jump},
	{"points", spinner.Points}, {"pulse", spinner.Pulse}, {"globe", spinner.Globe}, {"moon", spinner.Moon},
	{"monkey", spinner.Monkey}, {"meter", spinner.Meter}, {"hamburger", spinner.Hamburger}, {"ellipsis", spinner.Ellipsis},
}

// initialTick extracts the immediate spinner TickMsg from Spinner.Init. A
// tick with tag 0 is always accepted, so it can be replayed to step frames.
func initialTick(s *spinner.Spinner) bspinner.TickMsg {
	msg := s.Init()()
	batch, ok := msg.(tea.BatchMsg)
	if !ok {
		panic("spinner init is not a batch")
	}
	for _, c := range batch {
		name := cmdName(c)
		if strings.Contains(name, "spinner.Model.Tick") || strings.Contains(name, "spinner.Model).Tick") {
			if t, ok := c().(bspinner.TickMsg); ok {
				return t
			}
		}
	}
	panic("no spinner tick in init")
}

func genSpinner(g *gen) {
	for _, st := range spinnerTypes {
		for _, bg := range []struct {
			name string
			msg  tea.Msg
		}{{"light", light()}, {"dark", dark()}} {
			s := spinner.New().Type(st.t)
			tick := initialTick(s)
			s.Update(bg.msg)
			n := len(bspinner.Spinner(st.t).Frames)
			var lines []string
			for i := 0; i <= n; i++ {
				lines = append(lines, s.View())
				s.Update(tick)
			}
			g.view("spinner/frames_"+st.name+"_"+bg.name, strings.Join(lines, "\n")+"\n", "FORM-224,FORM-225,FORM-227", "Spinner type "+st.name+", "+bg.name+" background: one line per frame (frames 0..n-1, then frame 0 again)")
		}
	}
	s := spinner.New()
	g.view("spinner/default_view_light", s.View(), "FORM-223,FORM-225,FORM-227", "spinner.New() view: Dots, title Loading..., ThemeDefault light (no separator between frame and title)")
	s = spinner.New().Title("")
	g.view("spinner/no_title", s.View(), "FORM-227", "empty title: frame only")
	s = spinner.New().WithTheme(nil).Title("Nil theme ignored")
	g.view("spinner/nil_theme", s.View(), "FORM-226", "WithTheme(nil) changes nothing")

	// Accessible runs.
	var out bytes.Buffer
	err := spinner.New().Title("Working...").WithAccessible(true).WithOutput(&out).WithInput(&lineReader{}).Action(func() {}).Run()
	g.view("spinner/accessible_action", out.String(), "FORM-232,FORM-233", "accessible spinner with an action: hide cursor, title without '...', styled '...', show cursor")
	g.json("spinner/accessible_action.result", map[string]any{"error": errString(err)}, "FORM-231", "no error")
	out.Reset()
	err = spinner.New().Title("Failing").WithAccessible(true).WithOutput(&out).WithInput(&lineReader{}).ActionWithErr(func(context.Context) error { return errors.New("boom") }).Run()
	g.view("spinner/accessible_action_error", out.String(), "FORM-231,FORM-233", "accessible spinner whose action fails")
	g.json("spinner/accessible_action_error.result", map[string]any{"error": errString(err)}, "FORM-231", "the action's error is returned")
	out.Reset()
	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	err = spinner.New().Context(ctx).WithAccessible(true).WithOutput(&out).WithInput(&lineReader{}).Run()
	g.json("spinner/cancelled_context", map[string]any{"error": errString(err), "output": out.String()}, "FORM-230", "an already-cancelled context returns its error before drawing anything")
	err = spinner.New().Run()
	g.json("spinner/no_context_no_action", map[string]any{"error": errString(err)}, "FORM-230", "Run() with neither context nor action returns at once")
}
