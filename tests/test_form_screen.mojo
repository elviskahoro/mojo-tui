"""Single-field and two-field plain screens against the huh goldens."""

from std.testing import TestSuite, assert_equal

from tui.huh.helpfooter import (
    HF_CONFIRM,
    HF_INPUT,
    HF_MULTI,
    HF_SELECT,
    HelpCtx,
    help_footer,
)
from tui.huh.select import SelectState
from tui.huh.screen import (
    ALIGN_CENTER,
    ALIGN_LEFT,
    ViewField,
    confirm_lines,
    input_lines,
    multiselect_lines,
    select_lines,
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
    """confirm default / description / left alignment."""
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
    """input: lone focused, password-style, blurred first field."""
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
    """select: initial, cursor moved, filter active, blurred below an input."""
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
    """multiselect initial: nothing selected, cursor on the first row."""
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


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
