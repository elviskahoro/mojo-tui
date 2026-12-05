"""CLI-041, CLI-045, CLI-046: the fang man page against tests/goldens/fang/man."""

from std.testing import TestSuite, assert_equal

from tui.cobra import Command, CommandId, CommandTree, NoState
from tui.cobra.args import ArgsRule
from tui.fang.man import render_man

comptime G = "tests/goldens/fang/man/"


def _golden(name: String) raises -> String:
    with open(String(G) + name, "r") as f:
        return f.read()


def _setup(mut tree: CommandTree[NoState]) raises:
    """Hidden man, then help and completion (as fang's execute adds)."""
    var root = tree.root()
    var man = Command[NoState]("man")
    man.hidden = True
    man.short = "Generates manpages"
    man.args = Optional[ArgsRule](ArgsRule.no_args())
    _ = tree.add_command(root, man^)
    tree.init_default_completion_cmd(root, List[String]())
    tree.init_default_help_cmd(root)
    for i in range(len(tree.nodes)):
        tree.init_default_help_flag(CommandId(i))


def test_cli_041_simple_and_complete() raises:
    """CLI-041, CLI-045: simple, complete (short+long) and without completions."""
    var t = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    _setup(t)
    assert_equal(render_man(t), _golden("simple.golden"))
    var t2 = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    t2.node(t2.root())[].cmd.short = "Short help"
    t2.node(t2.root())[].cmd.long = "Long help"
    _setup(t2)
    assert_equal(render_man(t2), _golden("complete.golden"))
    var t3 = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    t3.node(t3.root())[].cmd.short = "no completions"
    t3.node(t3.root())[].cmd.completion_options.disable_default_cmd = True
    _setup(t3)
    assert_equal(render_man(t3), _golden("without_completions.golden"))


def test_cli_045_subcommands() raises:
    """CLI-045: nested COMMANDS blocks (with_subcommands)."""
    var t = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    t.node(t.root())[].cmd.short = "Short help"
    var sub1 = Command[NoState]("sub1")
    sub1.short = "a sub command"
    var s1 = t.add_command(t.root(), sub1^)
    var sub2 = Command[NoState]("sub2 [args]")
    sub2.short = "yet another sub command"
    _ = t.add_command(s1, sub2^)
    _setup(t)
    assert_equal(render_man(t), _golden("with_subcommands.golden"))


def test_cli_159_flags_sorted_with_shorthand() raises:
    """with_flags: sorted, `--s --name` labels, hidden kept, empty usage."""
    var t = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    var r = t.root()
    t.node(r)[].cmd.short = "Short help"
    t.node(r)[].cmd.long = "Long help"
    _ = t.flags(r)[].bool("bool1", False, "a bool flag")
    _ = t.flags(r)[].bool("bool2", True, "a bool flag")
    _ = t.flags(r)[].bool("bool3", True, "a bool flag", "b")
    _ = t.flags(r)[].float64("float1", 0.0, "a float flag")
    _ = t.flags(r)[].float64("float2", 10.0, "a float flag")
    _ = t.flags(r)[].float64("float3", 10.0, "a float flag", "f")
    _ = t.flags(r)[].bool("hidden", True, "a bool flag", "z")
    t.flag(r, "hidden").value()[].hidden = True
    _ = t.flags(r)[].int("int1", 0, "an int flag")
    _ = t.flags(r)[].int("int2", 10, "an int flag")
    _ = t.flags(r)[].int("int3", 10, "an int flag", "i")
    _ = t.flags(r)[].bool("no-help", False, "")
    _ = t.flags(r)[].string("string1", "default-value", "a string flag")
    _ = t.flags(r)[].string("string2", "", "a string flag")
    _ = t.flags(r)[].string("string3", "", "a string flag", "s")
    _setup(t)
    assert_equal(render_man(t), _golden("with_flags.golden"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
