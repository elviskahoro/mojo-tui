"""COB-203, COB-265, COB-002, COB-067, COB-071, COB-180, COB-268, COB-282, COB-323, COB-370,
COB-411, COB-412: requirement-ID coverage for cobra behaviour that was
implemented but not named by any test."""

from std.memory import ArcPointer
from std.os import setenv, unsetenv
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from tui.cobra import (
    Command,
    CommandId,
    CommandTree,
    CobraError,
    Context,
    Invocation,
    NoState,
    Sink,
)
from tui.cobra.template import render
from tui.cobra.templates import help_template


def _hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
    pass


def _ferr(
    tag: String, inv: Invocation[NoState], err: CobraError
) raises -> CobraError:
    return err


def _fin(tag: String, state: ArcPointer[NoState]) raises:
    pass


def _run(mut tree: CommandTree[NoState], args: List[String]) raises -> String:
    """Execute and return stdout; stderr is captured separately."""
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    tree.set_out(tree.root(), ob)
    tree.set_err(tree.root(), eb)
    tree.set_args(tree.root(), args.copy())
    _ = tree.execute_c[_hook, _ferr, _fin]()
    return ob.text()


def _runnable(use: String) -> Command[NoState]:
    var c = Command[NoState](use)
    c.hooks.run = "x"
    return c^


def test_cob_002_derived_values_not_cached() raises:
    """COB-002: name, use_line and command_path track later field edits."""
    var t = CommandTree[NoState](_runnable("root"), NoState())
    var child = t.add_command(t.root(), _runnable("foo [flags]"))
    assert_equal(t.name(child), "foo")
    assert_equal(t.command_path(child), "root foo")
    t.node(child)[].cmd.use = "bar <arg>"
    assert_equal(t.name(child), "bar")
    assert_equal(t.command_path(child), "root bar")
    assert_true("root bar" in t.use_line(child))
    t.node(t.root())[].cmd.use = "app"
    assert_equal(t.command_path(child), "app bar")


def test_cob_067_same_name_children_by_position() raises:
    """COB-067: `foo` under root and `foo` under `bar` resolve by position."""
    var t = CommandTree[NoState](Command[NoState]("root"), NoState())
    var foo = t.add_command(t.root(), _runnable("foo"))
    var bar = t.add_command(t.root(), _runnable("bar"))
    var inner = t.add_command(bar, _runnable("foo"))
    var inner2 = t.add_command(inner, _runnable("foo"))  # grandchild, too
    var r1 = t.find(t.root(), ["foo"])
    assert_true(r1.command == foo)
    var r2 = t.find(t.root(), ["bar", "foo"])
    assert_true(r2.command == inner)
    assert_equal(t.command_path(r2.command), "root bar foo")
    var r3 = t.find(t.root(), ["bar", "foo", "foo"])
    assert_true(r3.command == inner2)
    assert_equal(t.command_path(r3.command), "root bar foo foo")


def test_cob_071_traverse_parses_ancestor_flags() raises:
    """COB-071: traverse is public; descending parses the ancestor's flags
    (the side effect fang relies on) and leaves the rest as args."""
    var t = CommandTree[NoState](Command[NoState]("root"), NoState())
    _ = t.flags(t.root())[].string("cfg", "", "config")
    var sub = t.add_command(t.root(), _runnable("sub"))
    var r = t.traverse(t.root(), ["--cfg", "x", "sub", "arg"])
    assert_true(r.error == None)
    assert_true(r.command == sub)
    assert_equal(len(r.args), 1)
    assert_equal(r.args[0], "arg")
    var f = t.flag(t.root(), "cfg")
    assert_true(f != None)
    assert_true(f.value()[].changed)


