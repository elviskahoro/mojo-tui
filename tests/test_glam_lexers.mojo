"""GLAM-301..GLAM-304: highlight_code and the small lexer set —
Go, Python, Mojo, JSON, shell, Markdown; unknown languages plain."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.glamour import highlight_code, strip_ansi


def _has(s: String, sub: String) -> Bool:
    return s.find(sub).or_else(-1) >= 0


def _hl(code: String, lang: String, theme: String) raises -> String:
    return highlight_code(code, lang, theme)


def test_glam_301_go() raises:
    """GLAM-301: Go keywords/comments/numbers take chroma colours."""
    var code = "package main\n\n// greeting\nfunc f() int {\n\treturn 42\n}\n"
    var out = _hl(code, "go", "dark")
    assert_equal(strip_ansi(out), code)
    # dark keyword #00AAFF as a truecolor SGR around `return`.
    assert_true(_has(out, "\x1b[38;2;0;170;255mreturn"))
    var aliased = _hl(code, "golang", "dark")
    assert_equal(strip_ansi(aliased), code)
    assert_true(_has(aliased, "\x1b[38;2;0;170;255mreturn"))


def test_glam_301_python() raises:
    """GLAM-301: Python def/return/string/comment colours."""
    var code = 'def f(x):\n    return "hi"  # note\n'
    var out = _hl(code, "python", "dark")
    assert_equal(strip_ansi(out), code)
    # dark string #C69669 = rgb(198,150,105)
    assert_true(_has(out, '\x1b[38;2;198;150;105m"hi"'))
    # dark comment #676767 = rgb(103,103,103)
    assert_true(_has(out, "\x1b[38;2;103;103;103m# note"))
    assert_true(_has(out, "\x1b[38;2;0;170;255mdef"))
    var py = _hl(code, "py", "dark")
    assert_equal(strip_ansi(py), code)


def test_glam_301_mojo() raises:
    """GLAM-301: Mojo def/fn/struct/var lex like Python plus extras."""
    var code = "def f() -> Int:\n    return 1\n\nstruct S:\n    var x: Int\n"
    var out = _hl(code, "mojo", "dark")
    assert_equal(strip_ansi(out), code)
    assert_true(_has(out, "\x1b[38;2;0;170;255mdef"))
    assert_true(_has(out, "\x1b[38;2;0;170;255mstruct"))
    var fn_code = "fn g():\n    pass\n"
    assert_equal(strip_ansi(_hl(fn_code, "mojo", "dark")), fn_code)


def test_glam_301_json() raises:
    """GLAM-301: JSON strings/numbers/true/false/null coloured."""
    var code = '{"a": [1, true, null], "b": "x"}'
    var out = _hl(code, "json", "dark")
    assert_equal(strip_ansi(out), code)
    assert_true(_has(out, '\x1b[38;2;198;150;105m"a"'))
    assert_true(_has(out, "\x1b[38;2;0;170;255mtrue"))
    assert_true(_has(out, "\x1b["))


def test_glam_301_shell() raises:
    """GLAM-301: shell comments, keywords, variables coloured."""
    var code = '#!/bin/sh\necho "hi" $HOME\nif true; then\n  echo ok # done\nfi\n'
    var out = _hl(code, "shell", "dark")
    assert_equal(strip_ansi(out), code)
    assert_true(_has(out, "\x1b[38;2;0;170;255mif"))
    # $HOME takes the type colour #6E6ED8 = rgb(110,110,216).
    assert_true(_has(out, "\x1b[38;2;110;110;216m$HOME"))
    assert_true(_has(out, "\x1b[38;2;103;103;103m# done"))
    var sh = _hl(code, "sh", "dark")
    assert_equal(strip_ansi(sh), code)


def test_glam_301_markdown() raises:
    """GLAM-301: Markdown headings/code spans coloured, text plain."""
    var code = "# Title\n\ntext `code` more\n"
    var out = _hl(code, "markdown", "dark")
    assert_equal(strip_ansi(out), code)
    assert_true(_has(out, "\x1b[38;2;0;170;255m# Title"))
    assert_true(_has(out, "\x1b[38;2;198;150;105m`code`"))


def test_glam_301_theme_colours_differ() raises:
    """GLAM-301: light theme keywords use the light chroma colour."""
    var out = _hl("return 1\n", "python", "light")
    # light keyword #279EFC = rgb(39,158,252)
    assert_true(_has(out, "\x1b[38;2;39;158;252mreturn"))
    var dark = _hl("return 1\n", "python", "dark")
    assert_true(_has(dark, "\x1b[38;2;0;170;255mreturn"))


def test_glam_302_unknown_language_plain() raises:
    """GLAM-302: unknown languages highlight as the plain code."""
    var code = 'fn main() { println!("x"); }\n'
    assert_equal(_hl(code, "rust", "dark"), code)
    assert_equal(_hl(code, "", "dark"), code)
    assert_equal(_hl(code, "cobol", "dracula"), code)


def test_glam_303_plain_themes_no_ansi() raises:
    """GLAM-303: ascii/notty highlight_code returns the code as-is."""
    var code = "package main\n// c\nfunc f() int { return 42 }\n"
    assert_equal(_hl(code, "go", "ascii"), code)
    assert_equal(_hl(code, "go", "notty"), code)
    assert_equal(_hl("", "go", "dark"), "")


def test_glam_304_unknown_theme_raises() raises:
    """GLAM-304: highlight_code raises on an unknown theme."""
    var raised = False
    try:
        _ = _hl("x", "go", "bogus")
    except e:
        raised = True
        assert_equal(String(e), 'glamour: unknown style "bogus"')
    assert_true(raised)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
