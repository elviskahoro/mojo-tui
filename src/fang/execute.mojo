"""tui.fang.execute: fang's `execute` over a cobra tree (CLI-001..009, 020..026,
060/061, 140).

The styled help is rendered up front for every command and stored in the
command's help tag (`fang:<text>`), because help hooks are plain tags (no
stored closures). Errors go through `render_error` to the root's stderr.
"""

from std.memory import ArcPointer
from std.os import getenv

from tui.cobra import (
    AppState,
    CobraError,
    Command,
    CommandId,
    CommandTree,
    Context,
    ExecResult,
    Invocation,
    SLOT_HELP,
    SLOT_RUN,
)
from tui.cobra.args import ArgsRule
from tui.fang.adapter import help_model
from tui.tea.signals import SignalPage
from tui.fang.core import resolve_version
from tui.fang.errors import render_error
from tui.fang.help import HelpSection, render_help
from tui.fang.man import render_man

comptime HELP_TAG_PREFIX = "fang:"
comptime MAN_TAG_PREFIX = "fangman:"
comptime DEFAULT_WIDTH = 120


struct Settings(Copyable, Movable):
    """CLI-001 defaults: version on, completions on."""

    var version: String
    var commit: String
    var without_version: Bool
    var without_completions: Bool
    var build_version: String
    var build_commit: String
    var sections: List[HelpSection]
    var error_template: String  # "" = default handler; else `{error}` template
    # CLI-080: these signals cancel the run context. CLI-083: the handler
    # stays installed until `execute` returns, so a repeated signal is
    # counted (not delivered to the default handler) while the command winds
    # down; defaults are restored on return.
    var notify_signals: List[Int]

    def __init__(out self):
        self.version = String()
        self.commit = String()
        self.without_version = False
        self.without_completions = False
        self.build_version = String()
        self.build_commit = String()
        self.sections = List[HelpSection]()
        self.error_template = String()
        self.notify_signals = List[Int]()


def fang_width() -> Int:
    """CLI-140: `__FANG_TEST_WIDTH` (non-numeric -> 0), else 120."""
    var v = getenv("__FANG_TEST_WIDTH")
    if v == "":
        return DEFAULT_WIDTH
    try:
        return atol(v)
    except:
        return 0


def _help_hook[
    S: AppState,
    user_hook: def(Int, String, mut Invocation[S]) capturing raises -> None,
](slot: Int, tag: String, mut inv: Invocation[S]) raises:
    if slot == SLOT_HELP and tag.startswith(HELP_TAG_PREFIX):
        inv.out().write(String(tag[byte = HELP_TAG_PREFIX.byte_length() :]))
    elif slot == SLOT_RUN and tag.startswith(MAN_TAG_PREFIX):
        # CLI-041: the page goes to the process stdout, not the command writer.
        print(String(tag[byte = MAN_TAG_PREFIX.byte_length() :]), end="")
    else:
        user_hook(slot, tag, inv)


def _no_flag_err[
    S: AppState
](tag: String, inv: Invocation[S], err: CobraError) raises -> CobraError:
    return err


def _no_init_fin[S: AppState](tag: String, state: ArcPointer[S]) raises:
    pass


def _nop_hook[S: AppState](slot: Int, tag: String, mut inv: Invocation[S]) raises:
    pass


def execute[
    S: AppState
](mut tree: CommandTree[S], args: List[String], settings: Settings) raises -> Optional[
    CobraError
]:
    """Run with no application hooks (commands only render help/errors)."""
    return execute_with[S, _nop_hook[S]](tree, args, settings)


def execute_with[
    S: AppState,
    user_hook: def(Int, String, mut Invocation[S]) capturing raises -> None,
](mut tree: CommandTree[S], args: List[String], settings: Settings) raises -> Optional[
    CobraError
]:
    """Run the tree like `fang.Execute`; returns the command error (after the
    styled error has been written to the root's stderr). `user_hook` handles
    the run/pre/post hook tags of the application's commands."""
    var root = tree.root()
    var np = tree.node(root)
    np[].cmd.silence_usage = True
    np[].cmd.silence_errors = True
    if not settings.without_version:
        np[].cmd.version = resolve_version(
            settings.version,
            settings.commit,
            settings.build_version,
            settings.build_commit,
        )
    if settings.without_completions:
        np[].cmd.completion_options.disable_default_cmd = True
    tree.set_args(root, args.copy())
    # CLI-040: the hidden `man` command makes the root a parent, so `help`
    # and `completion` exist (CLI-231). Its roff output is not ported yet.
    var man = Command[S]("man")
    man.short = "Generates manpages"
    man.hidden = True
    man.args = Optional[ArgsRule](ArgsRule.no_args())
    man.disable_flags_in_use_line = True
    _ = tree.add_command(root, man^)
    var width = fang_width()
    # What execute adds before running, so help can list it (CLI-005).
    tree.init_default_completion_cmd(root, args)
    tree.init_default_help_cmd(root)
    for i in range(len(tree.nodes)):
        var id = CommandId(i)
        tree.init_default_help_flag(id)
    tree.init_default_version_flag(root)
    # Only the commands this invocation can print help for are rendered
    # (rendering every page up front dominates the run time).
    var targets = List[CommandId]()
    targets.append(root)
    var fr = tree.find(root, args.copy())
    if fr.error == None and not fr.command.is_none():
        targets.append(fr.command)
    if len(args) > 0 and args[0] == "help":
        var rest = List[String]()
        for i in range(1, len(args)):
            rest.append(args[i])
        var fr2 = tree.find(root, rest^)
        if fr2.error == None and not fr2.command.is_none():
            targets.append(fr2.command)
    for id in targets:
        var model = help_model(tree, id)
        for sec in settings.sections:
            model.sections.append(sec.copy())
        tree.set_help_fn_tag(id, HELP_TAG_PREFIX + render_help(model, width))
    # The man page text is fixed at setup time; the date is a placeholder
    # (upstream uses time.Now()).
    var man_id = tree.commands(root)[0]
    for cid in tree.commands(root):
        if tree.name(cid) == "man":
            man_id = cid
    tree.node(man_id)[].cmd.hooks.run = MAN_TAG_PREFIX + render_man(tree)
    var res: ExecResult
    if len(settings.notify_signals) == 0:
        # CLI-081: no handlers installed, default dispositions apply.
        res = tree.execute_c[
            _help_hook[S, user_hook], _no_flag_err[S], _no_init_fin[S]
        ]()
    else:
        # CLI-080: the run context reads as cancelled once any of these
        # signals arrives; defaults are restored when execute returns.
        var page = SignalPage()
        var ctx = Context()
        for sig in settings.notify_signals:
            ctx.cancel.watch_counter(page.counters_address(), sig, page.count(sig))
            page.arm(sig)
        tree.set_context(root, ctx^)
        res = tree.execute_c[
            _help_hook[S, user_hook], _no_flag_err[S], _no_init_fin[S]
        ]()
        for sig in settings.notify_signals:
            page.restore_default(sig)
    if res.error != None:
        var w = tree.err_or_stderr(root)
        if settings.error_template != "":
            # CLI-196: a custom handler fully replaces the styled output.
            w.write(
                settings.error_template.replace("{error}", res.error.value().message)
                + "\n"
            )
        else:
            w.write(render_error(res.error.value().message, width))
    return res.error
