"""CLI-141..165: the plain help page against the fang goldens (W=45)."""

from std.testing import TestSuite, assert_equal

from tui.cobra import Command, CommandId, CommandTree, Group, NoState
from tui.fang.adapter import help_model
from tui.fang.help import (
    CmdRow,
    FlagRow,
    HelpModel,
    HelpSection,
    render_help,
    usage_line,
)

comptime G = "tests/goldens/fang/w45/plain/"


def _golden(rel: String) raises -> String:
    with open(String(G) + rel, "r") as f:
        return f.read()


def _base(use: String, description: String, with_completion: Bool) -> HelpModel:
    var m = HelpModel(use)
    m.description = description
    m.has_available_subs = True
    m.has_flags = True
    if with_completion:
        m.commands.append(
            CmdRow(
                "",
                "completion [command]",
                "Generate the autocompletion script for the specified shell",
            )
        )
    m.commands.append(CmdRow("", "help [command]", "Help about any command"))
    m.flags.append(FlagRow("help", "h", "help for simple"))
    m.flags.append(FlagRow("version", "v", "version for simple"))
    return m^


def test_cli_141_simple() raises:
    """CLI-141..143 (incl. CLI-142), CLI-149, CLI-165, CLI-231: simple, complete and
    without_completions."""
    assert_equal(
        render_help(_base("simple", "", True), 45), _golden("simple/help.golden")
    )
    assert_equal(
        render_help(_base("simple", "Long help", True), 45),
        _golden("complete/help.golden"),
    )
    # Without completions the help command alone is not an available
    # subcommand, so usage drops [command] (CLI-146).
    var nc = _base("simple", "no completions", False)
    nc.has_available_subs = False
    assert_equal(render_help(nc, 45), _golden("without_completions/help.golden"))


def test_cli_162_with_flags() raises:
    """CLI-159..164: sorted flags, shorthand keys, default suffix rules."""
    var m = _base("simple", "Long help", True)
    m.flags = List[FlagRow]()
    m.flags.append(FlagRow("bool1", "", "a bool flag", "false"))
    m.flags.append(FlagRow("bool2", "", "a bool flag", "true"))
    m.flags.append(FlagRow("bool3", "b", "a bool flag", "true"))
    m.flags.append(FlagRow("float1", "", "a float flag", "0"))
    m.flags.append(FlagRow("float2", "", "a float flag", "10"))
    m.flags.append(FlagRow("float3", "f", "a float flag", "10"))
    m.flags.append(FlagRow("help", "h", "help for simple"))
    m.flags.append(FlagRow("int1", "", "an int flag", "0"))
    m.flags.append(FlagRow("int2", "", "an int flag", "10"))
    m.flags.append(FlagRow("int3", "i", "an int flag", "10"))
    m.flags.append(FlagRow("no-help", "", ""))
    m.flags.append(FlagRow("string1", "", "a string flag", "default-value"))
    m.flags.append(FlagRow("string2", "", "a string flag", ""))
    m.flags.append(FlagRow("string3", "s", "a string flag", ""))
    m.flags.append(FlagRow("version", "v", "version for simple"))
    assert_equal(render_help(m, 45), _golden("with_flags/help.golden"))


def test_cli_144_usage_line() raises:
    """CLI-144, CLI-145: token handling and the greedy bracket group."""
    assert_equal(usage_line("simple", True, True), "simple [command] [--flags]")
    assert_equal(usage_line("simple", False, True), "simple [--flags]")
    assert_equal(
        usage_line("simple [args] [something-else]", True, True),
        "simple [command] [args] [something-else] [--flags]",
    )
    assert_equal(
        usage_line("simple sub1 [flags]", False, False), "simple sub1 [--flags]"
    )


