"""Coverage gaps for issues #54-#58 (part A): key maps, spinner run
outcomes, eval apply, nav focus order, file picker keys and errors, confirm
help labels, layout default, selects (FORM-043, 048, 065, 090, 117, 118, 124,
151, 166-169, 180-185, 196, 230, 231, 233).

Not covered because the port does not model them are listed in the PR."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.bubbles.key import Binding
from tui.huh.eval import Eval
from tui.huh.filepicker import FileEntry, FilePickerState, english_list
from tui.huh.form import Form, FormField
from tui.huh.helpfooter import HF_CONFIRM, HelpCtx, help_footer
from tui.huh.keymap import KeyMap, new_default_keymap
from tui.huh.layout import Layout
from tui.huh.nav import NavGroup, NAV_NONE
from tui.huh.select import SelectState
from tui.huh.spinner import HuhSpinner


def _keys(m: KeyMap, s: String, n: String) -> String:
    return "|".join(m.get(s, n).keys())


def _opts(*names: String) -> List[String]:
    var o = List[String]()
    for n in names:
        o.append(n)
    return o^


def _form1(var f: FormField) -> Form:
    var g = List[FormField]()
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


# ---- key maps ---------------------------------------------------------


def test_form_180_input_keys() raises:
    """FORM-180: Input AcceptSuggestion, Prev, Next, Submit."""
    var m = new_default_keymap()
    assert_equal(_keys(m, "Input", "AcceptSuggestion"), "ctrl+e")
    assert_equal(_keys(m, "Input", "Prev"), "shift+tab")
    assert_equal(_keys(m, "Input", "Next"), "enter|tab")
    assert_equal(m.get("Input", "Next").help().key, "enter")
    assert_equal(m.get("Input", "Next").help().desc, "next")
    assert_equal(_keys(m, "Input", "Submit"), "enter")


def test_form_181_text_keys() raises:
    """FORM-181: Text Next, NewLine, Editor."""
    var m = new_default_keymap()
    assert_equal(_keys(m, "Text", "Next"), "tab|enter")
    assert_equal(_keys(m, "Text", "NewLine"), "alt+enter|ctrl+j")
    assert_equal(_keys(m, "Text", "Editor"), "ctrl+e")


def test_form_182_select_keys() raises:
    """FORM-182: Select movement, filter and paging bindings."""
    var m = new_default_keymap()
    assert_equal(_keys(m, "Select", "Up"), "up|k|ctrl+k|ctrl+p")
    assert_equal(_keys(m, "Select", "Down"), "down|j|ctrl+j|ctrl+n")
    assert_equal(_keys(m, "Select", "Left"), "h|left")
    assert_false(m.get("Select", "Left").enabled())
    assert_equal(_keys(m, "Select", "Right"), "l|right")
    assert_false(m.get("Select", "Right").enabled())
    assert_equal(_keys(m, "Select", "Filter"), "/")
    assert_false(m.get("Select", "SetFilter").enabled())
    assert_false(m.get("Select", "ClearFilter").enabled())
    assert_equal(_keys(m, "Select", "HalfPageUp"), "ctrl+u")
    assert_equal(_keys(m, "Select", "HalfPageDown"), "ctrl+d")
    assert_equal(_keys(m, "Select", "GotoTop"), "home|g")
    assert_equal(_keys(m, "Select", "GotoBottom"), "end|G")
    assert_equal(m.get("Select", "Next").help().desc, "select")


def test_form_183_multiselect_keys() raises:
    """FORM-183: MultiSelect toggle, movement without ctrl+k/j, select all."""
    var m = new_default_keymap()
    assert_equal(_keys(m, "MultiSelect", "Toggle"), "space|x")
    assert_equal(m.get("MultiSelect", "Toggle").help().key, "x")
    assert_equal(m.get("MultiSelect", "Toggle").help().desc, "toggle")
    assert_equal(_keys(m, "MultiSelect", "Up"), "up|k|ctrl+p")
    assert_equal(_keys(m, "MultiSelect", "Down"), "down|j|ctrl+n")
    assert_equal(_keys(m, "MultiSelect", "SelectAll"), "ctrl+a")
    assert_equal(_keys(m, "MultiSelect", "SelectNone"), "ctrl+a")
    assert_false(m.get("MultiSelect", "SelectNone").enabled())
    assert_equal(m.get("MultiSelect", "Next").help().desc, "confirm")


def test_form_184_filepicker_keys() raises:
    """FORM-184: Open l/right/enter, Next tab only, Close disabled, the
    navigation bindings start disabled."""
    var m = new_default_keymap()
    assert_equal(_keys(m, "FilePicker", "Open"), "l|right|enter")
    assert_equal(_keys(m, "FilePicker", "Next"), "tab")
    assert_equal(_keys(m, "FilePicker", "Close"), "esc")
    assert_false(m.get("FilePicker", "Close").enabled())
    assert_false(m.get("FilePicker", "Up").enabled())
    assert_false(m.get("FilePicker", "Down").enabled())
    assert_false(m.get("FilePicker", "Select").enabled())
    assert_false(m.get("FilePicker", "Back").enabled())
    assert_true(m.get("FilePicker", "Open").enabled())


def test_form_185_confirm_and_quit_keys() raises:
    """FORM-185: Confirm Toggle/Accept/Reject and the form-level Quit."""
    var m = new_default_keymap()
    assert_equal(_keys(m, "Confirm", "Toggle"), "h|l|right|left")
    assert_equal(m.get("Confirm", "Toggle").help().key, "←/→")
    assert_equal(m.get("Confirm", "Toggle").help().desc, "toggle")
    assert_equal(_keys(m, "Confirm", "Accept"), "y|Y")
    assert_equal(_keys(m, "Confirm", "Reject"), "n|N")
    assert_equal(_keys(m, "Form", "Quit"), "ctrl+c")


def test_form_090_keymap_accept_suggestion_reaches_input() raises:
    """FORM-090: the form's key map drives the Input accept-suggestion key."""
    var f = FormField.input("cmd")
    f.suggestion_list = _opts("install", "init")
    var form = _form1(f^)
    var km = new_default_keymap()
    var i = km.index_of("Input", "AcceptSuggestion")
    km.bindings[i].set_keys(_opts("ctrl+y"))
    form.with_keymap(km^)
    form.key("i")
    form.key("n")
    form.key("ctrl+y")
    assert_equal(form.groups[0][0].value(), "install")


