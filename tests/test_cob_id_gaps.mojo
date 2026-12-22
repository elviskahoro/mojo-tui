"""COB-151, 183, 200, 293, 296: required-flag errors, clearing templates, writer
fallbacks and flag completion registration errors."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.cobra import (
    check_err,
    check_err_message,
    help_template,
    usage_template,
    version_template,
)
from tui.cobra import (
    comp_debug_message,
    comp_debug_to,
    comp_error_message,
    completion_with_desc,
)
from tui.cobra import Command, CommandTree, Context, NoState, Sink


def _tree() raises -> CommandTree[NoState]:
    return CommandTree[NoState](Command[NoState]("app"), NoState())


def test_cob_151_mark_required_unknown_flag() raises:
    """COB-151: marking an unknown flag required returns pflag's error."""
    var t = _tree()
    _ = t.flags(t.root())[].string("known", "", "k")
    t.mark_flag_required(t.root(), "known")
    var failed = False
    try:
        t.mark_flag_required(t.root(), "nope")
    except e:
        failed = True
        assert_true("nope" in String(e))
    assert_true(failed)
    failed = False
    try:
        t.mark_persistent_flag_required(t.root(), "nope")
    except e:
        failed = True
    assert_true(failed)


def test_cob_183_empty_template_clears() raises:
    """COB-183: set_*_template("") falls back to the default rendering."""
    var t = _tree()
    t.node(t.root())[].cmd.short = "short text"
    t.set_help_template(t.root(), "CUSTOM {{.Short}}")
    t.set_help_template(t.root(), "")
    assert_true(t.node(t.root())[].help_template == None)
    t.set_usage_template(t.root(), "X")
    t.set_usage_template(t.root(), "")
    assert_true(t.node(t.root())[].usage_template == None)


def test_cob_200_nearest_writer() raises:
    """COB-200: out_or_stdout walks up to the nearest set writer."""
    var t = _tree()
    var child = t.add_command(t.root(), Command[NoState]("child"))
    var buf = Sink.to_buffer()
    t.set_out(t.root(), buf)
    t.out_or_stdout(child).write("hello")
    assert_equal(buf.text(), "hello")


def test_cob_296_flag_completion_registration() raises:
    """COB-296: unknown flag and double registration messages."""
    var t = _tree()
    _ = t.flags(t.root())[].string("mode", "", "m")
    t.register_flag_completion(t.root(), "mode", "fixed|0|a")
    var msgs = List[String]()
    try:
        t.register_flag_completion(t.root(), "mode", "fixed|0|b")
    except e:
        msgs.append(String(e))
    try:
        t.register_flag_completion(t.root(), "nope", "fixed|0|b")
    except e:
        msgs.append(String(e))
    assert_equal(msgs[0], "RegisterFlagCompletionFunc: flag 'mode' already registered")
    assert_equal(msgs[1], "RegisterFlagCompletionFunc: flag 'nope' does not exist")


def test_cob_201_set_output_sets_both() raises:
    """COB-201: set_output(w) sets out and err."""
    var t = _tree()
    var buf = Sink.to_buffer()
    t.set_output(t.root(), buf)
    t.out_or_stdout(t.root()).write("o")
    t.err_or_stderr(t.root()).write("e")
    assert_equal(buf.text(), "oe")


def test_cob_202_print_routing() raises:
    """COB-202: print* -> out_or_stderr, print_err* -> err_or_stderr; the
    ln forms add a newline."""
    var t = _tree()
    var o = Sink.to_buffer()
    var e = Sink.to_buffer()
    t.set_out(t.root(), o)
    t.set_err(t.root(), e)
    t.print(t.root(), "a")
    t.println(t.root(), "b")
    t.print_err(t.root(), "c")
    t.print_errln(t.root(), "d")
    assert_equal(o.text(), "ab\n")
    assert_equal(e.text(), "cd\n")