def test_cob_180_renderer_vs_template_blank_long() raises:
    """COB-180: long="  " prints nothing via the renderer but "\\n\\n" via
    the template."""
    # Renderer: whitespace-only text is trimmed away, no usage (not runnable).
    var t = CommandTree[NoState](Command[NoState]("root"), NoState())
    t.node(t.root())[].cmd.long = "  "
    t.node(t.root())[].cmd.hooks.run = ""
    var ob = Sink.to_buffer()
    _ = t._default_help(t.root(), ob)
    assert_equal(ob.text(), "")
    # Template: Go's `with (or .Long .Short)` sees "  " as truthy; render the
    # verbatim help_template().
    var v = Dict[String, String]()
    v["Long"] = "  "
    v["Short"] = ""
    v["Runnable"] = ""
    v["HasSubCommands"] = ""
    v["UsageString"] = ""
    v["UsageString"] = "U"
    assert_equal(render(help_template(), v), "\n\n")
    v["Long"] = ""
    v["Short"] = "short  "
    assert_equal(render(help_template(), v), "short\n\n")
    v["Short"] = ""
    assert_equal(render(help_template(), v), "")
    v["Runnable"] = "true"
    assert_equal(render(help_template(), v), "U")
    # with/else, parentheses, printf
    var w = Dict[String, String]()
    w["A"] = ""
    w["B"] = "b"
    assert_equal(render("{{with .A}}x{{else}}no{{end}}", w), "no")
    assert_equal(render("{{if (and .B (not .A))}}y{{end}}", w), "y")
    assert_equal(render("{{with .B}}{{printf \"v %s!\" .}}{{end}}", w), "v b!")


def test_cob_268_default_completion_cmd() raises:
    """COB-268 (TestInitDefaultCompletionCmd, TestDisableDescriptions): the
    completion command exists with shell subcommands, is removed by
    disable_default_cmd and hidden by hidden_default_cmd; the shell
    subcommands carry `no-descriptions` unless disabled."""
    var t = CommandTree[NoState](_runnable("root"), NoState())
    _ = t.add_command(t.root(), _runnable("real"))
    t.init_default_completion_cmd(t.root(), List[String]())
    var comp = CommandId.none()
    for c in t.commands(t.root()):
        if t.name(c) == "completion":
            comp = c
    assert_false(comp.is_none())
    assert_false(t.node(comp)[].cmd.hidden)
    var shells = List[String]()
    for c in t.commands(comp):
        shells.append(t.name(c))
    assert_equal(len(shells), 4)
    var out = _run(t, ["completion", "bash", "--help"])
    assert_true("--no-descriptions" in out)
    # disabled
    var t2 = CommandTree[NoState](_runnable("root"), NoState())
    _ = t2.add_command(t2.root(), _runnable("real"))
    t2.node(t2.root())[].cmd.completion_options.disable_default_cmd = True
    t2.init_default_completion_cmd(t2.root(), List[String]())
    for c in t2.commands(t2.root()):
        assert_true(t2.name(c) != "completion")
    # hidden
    var t3 = CommandTree[NoState](_runnable("root"), NoState())
    _ = t3.add_command(t3.root(), _runnable("real"))
    t3.node(t3.root())[].cmd.completion_options.hidden_default_cmd = True
    t3.init_default_completion_cmd(t3.root(), List[String]())
    for c in t3.commands(t3.root()):
        if t3.name(c) == "completion":
            assert_true(t3.node(c)[].cmd.hidden)


def test_cob_265_descriptions_follow_the_no_descriptions_flag() raises:
    """COB-265: each shell's script drops descriptions when the subcommand's
    own `--no-descriptions` flag is set (read at run time per subcommand), and
    only that subcommand's flag matters."""
    for shell in ["bash", "zsh", "fish", "powershell"]:
        var t = CommandTree[NoState](_runnable("root"), NoState())
        _ = t.add_command(t.root(), _runnable("real"))
        t.init_default_completion_cmd(t.root(), List[String]())
        var with_desc = _run(t, ["completion", shell])
        var t2 = CommandTree[NoState](_runnable("root"), NoState())
        _ = t2.add_command(t2.root(), _runnable("real"))
        t2.init_default_completion_cmd(t2.root(), List[String]())
        var without = _run(t2, ["completion", shell, "--no-descriptions"])
        assert_true(with_desc.byte_length() > 0, shell)
        assert_true(without.byte_length() > 0, shell)
        assert_true(with_desc != without, shell)
    var t3 = CommandTree[NoState](_runnable("root"), NoState())
    _ = t3.add_command(t3.root(), _runnable("real"))
    t3.init_default_completion_cmd(t3.root(), List[String]())
    assert_true("__completeNoDesc" in _run(t3, ["completion", "bash", "--no-descriptions"]))
    var t4 = CommandTree[NoState](_runnable("root"), NoState())
    _ = t4.add_command(t4.root(), _runnable("real"))
    t4.init_default_completion_cmd(t4.root(), List[String]())
    assert_true("__completeNoDesc" not in _run(t4, ["completion", "bash"]))