# ---- spinner ------------------------------------------------------------


def test_form_230_run_nothing_and_cancelled() raises:
    """FORM-230: no context and no action succeeds at once; an already
    cancelled context returns its error before anything is drawn."""
    var s = HuhSpinner()
    var out = String()
    assert_equal(s.run_accessible(out, False, "", False, ""), "")
    assert_equal(out, "")
    assert_equal(
        s.run_accessible(out, True, "context canceled", False, ""),
        "context canceled",
    )
    assert_equal(out, "")


def test_form_231_action_error_returned() raises:
    """FORM-231: the action's error comes back from run."""
    var s = HuhSpinner()
    var out = String()
    assert_equal(s.run_accessible(out, True, "", True, "boom"), "boom")


def test_form_233_accessible_hides_and_shows_cursor() raises:
    """FORM-233: hide cursor, title without `...`, `...`, show cursor."""
    var s = HuhSpinner()
    s.set_title("Working...")
    var o = s.accessible_output()
    assert_true(o.startswith("\x1b[?25l"))
    assert_true(o.endswith("...\x1b[?25h"))
    assert_true(o.find("Working").or_else(-1) >= 0)
    assert_equal(o.count("..."), 1)


# ---- eval, nav, layout -------------------------------------------------


def test_form_065_apply_stores_value_cache_and_clears_loading() raises:
    """FORM-065: applying a result sets val, cache[hash] and loading=false."""
    var e = Eval(7)
    e.set_fn()
    assert_true(e.begin_update(5))
    assert_true(e.loading)
    assert_true(e.apply(7, 5, "x"))
    assert_equal(e.val, "x")
    assert_equal(e.cache[5], "x")
    assert_false(e.loading)


def test_form_043_blur_then_focus() raises:
    """FORM-043: moving between fields blurs the old one and focuses the
    new one."""
    var skips = List[Bool]()
    skips.append(False)
    skips.append(False)
    var g = NavGroup(skips^)
    g.active = True
    _ = g.init()
    assert_equal(g.focus_count, 1)
    assert_equal(g.blur_count, 0)
    assert_equal(g.next_field(), NAV_NONE)
    assert_equal(g.blur_count, 1)
    assert_equal(g.focus_count, 2)
    assert_equal(g.focused, 1)


def test_form_196_default_layout() raises:
    """FORM-196: the default layout shows the selected group at form width."""
    var l = Layout()
    assert_equal(l.group_width(80), 80)
    var v = l.visible_groups(2, 5)
    assert_equal(len(v), 1)
    assert_equal(v[0], 2)


# ---- select -------------------------------------------------------------


def test_form_124_filtering_state() raises:
    """FORM-124: starting the filter puts the select in filter mode."""
    var s = SelectState(_opts("a", "b"))
    assert_false(s.filtering)
    s.start_filter()
    assert_true(s.filtering)


def test_form_048_filter_state_survives_position() raises:
    """FORM-048: position is derived data, so it cannot disturb a select
    that is filtering."""
    var f = FormField.choose("c", _opts("apple", "banana"))
    var form = _form1(f^)
    form.key("/")
    form.key("b")
    var p = form.nav.position(0, 0)
    assert_true(p.is_first())
    assert_true(form.groups[0][0].select.filtering)
    assert_equal(form.groups[0][0].select.filter, "b")


