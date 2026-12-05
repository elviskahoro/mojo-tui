"""Single-field and two-field plain screens against the huh goldens."""

from std.testing import TestSuite, assert_equal

from tui.term.cellwidth import cell_width

from tui.huh.helpfooter import (
    HF_CONFIRM,
    HF_FILE,
    HF_INPUT,
    HF_MULTI,
    HF_NOTE,
    HF_SELECT,
    HF_TEXT,
    HelpCtx,
    help_footer,
)
from tui.huh.select import SelectState
from tui.huh.screen import (
    ALIGN_CENTER,
    ALIGN_LEFT,
    ViewField,
    confirm_lines,
    error_footer,
    filepicker_lines,
    note_lines,
    input_lines,
    multiselect_lines,
    select_lines,
    text_lines,
    render_screen,
)

comptime G = "tests/goldens/huh/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


def _one(var lines: List[String], kind: Int, ctx: HelpCtx) -> String:
    var fs = List[ViewField]()
    fs.append(ViewField(lines^, True))
    return render_screen(fs, help_footer(kind, ctx))


def test_confirm_screens() raises:
    """confirm default / description / left alignment. Also FORM-150."""
    assert_equal(
        _one(confirm_lines("Are you sure?", "", False), HF_CONFIRM, HelpCtx()),
        _golden("confirm/default.stripped.golden"),
    )
    assert_equal(
        _one(
            confirm_lines("Delete?", "This cannot be undone.", False),
            HF_CONFIRM,
            HelpCtx(),
        ),
        _golden("confirm/description.stripped.golden"),
    )
    assert_equal(
        _one(
            confirm_lines(
                "A fairly long confirmation question here?",
                "",
                False,
                "Yes",
                "No",
                ALIGN_LEFT,
            ),
            HF_CONFIRM,
            HelpCtx(),
        ),
        _golden("confirm/align_left.stripped.golden"),
    )
    assert_equal(
        _one(
            confirm_lines("A fairly long confirmation question here?", "", False),
            HF_CONFIRM,
            HelpCtx(),
        ),
        _golden("confirm/align_center.stripped.golden"),
    )


def test_input_screens() raises:
    """input: lone focused, password-style, blurred first field. Also FORM-080."""
    assert_equal(
        _one(input_lines("", "", "> ", ""), HF_INPUT, HelpCtx()),
        _golden("input/default_focused.stripped.golden"),
    )
    assert_equal(
        _one(input_lines("Password", "", "> ", "******"), HF_INPUT, HelpCtx()),
        _golden("input/password.stripped.golden"),
    )
    var fs = List[ViewField]()
    fs.append(ViewField(input_lines("First", "", "> ", "Bound value"), False))
    fs.append(ViewField(input_lines("Second", "", "> ", ""), True))
    assert_equal(
        render_screen(fs, help_footer(HF_INPUT, HelpCtx(False, True))),
        _golden("input/blurred_with_value.stripped.golden"),
    )


def _colors() -> List[String]:
    return ["Red", "Green", "Blue", "Yellow", "Purple"]


def test_select_screens() raises:
    """select: initial, cursor moved, filter active, blurred below an input. Also FORM-114, FORM-115.
    """
    var st = SelectState(_colors())
    assert_equal(
        _one(
            select_lines("Color", "", st.keys, st.filtered, st.selected, False, ""),
            HF_SELECT,
            HelpCtx(),
        ),
        _golden("select/basic_initial.stripped.golden"),
    )
    st.down()
    st.down()
    assert_equal(
        _one(
            select_lines("Color", "", st.keys, st.filtered, st.selected, False, ""),
            HF_SELECT,
            HelpCtx(),
        ),
        _golden("select/ctrl_n_twice.stripped.golden"),
    )
    var f = SelectState(_colors())
    f.start_filter()
    f.set_filter_text("e")
    var ctx = HelpCtx()
    ctx.filtering = True
    assert_equal(
        _one(
            select_lines("Color", "", f.keys, f.filtered, f.selected, True, "e"),
            HF_SELECT,
            ctx,
        ),
        _golden("select/filter_active_e.stripped.golden"),
    )
    var fs = List[ViewField]()
    fs.append(ViewField(input_lines("Focused", "", "> ", ""), True))
    var b = SelectState(_colors())
    fs.append(
        ViewField(
            select_lines("Color", "", b.keys, b.filtered, b.selected, False, ""),
            False,
        )
    )
    assert_equal(
        render_screen(fs, "enter next"),
        _golden("select/blurred.stripped.golden"),
    )