comptime EXAMPLE = """
# Run it:
example

# Run it with some arguments:
FOO=bar ZAZ="quoted value" example --name=Carlos -a -s Becker -a

# Run a subcommand with an argument:
example sub --async --name=xyz --async arguments

# Run with a quoted string:
example sub "quoted string"

# Mix and match:
example sub "multi-word quoted string" --name "another quoted string" -a

# Multi-line:
ENV_A=0 ENV_B=0 ENV_C=0 \\
  CERT_FILE=/path/to/chain.pem KEY_FILE=/path/to/key.pem \\
  example sub "quoted argument"

# Run a subcommand's subcommand with an argument:
example sub another args --async

# Pipe example:
echo "foo" | example > bar.txt

# Redirects:
example < in.txt > out.txt
example 2>&1 1>/dev/null
example 1>&2 2>/dev/null

# And / Or:
foo || example
example && foo

# Another pipe example:
echo 'foo' |
  example sub |
  cat -
			"""


def test_cli_147_153_examples() raises:
    """CLI-147, CLI-150, CLI-151, CLI-152, CLI-153: shared block width, truncation, continuation indent.
    """
    var m = HelpModel("example")
    m.description = "Short help"
    m.has_available_subs = True
    m.has_flags = True
    m.examples = EXAMPLE
    m.commands.append(
        CmdRow(
            "",
            "completion [command]",
            "Generate the autocompletion script for the specified shell",
        )
    )
    m.commands.append(CmdRow("", "help [command]", "Help about any command"))
    m.commands.append(CmdRow("", "sub", "a sub command"))
    m.flags.append(FlagRow("async", "a", "async?"))
    m.flags.append(FlagRow("help", "h", "help for example"))
    m.flags.append(FlagRow("name", "", "the name"))
    m.flags.append(FlagRow("surname", "s", "the surname"))
    m.flags.append(FlagRow("version", "v", "version for example"))
    assert_equal(render_help(m, 45), _golden("with_examples/help.golden"))


def _fang_tree(mut tree: CommandTree[NoState]) raises:
    """What fang's execute adds before rendering help."""
    var root = tree.root()
    tree.node(root)[].cmd.version = "dev"
    tree.init_default_completion_cmd(root, List[String]())
    tree.init_default_help_cmd(root)
    for i in range(len(tree.nodes)):
        tree.init_default_help_flag(CommandId(i))
    tree.init_default_version_flag(root)


def test_cli_156_170_subcommands() raises:
    """CLI-146, CLI-156, CLI-170: help for root, sub1 and sub2 from a real tree."""
    var tree = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    var root = tree.root()
    tree.node(root)[].cmd.short = "Short help"
    var sub1 = Command[NoState]("sub1")
    sub1.short = "a sub command"
    sub1.example = "simple sub1 some args"
    var s1 = tree.add_command(root, sub1^)
    var sub2 = Command[NoState]("sub2 [args]")
    sub2.short = "yet another sub command"
    sub2.example = "simple sub1 sub2 args --help"
    var s2 = tree.add_command(s1, sub2^)
    _fang_tree(tree)
    assert_equal(
        render_help(help_model(tree, root), 45),
        _golden("with_subcommands/help.golden"),
    )
    assert_equal(
        render_help(help_model(tree, s1), 45),
        _golden("with_subcommands/help-sub.golden"),
    )
    assert_equal(
        render_help(help_model(tree, s2), 45),
        _golden("with_subcommands/help-sub-sub.golden"),
    )


def test_cli_158_command_groups() raises:
    """CLI-158: default group first, then user groups with uppercased titles."""
    var tree = CommandTree[NoState](Command[NoState]("simple")^, NoState())
    var root = tree.root()
    tree.node(root)[].cmd.short = "Short help"
    tree.add_group(root, Group("1", "First group"), Group("2", "Second group"))
    var a = Command[NoState]("sub-cmd")
    a.short = "a sub command"
    _ = tree.add_command(root, a^)
    var b = Command[NoState]("sub-cmd-2")
    b.short = "a sub command"
    b.group_id = "1"
    _ = tree.add_command(root, b^)
    var c = Command[NoState]("sub-cmd-3")
    c.short = "a sub command"
    c.group_id = "2"
    _ = tree.add_command(root, c^)
    _fang_tree(tree)
    assert_equal(
        render_help(help_model(tree, root), 45),
        _golden("with_command_groups/help.golden"),
    )


