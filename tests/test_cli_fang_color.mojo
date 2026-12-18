"""CLI-009, CLI-148, CLI-154, CLI-194, CLI-106, CLI-107 (Settings wiring):
the coloured help and error renderer (`tui.fang.paint`) and how `execute`
uses the theme. CLI-025 (compile-time build info) stays open."""

from std.os import setenv, unsetenv
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.cobra import CobraError, Command, CommandTree, ErrorKind, NoState, Sink
from tui.fang.core import ColorScheme, default_color_scheme
from tui.fang.errors import is_usage_failure, render_error, render_error_with
from tui.fang.execute import Settings, execute
from tui.fang.help import HelpModel, render_help, render_help_with
from tui.fang.paint import (
    Painter,
    make_painter,
    style_command_key,
    style_example_line,
    style_usage_line,
)
from tui.fang.theme import Theme
from tui.style.text import strip_ansi


def _run(args: List[String], s: Settings, mut out: String, mut err: String) raises:
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    var tree = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    var root = tree.root()
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    tree.set_out(root, ob)
    tree.set_err(root, eb)
    _ = execute(tree, args, s)
    out = ob.text()
    err = eb.text()
    _ = unsetenv("__FANG_TEST_WIDTH")


def _non_blank(s: String) -> String:
    var out = String()
    for l in s.split("\n"):
        if String(String(l).strip()) != "":
            out += String(l) + "\n"
    return out^


def _painter() raises -> Painter:
    return make_painter(default_color_scheme(True), 45)


def _names() -> List[String]:
    var r = List[String]()
    r.append("simple")
    return r^


def _paths() -> List[String]:
    var r = List[String]()
    r.append("sub1")
    r.append("sub1 sub2")
    return r^


def test_cli_154_example_highlighting() raises:
    """CLI-154: program, subcommand, flags, quotes, redirects, env prefix,
    continuation and comment lines each get their style."""
    var p = _painter()
    var sp = p.cb(" ")
    var got = style_example_line(
        'FOO=bar simple sub1 sub2 --k=v -x "a b" > out.txt \\', _names(), _paths(), p
    )
    var want = (
        p.cb_flag("FOO=")
        + p.cb_argument("bar")
        + sp
        + p.cb_name("simple")
        + sp
        + p.cb_command("sub1")
        + sp
        + p.cb_command("sub2")
        + sp
        + p.cb_flag("--k=")
        + p.cb_argument("v")
        + sp
        + p.cb_flag("-x")
        + sp
        + p.cb_quoted('"a b"')
        + sp
        + p.cb_dimmed(">")
        + sp
        + p.cb_dimmed("out.txt")
        + sp
        + p.cb_dimmed("\\")
    )
    assert_equal(got, want)
    # a comment line is one comment-styled run
    assert_equal(
        style_example_line("# hello  world", _names(), _paths(), p),
        p.cb_comment("# hello  world"),
    )
    # an unknown word after the program is an argument; a pipe is dimmed
    assert_equal(
        style_example_line("simple nope | x", _names(), _paths(), p),
        p.cb_name("simple")
        + sp
        + p.cb_argument("nope")
        + sp
        + p.cb_dimmed("|")
        + sp
        + p.cb_argument("x"),
    )
    # a continuation indent stays codeblock padding
    assert_equal(
        style_example_line("  simple sub1", _names(), _paths(), p),
        p.cb("  ") + p.cb_name("simple") + sp + p.cb_command("sub1"),
    )
    # an off painter leaves the line untouched
    assert_equal(
        style_example_line("simple sub1", _names(), _paths(), Painter()),
        "simple sub1",
    )


def test_cli_148_106_painted_page_strips_to_plain() raises:
    """CLI-148/CLI-106: with colour the codeblocks gain padding rows; every
    other byte equals the plain page once the escapes are stripped."""
    var m = HelpModel("simple sub1 [args]")
    m.description = "A test"
    m.examples = "simple sub1 --flag"
    m.root_names = _names()
    m.command_paths = _paths()
    var plain = render_help(m, 45)
    var painted = render_help_with(m, 45, _painter())
    assert_true("\x1b[" in painted)
    assert_false("\x1b[" in plain)
    assert_equal(_non_blank(strip_ansi(painted)), _non_blank(plain))
    assert_true(len(strip_ansi(painted).split("\n")) > len(plain.split("\n")))


def test_cli_009_107_execute_uses_theme_and_profile() raises:
    """CLI-009, CLI-107: styles are built from the Settings theme only for a
    colour-capable output; Ascii prints the plain page without ever
    building styles; a fixed theme colours flags."""
    var o = String()
    var e = String()
    var plain = Settings()
    plain.color_profile = 1
    _run(["--help"], plain, o, e)
    var baseline = o
    assert_false("\x1b[" in baseline)
    # styles are not built for Ascii, so even an unusable scheme is harmless
    var bad = ColorScheme()
    bad.set("flag", "ansi16:x")
    var lazy = Settings()
    lazy.color_profile = 1
    lazy.with_theme(Theme.with_theme(bad))
    _run(["--help"], lazy, o, e)
    assert_equal(o, baseline)
    # TrueColor: the fixed theme's flag colour reaches the page
    var sc = ColorScheme()
    sc.set("program", "#ff0000")
    var colour = Settings()
    colour.color_profile = 4
    colour.with_theme(Theme.with_theme(sc))
    _run(["--help"], colour, o, e)
    assert_true("38;2;255;0;0" in o, "fixed theme colour in help")
    assert_equal(_non_blank(strip_ansi(o)), _non_blank(baseline))
    # the build happens at render time: an unusable scheme raises then
    var raised = False
    try:
        var badc = Settings()
        badc.color_profile = 4
        badc.with_theme(Theme.with_theme(bad))
        _run(["--help"], badc, o, e)
    except:
        raised = True
    assert_true(raised, "styles are built when the page is rendered")