def test_form_117_viewport_height_reserves_title_rows() raises:
    """FORM-117: viewport = max(1, height - title rows - description rows)
    (the group footer row is taken off first, FORM-056)."""
    var f = FormField.choose("c", _opts("a", "b", "c", "d", "e", "f", "g", "h"))
    f.title = "T"
    f.description = "D"
    var form = _form1(f^)
    form.set_height(10)
    assert_equal(form.groups[0][0].select.height, 10 - 1 - 2)
    var g = FormField.choose("c", _opts("a", "b"))
    var form2 = _form1(g^)
    form2.set_height(1)
    assert_equal(form2.groups[0][0].select.height, 1)


def test_form_118_width_applies_immediately_and_on_resize() raises:
    """FORM-118: set_width takes effect at once and fixes later resizes."""
    var f = FormField.choose("c", _opts("x"))
    f.title = "T"
    var form = _form1(f^)
    form.set_width(30)
    assert_equal(form.width, 30)
    form.window_size(100, 40)
    assert_equal(form.width, 30)


# ---- confirm ------------------------------------------------------------


def test_form_151_confirm_help_shows_button_labels() raises:
    """FORM-151: Accept and Reject help read `y Yes` and `n No`."""
    var ctx = HelpCtx(True, True)
    ctx.yes = "Yes"
    ctx.no = "No"
    var h = help_footer(HF_CONFIRM, ctx)
    assert_true(h.find("y Yes").or_else(-1) >= 0)
    assert_true(h.find("n No").or_else(-1) >= 0)
    ctx.yes = "Sure"
    ctx.no = "Nope"
    var h2 = help_footer(HF_CONFIRM, ctx)
    assert_true(h2.find("y Sure").or_else(-1) >= 0)
    assert_true(h2.find("n Nope").or_else(-1) >= 0)


# ---- file picker --------------------------------------------------------


def _picker_form() -> Form:
    var d = Dict[String, List[FileEntry]]()
    var root = List[FileEntry]()
    root.append(FileEntry("a.go", False, "-rw-r--r--"))
    root.append(FileEntry("b.txt", False, "-rw-r--r--"))
    d["."] = root^
    var f = FormField.filepicker("f")
    f.fp = FilePickerState(".", d^)
    f.fp.allowed_types = _opts(".go", ".mod", ".sum")
    var g = List[FormField]()
    g.append(f^)
    g.append(FormField.input("after"))
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def test_form_166_open_keys_enter_picking() raises:
    """FORM-166: l, right and enter open the picker; picking zooms."""
    for k in _opts("l", "right", "enter"):
        var f = _picker_form()
        assert_false(f.groups[0][0].fp.picking)
        f.key(k)
        assert_true(f.groups[0][0].fp.picking, k)


def test_form_167_close_next_prev_leave_picking() raises:
    """FORM-167: esc and tab leave picking and go to the next field; shift+tab
    leaves picking and goes back."""
    var f = _picker_form()
    f.key("enter")
    f.key("esc")
    assert_false(f.groups[0][0].fp.picking)
    assert_equal(f.nav.groups[0].index, 1)
    var g = _picker_form()
    g.key("enter")
    g.key("tab")
    assert_false(g.groups[0][0].fp.picking)
    assert_equal(g.nav.groups[0].index, 1)
    var h = _picker_form()
    h.key("tab")  # to the input
    h.key("shift+tab")  # back to the picker
    h.key("enter")
    h.key("shift+tab")
    assert_false(h.groups[0][0].fp.picking)


def test_form_168_select_allowed_and_disallowed() raises:
    """FORM-168: an allowed file is stored and moves on; a disallowed one
    sets `<a, b, and c> files only`."""
    var f = _picker_form()
    f.key("enter")
    f.key("down")  # b.txt
    f.key("enter")
    assert_true(f.groups[0][0].fp.picking)
    assert_equal(f.groups[0][0].fp.err, ".go, .mod, and .sum files only")
    f.key("up")
    f.key("enter")  # a.go
    assert_false(f.groups[0][0].fp.picking)
    assert_equal(f.groups[0][0].value(), "a.go")
    assert_equal(f.nav.groups[0].index, 1)
    assert_equal(english_list(_opts("a")), "a")
    assert_equal(english_list(_opts("a", "b")), "a and b")
    assert_equal(english_list(_opts("a", "b", "c")), "a, b, and c")


def test_form_169_update_clears_error() raises:
    """FORM-169: each update starts by clearing the error."""
    var f = _picker_form()
    f.key("enter")
    f.key("down")
    f.key("enter")
    assert_true(f.groups[0][0].fp.err != "")
    f.key("up")
    assert_equal(f.groups[0][0].fp.err, "")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
