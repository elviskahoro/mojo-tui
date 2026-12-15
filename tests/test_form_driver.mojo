"""A form driven by key names: results, navigation, abort."""

from std.os import setenv, unsetenv
from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.accessible import accessible_note
from tui.huh.filepicker import FileEntry, FilePickerState
from tui.huh.multiselect import MultiSelectState
from tui.huh.select import SelectState
from tui.huh.form import Form, FormField, HideCondition, run_result
from tui.huh.nav import STATE_ABORTED, STATE_COMPLETED


def _form() -> Form:
    var g1 = List[FormField]()
    var opts: List[String] = ["Soft", "Hard"]
    g1.append(FormField.choose("shell", opts))
    var tops: List[String] = ["Lettuce", "Corn", "Salsa"]
    g1.append(FormField.multiple("toppings", tops))
    var g2 = List[FormField]()
    g2.append(FormField.input("name"))
    g2.append(FormField.confirm_field("ok"))
    var gs = List[List[FormField]]()
    gs.append(g1^)
    gs.append(g2^)
    return Form(gs^)


def test_form_013_full_run() raises:
    """Select, multiselect, input and confirm through two groups. Also FORM-034, FORM-036, FORM-105, FORM-130, FORM-136, FORM-148, FORM-149.
    """
    var f = _form()
    f.key("down")
    f.key("enter")
    f.key("down")
    f.key("space")
    f.key("enter")  # leaves group 1
    assert_equal(f.nav.index, 1)
    f.key("A")
    f.key("da")
    f.key("enter")
    f.key("y")
    assert_true(f.done())
    assert_equal(f.nav.state, STATE_COMPLETED)
    assert_equal(f.nav.results.get_string("shell"), "Hard")
    assert_equal(f.nav.results.get_string("toppings"), "Corn")
    assert_equal(f.nav.results.get_string("name"), "Ada")
    assert_equal(f.nav.results.get_string("ok"), "true")


def test_form_001_new_form_starts_empty() raises:
    """FORM-001: a new form is on its first group, not done, with no results."""
    var f = _form()
    assert_equal(f.nav.index, 0)
    assert_false(f.done())
    assert_equal(f.nav.results.get_string("shell"), "")
    assert_equal(f.nav.results.get_string("name"), "")


def test_form_back_does_not_store() raises:
    """Moving back keeps earlier values but stores nothing new."""
    var f = _form()
    f.key("enter")
    f.key("enter")
    assert_equal(f.nav.index, 1)
    f.key("shift+tab")
    assert_equal(f.nav.index, 0)
    assert_equal(f.nav.results.get_string("shell"), "Soft")


def test_form_025_abort() raises:
    """FORM-214: ctrl+c (Quit) aborts and later keys are ignored."""
    var f = _form()
    f.key("ctrl+c")
    assert_equal(f.nav.state, STATE_ABORTED)
    f.key("enter")
    assert_equal(f.nav.index, 0)


def test_form_038_039_hide_condition() raises:
    """FORM-038, FORM-039: a group hidden by a live value is skipped; flipping
    the value shows it again (evaluated at navigation time)."""
    var f = _form()
    f.set_hide(1, HideCondition("shell", "Soft"))
    f.key("enter")  # shell = Soft (default), leaves the select
    f.key("enter")  # multiselect -> next group hidden => completes
    assert_true(f.done())
    var g = _form()
    g.set_hide(1, HideCondition("shell", "Soft"))
    g.key("down")  # Hard
    g.key("enter")
    g.key("enter")
    assert_false(g.done())
    assert_equal(g.nav.index, 1)


def test_form_033_error_blocks_group() raises:
    """FORM-033, FORM-083: a failing validator keeps the field (and group) put
    until the value is valid; typing clears the error."""
    var g1 = List[FormField]()
    var name = FormField.input("name")
    name.text.min_len = 2
    g1.append(name^)
    var g2 = List[FormField]()
    g2.append(FormField.input("other"))
    var gs = List[List[FormField]]()
    gs.append(g1^)
    gs.append(g2^)
    var f = Form(gs^)
    f.key("A")
    f.key("enter")
    assert_equal(f.nav.index, 0)
    assert_equal(len(f.errors()), 1)
    assert_true(f.nav.groups[0].has_error)
    f.key("b")
    assert_equal(len(f.errors()), 0)
    f.key("enter")
    assert_equal(f.nav.index, 1)
    assert_equal(f.nav.results.get_string("name"), "Ab")


comptime G = "tests/goldens/huh/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


