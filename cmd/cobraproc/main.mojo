"""Cobra process-golden harness (task W5.12, issue #63).

Two modes, both against the `deprecated` fixture (root `root` with the
deprecated `olds` and `news` subcommands, exactly as
tests/goldens/cobra/fixtures/deprecated.json builds it):

- `default-writers`: SetArgs(["olds"]) and NO SetOut/SetErr, so the
  deprecation notice goes to process stderr (Print → OutOrStderr) and
  the run output to process stdout. Compares byte for byte against
  exec/deprecated/deprecated_cmd_default_writers.json through
  scripts/run_w512_process_goldens.py.
- any other arguments: SetArgs is NOT called, so `execute` falls back
  to the process argument list (COB-416, dropping element 0) — the
  runner drives this as `build/cobraproc olds` and expects the same
  bytes.

The exec corpus with writers set runs in-process in
tests/test_w512_cobra_core.mojo; only default-writer routing needs a
real process (the W5.9 pflagproc precedent).
"""

from std.sys import argv

from tui.cobra import (
    Command,
    CommandTree,
    CobraError,
    Invocation,
    NoState,
    SLOT_RUN,
)
from tui.cobra.support import ArcPointer
from tui.pflag.values import go_quote


def _build_deprecated_fixture() raises -> CommandTree[NoState]:
    var root = Command[NoState]("root")
    root.hooks.run = "fx"
    var olds = Command[NoState]("olds")
    olds.short = "Old sub"
    olds.deprecated = "use news instead"
    olds.hooks.run = "fx"
    var news = Command[NoState]("news")
    news.short = "New sub"
    news.hooks.run = "fx"
    var tree = CommandTree[NoState](root^, NoState())
    var rid = tree.root()
    _ = tree.add_command(rid, olds^)
    _ = tree.add_command(rid, news^)
    return tree^


def main() raises:
    var tree = _build_deprecated_fixture()
    var raw = argv()
    if len(raw) > 1 and raw[1] == "default-writers":
        tree.set_args(tree.root(), [String("olds")])
    # else: no SetArgs — execute reads the process arguments (COB-416).

    @__parameter
    def hook(slot: Int, tag: String, mut inv: Invocation[NoState]) raises:
        # The golden generator's run hook: `run: <path> args=[...]` to
        # OutOrStdout (process stdout with default writers).
        if slot == SLOT_RUN:
            var w = inv.out()
            var args = inv.args()
            var quoted = String()
            var first = True
            for a in args:
                if not first:
                    quoted += ","
                first = False
                quoted += go_quote(a)
            w.write("run: " + inv.command_path() + " args=[" + quoted + "]\n")

    @__parameter
    def ferr(
        tag: String, inv: Invocation[NoState], err: CobraError
    ) raises -> CobraError:
        return err.copy()

    @__parameter
    def fin(tag: String, state: ArcPointer[NoState]) raises:
        _ = tag
        _ = state

    var res = tree.execute_c[hook, ferr, fin]()
    if res.error != None:
        # Not covered by a golden; surface it loudly.
        raise Error("cobraproc: unexpected error " + res.error[].message)
