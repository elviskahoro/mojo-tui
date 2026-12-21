"""GLAM-101..GLAM-109: inline parsing — emphasis, code spans, links,
images, autolinks, entities, escapes, HTML stripping, breaks.
ASCII-theme expectations pin the visible text; the plain output of the
ascii theme is the rendered text verbatim."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.glamour import render_with_theme, strip_ansi


def _has(s: String, sub: String) -> Bool:
    return s.find(sub).or_else(-1) >= 0


def _p(md: String) raises -> String:
    """Ascii, unwrapped, stripped render (framing included)."""
    return strip_ansi(render_with_theme(md, 0, "ascii"))


def test_glam_101_emphasis() raises:
    """GLAM-101: em/strong/strike markers, nesting, intraword rule."""
    assert_equal(
        _p("*em* and **strong** and ~~gone~~"),
        "\n  *em* and **strong** and ~~gone~~\n",
    )
    assert_equal(_p("_em_ __strong__"), "\n  *em* **strong**\n")
    assert_equal(_p("***both***"), "\n  ***both***\n")
    assert_equal(_p("foo_bar_baz"), "\n  foo_bar_baz\n")
    assert_equal(_p("a_b_ c"), "\n  a_b_ c\n")
    assert_equal(_p("*a **b** c*"), "\n  *a **b** c*\n")
    assert_equal(_p("**a *b* c**"), "\n  **a *b* c**\n")
    # Unclosed or empty emphasis stays literal.
    assert_equal(_p("*open"), "\n  *open\n")
    assert_equal(_p("a * b"), "\n  a * b\n")
    # Colour themes emit real attributes.
    var dark = render_with_theme("*em* **s** ~~x~~", 0, "dark")
    assert_true(_has(dark, "\x1b[3"))
    assert_true(_has(dark, "\x1b[1"))
    # Style emits strikethrough after the colour: `38;5;252;9`.
    assert_true(_has(dark, ";9m"))


def test_glam_102_code_spans() raises:
    """GLAM-102: code spans of any backtick run length."""
    assert_equal(_p("use `code()` here"), "\n  use `code()` here\n")
    assert_equal(_p("``a ` b``"), "\n  `a ` b`\n")
    assert_equal(_p("` x `"), "\n  `x`\n")
    assert_equal(_p("`unclosed"), "\n  `unclosed\n")
    # Markup inside a code span is literal.
    assert_equal(_p("`*not em*`"), "\n  `*not em*`\n")


def test_glam_103_links() raises:
    """GLAM-103: inline/reference/shortcut links render `text (url)`."""
    assert_equal(
        _p("[docs](https://example.com)"),
        "\n  docs (https://example.com)\n",
    )
    assert_equal(_p('[docs](https://x.test "Title")'), "\n  docs (https://x.test)\n")
    assert_equal(_p("[docs][d]\n\n[d]: https://x.test"), "\n  docs (https://x.test)\n")
    assert_equal(
        _p("[docs][]\n\n[docs]: https://x.test"),
        "\n  docs (https://x.test)\n",
    )
    assert_equal(_p("[docs]\n\n[docs]: https://x.test"), "\n  docs (https://x.test)\n")
    # Reference labels fold case and whitespace.
    assert_equal(
        _p("[Docs][MY REF]\n\n[my  ref]: https://x.test"),
        "\n  Docs (https://x.test)\n",
    )
    # Text equal to the URL is not duplicated.
    assert_equal(_p("[https://x.test](https://x.test)"), "\n  https://x.test\n")
    # Undefined references stay literal.
    assert_equal(_p("[nope][missing]"), "\n  [nope][missing]\n")
    assert_equal(_p("[plain] text"), "\n  [plain] text\n")
    # Emphasis inside link text still parses.
    assert_equal(_p("[*em*](https://x.test)"), "\n  *em* (https://x.test)\n")
    # Angle destinations and escapes in destinations.
    assert_equal(_p("[a](<https://x.test/a b>)"), "\n  a (https://x.test/a b)\n")


def test_glam_104_images() raises:
    """GLAM-104: images render the theme format plus the URL."""
    assert_equal(_p("![cat](cat.png)"), "\n  Image: cat -> cat.png\n")
    assert_equal(_p("![](cat.png)"), "\n  cat.png\n")
    assert_equal(_p("a ![alt text](i.png) b"), "\n  a Image: alt text -> i.png b\n")
    var dark = strip_ansi(render_with_theme("![cat](cat.png)", 0, "dark"))
    assert_equal(dark, "\n  Image: cat \u2192 cat.png\n")
    var pink = strip_ansi(render_with_theme("![cat](cat.png)", 0, "pink"))
    assert_equal(pink, "  Image: cat cat.png\n")


def test_glam_105_autolinks() raises:
    """GLAM-105: <uri>, bare http(s)/www and emails autolink."""
    assert_equal(_p("<https://x.test/a>"), "\n  https://x.test/a\n")
    assert_equal(_p("see www.example.com now"), "\n  see www.example.com now\n")
    assert_equal(_p("go https://x.test/p?q=1 end"), "\n  go https://x.test/p?q=1 end\n")
    assert_equal(_p("mail <jay@example.com>"), "\n  mail jay@example.com\n")
    assert_equal(_p("mail jay@example.com"), "\n  mail jay@example.com\n")
    # Autolinks are coloured (underlined) in colour themes, once.
    var dark = render_with_theme("see https://x.test/a", 0, "dark")
    # Underline SGR (4) appears inside the combined sequence.
    assert_true(_has(dark, ";4m"))
    assert_equal(strip_ansi(dark), "\n  see https://x.test/a\n")


def test_glam_106_entities() raises:
    """GLAM-106: named, decimal and hex references; invalid stays."""
    assert_equal(
        _p("&amp; &lt; &#35; &#x23; &copy; &unknown; &amp"),
        "\n  & < # # \u00a9 &unknown; &amp\n",
    )
    assert_equal(_p("&#x1F604;"), "\n  \U0001f604\n")
    assert_equal(_p("&#0;"), "\n  \ufffd\n")
    assert_equal(_p("&hellip; &mdash; &rarr;"), "\n  \u2026 \u2014 \u2192\n")


def test_glam_107_escapes_and_hard_breaks() raises:
    """GLAM-107: backslash escapes punctuation; 2-space hard break."""
    assert_equal(_p("\\[not link](u)"), "\n  [not link](u)\n")
    assert_equal(_p("a \\* b"), "\n  a * b\n")
    assert_equal(_p("not\\nnew"), "\n  not\\nnew\n")
    assert_equal(_p("one  \ntwo"), "\n  one\n  two\n")
    assert_equal(_p("one\\\ntwo"), "\n  one\n  two\n")


def test_glam_109_soft_breaks() raises:
    """GLAM-109: a single newline inside a paragraph becomes a space."""
    assert_equal(_p("line one\nline two"), "\n  line one line two\n")


def test_glam_108_inline_html() raises:
    """GLAM-108: inline tags are stripped, inner text kept."""
    assert_equal(_p("a <b>bold</b> c"), "\n  a bold c\n")
    assert_equal(_p("a < b"), "\n  a < b\n")
    assert_equal(_p("x <br> y"), "\n  x  y\n")
    assert_equal(_p("a <!-- note --> b"), "\n  a  b\n")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
