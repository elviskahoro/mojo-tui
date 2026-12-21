"""GLAM-001..GLAM-008, GLAM-304, GLAM-305: themes, framing, headings,
wrapping, thematic breaks, emoji option, errors."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.glamour import (
    RenderOptions,
    known_theme,
    render_markdown,
    render_with_theme,
    strip_ansi,
)


def _has(s: String, sub: String) -> Bool:
    return s.find(sub).or_else(-1) >= 0


def _plain(md: String, wrap: Int, theme: String) raises -> String:
    return strip_ansi(render_with_theme(md, wrap, theme))


def _ascii_only(s: String) -> Bool:
    for cp in s.codepoints():
        if Int(cp) >= 128:
            return False
    return True


def test_glam_001_known_themes() raises:
    """GLAM-001: the seven upstream style names are known."""
    assert_true(known_theme("dark"))
    assert_true(known_theme("light"))
    assert_true(known_theme("pink"))
    assert_true(known_theme("ascii"))
    assert_true(known_theme("notty"))
    assert_true(known_theme("dracula"))
    assert_true(known_theme("tokyo-night"))
    assert_true(not known_theme("Dark"))
    assert_true(not known_theme(""))
    assert_true(not known_theme("solarized"))


def test_glam_001_unknown_theme_raises() raises:
    """GLAM-001, GLAM-304: an unknown theme raises an Error naming it."""
    var raised = False
    try:
        _ = render_with_theme("x", 80, "bogus")
    except e:
        raised = True
        assert_equal(String(e), 'glamour: unknown style "bogus"')
    assert_true(raised)


def test_glam_002_plain_themes_no_ansi() raises:
    """GLAM-002: ascii/notty output has no escapes, ASCII only."""
    var md = (
        "# Head\n\npara *em* `code` [link](https://x.test)\n\n"
        "> quote\n\n- item\n- [x] task\n\n---\n\n"
        "| A | B |\n|---|---|\n| 1 | 2 |\n\n![alt](img.png)\n"
    )
    var themes = List[String]()
    themes.append("ascii")
    themes.append("notty")
    for theme in themes:
        var out = render_with_theme(md, 0, theme)
        assert_true(not _has(out, "\x1b"), theme)
        assert_true(_ascii_only(out), theme)
        assert_true(_has(out, "# Head"), theme)
        assert_true(_has(out, "| quote"), theme)
        assert_true(_has(out, "- [x] task"), theme)
        assert_true(_has(out, "--------"), theme)
        assert_true(_has(out, "Image: alt -> img.png"), theme)


def test_glam_003_framing() raises:
    """GLAM-003: leading blank (not pink), margin, blank-line block
    separation, exactly one trailing newline."""
    assert_equal(_plain("# A\n\npara", 0, "ascii"), "\n  # A\n\n  para\n")
    var dark = render_with_theme("hello", 80, "dark")
    assert_true(dark.startswith("\n"))
    assert_true(dark.endswith("\n"))
    assert_true(not dark.endswith("\n\n"))
    assert_true(_has(dark, "\x1b["))
    var pink = render_with_theme("hello", 80, "pink")
    assert_true(not pink.startswith("\n"))
    assert_true(pink.endswith("\n"))
    assert_equal(strip_ansi(pink), "  hello\n")


def test_glam_004_headings() raises:
    """GLAM-004: ATX levels 1-6 and setext levels 1-2."""
    assert_equal(_plain("# One", 0, "ascii"), "\n  # One\n")
    assert_equal(_plain("###### Six", 0, "ascii"), "\n  ###### Six\n")
    assert_equal(_plain("Title\n===", 0, "ascii"), "\n  # Title\n")
    assert_equal(_plain("Sub\n---", 0, "ascii"), "\n  ## Sub\n")
    assert_true(_has(_plain("## Two ##", 0, "ascii"), "## Two"))
    assert_true(not _has(_plain("## Two ##", 0, "ascii"), "Two ##"))
    # Dark h2 carries its prefix and colour; h1 is inverted.
    var dark_h2 = render_with_theme("## Sub", 0, "dark")
    assert_true(_has(strip_ansi(dark_h2), "## Sub"))
    assert_true(_has(dark_h2, "\x1b["))
    # Dracula/tokyo use #-prefixes on every level.
    assert_true(_has(_plain("# T", 0, "dracula"), "# T"))
    assert_true(_has(_plain("### T", 0, "tokyo-night"), "### T"))
    # Seven hashes is a paragraph, not a heading.
    assert_equal(_plain("####### Seven", 0, "ascii"), "\n  ####### Seven\n")


def test_glam_005_word_wrap() raises:
    """GLAM-005: greedy wrap at word boundaries; 0 disables wrapping."""
    var md = "one two three four five six"
    assert_equal(_plain(md, 10, "ascii"), "\n  one two\n  three four\n  five six\n")
    assert_equal(_plain(md, 0, "ascii"), "\n  " + md + "\n")
    assert_equal(_plain(md, 80, "ascii"), "\n  " + md + "\n")
    # A word longer than the width is hard-split.
    var long_word = "abcdefghijklmnop"
    var wrapped = _plain(long_word, 5, "ascii")
    for line in wrapped.split("\n"):
        assert_true(String(line).byte_length() <= 7, String(line))
    var joined = String()
    for cp in wrapped.codepoints():
        var one = String(cp)
        if one != " " and one != "\n":
            joined += one
    assert_true(_has(joined, long_word))


def test_glam_006_thematic_break() raises:
    """GLAM-006: hr renders the theme's rule line."""
    assert_equal(_plain("a\n\n---\n\nb", 0, "ascii"), "\n  a\n\n  --------\n\n  b\n")
    assert_equal(_plain("***", 0, "ascii"), "\n  --------\n")
    assert_true(_has(_plain("---", 0, "pink"), "\u2500\u2500\u2500\u2500\u2500\u2500"))