def test_cli_191_193_error_painter() raises:
    """CLI-191/CLI-193 with colour: header background, styled --help hint."""
    var p = _painter()
    var plain = render_error("unknown flag: --x", 45)
    var painted = render_error_with("unknown flag: --x", 45, p, True)
    assert_equal(strip_ansi(painted), plain)
    assert_true("\x1b[" in painted)
    assert_true(p.error_header() in painted)
    assert_true(p.program_flag(" --help ") in painted)
    # via execute: stderr is coloured when the profile allows it
    var o = String()
    var e = String()
    var s = Settings()
    s.color_profile = 4
    _run(["--nope-nope"], s, o, e)
    assert_true("\x1b[" in e)
    var s2 = Settings()
    s2.color_profile = 1
    var e2 = String()
    _run(["--nope-nope"], s2, o, e2)
    assert_equal(strip_ansi(e), strip_ansi(e2))
    assert_false("\x1b[" in e2)


def test_cli_194_usage_failure_by_kind_and_prefix() raises:
    """CLI-194: parser kinds and the message-prefix fallback."""
    assert_true(is_usage_failure(CobraError(ErrorKind.UNKNOWN_COMMAND, "whatever")))
    assert_true(is_usage_failure(CobraError(ErrorKind.INVALID_ARGUMENT, "whatever")))
    assert_true(is_usage_failure(CobraError(ErrorKind.USER, "unknown flag: --x")))
    assert_true(is_usage_failure(CobraError(ErrorKind.USAGE, "whatever")))
    # By kind, not prefix: a FLAG_PARSE error is not a usage error.
    assert_false(
        is_usage_failure(
            CobraError(ErrorKind.FLAG_PARSE, "flag needs an argument: --x")
        )
    )
    assert_false(is_usage_failure(CobraError(ErrorKind.USER, "boom")))
    assert_false(
        is_usage_failure(CobraError(ErrorKind.FLAG_PARSE, "bad flag syntax: ---x"))
    )


def test_cli_144_usage_and_command_key_explicit_escapes() raises:
    """CLI-144/009: usage-line and command-row colours as explicit bytes.

    Derivation (charmbracelet/fang theme.go + help.go styleUsage, default
    scheme, dark, truecolor): Program.Name = fg Guppy #7272FF (114;114;255),
    Command = fg Cheeky #FF79D0 (255;121;208), DimmedArgument = fg Oyster
    #605F6B (96;95;107); the usage lives in the codeblock, so every Program
    style also has bg Codeblock #2F2E36 (47;46;54). lipgloss emits fg before
    bg in one SGR and a bare reset. styleUsage renders the name, then one
    Command run " " + path words, then DimmedArgument.Render(" [args]") and
    DimmedArgument.Render(" [--flags]"): the leading space sits inside each
    span. Command-row keys (Program.Command outside a codeblock) are fg only.
    """
    var p = _painter()
    var bg = ";48;2;47;46;54m"
    var reset = "\x1b[m"
    var name = "\x1b[38;2;114;114;255" + bg + "simple" + reset
    var cmd = "\x1b[38;2;255;121;208" + bg + " sub1 sub2" + reset
    var args = "\x1b[38;2;96;95;107" + bg + " [args]" + reset
    var flags = "\x1b[38;2;96;95;107" + bg + " [--flags]" + reset
    assert_equal(
        style_usage_line("simple sub1 sub2 [args] [--flags]", True, p),
        name + cmd + args + flags,
    )
    assert_equal(p.program_command("sub1"), "\x1b[38;2;255;121;208msub1" + reset)
    assert_equal(p.cb_dimmed("[args]"), "\x1b[38;2;96;95;107" + bg + "[args]" + reset)


def test_cli_144_command_row_key_explicit_escapes() raises:
    """CLI-144/009: COMMANDS row keys as explicit bytes.

    Derivation (fang help.go evalCmds -> styleUsage(sc, styles.Program,
    false), theme.go makeStyles, default scheme, dark, truecolor): the
    non-codeblock Program styles are fg only (no bg). With complete=false
    the path is one Command.Render(strings.Join(path, " ")) with no
    leading space (Command Cheeky #FF79D0 = 255;121;208); then
    DimmedArgument.Render(" [command]"), " [args]" and finally
    " [--flags]" (Oyster #605F6B = 96;95;107), each with its leading space
    inside the span. Lipgloss emits fg then a bare reset.
    """
    var p = _painter()
    var reset = "\x1b[m"
    var cmd = "\x1b[38;2;255;121;208m"
    var dim = "\x1b[38;2;96;95;107m"
    assert_equal(
        style_command_key("sub1 sub2 [command] [args] [--flags]", p),
        cmd
        + "sub1 sub2"
        + reset
        + dim
        + " [command]"
        + reset
        + dim
        + " [args]"
        + reset
        + dim
        + " [--flags]"
        + reset,
    )
    assert_equal(style_command_key("run", p), cmd + "run" + reset)
    assert_equal(style_command_key("run [args]", Painter()), "run [args]")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
