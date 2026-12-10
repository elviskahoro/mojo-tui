"""FORM-047, FORM-089, FORM-098, FORM-122, FORM-138, FORM-144, FORM-150: help footers against the goldens."""

from std.testing import TestSuite, assert_equal

from tui.huh.helpfooter import (
    HF_CONFIRM,
    HF_INPUT,
    HF_MULTI,
    HF_NOTE,
    HF_SELECT,
    HF_TEXT,
    HelpCtx,
    help_footer,
)


def test_lone_fields() raises:
    """A lone field shows Submit (first and last). Also FORM-089, FORM-098, FORM-122, FORM-144.
    """
    assert_equal(help_footer(HF_NOTE, HelpCtx()), "enter submit")
    assert_equal(help_footer(HF_INPUT, HelpCtx()), "enter submit")
    assert_equal(
        help_footer(HF_SELECT, HelpCtx()),
        "↑ up • ↓ down • / filter • enter submit",
    )
    assert_equal(
        help_footer(HF_MULTI, HelpCtx()),
        "x toggle • ↑ up • ↓ down • / filter • enter submit • ctrl+a select all",
    )
    assert_equal(
        help_footer(HF_TEXT, HelpCtx()),
        "alt+enter / ctrl+j new line • ctrl+e open editor • enter submit",
    )
    assert_equal(
        help_footer(HF_CONFIRM, HelpCtx()),
        "←/→ toggle • enter submit • y Yes • n No",
    )


def test_position_changes_bindings() raises:
    """FORM-047: Prev unless first, Next unless last, Submit only last."""
    assert_equal(
        help_footer(HF_SELECT, HelpCtx(True, False)),
        "↑ up • ↓ down • / filter • enter select",
    )
    assert_equal(
        help_footer(HF_INPUT, HelpCtx(False, True)), "shift+tab back • enter submit"
    )
    assert_equal(help_footer(HF_NOTE, HelpCtx(True, False)), "enter next")
    assert_equal(
        help_footer(HF_CONFIRM, HelpCtx(False, True)),
        "←/→ toggle • shift+tab back • enter submit • y Yes • n No",
    )


def test_filter_modes() raises:
    """FORM-110, FORM-138: filtering swaps Filter for SetFilter; multiselect hides
    the navigation bindings while filtering."""
    var c = HelpCtx()
    c.filtering = True
    assert_equal(
        help_footer(HF_SELECT, c), "↑ up • ↓ down • esc set filter • enter submit"
    )
    assert_equal(
        help_footer(HF_MULTI, c),
        "x toggle • ↑ up • ↓ down • esc set filter • ctrl+a select all",
    )
    var d = HelpCtx()
    d.filter_set = True
    assert_equal(
        help_footer(HF_SELECT, d),
        "↑ up • ↓ down • / filter • esc clear filter • enter submit",
    )


def test_variants() raises:
    """FORM-121 (inline Left/Right enabled, Up/Down off): inline select, select-none, limit, no editor, suggestions.
    """
    var i = HelpCtx()
    i.inline = True
    assert_equal(
        help_footer(HF_SELECT, i), "← left • → right • / filter • enter submit"
    )
    var m = HelpCtx()
    m.all_selected = True
    assert_equal(
        help_footer(HF_MULTI, m),
        "x toggle • ↑ up • ↓ down • / filter • enter submit • ctrl+a select none",
    )
    var l = HelpCtx()
    l.has_limit = True
    assert_equal(
        help_footer(HF_MULTI, l), "x toggle • ↑ up • ↓ down • / filter • enter submit"
    )
    var t = HelpCtx()
    t.editor = False
    assert_equal(help_footer(HF_TEXT, t), "alt+enter / ctrl+j new line • enter submit")
    var s = HelpCtx()
    s.suggestions = True
    assert_equal(help_footer(HF_INPUT, s), "ctrl+e complete • enter submit")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