def test_form_view_matches_goldens() raises:
    """Form.view: blurred-then-focused inputs, validation footer."""
    var g = List[FormField]()
    var first = FormField.input("a")
    first.title = "First"
    g.append(first^)
    var second = FormField.input("b")
    second.title = "Second"
    g.append(second^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    for c in "Bound value".codepoint_slices():
        f.key(String(c))
    f.key("enter")
    assert_equal(f.view(), _golden("input/blurred_with_value.stripped.golden"))
    var g2 = List[FormField]()
    var name = FormField.input("name")
    name.title = "Name"
    name.text.min_len = 1
    g2.append(name^)
    var gs2 = List[List[FormField]]()
    gs2.append(g2^)
    var f2 = Form(gs2^)
    f2.key("enter")
    assert_equal(f2.view(), _golden("input/validation_error.stripped.golden"))


def _three_inputs() -> Form:
    var gs = List[List[FormField]]()
    var names: List[String] = ["a", "b", "c"]
    for i in range(3):
        var g = List[FormField]()
        var f = FormField.input(names[i])
        f.title = "Group " + String(i + 1)
        g.append(f^)
        gs.append(g^)
    return Form(gs^)


def test_navigation_goldens() raises:
    """navigation/second_group, back_to_first_group and results_map. Also FORM-037, FORM-049.
    """
    var f = _three_inputs()
    f.key("o")
    f.key("ne")
    f.key("enter")
    assert_equal(f.nav.index, 1)
    f.key("shift+tab")
    assert_equal(f.nav.index, 0)
    assert_equal(f.nav.results.get_string("a"), "one")
    assert_false(f.nav.results.has("b"))
    assert_false(f.nav.results.has("c"))
    var g = _three_inputs()
    g.key("enter")
    g.key("enter")
    g.key("enter")
    assert_true(g.done())
    var h = _three_inputs()
    h.key("enter")
    h.key("shift+tab")
    assert_equal(h.view(), _golden("navigation/back_to_first_group.stripped.golden"))


def test_lone_notes_are_shown() raises:
    """FORM-045, FORM-157: a note alone in its group is not skipped."""
    var gs = List[List[FormField]]()
    for d in ["Foo", "Bar", "Baz"]:
        var g = List[FormField]()
        var n = FormField.note()
        n.description = String(d)
        g.append(n^)
        gs.append(g^)
    var f = Form(gs^)
    f.key("enter")
    f.key("enter")
    assert_equal(f.view(), _golden("navigation/prev_group_01_on_baz.stripped.golden"))


def _email() -> Form:
    var g = List[FormField]()
    var f = FormField.input("email")
    f.title = "Email"
    f.text.min_len = 1
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_group_options_goldens() raises:
    """group header, show_help and show_errors against navigation goldens. Also FORM-050, FORM-051, FORM-055.
    """
    var f = _email()
    f.titles[0] = "Account"
    f.descriptions[0] = "Create your account."
    assert_equal(f.view(), _golden("navigation/group_header.stripped.golden"))
    f.key("enter")
    assert_equal(f.view(), _golden("navigation/group_header_error.stripped.golden"))
    var h = _email()
    h.show_help[0] = False
    assert_equal(h.view(), _golden("navigation/show_help_false.stripped.golden"))
    var e = _email()
    e.show_errors[0] = False
    e.key("enter")
    assert_equal(e.view(), _golden("navigation/show_errors_false.stripped.golden"))


def _skip_form() -> Form:
    var g = List[FormField]()
    var a = FormField.input("a")
    a.title = "First"
    g.append(a^)
    for _ in range(2):
        var n = FormField.note()
        n.title = "Skipped"
        g.append(n^)
    var b = FormField.input("b")
    b.title = "Second"
    g.append(b^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_skip_goldens() raises:
    """TestSkip: notes between inputs are skipped; narrow footer truncates."""
    var f = _skip_form()
    assert_equal(f.view(25), _golden("navigation/skip_01_first.stripped.golden"))
    f.key("enter")
    assert_equal(f.nav.groups[0].index, 3)
    assert_equal(f.view(25), _golden("navigation/skip_02_second.stripped.golden"))
    f.prev_field()
    assert_equal(f.view(25), _golden("navigation/skip_03_first_again.stripped.golden"))


def _scroll_form() -> Form:
    var g = List[FormField]()
    for i in range(8):
        var f = FormField.input("f" + String(i + 1))
        f.title = "Field " + String(i + 1)
        g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.nav.groups[0].index = 0
    return f^


def test_form_030_window_height_with_and_without_footer() raises:
    """FORM-030, FORM-054, #371: upstream's group View joins viewport, a blank
    line and the footer (13 rows in a 12-row window; the golden pins this);
    titleFooterHeight omits the blank, so with no footer the form is exactly h
    rows."""
    var f = _scroll_form()
    assert_equal(len(f.view(60, 12).split("\n")), 13)
    var g = _scroll_form()
    g.set_show_help(False)
    assert_equal(len(g.view(60, 12).split("\n")), 12)


def test_scroll_goldens() raises:
    """FORM-054: eight inputs in a 12-row window follow the focus. Also FORM-053."""
    var g = List[FormField]()
    for i in range(8):
        var f = FormField.input("f" + String(i + 1))
        f.title = "Field " + String(i + 1)
        g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.nav.groups[0].index = 0
    assert_equal(f.view(60, 12), _golden("navigation/scroll_01_top.stripped.golden"))
    for _ in range(6):
        f.key("enter")
    assert_equal(f.view(60, 12), _golden("navigation/scroll_02_field7.stripped.golden"))


def _taco() -> Form:
    var g1 = List[FormField]()
    var shell_opts: List[String] = ["Soft", "Hard"]
    var shell = FormField.choose("shell", shell_opts)
    shell.title = "Shell?"
    shell.description = "Our tortillas are made fresh in-house every day."
    shell.select.reject.append(1)
    shell.err_text = "we're out of hard shells, sorry"
    g1.append(shell^)
    var base_opts: List[String] = ["Chicken", "Beef", "Fish", "Beans"]
    var base = FormField.choose("base", base_opts)
    base.title = "Base"
    g1.append(base^)
    var g2 = List[FormField]()
    var tops: List[String] = [
        "Lettuce",
        "Tomatoes",
        "Corn",
        "Salsa",
        "Sour Cream",
        "Cheese",
    ]
    var top = FormField.multiple("toppings", tops)
    top.title = "Toppings"
    top.description = "Choose up to 4."
    top.multi.on[0] = True
    top.multi.on[1] = True
    top.multi.limit = 4
    top.multi.min_selected = 1
    g2.append(top^)
    var g3 = List[FormField]()
    var name = FormField.input("name")
    name.title = "What's your name?"
    name.description = "For when your order is ready."
    name.placeholder = "Margaret Thatcher"
    g3.append(name^)
    var ins = FormField.textarea("instructions")
    ins.title = "Special Instructions"
    ins.description = "Anything we should know?"
    ins.placeholder = "Just put it in the mailbox please"
    g3.append(ins^)
    var disc = FormField.confirm_field("discount")
    disc.title = "Would you like 15% off?"
    disc.confirm.affirmative = "Yes!"
    disc.confirm.negative = "No."
    g3.append(disc^)
    var gs = List[List[FormField]]()
    gs.append(g1^)
    gs.append(g2^)
    gs.append(g3^)
    return Form(gs^)


def test_taco_journey_first_screens() raises:
    """form/taco_01, 02, 03, 04: initial view, validation block, advance. Also FORM-042, FORM-080, FORM-082, FORM-104, FORM-122, FORM-140, FORM-144, FORM-147, FORM-155, FORM-193.
    """
    var f = _taco()
    assert_equal(f.view(), _golden("form/taco_01_initial.stripped.golden"))
    f.key("down")
    f.key("tab")
    assert_equal(f.view(), _golden("form/taco_02_hard_shell_error.stripped.golden"))
    f.key("up")
    f.key("enter")
    assert_equal(f.view(), _golden("form/taco_03_base_focused.stripped.golden"))
    f.key("enter")
    assert_equal(f.view(), _golden("form/taco_04_toppings.stripped.golden"))
    f.key("down")
    f.key("down")
    assert_equal(f.view(), _golden("form/taco_05_toppings_cursor_corn.stripped.golden"))
    f.key("x")
    assert_equal(
        f.view(), _golden("form/taco_06_toppings_corn_toggled.stripped.golden")
    )
    f.key("enter")
    assert_equal(f.view(), _golden("form/taco_07_details.stripped.golden"))
    f.key("Glen")
    assert_equal(f.view(), _golden("form/taco_08_name_typed.stripped.golden"))
    f.key("enter")
    assert_equal(f.view(), _golden("form/taco_09_text_focused.stripped.golden"))
    f.key("Ring twice")
    f.key("tab")
    assert_equal(f.view(), _golden("form/taco_10_confirm_focused.stripped.golden"))
    f.key("left")
    assert_equal(f.view(), _golden("form/taco_11_confirm_yes.stripped.golden"))
    f.key("enter")
    assert_true(f.done())
    assert_equal(f.nav.results.get_string("shell"), "Soft")
    assert_equal(f.nav.results.get_string("base"), "Chicken")
    assert_equal(f.nav.results.get_string("toppings"), "Lettuce,Tomatoes,Corn")
    assert_equal(f.nav.results.get_string("name"), "Glen")
    assert_equal(f.nav.results.get_string("instructions"), "Ring twice")
    assert_equal(f.nav.results.get_string("discount"), "true")


def _layout_form() -> Form:
    var gs = List[List[FormField]]()
    for i in range(1, 5):
        var g = List[FormField]()
        var inp = FormField.input("i" + String(i))
        inp.title = "Group " + String(i) + " input"
        inp.placeholder = "type here"
        g.append(inp^)
        var opts: List[String] = ["One", "Two"]
        var sel = FormField.choose("s" + String(i), opts)
        sel.title = "Group " + String(i) + " select"
        g.append(sel^)
        gs.append(g^)
    var f = Form(gs^)
    for i in range(4):
        f.titles[i] = "Group " + String(i + 1)
    return f^


def test_columns_layout_goldens() raises:
    """FORM-198: columns2 pages of groups, selected group's header/footer."""
    var f = _layout_form()
    assert_equal(
        f.view_columns(2), _golden("layouts/columns2_01_group1.stripped.golden")
    )
    f.key("enter")
    f.key("enter")
    assert_equal(f.nav.index, 1)
    assert_equal(
        f.view_columns(2), _golden("layouts/columns2_03_group2.stripped.golden")
    )
    f.key("enter")
    f.key("enter")
    assert_equal(
        f.view_columns(2), _golden("layouts/columns2_04_group3.stripped.golden")
    )
    var g = _layout_form()
    assert_equal(
        g.view_columns(3), _golden("layouts/columns3_01_group1.stripped.golden")
    )


def test_stack_and_grid_goldens() raises:
    """FORM-197, FORM-199: stack of all groups, grid pages. Also FORM-199."""
    var f = _layout_form()
    assert_equal(f.view_stack(), _golden("layouts/stack_01_group1.stripped.golden"))
    assert_equal(
        f.view_grid(2, 2), _golden("layouts/grid2x2_01_group1.stripped.golden")
    )
    f.key("enter")
    f.key("enter")
    assert_equal(f.view_stack(), _golden("layouts/stack_03_group2.stripped.golden"))
    assert_equal(
        f.view_grid(2, 2), _golden("layouts/grid2x2_03_group2.stripped.golden")
    )
    f.key("enter")
    f.key("enter")
    f.key("enter")
    f.key("enter")
    assert_equal(f.nav.index, 3)
    assert_equal(f.view_grid(1, 3, 80).byte_length() > 0, True)


def test_theme_multiselect_prefixes() raises:
    """FORM-140: Charm `✓`/`•` vs Base `[•]`/`[ ]` (themes goldens)."""
    var opts: List[String] = ["Cheese", "Olives", "Peppers"]
    var g = List[FormField]()
    var m = FormField.multiple("t", opts)
    m.title = "Toppings"
    m.multi.on[0] = True
    g.append(m^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    assert_true("┃ > ✓ Cheese" in f.view())
    assert_true("• Olives" in f.view())
    f.set_theme("base")
    assert_true("┃ > [•] Cheese" in f.view())
    assert_true("[ ] Olives" in f.view())
    f.set_theme("dracula")
    assert_true("[•] Cheese" in f.view())
    f.set_theme("catppuccin")
    assert_true("[•] Cheese" in f.view())


def _reference_form(theme: String) -> Form:
    var g = List[FormField]()
    var note = FormField.note()
    note.title = "Theme preview"
    note.description = "A reference form for every theme."
    g.append(note^)
    var name = FormField.input("name")
    name.title = "Name"
    name.description = "Your name."
    name.placeholder = "Jane"
    name.text.min_len = 1
    g.append(name^)
    var colors: List[String] = ["Red", "Green", "Blue"]
    var color = FormField.choose("color", colors)
    color.select = SelectState(colors, 1)
    color.title = "Color"
    g.append(color^)
    var tops: List[String] = ["Cheese", "Olives", "Peppers"]
    var top = FormField.multiple("toppings", tops)
    top.title = "Toppings"
    top.multi.on[0] = True
    g.append(top^)
    var notes = FormField.textarea("notes")
    notes.title = "Notes"
    notes.placeholder = "Anything else?"
    notes.rows = 2
    g.append(notes^)
    var agree = FormField.confirm_field("agree")
    agree.title = "Agree?"
    g.append(agree^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.titles[0] = "Order"
    f.descriptions[0] = "Fill in the details."
    f.set_theme(theme)
    return f^


def test_themes_reference_form() raises:
    """themes goldens 01..07, dark and light (stripped output is equal). Also FORM-188, FORM-189, FORM-190, FORM-191.
    """
    for theme in ["charm", "base", "dracula", "catppuccin", "base16"]:
        for bg in ["dark", "light"]:
            var f = _reference_form(theme)
            var p = String("themes/") + theme + "_" + bg + "_"
            assert_equal(f.view(60, 24), _golden(p + "01_note_focused.stripped.golden"))
            f.key("enter")
            assert_equal(
                f.view(60, 24), _golden(p + "02_input_focused.stripped.golden")
            )
            f.key("enter")
            assert_equal(f.view(60, 24), _golden(p + "03_input_error.stripped.golden"))
            f.key("Jo")
            f.key("enter")
            assert_equal(
                f.view(60, 24), _golden(p + "04_select_focused.stripped.golden")
            )
            f.key("enter")
            f.key("down")
            assert_equal(
                f.view(60, 24), _golden(p + "05_multiselect_focused.stripped.golden")
            )
            f.key("enter")
            f.key("hi")
            assert_equal(f.view(60, 24), _golden(p + "06_text_focused.stripped.golden"))
            f.key("tab")
            assert_equal(
                f.view(60, 24), _golden(p + "07_confirm_focused.stripped.golden")
            )


def test_dynamic_properties_goldens() raises:
    """FORM-059..065 (incl. FORM-063, FORM-064), FORM-074, FORM-075, FORM-077: titles, descriptions and placeholders
    recomputed when a binding changes (dynamic/input_note_*)."""
    var g = List[FormField]()
    var inp = FormField.input("who")
    inp.dyn_title = "Hello, {name}"
    inp.dyn_placeholder = "placeholder for {name}"
    inp.suggestions = True
    g.append(inp^)
    var note = FormField.note()
    note.dyn_title = "Note for {name}"
    note.dyn_desc = "about {name}"
    g.append(note^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.set_binding("name", "Ada")
    assert_equal(f.view(), _golden("dynamic/input_note_initial.stripped.golden"))
    f.set_binding("name", "Grace")
    f.key("Ad")
    assert_equal(f.view(), _golden("dynamic/input_note_updated.stripped.golden"))


def test_dynamic_select_options_goldens() raises:
    """FORM-059, FORM-063, FORM-065, FORM-068, 069..071, FORM-078: dynamic select title,
    description and options follow the binding (dynamic/select_dynamic_*)."""
    var g = List[FormField]()
    for n in ["field1", "field2"]:
        var opts: List[String] = ["x"]
        var sel = FormField.choose(String(n), opts)
        sel.dyn_title = String(n) + " title {trigger}"
        sel.dyn_desc = String(n) + " desc {trigger}"
        sel.dyn_options = [String(n) + " opt {trigger}"]
        sel.height = 5
        g.append(sel^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.set_binding("trigger", "initial")
    assert_equal(
        f.view(80, 10), _golden("dynamic/select_dynamic_01_initial.stripped.golden")
    )
    f.set_binding("trigger", "updated")
    assert_equal(
        f.view(80, 10), _golden("dynamic/select_dynamic_02_updated.stripped.golden")
    )
    assert_equal(f.groups[0][0].value(), "field1 opt updated")
    assert_equal(f.groups[0][1].value(), "field2 opt updated")


def test_accessible_form_multi_group_golden() raises:
    """FORM-202, FORM-203, FORM-204: every field of every group, hidden group still
    asked, values on the fields, results map empty."""
    var g1 = List[FormField]()
    var note = FormField.note()
    note.title = "Welcome"
    note.description = "Accessible mode asks every field."
    g1.append(note^)
    var name = FormField.input("name")
    name.title = "Name"
    g1.append(name^)
    var g2 = List[FormField]()
    var colors: List[String] = ["Red", "Blue"]
    var color = FormField.choose("color", colors)
    color.title = "Color"
    g2.append(color^)
    var g3 = List[FormField]()
    var tops: List[String] = ["Cheese", "Olives"]
    var top = FormField.multiple("toppings", tops)
    top.title = "Toppings"
    top.multi.limit = 2
    g3.append(top^)
    var ok = FormField.confirm_field("ok")
    ok.title = "Done?"
    g3.append(ok^)
    var gs = List[List[FormField]]()
    gs.append(g1^)
    gs.append(g2^)
    gs.append(g3^)
    var f = Form(gs^)
    f.hide_group(1)
    var out = String()
    var err = f.run_accessible("Ada\n2\n1\n0\ny\n", out)
    assert_equal(err, "")
    assert_equal(out, _golden("accessible/form_multi_group.stripped.golden"))
    assert_equal(f.groups[0][1].value(), "Ada")
    assert_equal(f.groups[1][0].value(), "Blue")
    assert_equal(f.groups[2][0].value(), "Cheese")
    assert_equal(f.groups[2][1].value(), "true")
    assert_false(f.nav.results.has("name"))


def test_accessible_select_and_multiselect_validators() raises:
    """FORM-128, FORM-146: a rejecting select validator and an empty multiselect
    confirm re-prompt (select_validation_error, multiselect_validation)."""
    var g = List[FormField]()
    var opts: List[String] = ["bad", "good"]
    var sel = FormField.choose("s", opts)
    sel.title = "Pick"
    sel.select.reject.append(0)
    sel.err_text = "that one is bad"
    g.append(sel^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    var out = String()
    _ = f.run_accessible("1\n2\n", out)
    assert_equal(
        out, _golden("accessible/select_validation_error.stripped.golden") + "\n"
    )
    assert_equal(f.groups[0][0].value(), "good")
    var g2 = List[FormField]()
    var mopts: List[String] = ["x", "y"]
    var m = FormField.multiple("m", mopts)
    m.title = "At least one"
    m.multi.min_selected = 1
    m.multi.limit = 2
    m.err_text = "select something"
    g2.append(m^)
    var gs2 = List[List[FormField]]()
    gs2.append(g2^)
    var f2 = Form(gs2^)
    var out2 = String()
    _ = f2.run_accessible("0\n2\n\n", out2)
    assert_equal(
        out2, _golden("accessible/multiselect_validation.stripped.golden") + "\n"
    )
    assert_equal(f2.groups[0][0].value(), "y")


def test_accessible_password_and_timeout_errors() raises:
    """FORM-022, FORM-208: password echo modes need a tty; a timeout is refused
    before any prompt."""
    var g = List[FormField]()
    var pw = FormField.input("pw")
    pw.title = "Password"
    pw.echo_mode = 1
    g.append(pw^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    var out = String()
    assert_equal(f.run_accessible("secret\n", out), "password asking needs a tty")
    assert_equal(out, "")
    assert_equal(f.groups[0][0].value(), "")
    var h = List[FormField]()
    h.append(FormField.input("x"))
    var hs = List[List[FormField]]()
    hs.append(h^)
    var f2 = Form(hs^)
    var out2 = String()
    assert_equal(
        f2.run_accessible("", out2, True),
        "timeout is not supported in accessible mode",
    )
    assert_equal(out2, "")


def test_accessible_filepicker_on_form() raises:
    """FORM-172: existence, allowed types and the user validator, in that
    order (filepicker_missing_then_ok / allowed_types / validator_last)."""
    var g = List[FormField]()
    var fp = FormField.filepicker("f")
    fp.allowed_types = [String(".mojo")]
    fp.reject_values = [String("src/huh/form.mojo")]
    fp.err_text = "only main"
    g.append(fp^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    var out = String()
    _ = f.run_accessible(
        "nope.mojo\npixi.toml\nsrc/huh/form.mojo\nsrc/huh/nav.mojo\n", out
    )
    assert_equal(
        out,
        (
            "Choose a file: not a file\nChoose a file: cannot select: pixi.toml\n"
            "Choose a file: only main\nChoose a file: \n"
        ),
    )
    assert_equal(f.groups[0][0].value(), "src/huh/nav.mojo")


def _file_form() -> Form:
    var d = Dict[String, List[FileEntry]]()
    var root = List[FileEntry]()
    root.append(FileEntry("docs", True, "drwxr-xr-x"))
    root.append(FileEntry("src", True, "drwxr-xr-x"))
    root.append(FileEntry("README.md", False, "-rw-r--r--"))
    root.append(FileEntry("main.go", False, "-rw-r--r--"))
    root.append(FileEntry("notes.txt", False, "-rw-r--r--"))
    root.append(FileEntry(".hidden", False, "-rw-r--r--"))
    d["."] = root^
    var docs = List[FileEntry]()
    docs.append(FileEntry("guide.md", False, "-rw-r--r--"))
    d["docs"] = docs^
    var g = List[FormField]()
    var fp = FormField.filepicker("f")
    fp.title = "Pick a file"
    fp.description = "Fixture directory"
    fp.fp = FilePickerState(".", d^)
    g.append(fp^)
    var after = FormField.input("a")
    after.title = "After"
    g.append(after^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_filepicker_in_form_goldens() raises:
    """filepicker/focused, picking, selected_file, selected_file_shift_tab_back."""
    var f = _file_form()
    assert_equal(f.view(), _golden("filepicker/focused.stripped.golden"))
    f.key("enter")
    assert_equal(f.view(), _golden("filepicker/picking.stripped.golden"))
    f.key("down")
    f.key("down")
    f.key("down")
    f.key("enter")
    assert_equal(f.groups[0][0].value(), "main.go")
    assert_equal(f.nav.groups[0].index, 1)
    f.key("shift+tab")
    assert_equal(
        f.view(), _golden("filepicker/selected_file_shift_tab_back.stripped.golden")
    )
    var g = _file_form()
    g.key("enter")
    g.key("esc")
    assert_equal(g.view(), _golden("filepicker/esc_closes.stripped.golden"))


def test_filepicker_option_goldens() raises:
    """FORM-164, 166, 168, 169: navigation, ShowHidden, ShowPermissions,
    Cursor, entering a directory and AllowedTypes (goldens picking_down2,
    picking_show_hidden, picking_no_permissions, picking_custom_cursor,
    picking_into_dir, disallowed_type(_enter))."""
    var a = _file_form()
    a.groups[0][0].description = ""
    a.key("enter")
    a.key("down")
    a.key("down")
    assert_equal(a.view(), _golden("filepicker/picking_down2.stripped.golden"))

    var b = _file_form()
    b.groups[0][0].description = ""
    b.groups[0][0].fp.show_hidden = True
    b.key("enter")
    assert_equal(b.view(), _golden("filepicker/picking_show_hidden.stripped.golden"))

    var c = _file_form()
    c.groups[0][0].description = ""
    c.groups[0][0].fp.show_permissions = False
    c.key("enter")
    assert_equal(c.view(), _golden("filepicker/picking_no_permissions.stripped.golden"))

    var d = _file_form()
    d.groups[0][0].description = ""
    d.groups[0][0].fp.cursor_text = "→ "
    d.key("enter")
    assert_equal(d.view(), _golden("filepicker/picking_custom_cursor.stripped.golden"))

    var e = _file_form()
    e.groups[0][0].description = ""
    e.key("enter")
    e.key("enter")
    assert_equal(e.view(), _golden("filepicker/picking_into_dir.stripped.golden"))

    var g = _file_form()
    g.groups[0][0].title = "Go files only"
    g.groups[0][0].description = ""
    g.groups[0][0].fp.allowed_types = [".go", ".mod", ".sum"]
    g.key("enter")
    for _ in range(4):
        g.key("down")
    assert_equal(g.view(), _golden("filepicker/disallowed_type.stripped.golden"))
    g.key("enter")
    assert_equal(g.view(), _golden("filepicker/disallowed_type_enter.stripped.golden"))


def test_loading_spinner_goldens() raises:
    """FORM-069, 072, 073: options still loading after > 25 ms show the Line
    spinner and Loading...; before that the field renders as usual."""
    var g = List[FormField]()
    var opts: List[String] = ["a", "b"]
    var sel = FormField.choose("s", opts)
    sel.title = "Loading example"
    g.append(sel^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.set_loading(0, 0, 10, 2)
    assert_true("Loading..." not in f.view())
    f.set_loading(0, 0, 40, 2)
    assert_equal(f.view(), _golden("dynamic/loading_spinner.stripped.golden"))
    var g2 = List[FormField]()
    var mopts: List[String] = ["a", "b"]
    var ms = FormField.multiple("m", mopts)
    ms.title = "Loading multi"
    g2.append(ms^)
    var gs2 = List[List[FormField]]()
    gs2.append(g2^)
    var f2 = Form(gs2^)
    f2.set_loading(0, 0, 40, 2)
    assert_equal(
        f2.view(), _golden("dynamic/loading_spinner_multiselect.stripped.golden")
    )


def _resize_form() -> Form:
    var g = List[FormField]()
    var inp = FormField.input("a")
    inp.title = "A long title that will wrap when the terminal becomes narrow"
    inp.description = "And a description that also wraps at narrow widths."
    g.append(inp^)
    var opts: List[String] = ["First long option label", "Second long option label"]
    var sel = FormField.choose("s", opts)
    sel.title = "Options"
    g.append(sel^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_window_size_and_wrap_goldens() raises:
    """FORM-007, FORM-030, FORM-058, FORM-222: resize re-flows and wraps; an explicit width
    survives a resize; breakpoints `,.-; ` (edge/*)."""
    var f = _resize_form()
    f.window_size(120, 30)
    assert_equal(f.view(), _golden("edge/resize_120.stripped.golden"))
    f.window_size(20, 30)
    assert_equal(f.view(), _golden("edge/resize_20.stripped.golden"))
    var g = List[FormField]()
    var inp = FormField.input("a")
    inp.title = "A long title that will wrap when narrow"
    g.append(inp^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var h = Form(gs^)
    h.set_width(30)
    h.window_size(120, 30)
    assert_equal(
        h.view(), _golden("edge/explicit_width_survives_resize.stripped.golden")
    )
    var g2 = List[FormField]()
    var bp = FormField.input("b")
    bp.title = "alpha,beta.gamma-delta;epsilon zeta-eta,theta.iota"
    bp.description = "a-b-c-d-e-f-g-h-i-j-k-l-m-n-o-p"
    g2.append(bp^)
    var gs2 = List[List[FormField]]()
    gs2.append(g2^)
    var k = Form(gs2^)
    k.set_width(16)
    assert_equal(k.view(), _golden("edge/wrap_breakpoints_w16.stripped.golden"))


def test_edge_unicode_goldens() raises:
    """FORM-220: CJK, emoji and combining marks (edge/unicode_*)."""
    var g = List[FormField]()
    var opts: List[String] = ["日本語", "中文", "한국어", "emoji 🎉🚀", "cafe" + chr(0x301)]
    var sel = FormField.choose("l", opts)
    sel.title = "言語を選択"
    g.append(sel^)
    var inp = FormField.input("u")
    inp.title = "Ünïcödé"
    inp.placeholder = "名前"
    g.append(inp^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.set_width(30)
    assert_equal(f.view(), _golden("edge/unicode_select.stripped.golden"))
    f.key("down")
    f.key("down")
    f.key("down")
    f.key("enter")
    f.key("e" + chr(0x301) + "té 日本")
    assert_equal(f.view(), _golden("edge/unicode_input.stripped.golden"))
    var n = List[FormField]()
    var note = FormField.note()
    note.title = "折り返しのテスト"
    note.description = "これは非常に長い説明で、狭い幅で折り返されるはずです。emoji 🎉 も含みます。"
    n.append(note^)
    var ns = List[List[FormField]]()
    ns.append(n^)
    var g2 = Form(ns^)
    g2.set_width(24)
    assert_equal(g2.view(), _golden("edge/unicode_wrap_w24.stripped.golden"))


def test_empty_view_and_height_one() raises:
    """FORM-028: a finished or empty form renders nothing; edge/height_1: a
    one-row window leaves only the footer."""
    var f = _three_inputs()
    f.key("enter")
    f.key("enter")
    f.key("enter")
    assert_true(f.done())
    assert_equal(f.view(), "")
    var empty = Form(List[List[FormField]]())
    assert_equal(empty.view(), "")
    var g = List[FormField]()
    var a = FormField.input("a")
    a.title = "Name"
    g.append(a^)
    var b = FormField.input("b")
    b.title = "Other"
    g.append(b^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var h = Form(gs^)
    assert_equal(h.view(80, 1), _golden("edge/height_1.stripped.golden"))
    f2_aborted()


def f2_aborted() raises:
    var f = _three_inputs()
    f.key("ctrl+c")
    assert_equal(f.view(), "")


def _edge_widths_form(w: Int) -> Form:
    var g = List[FormField]()
    var name = FormField.input("n")
    name.title = "Name"
    g.append(name^)
    var opts: List[String] = ["Alpha", "Beta"]
    var pick = FormField.choose("p", opts)
    pick.title = "Pick"
    g.append(pick^)
    var ok = FormField.confirm_field("c")
    ok.title = "OK?"
    g.append(ok^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.set_width(w)
    return f^


def test_edge_tiny_widths() raises:
    """FORM-221: tiny widths must not crash (edge/width_*); the confirm
    buttons wrap at their spaces."""
    for w in [10, 5]:
        var f = _edge_widths_form(w)
        assert_equal(
            f.view(), _golden("edge/width_" + String(w) + ".stripped.golden"), String(w)
        )


def _typed_input(echo: Int, title: String, text: String) raises -> String:
    var g = List[FormField]()
    var f = FormField.input("k")
    f.title = title
    f.echo_mode = echo
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var form = Form(gs^)
    for cp in text.codepoint_slices():
        form.key(String(cp))
    return form.view()


def test_form_085_echo_modes() raises:
    """FORM-085: Password masks typed text, None hides it (goldens
    password_bool / echo_none)."""
    assert_equal(
        _typed_input(1, "Password", "******"),
        _golden("input/password_bool.stripped.golden"),
    )
    assert_equal(
        _typed_input(2, "Hidden", "secret"),
        _golden("input/echo_none.stripped.golden"),
    )


def test_form_087_inline_input() raises:
    """FORM-087, FORM-088: inline puts title, description and input on one
    row (goldens inline_w40_empty / inline_w40_typed, width 40)."""
    for typed in range(2):
        var g = List[FormField]()
        var f = FormField.input("k")
        f.title = "Input "
        f.prompt = ": "
        f.description = "Description"
        f.inline = True
        g.append(f^)
        var gs = List[List[FormField]]()
        gs.append(g^)
        var form = Form(gs^)
        if typed == 1:
            for cp in String("Huh").codepoint_slices():
                form.key(String(cp))
        var name = "input/inline_w40_empty.stripped.golden"
        if typed == 1:
            name = "input/inline_w40_typed.stripped.golden"
        assert_equal(form.view(40), _golden(name))


def test_form_086_char_limit_and_width() raises:
    """FORM-086, FORM-088: CharLimit truncates typing; a narrow form clips the
    placeholder (goldens charlimit_5, width_20)."""
    var g = List[FormField]()
    var f = FormField.input("k")
    f.title = "Code"
    f.text.char_limit = 5
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var form = Form(gs^)
    for cp in String("abcdefgh").codepoint_slices():
        form.key(String(cp))
    assert_equal(form.view(), _golden("input/charlimit_5.stripped.golden"))
    var g2 = List[FormField]()
    var f2 = FormField.input("w")
    f2.title = "Width"
    f2.placeholder = "placeholder text that is quite long indeed"
    g2.append(f2^)
    var gs2 = List[List[FormField]]()
    gs2.append(g2^)
    var form2 = Form(gs2^)
    form2.set_width(20)
    assert_equal(form2.view(), _golden("input/width_20.stripped.golden"))


def _text_form(title: String, limit: Int) -> Form:
    var g = List[FormField]()
    var f = FormField.textarea("k")
    f.title = title
    f.text.char_limit = limit
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_form_097_text_newline_keys_and_limit() raises:
    """FORM-097, FORM-099: alt+enter and ctrl+j insert newlines; CharLimit
    truncates (goldens multiline, charlimit_5)."""
    var f = _text_form("Poem", 0)
    for cp in String("roses are red").codepoint_slices():
        f.key(String(cp))
    f.key("alt+enter")
    for cp in String("violets are blue").codepoint_slices():
        f.key(String(cp))
    f.key("ctrl+j")
    for cp in String("end").codepoint_slices():
        f.key(String(cp))
    assert_equal(f.view(), _golden("text/multiline.stripped.golden"))
    var g = _text_form("Five", 5)
    for cp in String("abcdefgh").codepoint_slices():
        g.key(String(cp))
    assert_equal(g.view(), _golden("text/charlimit_5.stripped.golden"))


def test_form_093_line_numbers_and_wrap() raises:
    """FORM-093, FORM-099: line numbers and soft wrap (goldens line_numbers,
    long_line_wrap)."""
    var f = _text_form("Code", 0)
    f.groups[0][0].line_numbers = True
    f.key("a")
    f.key("ctrl+j")
    f.key("b")
    assert_equal(f.view(), _golden("text/line_numbers.stripped.golden"))
    var w = _text_form("Wrap", 0)
    for _ in range(12):
        for cp in String("lorem ipsum ").codepoint_slices():
            w.key(String(cp))
    assert_equal(w.view(), _golden("text/long_line_wrap.stripped.golden"))


def test_form_081_092_preset_value_and_static_placeholder() raises:
    """FORM-081: a bound accessor value is copied into the input; FORM-092:
    a static placeholder shows only while the value is empty."""
    var g = List[FormField]()
    var f = FormField.input("k")
    f.title = "First"
    f.placeholder = "hint"
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var form = Form(gs^)
    assert_true("> hint" in form.view())
    form.groups[0][0].text.value = "Bound value"
    assert_true("> Bound value" in form.view())
    assert_false("hint" in form.view())
    assert_equal(form.groups[0][0].value(), "Bound value")


def test_form_015_016_028_empty_form() raises:
    """FORM-015, FORM-016, FORM-028: a form with no groups has no errors,
    renders nothing and ignores keys."""
    var form = Form(List[List[FormField]]())
    assert_equal(len(form.errors()), 0)
    assert_equal(form.view(), "")
    form.key("enter")
    form.key("tab")
    assert_equal(form.view(), "")


def _select_form(title: String, inline: Bool, opts: List[String]) -> Form:
    var g = List[FormField]()
    var f = FormField.choose("k", opts)
    f.title = title
    f.inline = inline
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def _keys(mut f: Form, text: String):
    for cp in text.codepoint_slices():
        f.key(String(cp))


def test_form_110_115_select_filter_goldens() raises:
    """FORM-110, FORM-111, FORM-113, FORM-115: `/` filters, esc sets then clears the filter
    (goldens filter_active_empty/_e/_el, filter_set, filter_cleared,
    filter_no_matches)."""
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var f = _select_form("Color", False, colors)
    f.key("/")
    assert_equal(f.view(), _golden("select/filter_active_empty.stripped.golden"))
    _keys(f, "e")
    assert_equal(f.view(), _golden("select/filter_active_e.stripped.golden"))
    _keys(f, "l")
    assert_equal(f.view(), _golden("select/filter_active_el.stripped.golden"))
    f.key("esc")
    assert_equal(f.view(), _golden("select/filter_set.stripped.golden"))
    f.key("esc")
    assert_equal(f.view(), _golden("select/filter_cleared.stripped.golden"))
    var g = _select_form("Color", False, colors)
    g.key("/")
    _keys(g, "zz")
    assert_equal(g.view(), _golden("select/filter_no_matches.stripped.golden"))
    g.key("esc")
    assert_equal(g.view(), _golden("select/filter_no_matches_esc.stripped.golden"))


def test_form_119_inline_select_goldens() raises:
    """FORM-119, FORM-105: inline Select shows `← option →`, left/right move
    and wrap (goldens inline_initial/right/last/wrap/no_matches)."""
    var sizes: List[String] = ["Small", "Medium", "Large"]
    var f = _select_form("Size:", True, sizes)
    assert_equal(f.view(), _golden("select/inline_initial.stripped.golden"))
    f.key("right")
    assert_equal(f.view(), _golden("select/inline_right.stripped.golden"))
    f.key("right")
    assert_equal(f.view(), _golden("select/inline_last.stripped.golden"))
    f.key("right")
    assert_equal(f.view(), _golden("select/inline_wrap.stripped.golden"))
    var g = _select_form("Size:", True, sizes)
    g.key("/")
    _keys(g, "zz")
    assert_equal(g.view(), _golden("select/inline_no_matches.stripped.golden"))


def test_form_105_select_wraps_around() raises:
    """FORM-105, FORM-104, FORM-122: up on the first option wraps to the last
    and down on the last wraps to the first (goldens basic_initial,
    wrap_up_from_top, wrap_down_from_bottom)."""
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var f = _select_form("Color", False, colors)
    assert_equal(f.view(), _golden("select/basic_initial.stripped.golden"))
    f.key("up")
    assert_equal(f.view(), _golden("select/wrap_up_from_top.stripped.golden"))
    f.key("down")
    assert_equal(f.view(), _golden("select/wrap_down_from_bottom.stripped.golden"))


def _multi_form(limit: Int, min_selected: Int) -> Form:
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var g = List[FormField]()
    var f = FormField.multiple("k", colors)
    f.title = "Colors"
    f.multi.limit = limit
    f.multi.min_selected = min_selected
    f.err_text = "pick at least one"
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_form_131_135_multiselect_goldens() raises:
    """FORM-131, 132, 135, 140, 144, 183: up clamps, toggles, ctrl+a selects
    all / none (goldens basic_initial, up_clamps, two_toggled, select_all,
    select_none)."""
    var f = _multi_form(0, 0)
    assert_equal(f.view(), _golden("multiselect/basic_initial.stripped.golden"))
    f.key("up")
    assert_equal(f.view(), _golden("multiselect/up_clamps.stripped.golden"))
    for k in ["x", "down", "space", "down", "down"]:
        f.key(String(k))
    assert_equal(f.view(), _golden("multiselect/two_toggled.stripped.golden"))
    f.key("ctrl+a")
    assert_equal(f.view(), _golden("multiselect/select_all.stripped.golden"))
    f.key("ctrl+a")
    assert_equal(f.view(), _golden("multiselect/select_none.stripped.golden"))


def test_form_132_137_multiselect_limit_and_validation() raises:
    """FORM-132 limit refuses a third toggle; FORM-135 ctrl+a ignored with a
    limit; FORM-137 enter with nothing selected shows the error (goldens
    limit_2_refused, limit_ctrl_a_ignored, validation_error)."""
    var f = _multi_form(2, 0)
    for k in ["x", "down", "x", "down", "x"]:
        f.key(String(k))
    assert_equal(f.view(), _golden("multiselect/limit_2_refused.stripped.golden"))
    f.key("ctrl+a")
    assert_equal(f.view(), _golden("multiselect/limit_ctrl_a_ignored.stripped.golden"))
    var g = _multi_form(0, 1)
    g.key("enter")
    assert_equal(g.view(), _golden("multiselect/validation_error.stripped.golden"))


def test_form_138_142_multiselect_filter_goldens() raises:
    """FORM-110, FORM-134, FORM-138, FORM-139, FORM-142: `/` filters, enter sets the filter, a
    toggle works on the filtered list, esc clears; Filterable(false) ignores
    `/` (goldens filter_active_e, filter_set_e, filter_set_toggle,
    filter_cleared, filterable_false/true_slash_B)."""
    var f = _multi_form(0, 0)
    f.key("/")
    f.key("e")
    assert_equal(f.view(), _golden("multiselect/filter_active_e.stripped.golden"))
    f.key("enter")
    assert_equal(f.view(), _golden("multiselect/filter_set_e.stripped.golden"))
    f.key("x")
    assert_equal(f.view(), _golden("multiselect/filter_set_toggle.stripped.golden"))
    f.key("esc")
    assert_equal(f.view(), _golden("multiselect/filter_cleared.stripped.golden"))
    for on in range(2):
        var opts: List[String] = ["Foo", "Bar", "Baz"]
        var g = List[FormField]()
        var mf = FormField.multiple("k", opts)
        mf.title = "Which one?"
        mf.no_filter = on == 0
        g.append(mf^)
        var gs = List[List[FormField]]()
        gs.append(g^)
        var form = Form(gs^)
        form.key("/")
        form.key("B")
        var name = "multiselect/filterable_false_slash_B.stripped.golden"
        if on == 1:
            name = "multiselect/filterable_true_slash_B.stripped.golden"
        assert_equal(form.view(), _golden(name))


def _multi_with(title: String, opts: List[String], pre: List[Bool]) -> Form:
    var g = List[FormField]()
    var f = FormField.multiple("k", opts)
    f.title = title
    f.multi = MultiSelectState(opts, pre)
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_form_134_multiselect_duplicate_keys() raises:
    """FORM-134: options are matched by key, so both `Same` rows toggle
    (golden duplicate_keys_toggle_together)."""
    var dups: List[String] = ["Same", "Same", "Other"]
    var c = _multi_with("Dups", dups, List[Bool]())
    c.key("x")
    assert_equal(
        c.view(), _golden("multiselect/duplicate_keys_toggle_together.stripped.golden")
    )


def _confirm_form(title: String, yes: String, no: String, desc: String = "") -> Form:
    var g = List[FormField]()
    var f = FormField.confirm_field("k")
    f.title = title
    f.description = desc
    f.confirm.affirmative = yes
    f.confirm.negative = no
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_form_147_152_confirm_goldens() raises:
    """FORM-147, 148, 150, 151, 152, 218: labels, toggling, a missing negative
    and an untitled confirm (goldens default, toggle_left, toggle_left_right,
    custom_labels, description, no_negative, untitled)."""
    var a = _confirm_form("Are you sure?", "Yes", "No")
    assert_equal(a.view(), _golden("confirm/default.stripped.golden"))
    a.key("left")
    assert_equal(a.view(), _golden("confirm/toggle_left.stripped.golden"))
    a.key("right")
    assert_equal(a.view(), _golden("confirm/toggle_left_right.stripped.golden"))
    var b = _confirm_form("Proceed?", "Absolutely", "Nope")
    assert_equal(b.view(), _golden("confirm/custom_labels.stripped.golden"))
    var c = _confirm_form("Delete?", "Yes", "No", "This cannot be undone.")
    assert_equal(c.view(), _golden("confirm/description.stripped.golden"))
    var d = _confirm_form("Acknowledge", "OK", "")
    d.key("left")
    assert_equal(d.view(), _golden("confirm/no_negative.stripped.golden"))
    var e = _confirm_form("", "Yes", "No")
    assert_equal(e.view(), _golden("confirm/untitled.stripped.golden"))


def test_form_105_108_select_paging_goldens() raises:
    """FORM-105, 107, 108, FORM-116, 117: with a form height the Select scrolls
    by the minimum; G/g, ctrl+d/ctrl+u and end/home page (goldens page_h5_*,
    page_h10_*)."""
    var opts: List[String] = [
        "Qux",
        "Quux",
        "Foo",
        "Bar",
        "Baz",
        "Corge",
        "Grault",
        "Garply",
        "Waldo",
        "Fred",
        "Plugh",
        "Xyzzy",
        "Thud",
        "Norf",
        "Blip",
        "Flob",
        "Zorp",
        "Smurf",
        "Bloop",
        "Ping",
    ]
    var heights: List[Int] = [5, 10]
    for h in heights:
        var f = _select_form("Choose", False, opts)
        f.set_height(h)
        var keys: List[String] = [
            "",
            "G",
            "g",
            "ctrl+d",
            "ctrl+u",
            "ctrl+d",
            "end",
            "home",
        ]
        var counts: List[Int] = [0, 1, 1, 1, 10, 10, 1, 1]
        var names: List[String] = [
            "01_initial",
            "02_G_bottom",
            "03_g_top",
            "04_ctrl_d",
            "05_ctrl_u_x10",
            "06_ctrl_d_x10",
            "07_end",
            "08_home",
        ]
        for i in range(len(keys)):
            for _ in range(counts[i]):
                f.key(keys[i])
            assert_equal(
                f.view(),
                _golden(
                    "select/page_h" + String(h) + "_" + names[i] + ".stripped.golden"
                ),
            )


def test_form_131_143_multiselect_paging_goldens() raises:
    """FORM-131, 143: with a form height the MultiSelect pages like Select
    (goldens multiselect/page_h5_*, page_h10_*)."""
    var opts: List[String] = [
        "Qux",
        "Quux",
        "Foo",
        "Bar",
        "Baz",
        "Corge",
        "Grault",
        "Garply",
        "Waldo",
        "Fred",
        "Plugh",
        "Xyzzy",
        "Thud",
        "Norf",
        "Blip",
        "Flob",
        "Zorp",
        "Smurf",
        "Bloop",
        "Ping",
    ]
    var heights: List[Int] = [5, 10]
    for h in heights:
        var f = _multi_with("Choose", opts, List[Bool]())
        f.set_height(h)
        var keys: List[String] = [
            "",
            "G",
            "g",
            "ctrl+d",
            "ctrl+u",
            "ctrl+d",
            "end",
            "home",
        ]
        var counts: List[Int] = [0, 1, 1, 1, 10, 10, 1, 1]
        var names: List[String] = [
            "01_initial",
            "02_G_bottom",
            "03_g_top",
            "04_ctrl_d",
            "05_ctrl_u_x10",
            "06_ctrl_d_x10",
            "07_end",
            "08_home",
        ]
        for i in range(len(keys)):
            for _ in range(counts[i]):
                f.key(keys[i])
            assert_equal(
                f.view(),
                _golden(
                    "multiselect/page_h"
                    + String(h)
                    + "_"
                    + names[i]
                    + ".stripped.golden"
                ),
            )


def test_form_114_116_multiline_option_goldens() raises:
    """FORM-114, FORM-116, 122: multi-line option keys scroll by real line count
    (goldens select/multiline_h5_*, multiselect/multiline_h5_*)."""
    var opts: List[String] = [
        "Foo\nLine 2",
        "Bar\nLine 2",
        "Baz\nLine 2",
        "Ban\nLine 2",
    ]
    var s = _select_form("Which one?", False, opts)
    s.set_height(5)
    assert_equal(s.view(), _golden("select/multiline_h5_initial.stripped.golden"))
    s.key("down")
    assert_equal(s.view(), _golden("select/multiline_h5_down.stripped.golden"))
    s.key("down")
    s.key("down")
    assert_equal(s.view(), _golden("select/multiline_h5_last.stripped.golden"))
    var mopts: List[String] = ["Foo\nLine2", "Bar\nLine2", "Baz\nLine2", "Ban\nLine2"]
    var m = _multi_with("Which one?", mopts, List[Bool]())
    m.set_height(5)
    assert_equal(m.view(), _golden("multiselect/multiline_h5_initial.stripped.golden"))
    m.key("down")
    assert_equal(m.view(), _golden("multiselect/multiline_h5_j.stripped.golden"))
    m.key("x")
    assert_equal(m.view(), _golden("multiselect/multiline_h5_x.stripped.golden"))


def test_form_120_141_inline_blur_and_untitled_filter() raises:
    """FORM-120: a blurred inline Select shows just its label; FORM-141: the
    filter row of an untitled MultiSelect is not drawn (goldens inline_blurred,
    untitled_filter_hidden)."""
    var sizes: List[String] = ["Small", "Medium", "Large"]
    var g = List[FormField]()
    var sel = FormField.choose("s", sizes)
    sel.title = "Size:"
    sel.description = "desc"
    sel.inline = True
    g.append(sel^)
    var nxt = FormField.input("n")
    nxt.title = "Next"
    g.append(nxt^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.key("right")
    f.key("tab")
    assert_equal(f.view(), _golden("select/inline_blurred.stripped.golden"))
    var foo: List[String] = ["Foo", "Bar", "Baz"]
    var m = _multi_with("", foo, List[Bool]())
    m.key("/")
    m.key("B")
    m.key("a")
    assert_equal(
        m.view(), _golden("multiselect/untitled_filter_hidden.stripped.golden")
    )


def test_form_020_empty_form_completes_at_init() raises:
    """FORM-020: a form with no groups is Completed as soon as it starts."""
    var form = Form(List[List[FormField]]())
    _ = form.nav.init()
    assert_true(form.done())
    assert_equal(form.nav.state, STATE_COMPLETED)


def test_form_024_026_run_result() raises:
    """FORM-024: aborted/interrupted -> user aborted, killed -> timeout, any
    other error is prefixed; FORM-026: abort beats a cancelled context."""
    assert_equal(run_result(True, False, False, ""), "user aborted")
    assert_equal(run_result(False, True, False, ""), "user aborted")
    assert_equal(run_result(False, False, True, ""), "timeout")
    assert_equal(run_result(True, False, True, ""), "user aborted")
    assert_equal(run_result(False, False, False, "boom"), "huh: boom")
    assert_equal(run_result(False, False, False, ""), "")


def test_form_130_preselect_after_options_keeps_cursor() raises:
    """FORM-130: the cursor jumps to the first selected option only for
    selections known when options are set; `Value(&pre)` applied afterwards
    leaves it on the first option (golden preselect_value; huh
    field_multiselect.go selectOptions)."""
    var five: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var f = _multi_with("Colors", five, List[Bool]())
    f.groups[0][0].multi.on[1] = True
    f.groups[0][0].multi.on[4] = True
    assert_equal(f.view(), _golden("multiselect/preselect_value.stripped.golden"))
    var pre: List[Bool] = [False, True, False, False, True]
    var g = _multi_with("Colors", five, pre)
    assert_equal(g.groups[0][0].multi.cursor, 1)


def test_form_003_dumb_terminal() raises:
    """FORM-003: TERM=dumb builds the form at width 80 in accessible mode."""
    _ = setenv("TERM", "dumb", True)
    var dumb = Form(List[List[FormField]]())
    _ = setenv("TERM", "xterm-256color", True)
    var normal = Form(List[List[FormField]]())
    assert_true(dumb.accessible)
    assert_equal(dumb.width, 80)
    assert_false(normal.accessible)


def test_form_008_show_help_and_errors_reach_every_group() raises:
    """FORM-008: the form-level toggles apply to all groups."""
    var gs = List[List[FormField]]()
    for _ in range(3):
        var g = List[FormField]()
        g.append(FormField.input("k"))
        gs.append(g^)
    var f = Form(gs^)
    f.set_show_help(False)
    f.set_show_errors(False)
    for i in range(3):
        assert_false(f.show_help[i])
        assert_false(f.show_errors[i])
    f.set_show_help(True)
    assert_true(f.show_help[2])
    assert_false(f.show_errors[2])


def test_form_017_navigation_methods() raises:
    """FORM-017: next/prev group and field act like the matching messages."""
    var gs = List[List[FormField]]()
    for _ in range(3):
        var g = List[FormField]()
        g.append(FormField.input("a"))
        g.append(FormField.input("b"))
        gs.append(g^)
    var f = Form(gs^)
    assert_equal(f.nav.index, 0)
    f.next_field()
    assert_equal(f.nav.groups[0].index, 1)
    f.prev_field()
    assert_equal(f.nav.groups[0].index, 0)
    f.next_group()
    assert_equal(f.nav.index, 1)
    f.next_group()
    assert_equal(f.nav.index, 2)
    f.prev_group()
    assert_equal(f.nav.index, 1)


def test_form_162_accessible_note() raises:
    """FORM-162: an accessible Note prints its title and raw description,
    each only when present, and reads no input."""
    var a = String()
    accessible_note(a, "Title", "Some *raw* description")
    assert_equal(a, "Title\nSome *raw* description\n")
    var b = String()
    accessible_note(b, "", "only description")
    assert_equal(b, "only description\n")
    var c = String()
    accessible_note(c, "only title", "")
    assert_equal(c, "only title\n")
    var d = String()
    accessible_note(d, "", "")
    assert_equal(d, "")


def _input_form(title: String, desc: String = "") -> Form:
    var g = List[FormField]()
    var f = FormField.input("k")
    f.title = title
    f.description = desc
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def _type(mut f: Form, text: String):
    for cp in text.codepoint_slices():
        f.key(String(cp))


def test_form_031_raw_height_is_content_header_footer() raises:
    """FORM-031: raw group height = content rows + header rows + footer rows."""
    var f = _input_form("Name")
    assert_equal(f._raw_rows(0, 0), 2)
    assert_equal(f.raw_height(0), 2 + 1)  # content + the help footer
    f.titles[0] = "Group"
    assert_equal(f.raw_height(0), 2 + 1 + 1)
    f.descriptions[0] = "line one\nline two"
    assert_equal(f.raw_height(0), 2 + 3 + 1)
    f.show_help[0] = False
    assert_equal(f.raw_height(0), 2 + 3)


def test_form_178_validators_show_only_the_message() raises:
    """FORM-178: a validator runs on the field's typed value and the form
    shows only its message string (a rejected select, an empty input)."""
    var g = List[FormField]()
    var opts: List[String] = ["bad", "good"]
    var sel = FormField.choose("s", opts)
    sel.title = "Pick"
    sel.select.reject.append(0)
    sel.err_text = "that one is bad"
    g.append(sel^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var f = Form(gs^)
    f.key("enter")
    assert_true("that one is bad" in f.view())
    assert_equal(len(f.errors()), 1)
    f.key("down")
    f.key("enter")
    assert_equal(f.groups[0][0].value(), "good")
    assert_equal(len(f.errors()), 0)
    var h = _input_form("Name")
    h.groups[0][0].text.min_len = 1
    h.key("enter")
    assert_true("input cannot be empty" in h.view())
    assert_equal(h.errors()[0], "k")


def test_form_080_091_input_goldens() raises:
    """FORM-080, FORM-082, FORM-083, FORM-089, FORM-091, FORM-092, FORM-174: typing, backspace, a custom
    prompt, title/description/placeholder, error clearing, min length and
    wide placeholders (goldens input/*)."""
    var a = _input_form("")
    _type(a, "Huh")
    assert_equal(a.view(), _golden("input/typed_huh.stripped.golden"))

    var b = _input_form("Edit")
    _type(b, "hello")
    b.key("left")
    b.key("left")
    assert_equal(b.view(), _golden("input/cursor_moved_left.stripped.golden"))
    var b2 = _input_form("Edit")
    _type(b2, "hello")
    b2.key("backspace")
    b2.key("backspace")
    assert_equal(b2.view(), _golden("input/backspace.stripped.golden"))

    var c = _input_form("Shell")
    c.groups[0][0].prompt = "$ "
    _type(c, "ls -la")
    assert_equal(c.view(), _golden("input/custom_prompt.stripped.golden"))

    var d = _input_form("Name", "Your full name.")
    d.groups[0][0].placeholder = "Jane Doe"
    assert_equal(d.view(), _golden("input/title_desc_placeholder.stripped.golden"))
    _type(d, "Ada Lovelace")
    assert_equal(d.view(), _golden("input/title_desc_typed.stripped.golden"))

    var e = _input_form("Name")
    e.groups[0][0].text.min_len = 1
    e.key("enter")
    assert_true(len(e.errors()) == 1)
    e.key("a")
    assert_equal(
        e.view(), _golden("input/validation_error_cleared_on_key.stripped.golden")
    )

    var f = _input_form("Word")
    f.groups[0][0].text.min_len = 5
    _type(f, "héll")
    f.key("enter")
    assert_equal(f.view(), _golden("input/validation_minlength.stripped.golden"))


def test_form_075_input_suggestions_goldens() raises:
    """FORM-075, 089, 090: the first extending suggestion shows, ctrl+e
    accepts it, and the help lists the binding (goldens suggestions,
    suggestion_accepted)."""
    var f = _input_form("Fruit")
    f.groups[0][0].suggestion_list = ["apple", "apricot", "banana"]
    _type(f, "ap")
    assert_equal(f.view(), _golden("input/suggestions.stripped.golden"))
    f.key("ctrl+e")
    assert_equal(f.view(), _golden("input/suggestion_accepted.stripped.golden"))


def test_form_149_confirm_y_and_blur_validation_goldens() raises:
    """FORM-149, FORM-052, FORM-033: y accepts and advances; n moves on
    without validating, blur then validates and the group blocks (goldens
    accept_y_advances, validation_on_blur, validation_on_blur_blocked)."""
    var g1 = List[FormField]()
    var c1 = FormField.confirm_field("a")
    c1.title = "First?"
    g1.append(c1^)
    var c2 = FormField.confirm_field("b")
    c2.title = "Second?"
    g1.append(c2^)
    var gs1 = List[List[FormField]]()
    gs1.append(g1^)
    var f1 = Form(gs1^)
    f1.key("y")
    assert_equal(f1.view(), _golden("confirm/accept_y_advances.stripped.golden"))

    var g2 = List[FormField]()
    var agree = FormField.confirm_field("agree")
    agree.title = "Agree?"
    agree.confirm.reject_value = 0
    agree.err_text = "you must agree"
    g2.append(agree^)
    var nxt = FormField.input("n")
    nxt.title = "Next"
    g2.append(nxt^)
    var gs2 = List[List[FormField]]()
    gs2.append(g2^)
    var f2 = Form(gs2^)
    f2.key("n")
    assert_equal(f2.view(), _golden("confirm/validation_on_blur.stripped.golden"))
    f2.key("enter")
    assert_equal(
        f2.view(), _golden("confirm/validation_on_blur_blocked.stripped.golden")
    )


def test_form_096_text_validation_goldens() raises:
    """FORM-096, FORM-100: Text validates on tab and shift+tab and stays put
    (goldens text/validation_error, validation_error_prev)."""
    for prev in range(2):
        var f = _text_form("Required", 0)
        f.groups[0][0].text.min_len = 1
        f.key("shift+tab" if prev == 1 else "tab")
        var name = "text/validation_error.stripped.golden"
        if prev == 1:
            name = "text/validation_error_prev.stripped.golden"
        assert_equal(f.view(), _golden(name))


def _note_groups(names: List[String]) -> Form:
    var gs = List[List[FormField]]()
    for n in names:
        var g = List[FormField]()
        var f = FormField.note()
        f.description = n
        g.append(f^)
        gs.append(g^)
    return Form(gs^)


def test_form_019_035_040_hide_and_empty_group_goldens() raises:
    """FORM-019, 035, 037, 038: hidden groups are skipped on init and by
    next/prev group; the last group hidden makes next_group submit (goldens
    hide_group_*, hide_middle_*, prev_group_02_back_on_bar)."""
    var four: List[String] = ["Foo", "Bar", "Baz", "Qux"]
    var f = _note_groups(four)
    f.hide_group(0)
    f.hide_group(3)
    assert_equal(f.view(), _golden("navigation/hide_group_01_init.stripped.golden"))
    f.prev_group()
    assert_equal(f.view(), _golden("navigation/hide_group_02_prev.stripped.golden"))
    f.next_group()
    assert_equal(f.view(), _golden("navigation/hide_group_03_next.stripped.golden"))
    f.next_group()
    assert_true(f.done())
    assert_equal(f.view(), "")

    var three: List[String] = ["Bar", "Foo", "Baz"]
    var m = _note_groups(three)
    m.hide_group(1)
    assert_equal(m.view(), _golden("navigation/hide_middle_01_init.stripped.golden"))
    m.next_group()
    assert_equal(m.view(), _golden("navigation/hide_middle_02_next.stripped.golden"))

    var p = _note_groups(three)
    p.next_group()
    p.next_group()
    assert_equal(p.view(), _golden("navigation/prev_group_01_on_baz.stripped.golden"))
    p.prev_group()
    p.prev_group()
    assert_equal(
        p.view(), _golden("navigation/prev_group_02_back_on_bar.stripped.golden")
    )


def test_form_047_189_dynamic_help_and_skippable_note_goldens() raises:
    """FORM-047: the help follows the field's position; FORM-156, FORM-189: a
    Note between Inputs renders blurred (goldens dynamic_help_*,
    note/skippable_between_inputs)."""
    var g = List[FormField]()
    for i in range(3):
        var f = FormField.input("f" + String(i))
        f.title = "Dynamic Help"
        g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    var h = Form(gs^)
    assert_equal(h.view(), _golden("navigation/dynamic_help_first.stripped.golden"))
    h.key("enter")
    assert_equal(h.view(), _golden("navigation/dynamic_help_middle.stripped.golden"))
    h.key("enter")
    assert_equal(h.view(), _golden("navigation/dynamic_help_last.stripped.golden"))

    var g2 = List[FormField]()
    var before = FormField.input("b")
    before.title = "Before"
    g2.append(before^)
    var note = FormField.note()
    note.title = "Info"
    note.description = "A note in the middle"
    g2.append(note^)
    var after = FormField.input("a")
    after.title = "After"
    g2.append(after^)
    var gs2 = List[List[FormField]]()
    gs2.append(g2^)
    var n = Form(gs2^)
    assert_equal(n.view(), _golden("note/skippable_between_inputs.stripped.golden"))


def test_form_106_select_filter_types_jk() raises:
    """FORM-106: j and k are typed into the filter while filtering (golden
    select/filter_jk_typed)."""
    var colors: List[String] = ["Red", "Green", "Blue", "Yellow", "Purple"]
    var f = _select_form("Color", False, colors)
    f.key("/")
    f.key("j")
    f.key("k")
    assert_equal(f.view(), _golden("select/filter_jk_typed.stripped.golden"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
