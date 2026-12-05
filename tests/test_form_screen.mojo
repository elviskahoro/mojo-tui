"""Single-field and two-field plain screens against the huh goldens."""

from std.testing import TestSuite, assert_equal

from tui.huh.helpfooter import HF_CONFIRM, HF_INPUT, HelpCtx, help_footer
from tui.huh.screen import (
    ALIGN_CENTER,
    ALIGN_LEFT,
    ViewField,
    confirm_lines,
    input_lines,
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


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