def test_cob_203_stream_routing() raises:
    """COB-203: help goes to the root's out; an execute error line goes to the
    root's err; the usage printed after an error goes to out_or_stderr (the
    out writer here)."""
    var t = CommandTree[NoState](_runnable("root"), NoState())
    var ob = Sink.to_buffer()
    var eb = Sink.to_buffer()
    t.set_out(t.root(), ob)
    t.set_err(t.root(), eb)
    t.set_args(t.root(), ["--help"])
    _ = t.execute_c[_hook, _ferr, _fin]()
    assert_true("Usage:" in ob.text())
    assert_equal(eb.text(), "")
    var t2 = CommandTree[NoState](_runnable("root"), NoState())
    var ob2 = Sink.to_buffer()
    var eb2 = Sink.to_buffer()
    t2.set_out(t2.root(), ob2)
    t2.set_err(t2.root(), eb2)
    t2.set_args(t2.root(), ["--bogus"])
    _ = t2.execute_c[_hook, _ferr, _fin]()
    assert_true("unknown flag: --bogus" in eb2.text())
    assert_true("unknown flag" not in ob2.text())
    assert_true("Usage:" in ob2.text())


def test_cob_282_complete_copies_context_to_final_command() raises:
    """COB-282: the final command resolved for completion gets the request
    command's context."""
    var t = CommandTree[NoState](Command[NoState]("root"), NoState())
    var sub = t.add_command(t.root(), _runnable("sub"))
    t.set_context(t.root(), Context().with_value("k", "v"))
    _ = _run(t, ["__complete", "sub", ""])
    var np = t.node(sub)
    assert_true(np[].ctx != None)
    assert_equal(np[].ctx.value().value("k"), Optional[String]("v"))


def _complete(mut t: CommandTree[NoState], args: List[String]) raises -> String:
    var all = List[String]()
    all.append("__complete")
    for a in args:
        all.append(a)
    return _run(t, all)


def test_cob_323_active_help() raises:
    """COB-323: active help alone, with completions, multiple, and for a
    flag value; COBRA_ACTIVE_HELP=0 silences it."""
    var t = CommandTree[NoState](Command[NoState]("root"), NoState())
    var alone = _runnable("alone")
    alone.valid_args_function = "fixed|4|_activeHelp_ choose a mode"
    _ = t.add_command(t.root(), alone^)
    var both = _runnable("both")
    both.valid_args_function = "fixed|4|one\x1ftwo\x1f_activeHelp_ pick"
    _ = t.add_command(t.root(), both^)
    var multi = _runnable("multi")
    multi.valid_args_function = "fixed|4|_activeHelp_ first\x1f_activeHelp_ second"
    _ = t.add_command(t.root(), multi^)
    var withflag = _runnable("withflag")
    _ = t.flags(t.add_command(t.root(), withflag^))
    var fid = t.find(t.root(), ["withflag"]).command
    _ = t.flags(fid)[].string("mode", "", "mode")
    t.register_flag_completion(fid, "mode", "fixed|4|_activeHelp_ flag help")
    _ = unsetenv("COBRA_ACTIVE_HELP")
    assert_equal(
        _complete(t, ["alone", ""]), "_activeHelp_ choose a mode\n:4\n"
    )
    assert_equal(_complete(t, ["both", ""]), "one\ntwo\n_activeHelp_ pick\n:4\n")
    assert_equal(
        _complete(t, ["multi", ""]), "_activeHelp_ first\n_activeHelp_ second\n:4\n"
    )
    assert_equal(
        _complete(t, ["withflag", "--mode", ""]), "_activeHelp_ flag help\n:4\n"
    )
    _ = setenv("COBRA_ACTIVE_HELP", "0", True)
    assert_equal(_complete(t, ["alone", ""]), ":4\n")
    _ = unsetenv("COBRA_ACTIVE_HELP")


