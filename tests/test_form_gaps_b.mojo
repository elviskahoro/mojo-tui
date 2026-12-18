"""Coverage gaps for issues #54-#58 (part B): dynamic properties, embedding,
spinner loading, options (FORM-011, 056, 068, 072, 073, 076, 077, 078, 125,
127, 152, 211, 212, 213, 215, 219, 237)."""

from std.testing import TestSuite, assert_equal, assert_true, assert_false

from tui.huh.form import Form, FormField
from tui.huh.helpfooter import HF_INPUT, HelpCtx, help_bindings
from tui.huh.nav import STATE_ABORTED, STATE_COMPLETED
from tui.huh.option import HuhOption, new_option, new_options
from tui.huh.select import SelectState


def _opts(*names: String) -> List[String]:
    var o = List[String]()
    for n in names:
        o.append(n)
    return o^


def _one(var f: FormField) -> Form:
    var g = List[FormField]()
    g.append(f^)
    var gs = List[List[FormField]]()
    gs.append(g^)
    return Form(gs^)


def _rows(v: String) -> List[String]:
    var o = List[String]()
    for p in v.split("\n"):
        o.append(String(p))
    return o^


# ---- layout and sizes ---------------------------------------------------


def test_form_011_layout_does_not_resplit_widths() raises:
    """FORM-011: the layout is chosen per view call; it never rewrites the
    width given earlier."""
    var f = FormField.input("a")
    var form = _one(f^)
    form.set_width(60)
    _ = form.view_columns(2, 60)
    _ = form.view_stack(60)
    assert_equal(form.width, 60)
    form.window_size(100, 30)
    assert_equal(form.width, 60)


def test_form_056_tall_select_is_clamped_by_height() raises:
    """FORM-056: with a height set, a select taller than it scrolls inside
    the remaining rows (header/footer excluded)."""
    var ks = List[String]()
    for i in range(30):
        ks.append("opt" + String(i))
    var f = FormField.choose("c", ks)
    f.title = "T"
    var form = _one(f^)
    form.set_height(10)
    assert_equal(form.groups[0][0].select.height, 10 - 1 - 1)
    var v = form.view()
    var shown = 0
    for r in _rows(v):
        if r.find("opt").or_else(-1) >= 0:
            shown += 1
    assert_equal(shown, 8)  # window of options, not all 30


def test_form_125_width_and_height_wrap_field() raises:
    """FORM-125: a field laid out at width W with height H renders no row
    wider than W."""
    var f = FormField.choose("c", _opts("alpha", "beta", "gamma"))
    f.title = "A rather long title that should wrap at the width"
    var form = _one(f^)
    form.set_width(24)
    form.set_height(8)
    for r in _rows(form.view()):
        assert_true(r.count_codepoints() <= 24, r)


# ---- loading spinner ----------------------------------------------------


def test_form_072_loading_spinner_after_25ms() raises:
    """FORM-072: `<Line frame> Loading...` only after 25 ms."""
    var f = FormField.choose("c", _opts("a", "b"))
    var form = _one(f^)
    form.set_loading(0, 0, 25, 0)
    assert_true(form.view().find("Loading...").or_else(-1) < 0)
    form.set_loading(0, 0, 26, 0)
    assert_true(form.view().find("| Loading...").or_else(-1) >= 0)
    form.set_loading(0, 0, 26, 1)
    assert_true(form.view().find("/ Loading...").or_else(-1) >= 0)


def test_form_073_ticks_only_while_loading() raises:
    """FORM-073: the spinner frame only matters while loading; clearing the
    state shows the options again and ignores the frame."""
    var f = FormField.choose("c", _opts("a", "b"))
    var form = _one(f^)
    form.set_loading(0, 0, 40, 2)
    assert_true(form.view().find("- Loading...").or_else(-1) >= 0)
    form.set_loading(0, 0, -1, 3)
    var v = form.view()
    assert_true(v.find("Loading...").or_else(-1) < 0)
    assert_true(v.find("> a").or_else(-1) >= 0)


# ---- dynamic properties -------------------------------------------------


def test_form_068_dynamic_title_reserves_row() raises:
    """FORM-068: a dynamic title reserves its row while the value is empty."""
    var f = FormField.input("a")
    f.dyn_title = "{x}"
    var form = _one(f^)
    form.set_binding("x", "")
    var with_fn = len(_rows(form.view()))
    var g = FormField.input("a")
    var plain = len(_rows(_one(g^).view()))
    assert_equal(with_fn, plain + 1)


def test_form_076_text_dynamic_properties() raises:
    """FORM-076: Text supports placeholder, title and description funcs."""
    var t = FormField.textarea("t")
    t.dyn_title = "Hi {x}"
    t.dyn_desc = "d {x}"
    t.dyn_placeholder = "p {x}"
    var form = _one(t^)
    form.set_binding("x", "1")
    assert_equal(form.groups[0][0].title, "Hi 1")
    assert_equal(form.groups[0][0].description, "d 1")
    assert_equal(form.groups[0][0].placeholder, "p 1")
    form.set_binding("x", "2")
    assert_equal(form.groups[0][0].title, "Hi 2")
    assert_equal(form.groups[0][0].placeholder, "p 2")


