"""CLI-001..009, 020..026: fang.execute over a cobra tree (plain profile)."""

from std.os import setenv, unsetenv
from std.testing import TestSuite, assert_equal, assert_true

from std.ffi import external_call, c_int
from tui.term.ffi import make_pipe_pair
from tui.cobra import Command, CommandTree, NoState, Sink
from tui.cobra import Invocation, SLOT_RUN
from tui.fang.execute import (
    Settings,
    error_page,
    execute,
    execute_with,
    fang_width,
)
from tui.tea.signals import SIGTERM, raise_signal, self_pid
from tui.fang.help import HelpSection

comptime G = "tests/goldens/fang/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


def _run(
    args: List[String], s: Settings, mut out: String, mut err: String
) raises -> Bool:
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    var tree = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    var root = tree.root()
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    tree.set_out(root, ob)
    tree.set_err(root, eb)
    var res = execute(tree, args, s)
    out = ob.text()
    err = eb.text()
    _ = unsetenv("__FANG_TEST_WIDTH")
    return res != None


def test_cli_020_021_version() raises:
    """CLI-020, CLI-021, CLI-022, CLI-023, CLI-024: explicit, commit and no-version outputs."""
    var o = String()
    var e = String()
    var s = Settings()
    s.version = "v1.2.3"
    _ = _run(["--version"], s, o, e)
    assert_equal(o, _golden("version/explicit.golden"))
    _ = _run(["-v"], s, o, e)
    assert_equal(o, _golden("version/explicit-short-flag.golden"))
    s.commit = "abcdef1"
    _ = _run(["--version"], s, o, e)
    assert_equal(o, _golden("version/commit-7.golden"))
    s.commit = "aaabbb"
    _ = _run(["--version"], s, o, e)
    assert_equal(o, _golden("version/commit-6.golden"))
    var s2 = Settings()
    _ = _run(["--version"], s2, o, e)
    assert_equal(o, _golden("version/no-version.golden"))


def test_cli_005_help_and_errors() raises:
    """CLI-005, CLI-007, CLI-167 (help table rows are not wrapped), CLI-191: styled help on --help, styled error on stderr.
    """
    var o = String()
    var e = String()
    var s = Settings()
    assert_true(not _run(["--help"], s, o, e))
    assert_equal(o, _golden("w45/plain/simple/help.golden"))
    assert_true(_run(["--nope-nope-nope"], s, o, e))
    assert_equal(e, _golden("w45/plain/simple/error.golden"))
    assert_equal(o, "")


def test_cli_004_008_silenced_usage_and_clean_success() raises:
    """CLI-004, CLI-008: errors print once with no usage; success adds nothing."""
    var o = String()
    var e = String()
    var s = Settings()
    assert_true(_run(["--nope-nope-nope"], s, o, e))
    assert_equal(o, "")
    assert_equal(e, _golden("w45/plain/simple/error.golden"))
    assert_true(not _run(["--help"], s, o, e))
    assert_equal(e, "")


def test_cli_026_without_version() raises:
    """CLI-026: --version is an unknown flag and help has no version row."""
    var o = String()
    var e = String()
    var s = Settings()
    s.without_version = True
    assert_true(_run(["-v"], s, o, e))
    assert_equal(e, _golden("version/without-version-short.golden"))
    _ = _run(["--help"], s, o, e)
    assert_equal(o, _golden("version/without-version-help.golden"))


def test_cli_061_without_completions() raises:
    """CLI-061: no completion command in help."""
    var o = String()
    var e = String()
    var s = Settings()
    s.without_completions = True
    _ = _run(["--help"], s, o, e)
    assert_true(not ("completion" in o))


def test_cli_196_custom_error_handler() raises:
    """CLI-196, CLI-197, COB-225: the template fully replaces the styled error."""
    var o = String()
    var e = String()
    var s = Settings()
    s.error_template = "Custom error handler: {error}"
    assert_true(_run(["nope"], s, o, e))
    assert_equal(e, _golden("w45/plain/custom_error_handler.golden"))


def test_cli_168_sections_in_execute() raises:
    """CLI-168: settings sections show on every help page."""
    var o = String()
    var e = String()
    var s = Settings()
    var sec = HelpSection("environment", "Variables override flags.")
    sec.item_names.append("APP_DEBUG")
    sec.item_descs.append("Enable debug mode")
    s.sections.append(sec^)
    _ = _run(["--help"], s, o, e)
    assert_true("ENVIRONMENT" in o)
    assert_true("APP_DEBUG" in o)