def test_cob_370_flag_completion_annotations() raises:
    """COB-370: filename/dirname/custom annotations, the persistent forms,
    and pflag's unknown-flag error."""
    var t = CommandTree[NoState](Command[NoState]("root"), NoState())
    _ = t.flags(t.root())[].string("file", "", "f")
    _ = t.flags(t.root())[].string("dir", "", "d")
    _ = t.flags(t.root())[].string("cust", "", "c")
    _ = t.persistent_flags(t.root())[].string("pfile", "", "p")
    _ = t.persistent_flags(t.root())[].string("pdir", "", "q")
    t.mark_flag_filename(t.root(), "file", ["json", "yaml"])
    t.mark_flag_dirname(t.root(), "dir")
    t.mark_flag_custom(t.root(), "cust", "__root_custom")
    t.mark_persistent_flag_filename(t.root(), "pfile", ["txt"])
    t.mark_persistent_flag_dirname(t.root(), "pdir")
    var a = t.flag(t.root(), "file").value()[].annotations.copy()
    var exts = a["cobra_annotation_bash_completion_filename_extensions"].copy()
    assert_equal(len(exts), 2)
    assert_equal(exts[0], "json")
    assert_equal(exts[1], "yaml")
    var d = t.flag(t.root(), "dir").value()[].annotations.copy()
    assert_equal(len(d["cobra_annotation_bash_completion_subdirs_in_dir"]), 0)
    var c = t.flag(t.root(), "cust").value()[].annotations.copy()
    assert_equal(c["cobra_annotation_bash_completion_custom"][0], "__root_custom")
    var pf = t.persistent_flags(t.root())[].lookup("pfile").value()[].annotations.copy()
    assert_equal(pf["cobra_annotation_bash_completion_filename_extensions"][0], "txt")
    var pd = t.persistent_flags(t.root())[].lookup("pdir").value()[].annotations.copy()
    assert_true("cobra_annotation_bash_completion_subdirs_in_dir" in pd)
    var failed = 0
    try:
        t.mark_flag_filename(t.root(), "nope", ["x"])
    except e:
        failed += 1
        assert_true("nope" in String(e))
    try:
        t.mark_flag_dirname(t.root(), "nope")
    except e:
        failed += 1
    try:
        t.mark_flag_custom(t.root(), "nope", "f")
    except e:
        failed += 1
    try:
        t.mark_persistent_flag_filename(t.root(), "nope", ["x"])
    except e:
        failed += 1
    try:
        t.mark_persistent_flag_dirname(t.root(), "nope")
    except e:
        failed += 1
    assert_equal(failed, 5)


def _read(path: String) raises -> String:
    with open(path, "r") as f:
        return f.read()


def test_cob_411_no_any_in_public_api() raises:
    """COB-411: no `any`-typed value appears in the cobra/fang public API:
    the sources use no AnyType / `Any` parameters and hand-heterogeneous
    values to closed Variants or tagged structs."""
    var files = [
        "src/cobra/__init__.mojo",
        "src/cobra/tree.mojo",
        "src/cobra/args.mojo",
        "src/cobra/support.mojo",
        "src/fang/execute.mojo",
    ]
    for f in files:
        var text = _read(f)
        assert_false(": Any" in text, f)
        assert_false("[Any]" in text, f)
        assert_false("AnyType" in text.replace("Movable & Deinitable", ""), f)


def test_cob_412_default_output_independent_of_template_engine() raises:
    """COB-412: the default help/usage/version path does not need the
    template engine, and the core does not import it. tree.mojo only
    reaches the engine through `_render_template`, used when a custom
    template is set."""
    var core = _read("src/cobra/tree.mojo")
    assert_equal(core.count("tui.cobra.template import"), 1)
    # Default output with no template installed.
    var t = CommandTree[NoState](_runnable("root"), NoState())
    t.node(t.root())[].cmd.short = "short"
    t.node(t.root())[].cmd.version = "1.0"
    var o = Sink.to_buffer()
    _ = t._default_help(t.root(), o)
    assert_true("Usage:" in o.text())
    var vb = Sink.to_buffer()
    t._default_version(t.root(), vb)
    assert_equal(vb.text(), "root version 1.0\n")
    # The only module importing the engine other than tree.mojo is tests.
    for f in ["src/cobra/args.mojo", "src/cobra/support.mojo", "src/fang/help.mojo"]:
        assert_false("cobra.template" in _read(f), f)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
