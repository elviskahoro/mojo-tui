"""CLI-141..165: the plain help page against the fang goldens (W=45)."""

from std.testing import TestSuite, assert_equal

from tui.fang.help import CmdRow, FlagRow, HelpModel, render_help, usage_line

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
    """CLI-141..143/149/165: simple, complete and without_completions."""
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
    """CLI-144/145: token handling and the greedy bracket group."""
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
    """CLI-147/150..153: shared block width, truncation, continuation indent."""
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


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
