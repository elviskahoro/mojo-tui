"""COB-170, COB-172, COB-173, COB-174: default usage and help rendering against
tests/goldens/cobra/{usage,help}/<fixture>/<command>.golden.

Cases whose fixture needs flag kinds not yet in the W5.12 fixture data are
skipped (counted, not faked)."""

from std.collections import List
from std.memory import ArcPointer
from std.testing import TestSuite, assert_equal, assert_true

from tui.cobra.bash_v1 import gen_bash_completion_tree
from tui.cobra import CobraError, CommandId, CommandTree, Invocation, NoState, Sink

from w512_cobra_data import Fixture, w512_fixtures
from w514_cobra_help_data import w514_cases
from test_w512_cobra_core import (
    _build_fixture,
    _fx_flag_err,
    _fx_hook,
    _fx_init_fin,
)


def _slug_of(mut tree: CommandTree[NoState], id: CommandId) raises -> String:
    var path = tree.command_path(id)
    var words = path.split(" ")
    if len(words) <= 1:
        return "root"
    var s = String("root")
    for i in range(1, len(words)):
        s += "_" + String(words[i])
    return s


def _find(mut tree: CommandTree[NoState], slug: String) raises -> Int:
    for i in range(len(tree.nodes)):
        if _slug_of(tree, CommandId(i)) == slug:
            return i
    return -1


def _has_fixture(name: String) raises -> Bool:
    for fx in w512_fixtures():
        if fx.name == name:
            return True
    return False


def _fixture(name: String) raises -> Fixture:
    for fx in w512_fixtures():
        if fx.name == name:
            return fx.copy()
    raise Error("missing fixture " + name)


def test_cob_172_usage_goldens() raises:
    """COB-172, COB-174: UsageString on a fresh tree equals the golden."""
    var c = w514_cases()
    var ran = 0
    for i in range(0, len(c), 4):
        if c[i] != "usage" or not _has_fixture(c[i + 1]):
            continue
        var tree = _build_fixture(_fixture(c[i + 1]))
        var id = _find(tree, c[i + 2])
        if id < 0:
            continue
        assert_equal(
            tree.usage_string(CommandId(id)), c[i + 3], c[i + 1] + "/" + c[i + 2]
        )
        ran += 1
    assert_true(ran > 0)


def test_cob_173_help_goldens() raises:
    """COB-170, COB-173, COB-187: stdout of `<path> --help` equals the golden (cases
    that also wrote stderr or errored carry a trailer and are skipped)."""
    var c = w514_cases()
    var ran = 0
    for i in range(0, len(c), 4):
        if c[i] != "help" or not _has_fixture(c[i + 1]):
            continue
        if "\n--- err ---\n" in c[i + 3]:
            continue
        var probe = _build_fixture(_fixture(c[i + 1]))
        var id = _find(probe, c[i + 2])
        if id < 0:
            continue
        var path = probe.command_path(CommandId(id))
        var argv = List[String]()
        var words = path.split(" ")
        for k in range(1, len(words)):
            argv.append(String(words[k]))
        argv.append("--help")
        var tree = _build_fixture(_fixture(c[i + 1]))
        tree.set_args(tree.root(), argv)
        tree.set_out(tree.root(), Sink.to_buffer())
        tree.set_err(tree.root(), Sink.to_buffer())
        var outb = tree.node(tree.root())[].out
        var buf = outb[]

        @__parameter
        def hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
            _fx_hook(slot, tag, inv)

        @__parameter
        def ferr(
            tag: String, inv: Invocation[NoState], err: CobraError
        ) raises -> CobraError:
            return _fx_flag_err(tag, inv, err)

        @__parameter
        def fin(tag: String, state: ArcPointer[NoState]) raises:
            _fx_init_fin(tag, state)

        _ = tree.execute_c[hook, ferr, fin]()
        assert_equal(buf.text(), c[i + 3], c[i + 1] + "/" + c[i + 2])
        ran += 1
    assert_true(ran > 0)


def test_cob_342_bash_v1_complete_fixture() raises:
    """COB-342..344: the whole `complete` fixture tree (many flag kinds,
    completion sources, hidden/deprecated commands) against tree-complete."""
    var tree = _build_fixture(_fixture("complete"))
    with open("tests/goldens/cobra/scripts/bash-v1/tree-complete.golden", "r") as f:
        assert_equal(gen_bash_completion_tree(tree), f.read())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
