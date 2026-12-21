"""GLAM-201..GLAM-207: block structure — blockquotes, lists, tasks,
code blocks, tables, reference definitions, HTML blocks."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.glamour import render_with_theme, strip_ansi


def _has(s: String, sub: String) -> Bool:
    return s.find(sub).or_else(-1) >= 0


def _p(md: String) raises -> String:
    return strip_ansi(render_with_theme(md, 0, "ascii"))


def test_glam_201_blockquotes() raises:
    """GLAM-201: quoted paragraphs, blank quoted lines, nesting, lazy."""
    assert_equal(_p("> quoted\n> more"), "\n  | quoted more\n")
    assert_equal(_p("> one\n>\n> two"), "\n  | one\n  |\n  | two\n")
    assert_equal(_p("> > deep"), "\n  | | deep\n")
    assert_equal(_p("> one\nlazy"), "\n  | one lazy\n")
    assert_equal(_p("> - a\n> - b"), "\n  | - a\n  | - b\n")
    assert_true(_has(_p("> # Head"), "| # Head"))


def test_glam_202_lists() raises:
    """GLAM-202: bullet/ordered/nested/loose/tight list rendering."""
    assert_equal(_p("- a\n- b"), "\n  - a\n  - b\n")
    assert_equal(_p("* a\n* b"), "\n  - a\n  - b\n")
    assert_equal(_p("1. a\n2. b"), "\n  1. a\n  2. b\n")
    assert_equal(_p("3. a\n4. b"), "\n  3. a\n  4. b\n")
    assert_equal(_p("1) a\n2) b"), "\n  1. a\n  2. b\n")
    # Nested by two-space content indent under a bullet item.
    assert_equal(_p("- a\n  - b\n- c"), "\n  - a\n        - b\n  - c\n")
    # Loose lists put a blank line between items.
    assert_equal(_p("- a\n\n- b"), "\n  - a\n\n  - b\n")
    # A second paragraph in an item hangs at the content column.
    assert_equal(_p("- a\n\n  second"), "\n  - a\n\n    second\n")
    # A soft-wrapped continuation joins the same paragraph.
    assert_equal(_p("- aaa\n  bbb"), "\n  - aaa bbb\n")
    # Wrapped item lines hang at the content column.
    assert_equal(
        strip_ansi(render_with_theme("- aaa bbb ccc ddd", 8, "ascii")),
        "\n  - aaa\n    bbb\n    ccc\n    ddd\n",
    )


def test_glam_203_task_lists() raises:
    """GLAM-203: [ ]/[x] items render the theme's task glyphs."""
    assert_equal(
        _p("- [ ] todo\n- [x] done\n- [X] also"),
        "\n  - [ ] todo\n  - [x] done\n  - [x] also\n",
    )
    var dark = strip_ansi(render_with_theme("- [x] done\n- [ ] todo", 0, "dark"))
    assert_true(_has(dark, "[\u2713] done"))
    assert_true(_has(dark, "[ ] todo"))
    # Not a task without the following space.
    assert_equal(_p("- [x]done"), "\n  - [x]done\n")


def test_glam_204_code_blocks() raises:
    """GLAM-204: fenced (```/~~~), indented code; unclosed fences."""
    assert_equal(_p("```\ncode line\n```"), "\n  code line\n")
    assert_equal(_p("```python\nx = 1\n```"), "\n  x = 1\n")
    assert_equal(_p("~~~\nx\n~~~"), "\n  x\n")
    assert_equal(_p("```go extra words\npackage x\n```"), "\n  package x\n")
    assert_equal(_p("```\nunclosed\nmore"), "\n  unclosed\n  more\n")
    assert_equal(_p("````\n```\n````"), "\n  ```\n")
    assert_equal(_p("    indented\n    code"), "\n  indented\n  code\n")
    assert_equal(_p("para\n\n    code after blank"), "\n  para\n\n  code after blank\n")
    # Blank lines inside fenced code survive.
    assert_equal(_p("```\na\n\nb\n```"), "\n  a\n\n  b\n")
    # Colour themes highlight known languages in documents.
    var dark = render_with_theme("```python\nreturn 1\n```", 0, "dark")
    assert_true(_has(dark, "\x1b["))
    assert_equal(strip_ansi(dark), "\n  return 1\n")
    # Unknown languages stay plain inside documents.
    var unk = render_with_theme("```rust\nfn main() {}\n```", 0, "dark")
    assert_equal(strip_ansi(unk), "\n  fn main() {}\n")


def test_glam_205_tables() raises:
    """GLAM-205: GFM tables align cells; separator sized to content."""
    var md = "| Name | Age |\n|:-----|----:|\n| Bo | 7 |\n| Alice | 30 |\n"
    assert_equal(
        _p(md),
        "\n  Name  | Age\n  ------|----\n  Bo    |   7\n  Alice |  30\n",
    )
    # Center alignment and a row without outer pipes.
    var md2 = "A | B\n:-: | ---\nx | yy\n"
    var out2 = _p(md2)
    assert_true(_has(out2, "A"))
    assert_true(_has(out2, "x"))
    # Short rows are padded with empty cells.
    var md3 = "| A | B |\n|---|---|\n| only |\n"
    assert_true(_has(_p(md3), "only"))
    # A separator without a pipe is a setext heading, not a table.
    assert_equal(_p("Title\n---"), "\n  ## Title\n")
    # Inline markup in cells renders.
    assert_true(_has(_p("| *em* |\n|---|\n| `c` |\n"), "*em*"))
    assert_true(_has(_p("| *em* |\n|---|\n| `c` |\n"), "`c`"))


def test_glam_206_reference_definitions() raises:
    """GLAM-206: definitions are consumed wherever they appear."""
    assert_equal(_p("[a]: /url\n"), "\n")
    assert_equal(_p("text [x]\n\n[x]: /url"), "\n  text x (/url)\n")
    assert_equal(_p('[x]: /url "Title"\n\nsee [x]'), "\n  see x (/url)\n")
    # Definitions inside fenced code are literal code, not defs.
    assert_equal(_p("```\n[a]: /url\n```"), "\n  [a]: /url\n")


def test_glam_207_html_blocks() raises:
    """GLAM-207: HTML block tags are dropped, text kept."""
    assert_equal(_p("<div>\nhello <b>world</b>\n</div>"), "\n  hello world\n")
    assert_equal(_p("<!-- note -->\n\ntext"), "\n  text\n")
    assert_equal(_p("<p>one</p>\n\n<p>two</p>"), "\n  one\n\n  two\n")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