def test_cob_235_237_context_values() raises:
    """COB-235, COB-237: set_context stores string-keyed values."""
    var t = _tree()
    var ctx = Context().with_value("k", "v")
    t.set_context(t.root(), ctx)
    var np = t.node(t.root())
    assert_true(np[].ctx != None)
    assert_equal(np[].ctx.value().value("k"), Optional[String]("v"))


def test_cob_266_completion_group_id_stored() raises:
    """COB-266, COB-268 (its other cases are the COB-260..267 exec cases): the group id is stored on the root.
    """
    var t = _tree()
    t.set_completion_command_group_id(t.root(), "g")
    assert_equal(t.node(t.root())[].completion_command_group_id, "g")


def _runnable_tree() raises -> CommandTree[NoState]:
    var r = Command[NoState]("app")
    r.hooks.run = "x"
    var t = CommandTree[NoState](r^, NoState())
    var c1 = Command[NoState]("alpha")
    c1.short = "first"
    c1.hooks.run = "x"
    _ = t.add_command(t.root(), c1^)
    var c2 = Command[NoState]("be")
    c2.short = "second"
    c2.hooks.run = "x"
    _ = t.add_command(t.root(), c2^)
    return t^


def test_cob_175_usage_available_commands() raises:
    """COB-175: Available Commands pads names to the name padding; usage
    alone adds no help flag, so no [flags] yet (the help flag is added at
    help time, COB-187)."""
    var t = _runnable_tree()
    assert_equal(
        t.usage_string(t.root()),
        (
            "Usage:\n  app\n  app [command]\n\nAvailable Commands:\n"
            "  alpha       first\n  be          second\n\n"
            'Use "app [command] --help" for more information about a command.\n'
        ),
    )


def test_cob_249_help_command_group_id() raises:
    """COB-249: set_help_command_group_id sets the stored id and the group of
    the help command created afterwards."""
    var t = _runnable_tree()
    t.set_help_command_group_id(t.root(), "g1")
    assert_equal(t.node(t.root())[].help_command_group_id, "g1")
    t.init_default_help_cmd(t.root())
    var hid = t.node(t.root())[].help_command
    assert_equal(t.node(hid)[].cmd.group_id, "g1")
    assert_equal(t.node(hid)[].cmd.short, "Help about any command")


def test_cob_297_300_completion_helpers() raises:
    """COB-297: completion_with_desc joins with a tab; COB-300: debug and
    error messages carry the [Debug] / [Error] prefixes and the debug file
    is appended to."""
    assert_equal(completion_with_desc("c", "d"), "c\td")
    assert_equal(comp_debug_message("x"), "[Debug] x")
    assert_equal(comp_error_message("x"), "[Debug] [Error] x")
    var path = "/tmp/cob_300_debug.txt"
    with open(path, "w") as f:
        f.write("")
    comp_debug_to(path, "one\n", False)
    comp_debug_to(path, "two\n", False)
    with open(path, "r") as f:
        assert_equal(f.read(), "[Debug] one\n[Debug] two\n")


def test_cob_178_default_templates() raises:
    """COB-178: the default template strings, verbatim."""
    var u = usage_template()
    assert_true(u.startswith("Usage:{{if .Runnable}}\n  {{.UseLine}}{{end}}"))
    assert_true(
        u.endswith(
            'Use "{{.CommandPath}} [command] --help" for more information about a'
            " command.{{end}}"
        )
    )
    assert_equal(u.count("{{"), u.count("}}"))
    assert_equal(
        help_template(),
        (
            "{{with (or .Long .Short)}}{{. | trimTrailingWhitespaces}}\n\n{{end}}{{if"
            " or .Runnable .HasSubCommands}}{{.UsageString}}{{end}}"
        ),
    )
    assert_equal(
        version_template(),
        (
            '{{with .DisplayName}}{{printf "%s " .}}{{end}}{{printf "version %s"'
            " .Version}}\n"
        ),
    )


def test_cob_205_check_err_message() raises:
    """COB-205: Error: <msg> line; no message means no output and no exit."""
    assert_equal(check_err_message("boom"), "Error: boom\n")
    assert_equal(check_err_message(""), "")
    check_err("")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