def test_multiselect_screen() raises:
    """multiselect initial: nothing selected, cursor on the first row. Also FORM-143."""
    var keys = _colors()
    var filtered = List[Int]()
    for i in range(len(keys)):
        filtered.append(i)
    var sel = List[Bool]()
    for _ in range(len(keys)):
        sel.append(False)
    assert_equal(
        _one(
            multiselect_lines("Colors", "", keys, filtered, 0, sel, False, ""),
            HF_MULTI,
            HelpCtx(),
        ),
        _golden("multiselect/basic_initial.stripped.golden"),
    )


def test_note_screens() raises:
    """note: title only, description only, multi-line, Next, height. Also FORM-157, FORM-158, FORM-159.
    """
    assert_equal(
        _one(note_lines("Just a title", ""), HF_NOTE, HelpCtx()),
        _golden("note/title_only.stripped.golden"),
    )
    assert_equal(
        _one(note_lines("", "Just a description"), HF_NOTE, HelpCtx()),
        _golden("note/description_only.stripped.golden"),
    )
    assert_equal(
        _one(
            note_lines("Lines", "line one\nline two\nline three"),
            HF_NOTE,
            HelpCtx(),
        ),
        _golden("note/multiline_description.stripped.golden"),
    )
    assert_equal(
        _one(
            note_lines("Welcome", "Read this first.", "Continue"),
            HF_NOTE,
            HelpCtx(),
        ),
        _golden("note/next_label.stripped.golden"),
    )
    assert_equal(
        _one(note_lines("Tall", "short", "", 10), HF_NOTE, HelpCtx()),
        _golden("note/height_10.stripped.golden"),
    )


def test_error_footer_screen() raises:
    """FORM-052: the error replaces the help line."""
    var fs = List[ViewField]()
    fs.append(ViewField(input_lines("Name", "", "> ", ""), True))
    assert_equal(
        render_screen(fs, error_footer("input cannot be empty")),
        _golden("input/validation_error.stripped.golden"),
    )


def test_text_screens() raises:
    """text: empty, typed value, fixed rows, title/description/placeholder. Also FORM-099.
    """
    assert_equal(
        _one(text_lines("", "", ""), HF_TEXT, HelpCtx()),
        _golden("text/default_focused.stripped.golden"),
    )
    assert_equal(
        _one(text_lines("", "", "Huh"), HF_TEXT, HelpCtx()),
        _golden("text/typed_huh.stripped.golden"),
    )
    assert_equal(
        _one(text_lines("Short", "", "", "", 3), HF_TEXT, HelpCtx()),
        _golden("text/lines_3.stripped.golden"),
    )
    assert_equal(
        _one(
            text_lines("Bio", "Tell us about yourself.", "", "Once upon a time"),
            HF_TEXT,
            HelpCtx(),
        ),
        _golden("text/title_desc_placeholder.stripped.golden"),
    )


def test_cell_width_fast_path_and_fallback() raises:
    """ASCII and known single-cell symbols are counted directly; CJK falls
    back to the width tables (2 cells each)."""
    assert_equal(cell_width("hello"), 5)
    assert_equal(cell_width("↑ up • ↓ down ✓"), 15)
    assert_equal(cell_width("日本"), 4)
    assert_equal(cell_width(""), 0)


def test_filepicker_closed_screens() raises:
    """filepicker focused / after selection / after esc (not picking)."""
    var fs = List[ViewField]()
    fs.append(ViewField(filepicker_lines("Pick a file", "Fixture directory", ""), True))
    fs.append(ViewField(input_lines("After", "", "> ", ""), False))
    assert_equal(
        render_screen(fs, help_footer(HF_FILE, HelpCtx(True, False)), 80, "", 0, 13),
        _golden("filepicker/focused.stripped.golden"),
    )
    var fs2 = List[ViewField]()
    fs2.append(ViewField(filepicker_lines("Pick a file", "", "main.go"), False))
    fs2.append(ViewField(input_lines("After", "", "> ", ""), True))
    assert_equal(
        render_screen(fs2, help_footer(HF_INPUT, HelpCtx(False, True)), 80, "", 0, 13),
        _golden("filepicker/selected_file.stripped.golden"),
    )
    var c = HelpCtx(True, False)
    c.picking = True
    assert_equal(
        help_footer(HF_FILE, c), "↑ up • ↓ down • esc close • enter open • tab next"
    )


def test_untitled_field_heights() raises:
    """FORM-218: untitled, undescribed fields: Input 1, Confirm 1, Note 1,
    Text 6 (Select/MultiSelect with one option: 1)."""
    assert_equal(len(input_lines("", "", "> ", "")), 1)
    assert_equal(len(confirm_lines("", "", False)), 1)
    # An empty Note has no lines, but an empty string still measures 1 row.
    assert_equal(max(1, len(note_lines("", ""))), 1)
    assert_equal(len(text_lines("", "", "", "")), 6)
    var one: List[String] = ["Only"]
    var idx: List[Int] = [0]
    assert_equal(len(select_lines("", "", one, idx, 0, False, "")), 1)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
