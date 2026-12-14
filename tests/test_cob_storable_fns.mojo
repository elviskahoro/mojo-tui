"""COB-170, COB-171, COB-182: storable help/usage callback kinds (#125)."""

from std.testing import TestSuite, assert_equal

from tui.cobra import (
    CMD_FN_SILENT,
    CMD_FN_TEXT,
    Command,
    Invocation,
    CommandFn,
    CommandTree,
    NoState,
    Sink,
)


def test_cob_171_usage_text_inherited() raises:
    """COB-171/182: a stored text usage kind serves descendants."""
    var tree = CommandTree[NoState](Command[NoState]("root")^, NoState())
    var root = tree.root()
    var a = tree.add_command(root, Command[NoState]("a")^)
    var bb = Sink.to_buffer()
    tree.set_out(root, bb)
    tree.set_usage_fn(root, CommandFn(CMD_FN_TEXT, "custom usage\n"))

    @__parameter
    def hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
        pass

    _ = tree.usage[hook](a)
    assert_equal(bb.text(), "custom usage\n")


def test_cob_170_help_silent() raises:
    """COB-170: a silent help kind prints nothing."""
    var tree = CommandTree[NoState](Command[NoState]("root")^, NoState())
    var root = tree.root()
    var bb = Sink.to_buffer()
    tree.set_out(root, bb)
    tree.set_help_fn(root, CommandFn(CMD_FN_SILENT))

    @__parameter
    def hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
        pass

    _ = tree.help[hook](root, List[String]())
    assert_equal(bb.text(), "")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
