"""CLI-101, CLI-104, CLI-105, CLI-107: fang theme resolution and the style set
(`tui.fang.theme`). CLI-009 (lazy styles) and CLI-154 (colour example
highlighting) need the coloured help renderer and stay open."""

from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.fang.core import (
    ColorScheme,
    ansi_color_scheme,
    default_color_scheme,
    SLOTS,
)
from tui.fang.theme import (
    Theme,
    default_theme,
    make_styles,
    resolve_is_dark,
    scheme_color,
)
from tui.style import Style, Transform, TRANSFORM_TITLE_FIRST_WORD
from tui.style.color import Color, color


def test_cli_101_is_dark_needs_tty() raises:
    """CLI-101: not a TTY -> light regardless of detection; TTY -> detection."""
    assert_false(resolve_is_dark(False, True))
    assert_false(resolve_is_dark(False, False))
    assert_true(resolve_is_dark(True, True))
    assert_false(resolve_is_dark(True, False))


def test_cli_107_default_theme_and_fixed() raises:
    """CLI-107: default_theme == default_color_scheme; with_theme ignores
    is_dark."""
    for dark in [False, True]:
        var a = default_theme(dark)
        var b = default_color_scheme(dark)
        for slot in materialize[SLOTS]():
            assert_equal(a.get(String(slot)), b.get(String(slot)))
    var fixed = ansi_color_scheme(True)
    var t = Theme.with_theme(fixed)
    for dark in [False, True]:
        var r = t.resolve(dark)
        for slot in materialize[SLOTS]():
            assert_equal(r.get(String(slot)), fixed.get(String(slot)))
    var d = Theme()
    assert_equal(d.resolve(True).get("base"), default_color_scheme(True).get("base"))
    assert_equal(d.resolve(False).get("base"), default_color_scheme(False).get("base"))
    assert_equal(
        Theme.ansi().resolve(True).get("base"), ansi_color_scheme(True).get("base")
    )


def test_cli_104_unset_colors_emit_no_sgr() raises:
    """CLI-104: an unset slot renders without any colour SGR."""
    assert_false(Bool(scheme_color("")))
    var sc = ColorScheme()  # every slot unset
    var st = make_styles(sc, 80)
    assert_equal(st.text.render("x"), "x")
    assert_equal(st.program_name.render("x"), "x")
    assert_equal(st.flag_default.render("x"), "x")
    assert_equal(st.codeblock_text.render("x"), "x")
    assert_equal(st.span.render("x"), "x")
    assert_equal(st.codeblock_program_flag.render("x"), "x")
    # the default scheme leaves help/dash/error_details unset; ansi16 keeps
    # codeblock/program unset, so those styles stay plain
    var an = make_styles(ansi_color_scheme(True), 80)
    assert_equal(an.program_name.render("x"), "x")
    assert_equal(an.codeblock_text.render("x"), "x")
    var set_ = make_styles(default_color_scheme(True), 80)
    assert_true(set_.program_name.render("x").startswith("\x1b["))


def test_cli_105_make_styles() raises:
    """CLI-105: the exact style set built from the scheme."""
    var sc = default_color_scheme(True)
    var st = make_styles(sc, 100)
    assert_true(st.text.get_foreground() == color(sc.get("base")))
    assert_true(st.title.get_bold())
    assert_true(st.title.get_foreground() == color(sc.get("title")))
    assert_equal(
        st.title.render("usage"),
        Style()
        .foreground(color(sc.get("title")))
        .bold(True)
        .padding(1, 0)
        .margin(0, 2)
        .transform(Transform(1))
        .render("usage"),
    )
    assert_true("USAGE" in st.title.render("usage"))
    var pad = st.title.get_padding()
    assert_equal(pad[0], 1)
    assert_equal(pad[1], 0)
    var mg = st.title.get_margin()
    assert_equal(mg[0], 0)
    assert_equal(mg[1], 2)
    # flag description: title_first_word
    assert_true("Some FLAG" in st.flag_description.render("some FLAG"))
    assert_true(st.flag_default.get_foreground() == color(sc.get("flag_default")))
    # code block
    assert_true(st.codeblock_base.get_background() == color(sc.get("codeblock")))
    assert_true(st.codeblock_base.get_foreground() == color(sc.get("base")))
    assert_equal(st.codeblock_base.get_margin_left(), 2)
    assert_equal(st.codeblock_base.get_padding_top(), 1)
    assert_equal(st.codeblock_base.get_padding_left(), 2)
    assert_true(st.codeblock_text.get_background() == color(sc.get("codeblock")))
    assert_true(st.codeblock_comment.get_foreground() == color(sc.get("comment")))
    assert_true(
        st.codeblock_program_command.get_background() == color(sc.get("codeblock"))
    )
    assert_true(
        st.codeblock_program_command.get_foreground() == color(sc.get("command"))
    )
    # program styles: foreground only, no background
    assert_true(st.program_flag.get_foreground() == color(sc.get("flag")))
    assert_true(
        st.program_flag.render("x")
        == Style().foreground(color(sc.get("flag"))).render("x")
    )
    assert_true(st.span.get_background() == color(sc.get("codeblock")))
    # error text: margin-left 2, width W-4, title_first_word
    assert_equal(st.error_text.get_margin_left(), 2)
    assert_equal(st.error_text.get_width(), 96)
    assert_true("Boom" in st.error_text.render("bOOM"))
    # error header
    assert_true(st.error_header.get_bold())
    assert_true(st.error_header.get_foreground() == color(sc.get("error_header_fg")))
    assert_true(st.error_header.get_background() == color(sc.get("error_header_bg")))
    assert_equal(st.error_header.get_margin_left(), 2)
    assert_equal(st.error_header.get_margin_top(), 1)
    assert_equal(st.error_header.get_padding_left(), 1)
    assert_equal(st.error_header.get_padding_top(), 0)
    assert_true("ERROR" in st.error_header.render())


def test_title_first_word_transform() raises:
    var t = Transform(TRANSFORM_TITLE_FIRST_WORD)
    assert_equal(t.apply("  hello   WORLD x"), "Hello WORLD x")
    assert_equal(t.apply(""), "")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
