"""COB-340..COB-348: completion scripts against the cobra goldens."""

from std.testing import TestSuite, assert_equal, assert_true

from tui.cobra.scripts import (
    mark_zsh_comp_positional_argument_file,
    mark_zsh_comp_positional_argument_words,
    gen_bash_completion,
    gen_bash_completion_v2,
    gen_fish_completion,
    gen_powershell_completion,
    gen_zsh_completion,
)

from tui.cobra import Command, CommandTree, NoState
from tui.cobra.bash_v1 import gen_bash_completion_tree

from tests.cobra_script_data import script_goldens


def _gen(variant: String, name: String) raises -> String:
    if variant == "bash-v1":
        return gen_bash_completion(name)
    if variant == "bash-v2":
        return gen_bash_completion_v2(name, True)
    if variant == "bash-v2-nodesc":
        return gen_bash_completion_v2(name, False)
    if variant == "zsh":
        return gen_zsh_completion(name, True)
    if variant == "zsh-nodesc":
        return gen_zsh_completion(name, False)
    if variant == "fish":
        return gen_fish_completion(name, True)
    if variant == "fish-nodesc":
        return gen_fish_completion(name, False)
    if variant == "powershell":
        return gen_powershell_completion(name, False)
    if variant == "powershell-desc":
        return gen_powershell_completion(name, True)
    raise Error("unknown variant " + variant)


def test_cob_340_348_scripts_match_goldens() raises:
    """COB-340, COB-341, COB-345, COB-347, COB-348, COB-349: byte-identical
    bash v2, zsh, fish and powershell scripts (with and without
    descriptions) for plain, dashed, dotted and coloned names."""
    var g = script_goldens()
    for i in range(0, len(g), 3):
        var got = _gen(g[i], g[i + 1])
        assert_equal(got.byte_length(), g[i + 2].byte_length(), g[i] + " " + g[i + 1])
        assert_equal(got, g[i + 2], g[i] + " " + g[i + 1])


def _read(rel: String) raises -> String:
    with open("tests/goldens/cobra/scripts/bash-v1/" + rel, "r") as f:
        return f.read()


def test_cob_342_bash_v1_tree_prog() raises:
    """COB-342: per-command functions for a root with one runnable child."""
    var t = CommandTree[NoState](Command[NoState]("prog")^, NoState())
    t.node(t.root())[].cmd.hooks.run = "x"
    var sub = Command[NoState]("sub")
    sub.hooks.run = "x"
    _ = t.add_command(t.root(), sub^)
    assert_equal(gen_bash_completion_tree(t), _read("prog.golden"))


def test_cob_342_344_bash_v1_full_tree() raises:
    """COB-342, COB-343, COB-344: aliases, flags (hidden/deprecated skipped, shorthand,
    local non-persistent), custom/filename/dir/go completions, required
    flags, valid args and arg aliases, completion functions."""
    var rc = Command[NoState]("root")
    rc.short = "Root"
    rc.aliases = [String("r")]
    rc.hooks.run = "x"
    rc.bash_completion_function = '__root_custom_func() {\n\tCOMPREPLY=( "hello" )\n}'
    var t = CommandTree[NoState](rc^, NoState())
    var root = t.root()
    var pf = t.persistent_flags(root)
    _ = pf[].int("introot", -1, "help message for flag introot", "i")
    var lf = t.flags(root)
    _ = lf[].string("custom", "", "custom bash func")
    _ = t.flags(root)[].set_annotation(
        "custom",
        "cobra_annotation_bash_completion_custom",
        [String("__root_custom_func")],
    )
    _ = lf[].string("filename", "", "Enter a filename")
    _ = lf[].set_annotation(
        "filename",
        "cobra_annotation_bash_completion_filename_extensions",
        [String("json"), String("yaml"), String("yml")],
    )
    _ = lf[].string("theme", "", "theme to use")
    _ = lf[].set_annotation(
        "theme", "cobra_annotation_bash_completion_subdirs_in_dir", List[String]()
    )
    _ = lf[].string("hiddenflag", "", "hidden")
    t.flag(root, "hiddenflag").value()[].hidden = True
    _ = lf[].string("deprecatedflag", "", "dep")
    t.flag(root, "deprecatedflag").value()[].deprecated = "no"
    _ = lf[].bool("boolflag", False, "a bool", "b")
    _ = lf[].string("req", "", "required")
    t.mark_flag_required(root, "req")
    _ = lf[].string("comp", "", "with go completion")
    t.register_flag_completion(root, "comp", "fixed|4|a\x1fb")

    var echo = Command[NoState]("echo [string to echo]")
    echo.short = "Echo anything"
    echo.aliases = [String("say"), String("ab")]
    echo.valid_args = [String("zulu"), String("alpha\tfirst"), String("mike")]
    echo.arg_aliases = [String("z"), String("a")]
    echo.hooks.run = "x"
    var eid = t.add_command(root, echo^)
    _ = t.persistent_flags(eid)[].string(
        "strone", "one", "help message for flag strone", "s"
    )
    _ = t.flags(eid)[].int("intone", 0, "")
    var times = Command[NoState]("times")
    times.short = "times"
    times.hooks.run = "x"
    times.valid_args_function = "fixed|4|x"
    _ = t.add_command(eid, times^)
    var pr = Command[NoState]("print")
    pr.short = "print"
    pr.hooks.run = "x"
    _ = t.add_command(root, pr^)
    var hid = Command[NoState]("hidden")
    hid.hidden = True
    hid.hooks.run = "x"
    _ = t.add_command(root, hid^)
    var dep = Command[NoState]("deprecated")
    dep.deprecated = "no"
    dep.hooks.run = "x"
    _ = t.add_command(root, dep^)
    var topic = Command[NoState]("topic")
    topic.short = "Help topic"
    _ = t.add_command(root, topic^)
    assert_equal(gen_bash_completion_tree(t), _read("tree-bashv1.golden"))


def test_cob_344_bash_v1_traverse_children() raises:
    """COB-344: traverse_children drops local_nonpersistent_flags."""
    var rc = Command[NoState]("root")
    rc.traverse_children = True
    rc.hooks.run = "x"
    var t = CommandTree[NoState](rc^, NoState())
    var root = t.root()
    _ = t.flags(root)[].bool("bool-flag", False, "bool flag", "b")
    _ = t.flags(root)[].string("string-flag", "", "string flag", "s")
    var sub = Command[NoState]("sub")
    sub.hooks.run = "x"
    _ = t.add_command(root, sub^)
    assert_equal(gen_bash_completion_tree(t), _read("tree-bashv1-traverse.golden"))


def test_cob_350_debug_file_variable_and_346_noops() raises:
    """COB-350: every script reads BASH_COMP_DEBUG_FILE; COB-346: the
    deprecated zsh helpers do nothing and report success."""
    var names: List[String] = ["bash-v2", "zsh", "fish", "powershell", "bash-v1"]
    for n in names:
        assert_true("BASH_COMP_DEBUG_FILE" in _gen(String(n), "prog"), String(n))
    assert_equal(mark_zsh_comp_positional_argument_file(1, "*.go"), "")
    assert_equal(mark_zsh_comp_positional_argument_words(1, List[String]()), "")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