def test_form_077_note_dynamic_title_description() raises:
    """FORM-077: Note supports title and description funcs."""
    var n = FormField.note()
    n.dyn_title = "T {x}"
    n.dyn_desc = "D {x}"
    var form = _one(n^)
    form.set_binding("x", "a")
    assert_equal(form.groups[0][0].title, "T a")
    assert_equal(form.groups[0][0].description, "D a")
    var v = form.view()
    assert_true(v.find("T a").or_else(-1) >= 0)
    assert_true(v.find("D a").or_else(-1) >= 0)


def test_form_078_select_dynamic_example() raises:
    """FORM-078: when the binding changes, titles, descriptions and options
    are recomputed and the select value follows the first new option."""
    var f = FormField.choose("c", _opts("x"))
    f.dyn_title = "Pick {k}"
    f.dyn_desc = "for {k}"
    f.dyn_options = _opts("{k}-one", "{k}-two")
    var form = _one(f^)
    form.set_binding("k", "A")
    assert_equal(form.groups[0][0].title, "Pick A")
    assert_equal(form.groups[0][0].description, "for A")
    assert_equal(form.groups[0][0].value(), "A-one")
    form.set_binding("k", "B")
    assert_equal(form.groups[0][0].title, "Pick B")
    assert_equal(form.groups[0][0].value(), "B-one")
    assert_equal(len(form.groups[0][0].select.keys), 2)


# ---- confirm, embedding -------------------------------------------------


def test_form_152_confirm_layout() raises:
    """FORM-152: title, description, a blank row, then the buttons row."""
    var c = FormField.confirm_field("k")
    c.title = "Sure?"
    c.description = "desc"
    var form = _one(c^)
    var r = _rows(form.view())
    assert_true(r[0].find("Sure?").or_else(-1) >= 0)
    assert_true(r[1].find("desc").or_else(-1) >= 0)
    assert_equal(String(r[2].replace("┃", "").strip()), "")
    assert_true(r[3].find("Yes").or_else(-1) >= 0)
    assert_true(r[3].find("No").or_else(-1) >= 0)


def test_form_211_single_field_run_hides_help() raises:
    """FORM-211: running a field is a one-group form with help hidden."""
    var f = FormField.input("a")
    var form = _one(f^)
    form.set_show_help(False)
    assert_true(form.view().find("enter submit").or_else(-1) < 0)
    var g = FormField.input("a")
    assert_true(_one(g^).view().find("enter submit").or_else(-1) >= 0)


def test_form_212_213_embedded_host_drives_form() raises:
    """FORM-212/213: the host forwards messages and reads the state; finishing
    or aborting only changes `nav.state` (no program is quit)."""
    var f = FormField.input("a")
    var form = _one(f^)
    assert_false(form.done())
    form.key("x")
    form.key("enter")
    assert_true(form.done())
    assert_equal(form.nav.state, STATE_COMPLETED)
    var g = FormField.input("a")
    var form2 = _one(g^)
    form2.key("ctrl+c")
    assert_equal(form2.nav.state, STATE_ABORTED)
    assert_equal(form2.view(), "")


def test_form_215_hosts_draw_their_own_footer() raises:
    """FORM-215: with built-in help/errors off, errors() and the help
    bindings are available to the host."""
    var f = FormField.input("a")
    f.text.min_len = 1
    var form = _one(f^)
    form.set_show_help(False)
    form.set_show_errors(False)
    form.key("enter")
    assert_equal(len(form.errors()), 1)
    assert_equal(form.errors()[0], "a")
    var b = help_bindings(HF_INPUT, HelpCtx(True, True))
    assert_true(len(b) > 0)
    assert_equal(b[0].help().desc, "submit")


def test_form_219_title_or_description_alone_renders() raises:
    """FORM-219: every field kind shows a lone title or lone description."""
    for kind in range(6):
        for which in range(2):
            var f: FormField
            if kind == 0:
                f = FormField.input("k")
            elif kind == 1:
                f = FormField.choose("k", _opts("a"))
            elif kind == 2:
                f = FormField.multiple("k", _opts("a"))
            elif kind == 3:
                f = FormField.confirm_field("k")
            elif kind == 4:
                f = FormField.textarea("k")
            else:
                f = FormField.note()
            if which == 0:
                f.title = "OnlyTitle"
            else:
                f.description = "OnlyDesc"
            var v = _one(f^).view()
            assert_true(
                v.find("OnlyTitle" if which == 0 else "OnlyDesc").or_else(-1) >= 0
            )


# ---- options and select equality ---------------------------------------


def test_form_127_select_by_value_picks_first_equal() raises:
    """FORM-127: choosing by equality lands on the first equal option."""
    var s = SelectState(_opts("a", "b", "b", "c"))
    assert_true(s.set_value("b"))
    assert_equal(s.selected, 1)
    assert_equal(s.value, 1)
    assert_false(s.set_value("zzz"))
    assert_equal(s.selected, 1)


def test_form_237_options() raises:
    """FORM-237: new_options keys by string form, new_option sets both,
    `with_selected` returns a flagged copy, string is the key."""
    var os = new_options(_opts("x", "y"))
    assert_equal(os[0].key, "x")
    assert_equal(os[1].value, "y")
    var o = new_option("Label", "v")
    assert_equal(o.key, "Label")
    assert_equal(o.value, "v")
    assert_false(o.selected)
    var s = o.with_selected(True)
    assert_true(s.selected)
    assert_false(o.selected)
    assert_equal(s.string(), "Label")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