def test_cli_010_027_042_060_default_help_rows() raises:
    """CLI-010: args and writers are injected; CLI-027: the version flag row
    reads `Version for simple`; CLI-042: hidden `man` is not listed;
    CLI-060: the root lists `completion [command]`."""
    var o = String()
    var e = String()
    _ = _run(["--help"], Settings(), o, e)
    assert_true("Version for simple" in o)
    assert_true("completion [command]" in o)
    assert_true(not ("    man " in o))


def test_cli_140_width_env() raises:
    """CLI-140: __FANG_TEST_WIDTH wins when set; non-numeric means 0; unset
    falls back to 120."""
    _ = unsetenv("__FANG_TEST_WIDTH")
    assert_equal(fang_width(), 120)
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    assert_equal(fang_width(), 45)
    _ = setenv("__FANG_TEST_WIDTH", "abc", True)
    assert_equal(fang_width(), 0)
    _ = unsetenv("__FANG_TEST_WIDTH")


def test_cli_040_043_man_help() raises:
    """CLI-040, CLI-043: `man -h` renders the styled help of the hidden man
    command (golden complete/man.golden)."""
    var o = String()
    var e = String()
    _ = _run(["man", "-h"], Settings(), o, e)
    assert_equal(o, _golden("w45/plain/complete/man.golden"))


def test_cli_080_082_notify_signals_cancel_the_context() raises:
    """CLI-080, CLI-082, CLI-083: with notify_signals set, a delivered signal makes
    `ctx.cancelled()` true while the command runs; CLI-081: without them the
    context is not cancelled."""
    for with_signals in range(2):
        var tree = CommandTree[NoState](Command[NoState]("simple")^, NoState())
        var root = tree.root()
        tree.node(root)[].cmd.hooks.run = "x"
        var ob = Sink.to_buffer()
        var eb = Sink.to_buffer()
        tree.set_out(root, ob)
        tree.set_err(root, eb)
        var s = Settings()
        if with_signals == 1:
            s.notify_signals.append(SIGTERM)
        var before = True
        var after = False

        @__parameter
        def hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
            if slot == SLOT_RUN:
                before = inv.context().cancel.cancelled()
                if with_signals == 1:
                    raise_signal(self_pid(), SIGTERM)
                    var spins = 0
                    while not inv.context().cancel.cancelled() and spins < 2000:
                        spins += 1
                after = inv.context().cancel.cancelled()

        var args = List[String]()
        _ = setenv("__FANG_TEST_WIDTH", "45", True)
        var err = execute_with[NoState, hook](tree, args, s)
        _ = unsetenv("__FANG_TEST_WIDTH")
        assert_true(err == None)
        assert_equal(before, False)
        assert_equal(after, with_signals == 1)


def test_cli_083_repeated_signal_is_counted_not_fatal() raises:
    """CLI-083: the handler stays installed while the command winds down, so a
    second SIGTERM does not reach the default handler (the process survives)
    and the context stays cancelled."""
    var tree = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    var root = tree.root()
    tree.node(root)[].cmd.hooks.run = "x"
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    tree.set_out(root, ob)
    tree.set_err(root, eb)
    var s = Settings()
    s.notify_signals.append(SIGTERM)
    var after = False

    @__parameter
    def hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
        if slot == SLOT_RUN:
            raise_signal(self_pid(), SIGTERM)
            var spins = 0
            while not inv.context().cancel.cancelled() and spins < 2000:
                spins += 1
            raise_signal(self_pid(), SIGTERM)
            for _ in range(2000):
                spins += 1
            after = inv.context().cancel.cancelled()

    var args = List[String]()
    _ = setenv("__FANG_TEST_WIDTH", "45", True)
    var err = execute_with[NoState, hook](tree, args, s)
    _ = unsetenv("__FANG_TEST_WIDTH")
    assert_true(err == None)
    assert_equal(after, True)


def test_cli_044_man_errors_reach_the_error_handler() raises:
    """CLI-044: an error from the man command (here an extra argument) goes to
    the error handler, golden man/extra-arg-error.golden."""
    var o = String()
    var e = String()
    assert_true(_run(["man", "extra"], Settings(), o, e))
    assert_equal(e, _golden("man/extra-arg-error.golden"))


def test_cli_190_non_terminal_file_gets_plain_message() raises:
    """CLI-190: the default error handler prints `message\\n`, unstyled, when
    the writer is a file (raw fd) that is not a terminal."""
    var pair = make_pipe_pair()
    var fd = Int(pair[1])
    var s = Settings()
    var w = Sink(fd)
    assert_equal(error_page(s, w, "boom: bad", 45, False), "boom: bad\n")
    # A buffer writer still gets the error page.
    var b = Sink.to_buffer()
    assert_true("ERROR" in error_page(s, b, "boom", 45, False))
    _ = external_call["close", c_int](c_int(pair[0]))
    _ = external_call["close", c_int](c_int(pair[1]))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