def test_glam_007_empty_document() raises:
    """GLAM-007: empty input renders as one newline in every theme."""
    assert_equal(render_with_theme("", 80, "ascii"), "\n")
    assert_equal(render_with_theme("", 80, "dark"), "\n")
    assert_equal(render_with_theme("\n\n\n", 80, "pink"), "\n")


def test_glam_008_emoji_option() raises:
    """GLAM-008: shortcodes expand only when emoji=True."""
    var off = RenderOptions()
    assert_equal(off.word_wrap, 80)
    assert_equal(off.theme, "dark")
    assert_true(not off.emoji)
    var plain = strip_ansi(
        render_markdown(":smile: hi :rocket:", RenderOptions(0, "ascii", False))
    )
    assert_true(_has(plain, ":smile: hi :rocket:"))
    var on = strip_ansi(
        render_markdown(
            ":smile: hi", RenderOptions(word_wrap=0, theme="ascii", emoji=True)
        )
    )
    assert_true(_has(on, "\U0001f604 hi"))
    var on2 = strip_ansi(
        render_markdown(
            ":heart: :tada: :thumbsup: :fire: :sparkles: :warning:",
            RenderOptions(0, "ascii", True),
        )
    )
    assert_true(_has(on2, "\u2764\ufe0f"))
    assert_true(_has(on2, "\U0001f389"))
    assert_true(_has(on2, "\U0001f44d"))
    assert_true(_has(on2, "\U0001f525"))
    assert_true(_has(on2, "\u2728"))
    assert_true(_has(on2, "\u26a0\ufe0f"))
    # Unknown shortcodes stay literal.
    var unk = strip_ansi(
        render_markdown(":nosuchcode:", RenderOptions(0, "ascii", True))
    )
    assert_true(_has(unk, ":nosuchcode:"))


def test_glam_305_strip_ansi() raises:
    """GLAM-305: strip_ansi removes SGR and OSC sequences."""
    assert_equal(strip_ansi("\x1b[1mbold\x1b[0m plain"), "bold plain")
    assert_equal(strip_ansi("no escapes"), "no escapes")
    assert_equal(strip_ansi(""), "")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