def test_cli_161_166_multiline_flag() raises:
    """CLI-125, CLI-161, CLI-162, CLI-166: multi-line usage, padded block, default suffix.
    """
    var m = _base("multiline", "Test multiline flag descriptions", True)
    m.flags = List[FlagRow]()
    m.flags.append(
        FlagRow(
            "format",
            "",
            (
                "Pretty-print the output using a Go template or one of the"
                " following special values\n'table':            Print output in"
                " table format with column headers (default)\n'table TEMPLATE':  "
                " Print output in table format using the given Go"
                " template\n'json':             Print in JSON"
                " format\n'TEMPLATE':         Print output using the given Go"
                " template.\nRefer to https://docs.docker.com/go/formatting/ for"
                " more information about formatting output with templates"
            ),
            "table",
        )
    )
    m.flags.append(FlagRow("help", "h", "help for multiline"))
    m.flags.append(FlagRow("simple", "", "A simple single-line flag"))
    m.flags.append(FlagRow("version", "v", "version for multiline"))
    assert_equal(
        render_help(m, 45), _golden("with_multiline_flag_descriptions/help.golden")
    )


def test_cli_168_169_sections() raises:
    """CLI-168, CLI-169: a custom section with items and text."""
    var m = _base("simple", "Short help", True)
    m.flags = List[FlagRow]()
    m.flags.append(FlagRow("help", "h", "help for simple"))
    m.flags.append(FlagRow("verbose-output", "", "Print more output"))
    m.flags.append(FlagRow("version", "v", "version for simple"))
    var sec = HelpSection("environment", "Variables override flags.")
    sec.item_names.append("APP_DEBUG")
    sec.item_descs.append("Enable debug mode")
    sec.item_names.append("APP_LOG_LEVEL")
    sec.item_descs.append("Set the log level")
    m.sections.append(sec^)
    m.sections.append(HelpSection("empty"))
    assert_equal(render_help(m, 45), _golden("with_help_sections.golden"))


def _wide_model() -> HelpModel:
    var m = HelpModel("wide")
    m.description = (
        "日本語のテキストと English text mixed together, long enough to wrap:"
        " 漢字漢字漢字漢字漢字漢字漢字漢字漢字漢字."
    )
    m.has_available_subs = True
    m.has_flags = True
    m.examples = 'wide --名前 太郎\nwide list "引用された 文字列"\n# コメント 行\nété wide'
    m.commands.append(
        CmdRow(
            "",
            "completion [command]",
            "Generate the autocompletion script for the specified shell",
        )
    )
    m.commands.append(CmdRow("", "help [command]", "Help about any command"))
    m.commands.append(CmdRow("", "list", "一覧を表示する"))
    m.commands.append(CmdRow("", "show [名前]", "été: show one"))
    m.flags.append(FlagRow("ascii", "", "ÉTÉ IS UPPER"))
    m.flags.append(FlagRow("help", "h", "help for wide"))
    m.flags.append(FlagRow("lang", "l", "été chaud: language", "日本語"))
    m.flags.append(FlagRow("version", "v", "version for wide"))
    m.flags.append(FlagRow("名前", "", "名前を指定します"))
    var sec = HelpSection("環境変数")
    sec.item_names.append("名前_ENV")
    sec.item_descs.append("環境")
    m.sections.append(sec^)
    return m^


def test_cli_171_wide_help() raises:
    """CLI-171, CLI-120, CLI-123: CJK and accented text, wrapped description, Latin-1
    title casing, a custom section, at widths 45 and 30."""
    var m = _wide_model()
    assert_equal(render_help(m, 45), _golden("wide/help.golden"))
    assert_equal(render_help(m, 30), _golden("../../w30/plain/wide/help.golden"))


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
