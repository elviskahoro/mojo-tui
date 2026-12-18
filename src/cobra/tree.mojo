"""tui.cobra tree: command fields, tree structure, finder, run chain and
persistent flags (09-cobra.md §4.1-§4.6, §4.20; W5.12).

Upstream reference: spf13/cobra at adbc8813901bba65827259daa8e22ff94ec1f30e
(command.go). Everything here is written from scratch; upstream is read for
behaviour only.

Toolchain adaptations (Mojo 1.2.0, W0.2 spike — see
docs/decisions/w0-2-commands-callbacks-threads.md):

- Callback slots are **data tags + generic callable parameters**, not struct
  fields: callable values cannot be stored in structs on this toolchain.
  `Hooks` on a `Command` holds per-slot tag strings ("" = unset); the tree's
  `execute*` methods take one generic callable parameter per callback shape
  (`hook` for the run-hook/help/usage family, `flag_err_fn`, `init_fin`)
  and dispatch on (slot, tag). The library-owned help and completion
  commands use reserved builtin tags handled inside the run chain.
- The arena is `List[ArcPointer[Node[S]]]`; every cross-generic-boundary
  payload is pointer-shaped (W0.2 hazard: heap-owning values get corrupted
  across generic instantiations), and flag records are shared between sets
  through pflag's `FlagRef` handles (COB-415).
- `Invocation[S]` holds an untracked `Pointer` to the tree plus shared
  cells for state and args, so hooks can mutate command state and read
  writers exactly like Go's `*cobra.Command` callbacks.

Scope boundaries (recorded in docs/decisions/w5-12-cobra-core.md): the
default help/usage/version renderers, the argument validators used by the
core path, `SuggestionsFor` and `mark_flag_required` are implemented as
support for this wave's pinned outputs; their formal requirement tests
(COB-130..141, COB-150..158, COB-170..190, COB-220..225) land with
W5.13/W5.14. The completion engine (COB-260+) lands with W5.15: the
default completion command is created (so help listings are byte-exact)
but executing its shell generators raises.
"""

from std.collections import Dict, List
from std.memory import ArcPointer, Pointer
from std.os import getenv
from std.sys import argv

from tui.pflag import (
    ErrorHandling,
    FlagError,
    FlagErrorKind,
    FlagRef,
    FlagSet,
    NormalizerKind,
    OutputBuffer,
    ParseErrorsAllowlist,
    UnknownFlagsHandling,
)
from tui.pflag.flagset import Flag
from tui.pflag.values import fv_is_bool_flag, fv_string, fv_type_name

from tui.cobra.args import ArgsRule, valid_arg_value
from tui.cobra.completion_long import completion_long
from tui.cobra.scripts import (
    gen_bash_completion_v2,
    gen_fish_completion,
    gen_powershell_completion,
    gen_zsh_completion,
)
from tui.cobra.template import render as render_template
from tui.cobra.support import (
    BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION,
    MUTUALLY_EXCLUSIVE_ANNOTATION,
    ONE_REQUIRED_ANNOTATION,
    REQUIRED_IF_OTHERS_SET_ANNOTATION,
    cp_length,
    COMMAND_DISPLAY_NAME_ANNOTATION,
    FLAG_SET_BY_COBRA_ANNOTATION,
    CobraError,
    CompletionOptions,
    Context,
    ErrorKind,
    Group,
    HELP_COMMAND_NAME,
    HELP_FLAG_NAME,
    Sink,
    SinkKind,
    Source,
    ascii_lower,
    equal_fold,
    first_word,
    go_quote,
    rpad,
    trim_right_space,
)


comptime SLOT_PPRE = 0
comptime SLOT_PRE = 1
comptime SLOT_RUN = 2
comptime SLOT_POST = 3
comptime SLOT_PPOST = 4
comptime SLOT_HELP = 5
comptime SLOT_USAGE = 6

# Storable help/usage callback kinds (#125): data, not function values.
comptime CMD_FN_NONE = 0  # no data callback: tag hook, else default renderer
comptime CMD_FN_TEXT = 1  # print fixed text
comptime CMD_FN_SILENT = 2  # print nothing


struct CommandFn(Copyable, Movable):
    """A storable help/usage callback: `{kind, text}` (D-w0-3)."""

    var kind: Int
    var text: String

    def __init__(out self, kind: Int = CMD_FN_NONE, text: String = ""):
        self.kind = kind
        self.text = text


comptime SLOT_ARGS = 7  # COB-141: custom positional-args rule

# Reserved hook tags for the library-owned commands. A user tag equal to
# one of these would collide; user tags are expected to be plain words.
comptime BUILTIN_HELP_RUN = "\x01cobrabuiltin:help-run"
comptime BUILTIN_COMPLETION_RUN = "\x01cobrabuiltin:completion-run"
comptime BUILTIN_COMPLETE_RUN = "\x01cobrabuiltin:complete-run"

comptime MIN_NAME_PADDING = 11
comptime MIN_USAGE_PADDING = 25
comptime MIN_COMMAND_PATH_PADDING = 11


# ---------------------------------------------------------------------------
# Ids and state (09 §3.2)
# ---------------------------------------------------------------------------


struct CommandId(Copyable, ImplicitlyCopyable, Movable):
    """Index into `CommandTree.nodes`; -1 = none."""

    var index: Int

    def __init__(out self, index: Int):
        self.index = index

    def __eq__(self, other: CommandId) -> Bool:
        return self.index == other.index

    @staticmethod
    def none() -> CommandId:
        return CommandId(-1)

    def is_none(self) -> Bool:
        return self.index < 0


trait AppState(Deinitable, Movable):
    """User state type carried by `Invocation`; `NoState` is the default."""

    pass


struct NoState(AppState, Copyable, Movable):
    """The default, empty application state."""

    def __init__(out self):
        pass


# ---------------------------------------------------------------------------
# Command and node (09 §3.2)
# ---------------------------------------------------------------------------


@fieldwise_init
struct Hooks(Copyable, ImplicitlyCopyable, Movable):
    """Per-command hook slots as data tags (W0.2: no callable fields).

    An empty string means the slot is unset; the tree's generic `hook`
    callback receives the tag (plus a slot id) when the slot fires."""

    var persistent_pre_run: String
    var pre_run: String
    var run: String
    var post_run: String
    var persistent_post_run: String

    def __init__(out self):
        self.persistent_pre_run = ""
        self.pre_run = ""
        self.run = ""
        self.post_run = ""
        self.persistent_post_run = ""


struct Command[S: AppState](Copyable, Movable):
    """Builder value. Field names follow cobra's exported fields in
    snake_case (COB-001). `valid_args_function` is a completion-source
    tag (dispatched by the completion engine, W5.15); `args` None means
    the legacy rule (COB-131)."""

    var use: String
    var aliases: List[String]
    var suggest_for: List[String]
    var short: String
    var group_id: String
    var long: String
    var example: String
    var valid_args: List[String]  # "value" or "value\tdescription" (COB-003)
    var valid_args_function: String  # completion-source tag; "" = unset
    var args: Optional[ArgsRule]
    var arg_aliases: List[String]
    var bash_completion_function: String
    var deprecated: String
    var annotations: Dict[String, String]
    var version: String
    var hooks: Hooks
    var fparse_err_whitelist: ParseErrorsAllowlist
    var completion_options: CompletionOptions
    var traverse_children: Bool
    var hidden: Bool
    var silence_errors: Bool
    var silence_usage: Bool
    var disable_flag_parsing: Bool
    var disable_auto_gen_tag: Bool
    var disable_flags_in_use_line: Bool
    var disable_suggestions: Bool
    var suggestions_minimum_distance: Int  # <= 0 means "use 2" (COB-222)
    var run_error: String  # generator fixture: error text the run hook raises

    def __init__(out self, use: String):
        """All other fields take cobra's zero values (COB-001)."""
        self.use = use
        self.aliases = List[String]()
        self.suggest_for = List[String]()
        self.short = ""
        self.group_id = ""
        self.long = ""
        self.example = ""
        self.valid_args = List[String]()
        self.valid_args_function = ""
        self.args = Optional[ArgsRule](None)
        self.arg_aliases = List[String]()
        self.bash_completion_function = ""
        self.deprecated = ""
        self.annotations = Dict[String, String]()
        self.version = ""
        self.hooks = Hooks()
        self.fparse_err_whitelist = ParseErrorsAllowlist(
            False, UnknownFlagsHandling.ERROR_ON_UNKNOWN_FLAG
        )
        self.completion_options = CompletionOptions()
        self.traverse_children = False
        self.hidden = False
        self.silence_errors = False
        self.silence_usage = False
        self.disable_flag_parsing = False
        self.disable_auto_gen_tag = False
        self.disable_flags_in_use_line = False
        self.disable_suggestions = False
        self.suggestions_minimum_distance = 0
        self.run_error = ""


struct Node[S: AppState](Movable):
    """Arena entry: the builder fields plus cobra's private state
    (09 §3.2). Flag sets are lazily created handles sharing one error
    buffer per command."""

    var cmd: Command[Self.S]
    var parent: CommandId
    var children: List[CommandId]
    var children_sorted: Bool
    var groups: List[Group]
    var flags: Optional[ArcPointer[FlagSet]]
    var pflags: Optional[ArcPointer[FlagSet]]
    var parents_pflags: Optional[ArcPointer[FlagSet]]
    var lflags: Optional[ArcPointer[FlagSet]]
    var iflags: Optional[ArcPointer[FlagSet]]
    var flag_error_buf: OutputBuffer
    var help_fn: String  # tag; "" = default renderer
    var flag_comp: Dict[String, String]  # flag name -> completion tag (COB-296)
    var usage_fn: String
    var help_data: CommandFn
    var usage_data: CommandFn
    var help_template: Optional[String]
    var usage_template: Optional[String]
    var version_template: Optional[String]
    var flag_error_fn: String
    var help_command: CommandId
    var help_command_group_id: String
    var completion_command_group_id: String
    var err_prefix: String
    var out: Optional[Sink]
    var err: Optional[Sink]
    var input: Optional[Source]
    var ctx: Optional[Context]
    var called_as: String
    var called: Bool
    var max_use_len: Int
    var max_command_path_len: Int
    var max_name_len: Int
    var preset_args: Optional[List[String]]
    var glob_norm: Optional[NormalizerKind]

    def __init__(out self, var cmd: Command[Self.S]):
        self.cmd = cmd^
        self.parent = CommandId.none()
        self.children = List[CommandId]()
        self.children_sorted = False
        self.groups = List[Group]()
        self.flags = Optional[ArcPointer[FlagSet]](None)
        self.pflags = Optional[ArcPointer[FlagSet]](None)
        self.parents_pflags = Optional[ArcPointer[FlagSet]](None)
        self.lflags = Optional[ArcPointer[FlagSet]](None)
        self.iflags = Optional[ArcPointer[FlagSet]](None)
        self.flag_error_buf = OutputBuffer()
        self.help_fn = ""
        self.flag_comp = Dict[String, String]()
        self.usage_fn = ""
        self.help_data = CommandFn()
        self.usage_data = CommandFn()
        self.help_template = Optional[String](None)
        self.usage_template = Optional[String](None)
        self.version_template = Optional[String](None)
        self.flag_error_fn = ""
        self.help_command = CommandId.none()
        self.help_command_group_id = ""
        self.completion_command_group_id = ""
        self.err_prefix = ""
        self.out = Optional[Sink](None)
        self.err = Optional[Sink](None)
        self.input = Optional[Source](None)
        self.ctx = Optional[Context](None)
        self.called_as = ""
        self.called = False
        self.max_use_len = 0
        self.max_command_path_len = 0
        self.max_name_len = 0
        self.preset_args = Optional[List[String]](None)
        self.glob_norm = Optional[NormalizerKind](None)


# ---------------------------------------------------------------------------
# Tree configuration (09 §3.9, COB-413)
# ---------------------------------------------------------------------------


@fieldwise_init
struct TreeConfig(Copyable, Movable):
    """Cobra's package globals, per tree (COB-413). Initializers and
    finalizers are tag lists dispatched through the tree's generic
    `init_fin` callback."""

    var enable_prefix_matching: Bool
    var enable_command_sorting: Bool
    var enable_case_insensitive: Bool
    var enable_traverse_run_hooks: Bool
    var initializers: List[String]
    var finalizers: List[String]
    var global_flags: Optional[ArcPointer[FlagSet]]  # stand-in for pflag.CommandLine

    def __init__(out self):
        self.enable_prefix_matching = False
        self.enable_command_sorting = True
        self.enable_case_insensitive = False
        self.enable_traverse_run_hooks = False
        self.initializers = List[String]()
        self.finalizers = List[String]()
        self.global_flags = Optional[ArcPointer[FlagSet]](None)


# ---------------------------------------------------------------------------
# Results (09 §3.2)
# ---------------------------------------------------------------------------


@fieldwise_init
struct FindResult(Copyable, Movable):
    """Result of `find`/`traverse`. `command` is -1 when traverse failed
    to parse a parent's flags."""

    var command: CommandId
    var args: List[String]
    var error: Optional[CobraError]


@fieldwise_init
struct ExecResult(Copyable, ImplicitlyCopyable, Movable):
    """Result of `execute_c`: the executed command plus its error."""

    var command: CommandId
    var error: Optional[CobraError]


# ---------------------------------------------------------------------------
# Invocation (09 §3.3)
# ---------------------------------------------------------------------------


struct Invocation[S: AppState](Movable):
    """What every hook, run function and custom validator receives
    (09 §3.3). Pointer-shaped throughout (W0.2)."""

    var _tree: Pointer[CommandTree[Self.S], MutUntrackedOrigin]
    var command: CommandId
    var _args: ArcPointer[List[String]]
    var _state: ArcPointer[Self.S]

    def __init__(
        out self,
        tree: Pointer[CommandTree[Self.S], MutUntrackedOrigin],
        command: CommandId,
        var args: List[String],
        state: ArcPointer[Self.S],
    ):
        self._tree = tree
        self.command = command
        self._args = ArcPointer[List[String]](args^)
        self._state = state

    def args(self) -> List[String]:
        var a = self._args
        return a[].copy()

    def state(mut self) -> ref[self._state] Self.S:
        return self._state[]

    def context(self) raises -> Context:
        var np = self._tree[].node(self.command)
        if np[].ctx:
            return (np[].ctx)[].copy()
        return Context.background()

    def command_path(self) raises -> String:
        """The executing command's path (harness hook traces)."""
        return self._tree[].command_path(self.command)

    def set_context(mut self, ctx: Context):
        """Visible to later hooks and the run function (COB-096)."""
        var np = self._tree[].node(self.command)
        np[].ctx = Optional[Context](ctx.copy())

    def flags(mut self) raises -> ArcPointer[FlagSet]:
        """The executing command's full flag set (live handle)."""
        return self._tree[].flags(self.command)

    def out(mut self) raises -> Sink:
        return self._tree[].out_or_stdout(self.command)

    def err(mut self) raises -> Sink:
        return self._tree[].err_or_stderr(self.command)

    def print(mut self, s: String) raises:
        """Print family: OutOrStderr (out writer, default stderr)."""
        var w = self.out_or_stderr_sink()
        w.write(s)

    def println(mut self, s: String) raises:
        self.print(s + "\n")

    def print_err(mut self, s: String) raises:
        var w = self.err_sink()
        w.write(s)

    def print_errln(mut self, s: String) raises:
        self.print_err(s + "\n")

    def out_or_stderr_sink(mut self) raises -> Sink:
        return self._tree[].out_or_stderr(self.command)

    def err_sink(mut self) raises -> Sink:
        return self._tree[].err_or_stderr(self.command)


# ---------------------------------------------------------------------------
# The tree (09 §3.2)
# ---------------------------------------------------------------------------


struct CommandTree[S: AppState](Movable):
    """One command tree: nodes, per-tree config and shared app state."""

    var nodes: List[ArcPointer[Node[Self.S]]]
    var config: TreeConfig
    var state: ArcPointer[Self.S]

    def __init__(out self, var root: Command[Self.S], var state: Self.S) raises:
        self.nodes = List[ArcPointer[Node[Self.S]]]()
        self.config = TreeConfig()
        self.state = ArcPointer[Self.S](state^)
        var node = Node[Self.S](root^)
        self.nodes.append(ArcPointer[Node[Self.S]](node^))

    def root(self) -> CommandId:
        return CommandId(0)

    def node(self, id: CommandId) -> ArcPointer[Node[Self.S]]:
        """The live node handle for `id` (aliases; mutations persist)."""
        return self.nodes[id.index]

    def valid(self, id: CommandId) -> Bool:
        return id.index >= 0 and id.index < len(self.nodes)

    def tree_ptr(mut self) -> Pointer[CommandTree[Self.S], MutUntrackedOrigin]:
        return Pointer(to=self).unsafe_origin_cast[MutUntrackedOrigin]()

    def make_invocation(
        mut self, id: CommandId, var args: List[String]
    ) -> Invocation[Self.S]:
        return Invocation[Self.S](self.tree_ptr(), id, args^, self.state)

    # -- tree structure (COB-020..COB-027) ----------------------------------

    def add_command(
        mut self, parent: CommandId, var child: Command[Self.S]
    ) raises -> CommandId:
        """COB-020: set the child's parent, append (no name dedup),
        update the parent's byte-length maxima (COB-022) and propagate
        the parent's global normalization function."""
        if not self.valid(parent):
            raise Error("cobra: add_command on invalid parent id")
        var node = Node[Self.S](child^)
        var id = CommandId(len(self.nodes))
        node.parent = parent
        self.nodes.append(ArcPointer[Node[Self.S]](node^))
        self._after_add(parent, id)
        return id

    def add_existing_command(mut self, parent: CommandId, child: CommandId) raises:
        """Re-add an existing node (the help command does this every
        execute, COB-049). Self-add raises Go's panic text (COB-020)."""
        if parent == child:
            raise Error("Command can't be a child of itself")
        if not self.valid(parent) or not self.valid(child):
            raise Error("cobra: add_existing_command on invalid id")
        var np = self.node(child)
        np[].parent = parent
        self._after_add(parent, child)

    def _after_add(mut self, parent: CommandId, child: CommandId) raises:
        var pp = self.node(parent)
        var cp = self.node(child)
        pp[].children.append(child)
        pp[].children_sorted = False
        var use_len = cp[].cmd.use.byte_length()
        if use_len > pp[].max_use_len:
            pp[].max_use_len = use_len
        var path_len = self.command_path(child).byte_length()
        if path_len > pp[].max_command_path_len:
            pp[].max_command_path_len = path_len
        var name_len = self.name(child).byte_length()
        if name_len > pp[].max_name_len:
            pp[].max_name_len = name_len
        # COB-020: propagate the global normalization function.
        if pp[].glob_norm:
            self.set_global_normalization_func(child, pp[].glob_norm[])

    def remove_command(mut self, parent: CommandId, *children: CommandId) raises:
        """COB-023: remove by identity, clear parent pointers, keep the
        order of the rest; the parent's maxima are recomputed from
        scratch over the remaining children (COB-022)."""
        var pp = self.node(parent)
        var kept = List[CommandId]()
        for cid in pp[].children:
            var removed = False
            for want in children:
                if cid == want:
                    var cp = self.node(cid)
                    cp[].parent = CommandId.none()
                    removed = True
                    break
            if not removed:
                kept.append(cid)
        pp[].children = kept^
        pp[].max_use_len = 0
        pp[].max_command_path_len = 0
        pp[].max_name_len = 0
        for cid in pp[].children:
            var cp = self.node(cid)
            var use_len = cp[].cmd.use.byte_length()
            if use_len > pp[].max_use_len:
                pp[].max_use_len = use_len
            var path_len = self.command_path(cid).byte_length()
            if path_len > pp[].max_command_path_len:
                pp[].max_command_path_len = path_len
            var name_len = self.name(cid).byte_length()
            if name_len > pp[].max_name_len:
                pp[].max_name_len = name_len

    def reset_commands(mut self, id: CommandId) raises:
        """COB-025: clear parent, children, the help command and the
        parents' persistent-flag cache (this node's view)."""
        var np = self.node(id)
        np[].parent = CommandId.none()
        np[].children = List[CommandId]()
        np[].help_command = CommandId.none()
        np[].parents_pflags = Optional[ArcPointer[FlagSet]](None)

    def add_group(mut self, id: CommandId, *groups: Group) raises:
        """COB-026: append without dedup, insertion order preserved."""
        var np = self.node(id)
        for g in groups:
            np[].groups.append(g)

    def groups(self, id: CommandId) -> List[Group]:
        var np = self.node(id)
        return np[].groups.copy()

    def contains_group(self, id: CommandId, group_id: String) -> Bool:
        var np = self.node(id)
        for g in np[].groups:
            if g.id == group_id:
                return True
        return False

    def all_child_commands_have_group(mut self, id: CommandId) -> Bool:
        """COB-027."""
        var np = self.node(id)
        for cid in np[].children:
            var cp = self.node(cid)
            if self.is_available_command(cid) or cid == np[].help_command:
                if cp[].cmd.group_id == "":
                    return False
        return True

    def commands(mut self, id: CommandId) -> List[CommandId]:
        """COB-024: children sorted by name (byte order, stable) the
        first time called after a change when sorting is enabled."""
        var np = self.node(id)
        if self.config.enable_command_sorting and not np[].children_sorted:
            var kids = np[].children.copy()
            # Insertion sort: stable, ascending byte order.
            var n = len(kids)
            for i in range(1, n):
                var j = i
                while j > 0:
                    var a = self.name(kids[j])
                    var b = self.name(kids[j - 1])
                    if not (a < b):
                        break
                    var tmp = kids[j]
                    kids[j] = kids[j - 1]
                    kids[j - 1] = tmp
                    j -= 1
            np[].children = kids^
            np[].children_sorted = True
        return np[].children.copy()

    # -- naming and predicates (COB-021, COB-028..COB-038) -----------------

    def name(self, id: CommandId) -> String:
        var np = self.node(id)
        return first_word(np[].cmd.use)

    def display_name(self, id: CommandId) raises -> String:
        """COB-031: the display-name annotation if present (even empty),
        else `name`."""
        var np = self.node(id)
        if COMMAND_DISPLAY_NAME_ANNOTATION in np[].cmd.annotations:
            return np[].cmd.annotations[COMMAND_DISPLAY_NAME_ANNOTATION]
        return self.name(id)

    def command_path(mut self, id: CommandId) raises -> String:
        """COB-032: root renders its display name; children append their
        plain name to the parent's path."""
        var np = self.node(id)
        if np[].parent.is_none():
            return self.display_name(id)
        var pp = np[].parent
        return self.command_path(pp) + " " + self.name(id)

    def use_line(mut self, id: CommandId) raises -> String:
        """COB-033."""
        var np = self.node(id)
        var use = np[].cmd.use
        var nm = self.name(id)
        var dn = self.display_name(id)
        # Replace the first occurrence of `name` with `display_name`.
        if nm != "":
            var n = use.byte_length()
            var m = nm.byte_length()
            var p = use.unsafe_ptr()
            var i: Int = 0
            while i + m <= n:
                var matched = True
                var k: Int = 0
                while k < m:
                    if p[unsafe_offset=i + k] != nm.unsafe_ptr()[unsafe_offset=k]:
                        matched = False
                        break
                    k += 1
                if matched:
                    var tail = i + m
                    use = String(use[byte=0:i]) + dn + String(use[byte=tail:n])
                    break
                i += 1
        var useline = String()
        if not np[].parent.is_none():
            var pp = np[].parent
            useline = self.command_path(pp) + " " + use
        else:
            useline = use
        if np[].cmd.disable_flags_in_use_line:
            return useline
        if self.has_available_flags(id) and not (
            useline.find("[flags]").or_else(-1) >= 0
        ):
            useline += " [flags]"
        return useline

    def name_and_aliases(self, id: CommandId) -> String:
        """COB-030: `name, alias1, alias2`."""
        var np = self.node(id)
        var out = self.name(id)
        for a in np[].cmd.aliases:
            out += ", " + a
        return out

    def has_alias(mut self, id: CommandId, s: String) -> Bool:
        """COB-030: aliases compare with the case rule of COB-072."""
        var np = self.node(id)
        for a in np[].cmd.aliases:
            if self._command_name_matches(a, s):
                return True
        return False

    def called_as(self, id: CommandId) -> String:
        """COB-038."""
        var np = self.node(id)
        if np[].called:
            return np[].called_as
        return ""

    def runnable(self, id: CommandId) -> Bool:
        """COB-035: a run hook slot is set."""
        var np = self.node(id)
        return np[].cmd.hooks.run != ""

    def has_example(self, id: CommandId) -> Bool:
        var np = self.node(id)
        return np[].cmd.example != ""

    def has_parent(self, id: CommandId) -> Bool:
        var np = self.node(id)
        return not np[].parent.is_none()

    def parent(self, id: CommandId) -> CommandId:
        var np = self.node(id)
        return np[].parent

    def root_of(self, id: CommandId) -> CommandId:
        """COB-035: walk to the top."""
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].parent.is_none():
                return cur
            cur = np[].parent

    def visit_parents[
        CbT: def(CommandId) raises -> None
    ](mut self, id: CommandId, cb: CbT) raises:
        """COB-035: nearest parent first."""
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].parent.is_none():
                return
            cur = np[].parent
            cb(cur)

    def is_available_command(mut self, id: CommandId) -> Bool:
        """COB-028."""
        var np = self.node(id)
        if np[].cmd.deprecated != "" or np[].cmd.hidden:
            return False
        if self.has_parent(id):
            var pp = np[].parent
            var ppn = self.node(pp)
            if ppn[].help_command == id:
                return False
        if self.runnable(id) or self.has_available_sub_commands(id):
            return True
        return False

    def is_additional_help_topic_command(mut self, id: CommandId) -> Bool:
        """COB-029."""
        var np = self.node(id)
        if self.runnable(id) or np[].cmd.deprecated != "" or np[].cmd.hidden:
            return False
        for cid in np[].children:
            if not self.is_additional_help_topic_command(cid):
                return False
        return True

    def has_sub_commands(self, id: CommandId) -> Bool:
        var np = self.node(id)
        return len(np[].children) > 0

    def has_available_sub_commands(mut self, id: CommandId) -> Bool:
        """COB-029."""
        var np = self.node(id)
        for cid in np[].children:
            if self.is_available_command(cid):
                return True
        return False

    def has_help_sub_commands(mut self, id: CommandId) -> Bool:
        """COB-029."""
        var np = self.node(id)
        for cid in np[].children:
            if self.is_additional_help_topic_command(cid):
                return True
        return False

    def name_padding(mut self, id: CommandId) -> Int:
        """COB-036: max(11, parent's max name length); a root gets 11."""
        var np = self.node(id)
        if np[].parent.is_none():
            return MIN_NAME_PADDING
        var pp = np[].parent
        var ppn = self.node(pp)
        if MIN_NAME_PADDING > ppn[].max_name_len:
            return MIN_NAME_PADDING
        return ppn[].max_name_len

    def usage_padding(mut self, id: CommandId) -> Int:
        var np = self.node(id)
        if np[].parent.is_none():
            return MIN_USAGE_PADDING
        var pp = np[].parent
        var ppn = self.node(pp)
        if MIN_USAGE_PADDING > ppn[].max_use_len:
            return MIN_USAGE_PADDING
        return ppn[].max_use_len

    def command_path_padding(mut self, id: CommandId) -> Int:
        var np = self.node(id)
        if np[].parent.is_none():
            return MIN_COMMAND_PATH_PADDING
        var pp = np[].parent
        var ppn = self.node(pp)
        if MIN_COMMAND_PATH_PADDING > ppn[].max_command_path_len:
            return MIN_COMMAND_PATH_PADDING
        return ppn[].max_command_path_len

    def _command_name_matches(mut self, s: String, t: String) -> Bool:
        """COB-072: exact unless case-insensitive, then Unicode
        case-folding equality."""
        if self.config.enable_case_insensitive:
            return equal_fold(s, t)
        return s == t

    def _has_name_or_alias_prefix(mut self, id: CommandId, prefix: String) -> Bool:
        """COB-064 helper; prefix matching is always case-sensitive.
        Sets `called_as` to the matched name/alias as a side effect."""
        var np = self.node(id)
        var nm = self.name(id)
        var plen = prefix.byte_length()
        if nm.byte_length() >= plen and String(nm[byte=0:plen]) == prefix:
            np[].called_as = nm
            return True
        for alias in np[].cmd.aliases:
            if alias.byte_length() >= plen and String(alias[byte=0:plen]) == prefix:
                np[].called_as = alias
                return True
        return False

    # -- setters (writers, context, templates, tags) ------------------------

    def set_out(mut self, id: CommandId, sink: Sink) raises:
        var np = self.node(id)
        np[].out = Optional[Sink](sink)

    def set_err(mut self, id: CommandId, sink: Sink) raises:
        var np = self.node(id)
        np[].err = Optional[Sink](sink)

    def set_output(mut self, id: CommandId, sink: Sink) raises:
        """COB-201 (deprecated upstream): sets both out and err."""
        self.set_out(id, sink)
        self.set_err(id, sink)

    def set_in(mut self, id: CommandId, source: Source) raises:
        var np = self.node(id)
        np[].input = Optional[Source](source)

    def set_context(mut self, id: CommandId, ctx: Context) raises:
        var np = self.node(id)
        np[].ctx = Optional[Context](ctx.copy())

    def set_err_prefix(mut self, id: CommandId, prefix: String) raises:
        var np = self.node(id)
        np[].err_prefix = prefix

    def set_help_fn_tag(mut self, id: CommandId, tag: String) raises:
        var np = self.node(id)
        np[].help_fn = tag

    def set_usage_fn_tag(mut self, id: CommandId, tag: String) raises:
        var np = self.node(id)
        np[].usage_fn = tag

    def set_help_fn(mut self, id: CommandId, f: CommandFn) raises:
        """Install a storable help callback (inherited like the tag)."""
        var np = self.node(id)
        np[].help_data = CommandFn(f.kind, f.text)

    def set_usage_fn(mut self, id: CommandId, f: CommandFn) raises:
        """Install a storable usage callback (inherited like the tag)."""
        var np = self.node(id)
        np[].usage_data = CommandFn(f.kind, f.text)

    def set_flag_error_fn_tag(mut self, id: CommandId, tag: String) raises:
        var np = self.node(id)
        np[].flag_error_fn = tag

    def set_help_template(mut self, id: CommandId, template: String) raises:
        """COB-186 (W5.14): stored; executing it raises
        TEMPLATE_UNSUPPORTED until the template engine exists."""
        var np = self.node(id)
        # COB-183: an empty template clears the custom one.
        if template == "":
            np[].help_template = Optional[String](None)
        else:
            np[].help_template = Optional[String](template)

    def set_usage_template(mut self, id: CommandId, template: String) raises:
        var np = self.node(id)
        if template == "":
            np[].usage_template = Optional[String](None)
        else:
            np[].usage_template = Optional[String](template)

    def set_version_template(mut self, id: CommandId, template: String) raises:
        var np = self.node(id)
        np[].version_template = Optional[String](template)

    def set_help_command_group_id(mut self, id: CommandId, group_id: String) raises:
        var np = self.node(id)
        np[].help_command_group_id = group_id

    def set_completion_command_group_id(
        mut self, id: CommandId, group_id: String
    ) raises:
        var np = self.node(id)
        np[].completion_command_group_id = group_id

    def set_global_normalization_func(
        mut self, id: CommandId, kind: NormalizerKind
    ) raises:
        """COB-113: set on the full and persistent sets, stored, and
        applied recursively to existing children; children added later
        inherit it (COB-020)."""
        var np = self.node(id)
        np[].glob_norm = Optional[NormalizerKind](kind)
        var fs = self.flags(id)
        fs[].set_normalize_func(kind)
        var pfs = self.persistent_flags(id)
        pfs[].set_normalize_func(kind)
        for cid in np[].children:
            self.set_global_normalization_func(cid, kind)

    def reset_flags(mut self, id: CommandId) raises:
        """COB-114: replace the error buffer and both sets, clear the
        derived caches."""
        var np = self.node(id)
        np[].flag_error_buf = OutputBuffer()
        var fs = FlagSet(self.display_name(id), ErrorHandling.CONTINUE_ON_ERROR)
        fs.set_output(Optional[OutputBuffer](np[].flag_error_buf))
        np[].flags = Optional[ArcPointer[FlagSet]](ArcPointer[FlagSet](fs^))
        var pfs = FlagSet(self.display_name(id), ErrorHandling.CONTINUE_ON_ERROR)
        pfs.set_output(Optional[OutputBuffer](np[].flag_error_buf))
        np[].pflags = Optional[ArcPointer[FlagSet]](ArcPointer[FlagSet](pfs^))
        np[].lflags = Optional[ArcPointer[FlagSet]](None)
        np[].iflags = Optional[ArcPointer[FlagSet]](None)
        np[].parents_pflags = Optional[ArcPointer[FlagSet]](None)

    def set_args(mut self, id: CommandId, args: List[String]) raises:
        """COB-043: an empty list means "no arguments" (it does not fall
        back to argv); only an unset value does."""
        var np = self.node(id)
        np[].preset_args = Optional[List[String]](args.copy())

    def clear_args(mut self, id: CommandId) raises:
        var np = self.node(id)
        np[].preset_args = Optional[List[String]](None)

    # -- flag sets (COB-100..COB-106) ---------------------------------------

    def _new_set(mut self, id: CommandId) raises -> FlagSet:
        var np = self.node(id)
        var fs = FlagSet(self.display_name(id), ErrorHandling.CONTINUE_ON_ERROR)
        fs.set_output(Optional[OutputBuffer](np[].flag_error_buf))
        if np[].glob_norm:
            fs.set_normalize_func(np[].glob_norm[])
        return fs^

    def flags(mut self, id: CommandId) raises -> ArcPointer[FlagSet]:
        """COB-100: the full set (local + own persistent + inherited,
        after merge), lazily created, ContinueOnError, output to the
        command's flag error buffer."""
        var np = self.node(id)
        if np[].flags == None:
            var fs = self._new_set(id)
            np[].flags = Optional[ArcPointer[FlagSet]](ArcPointer[FlagSet](fs^))
        var out = np[].flags
        return out[]

    def persistent_flags(mut self, id: CommandId) raises -> ArcPointer[FlagSet]:
        """COB-100: the command's own persistent set."""
        var np = self.node(id)
        if np[].pflags == None:
            var fs = self._new_set(id)
            np[].pflags = Optional[ArcPointer[FlagSet]](ArcPointer[FlagSet](fs^))
        var out = np[].pflags
        return out[]

    def local_flags(mut self, id: CommandId) raises -> ArcPointer[FlagSet]:
        """COB-102: full-set flags plus own persistent flags, minus the
        identical records found in the ancestors' cache; sort order
        mirrors the full set; the global normalizer applies."""
        self.merge_persistent_flags(id)
        var np = self.node(id)
        if np[].lflags == None:
            var fs = self._new_set(id)
            np[].lflags = Optional[ArcPointer[FlagSet]](ArcPointer[FlagSet](fs^))
        # W0.2 hazard: values captured by a closure inlined across the
        # visit_all generic boundary corrupt, so this walks plain
        # `flags()` lists (returned by value) instead.
        var lf = (np[].lflags)[]
        var full = (np[].flags)[]
        var has_pcache = np[].parents_pflags != None
        for fr in full[].flags():
            var existing = lf[].lookup(fr[].name)
            if existing != None:
                continue
            if has_pcache:
                var pcache = (np[].parents_pflags)[]
                var parent_fr = pcache[].lookup(fr[].name)
                if parent_fr != None:
                    # COB-102: skip the identical record (shared handle).
                    if Pointer(to=parent_fr[][]) == Pointer(to=fr[]):
                        continue
            lf[].add_flag_ref(fr)
        if np[].pflags != None:
            var own = (np[].pflags)[]
            for fr in own[].flags():
                var existing2 = lf[].lookup(fr[].name)
                if existing2 != None:
                    continue
                if has_pcache:
                    var pcache2 = (np[].parents_pflags)[]
                    var parent_fr2 = pcache2[].lookup(fr[].name)
                    if parent_fr2 != None:
                        if Pointer(to=parent_fr2[][]) == Pointer(to=fr[]):
                            continue
                lf[].add_flag_ref(fr)
        lf[].sort_flags = full[].sort_flags
        return lf

    def inherited_flags(mut self, id: CommandId) raises -> ArcPointer[FlagSet]:
        """COB-103: ancestors' persistent flags not shadowed by a local
        flag of the same name."""
        self.merge_persistent_flags(id)
        var np = self.node(id)
        if np[].iflags == None:
            var fs = self._new_set(id)
            np[].iflags = Optional[ArcPointer[FlagSet]](ArcPointer[FlagSet](fs^))
        var ifl = (np[].iflags)[]
        var local = self.local_flags(id)
        if np[].parents_pflags != None:
            var pcache = (np[].parents_pflags)[]
            for fr in pcache[].flags():
                var existing = ifl[].lookup(fr[].name)
                if existing != None:
                    continue
                var local_fr = local[].lookup(fr[].name)
                if local_fr != None:
                    continue
                ifl[].add_flag_ref(fr)
        return ifl

    def local_non_persistent_flags(
        mut self, id: CommandId
    ) raises -> ArcPointer[FlagSet]:
        """COB-103: local flags minus own persistent ones."""
        var np = self.node(id)
        var out = ArcPointer[FlagSet](self._new_set(id))
        var local = self.local_flags(id)
        var own = self.persistent_flags(id)
        for fr in local[].flags():
            var persistent_fr = own[].lookup(fr[].name)
            if persistent_fr == None:
                out[].add_flag_ref(fr)
        return out

    def has_flags(mut self, id: CommandId) raises -> Bool:
        return self.flags(id)[].has_flags()

    def has_persistent_flags(mut self, id: CommandId) raises -> Bool:
        return self.persistent_flags(id)[].has_flags()

    def has_local_flags(mut self, id: CommandId) raises -> Bool:
        return self.local_flags(id)[].has_flags()

    def has_inherited_flags(mut self, id: CommandId) raises -> Bool:
        return self.inherited_flags(id)[].has_flags()

    def has_available_flags(mut self, id: CommandId) raises -> Bool:
        """COB-104."""
        return self.flags(id)[].has_available_flags()

    def has_available_persistent_flags(mut self, id: CommandId) raises -> Bool:
        return self.persistent_flags(id)[].has_available_flags()

    def has_available_local_flags(mut self, id: CommandId) raises -> Bool:
        return self.local_flags(id)[].has_available_flags()

    def has_available_inherited_flags(mut self, id: CommandId) raises -> Bool:
        return self.inherited_flags(id)[].has_available_flags()

    def flag(mut self, id: CommandId, name: String) raises -> Optional[FlagRef]:
        """COB-105: full set, then own persistent set, then the
        ancestors' persistent cache."""
        var found = self.flags(id)[].lookup(name)
        if found != None:
            return found
        found = self.persistent_flags(id)[].lookup(name)
        if found != None:
            return found
        var np = self.node(id)
        if np[].parents_pflags != None:
            var pcache = np[].parents_pflags
            return pcache[][].lookup(name)
        return Optional[FlagRef](None)

    def merge_persistent_flags(mut self, id: CommandId) raises:
        """COB-101: refresh the ancestors' cache (nearest ancestor
        first), then add own persistent flags and the cache into the full
        set, skipping names already present."""
        self._update_parents_pflags(id)
        var np = self.node(id)
        var fs = self.flags(id)
        var own = np[].pflags
        if own != None:
            fs[].add_flag_set(own[][])
        var pcache = np[].parents_pflags
        if pcache != None:
            fs[].add_flag_set(pcache[][])

    def _update_parents_pflags(mut self, id: CommandId) raises:
        var np = self.node(id)
        if np[].parents_pflags == None:
            var fs = self._new_set(id)
            fs.sort_flags = False
            np[].parents_pflags = Optional[ArcPointer[FlagSet]](
                ArcPointer[FlagSet](fs^)
            )
            if np[].glob_norm:
                var pc = np[].parents_pflags
                pc[][].set_normalize_func(np[].glob_norm[])
        # COB-117: the process-global set merges into the root's
        # persistent flags (upstream pflag.CommandLine).
        if self.config.global_flags != None:
            var gf = self.config.global_flags
            var rootp = self.persistent_flags(self.root())
            rootp[].add_flag_set(gf[][])

        # VisitParents: nearest ancestor first.
        var cur = id
        while True:
            var cp = self.node(cur)
            if cp[].parent.is_none():
                return
            cur = cp[].parent
            var pp = self.node(cur)
            var pcache = np[].parents_pflags
            var own = pp[].pflags
            if own != None:
                pcache[][].add_flag_set(own[][])

    def parse_flags(
        mut self, id: CommandId, args: List[String]
    ) raises -> Optional[CobraError]:
        """COB-106: no-op with DisableFlagParsing; else merge, copy the
        allowlist (COB-005) and parse; new buffer text after a
        successful parse is printed via `print`."""
        var np = self.node(id)
        if np[].cmd.disable_flag_parsing:
            return Optional[CobraError](None)
        var before = np[].flag_error_buf.text().byte_length()
        self.merge_persistent_flags(id)
        var fs = self.flags(id)
        fs[].parse_errors_allowlist = np[].cmd.fparse_err_whitelist.copy()
        var err = fs[].parse(args)
        var after = np[].flag_error_buf.text().byte_length()
        if err == None and after > before:
            self.print(id, np[].flag_error_buf.text())
        if err != None:
            var wraps = err[].kind == FlagErrorKind.HELP
            var kind = ErrorKind.FLAG_PARSE
            if err[].is_usage_error():
                kind = ErrorKind.USAGE
            return Optional[CobraError](CobraError(kind, err[].message(), wraps))
        return Optional[CobraError](None)

    def args_len_at_dash(mut self, id: CommandId) raises -> Int:
        """COB-115."""
        return self.flags(id)[].args_len_at_dash()

    def init_default_help_flag(mut self, id: CommandId) raises:
        """COB-107/COB-108: after merging, add `help` (bool, -h) when
        absent; a user flag wins."""
        self.merge_persistent_flags(id)
        var fs = self.flags(id)
        var existing = fs[].lookup(HELP_FLAG_NAME)
        if existing != None:
            return
        var usage = "help for "
        var dn = self.display_name(id)
        if dn == "":
            usage += "this command"
        else:
            usage += dn
        _ = fs[].bool(HELP_FLAG_NAME, False, usage, "h")
        _ = fs[].set_annotation(
            HELP_FLAG_NAME,
            FLAG_SET_BY_COBRA_ANNOTATION,
            [String("true")],
        )

    def init_default_version_flag(mut self, id: CommandId) raises:
        """COB-109/COB-110: only when `version` is set and no version
        flag exists; shorthand `v` only when free."""
        var np = self.node(id)
        if np[].cmd.version == "":
            return
        self.merge_persistent_flags(id)
        var fs = self.flags(id)
        var existing = fs[].lookup("version")
        if existing != None:
            return
        var usage = "version for "
        if self.name(id) == "":
            usage += "this command"
        else:
            usage += self.display_name(id)
        var v_taken = fs[].shorthand_lookup("v")
        if v_taken == None:
            _ = fs[].bool("version", False, usage, "v")
        else:
            _ = fs[].bool("version", False, usage)
        _ = fs[].set_annotation(
            "version", FLAG_SET_BY_COBRA_ANNOTATION, [String("true")]
        )

    # -- flag definers (test/fixture convenience) ---------------------------

    def add_flag_bool(
        mut self,
        id: CommandId,
        name: String,
        default_value: Bool,
        usage: String,
        short: String = "",
        persistent: Bool = False,
    ) raises:
        var target = self.persistent_flags(id) if persistent else self.flags(id)
        _ = target[].bool(name, default_value, usage, short)

    def add_flag_string(
        mut self,
        id: CommandId,
        name: String,
        default_value: String,
        usage: String,
        short: String = "",
        persistent: Bool = False,
    ) raises:
        var target = self.persistent_flags(id) if persistent else self.flags(id)
        _ = target[].string(name, default_value, usage, short)

    def add_flag_int(
        mut self,
        id: CommandId,
        name: String,
        default_value: Int,
        usage: String,
        short: String = "",
        persistent: Bool = False,
    ) raises:
        var target = self.persistent_flags(id) if persistent else self.flags(id)
        _ = target[].int(name, default_value, usage, short)

    def add_flag_count(
        mut self,
        id: CommandId,
        name: String,
        usage: String,
        short: String = "",
        persistent: Bool = False,
    ) raises:
        var target = self.persistent_flags(id) if persistent else self.flags(id)
        _ = target[].count(name, usage, short)

    def set_flag_no_opt(mut self, id: CommandId, name: String, no_opt: String) raises:
        var found = self.flag(id, name)
        if found == None:
            return
        var fr = found[]
        fr[].no_opt_def_val = no_opt

    def mark_flag_hidden(mut self, id: CommandId, name: String) raises:
        var found = self.flag(id, name)
        if found == None:
            return
        var fr = found[]
        fr[].hidden = True

    def mark_flag_deprecated(mut self, id: CommandId, name: String, msg: String) raises:
        var found = self.flag(id, name)
        if found == None:
            return
        var fr = found[]
        fr[].deprecated = msg
        fr[].hidden = True

    def mark_flag_shorthand_deprecated(
        mut self, id: CommandId, name: String, msg: String
    ) raises:
        var found = self.flag(id, name)
        if found == None:
            return
        var fr = found[]
        fr[].shorthand_deprecated = msg

    def mark_flag_required(mut self, id: CommandId, name: String) raises:
        """COB-151 (support for COB-092/COB-118; formal tests in W5.13):
        annotate on the full set."""
        var fs = self.flags(id)
        var err = fs[].set_annotation(
            name, BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION, [String("true")]
        )
        if err != None:
            raise Error(err.value().message())

    def mark_persistent_flag_required(mut self, id: CommandId, name: String) raises:
        var fs = self.persistent_flags(id)
        var err = fs[].set_annotation(
            name, BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION, [String("true")]
        )
        if err != None:
            raise Error(err.value().message())

    def _annotate(
        mut self,
        fs: ArcPointer[FlagSet],
        name: String,
        key: String,
        values: List[String],
    ) raises:
        var err = fs[].set_annotation(name, key, values.copy())
        if err != None:
            raise Error(err.value().message())

    def mark_flag_filename(
        mut self, id: CommandId, name: String, exts: List[String]
    ) raises:
        """COB-370: `cobra_annotation_bash_completion_filename_extensions`
        = exts on the full flag set; unknown flags return pflag's error."""
        self._annotate(
            self.flags(id),
            name,
            "cobra_annotation_bash_completion_filename_extensions",
            exts,
        )

    def mark_persistent_flag_filename(
        mut self, id: CommandId, name: String, exts: List[String]
    ) raises:
        """COB-370: persistent-set variant of `mark_flag_filename`."""
        self._annotate(
            self.persistent_flags(id),
            name,
            "cobra_annotation_bash_completion_filename_extensions",
            exts,
        )

    def mark_flag_dirname(mut self, id: CommandId, name: String) raises:
        """COB-370: `cobra_annotation_bash_completion_subdirs_in_dir` = []."""
        self._annotate(
            self.flags(id),
            name,
            "cobra_annotation_bash_completion_subdirs_in_dir",
            List[String](),
        )

    def mark_persistent_flag_dirname(mut self, id: CommandId, name: String) raises:
        """COB-370: persistent-set variant of `mark_flag_dirname`."""
        self._annotate(
            self.persistent_flags(id),
            name,
            "cobra_annotation_bash_completion_subdirs_in_dir",
            List[String](),
        )

    def mark_flag_custom(mut self, id: CommandId, name: String, f: String) raises:
        """COB-370 (bash v1 only): `cobra_annotation_bash_completion_custom`
        = [f]; `f` is the bash function name."""
        self._annotate(
            self.flags(id),
            name,
            "cobra_annotation_bash_completion_custom",
            [f],
        )

    # -- writers --------------------------------------------------------------

    def out_or_stdout(mut self, id: CommandId) raises -> Sink:
        """Nearest set `out` walking up, else stdout (COB-203 support)."""
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].out != None:
                var o = np[].out
                return o[]
            if np[].parent.is_none():
                return Sink(SinkKind.STDOUT)
            cur = np[].parent

    def out_or_stderr(mut self, id: CommandId) raises -> Sink:
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].out != None:
                var o = np[].out
                return o[]
            if np[].parent.is_none():
                return Sink(SinkKind.STDERR)
            cur = np[].parent

    def err_or_stderr(mut self, id: CommandId) raises -> Sink:
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].err != None:
                var e = np[].err
                return e[]
            if np[].parent.is_none():
                return Sink(SinkKind.STDERR)
            cur = np[].parent

    def err_prefix(mut self, id: CommandId) -> String:
        """COB-204 support: nearest set prefix walking up, else "Error:"."""
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].err_prefix != "":
                return np[].err_prefix
            if np[].parent.is_none():
                return "Error:"
            cur = np[].parent

    def print(mut self, id: CommandId, s: String) raises:
        """Print: OutOrStderr."""
        var w = self.out_or_stderr(id)
        w.write(s)

    def println(mut self, id: CommandId, s: String) raises:
        self.print(id, s + "\n")

    def print_err(mut self, id: CommandId, s: String) raises:
        var w = self.err_or_stderr(id)
        w.write(s)

    def print_errln(mut self, id: CommandId, s: String) raises:
        self.print_err(id, s + "\n")

    # -- required flags (COB-150 support) -------------------------------------

    def validate_required_flags(mut self, id: CommandId) raises -> Optional[CobraError]:
        """COB-150 (support; formal tests land with W5.13). Skipped
        entirely with DisableFlagParsing (COB-118)."""
        var np = self.node(id)
        if np[].cmd.disable_flag_parsing:
            return Optional[CobraError](None)
        var fs = self.flags(id)
        var missing = List[String]()
        for fr in fs[].flags():
            if fr[].hidden:
                continue
            if BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION in fr[].annotations:
                if (
                    len(fr[].annotations[BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION]) > 0
                    and fr[].annotations[BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION][0]
                    == "true"
                    and not fr[].changed
                ):
                    missing.append(fr[].name)
        if len(missing) > 0:
            # Upstream: fmt.Errorf(`required flag(s) "%s" not set`,
            # strings.Join(names, `", "`)) — one quote pair around the
            # `", "`-joined names, not per-name quoting.
            var joined = String()
            for i in range(len(missing)):
                if i > 0:
                    joined += '", "'
                joined += missing[i]
            return Optional[CobraError](
                CobraError(
                    ErrorKind.REQUIRED_FLAGS,
                    'required flag(s) "' + joined + '" not set',
                )
            )
        return Optional[CobraError](None)

    def _mark_group(
        mut self,
        id: CommandId,
        names: List[String],
        annotation: String,
        what: String,
    ) raises:
        """COB-152: append the space-joined group to each flag's annotation."""
        self.merge_persistent_flags(id)
        var fs = self.flags(id)
        var group = String(" ").join(names)
        for n in names:
            var found = fs[].lookup(n)
            if found == None:
                raise Error(
                    'Failed to find flag "' + n + '" and mark it as being ' + what
                )
            var cur = found[][].annotations.get(annotation, List[String]())
            cur.append(group)
            _ = fs[].set_annotation(n, annotation, cur)

    def mark_flags_required_together(
        mut self, id: CommandId, names: List[String]
    ) raises:
        self._mark_group(
            id,
            names,
            REQUIRED_IF_OTHERS_SET_ANNOTATION,
            "required in a flag group",
        )

    def mark_flags_one_required(mut self, id: CommandId, names: List[String]) raises:
        self._mark_group(
            id, names, ONE_REQUIRED_ANNOTATION, "in a one-required flag group"
        )

    def mark_flags_mutually_exclusive(
        mut self, id: CommandId, names: List[String]
    ) raises:
        self._mark_group(
            id,
            names,
            MUTUALLY_EXCLUSIVE_ANNOTATION,
            "in a mutually exclusive flag group",
        )

    def validate_flag_groups(mut self, id: CommandId) raises -> Optional[CobraError]:
        """COB-153..156: required-together, then one-required, then
        mutually-exclusive; groups sorted by their group string; the first
        error wins. Skipped with DisableFlagParsing."""
        var np = self.node(id)
        if np[].cmd.disable_flag_parsing:
            return Optional[CobraError](None)
        var fs = self.flags(id)
        var annotations = List[String]()
        annotations.append(REQUIRED_IF_OTHERS_SET_ANNOTATION)
        annotations.append(ONE_REQUIRED_ANNOTATION)
        annotations.append(MUTUALLY_EXCLUSIVE_ANNOTATION)
        for kind in range(3):
            var groups = List[String]()
            var status = Dict[String, Dict[String, Bool]]()
            for fr in fs[].flags():
                var gs = fr[].annotations.get(annotations[kind], List[String]())
                for group in gs:
                    if group not in status:
                        var all_defined = True
                        for fname in group.split(" "):
                            if fs[].lookup(String(fname)) == None:
                                all_defined = False
                        if not all_defined:
                            continue
                        var m = Dict[String, Bool]()
                        for fname in group.split(" "):
                            m[String(fname)] = False
                        status[group] = m^
                        groups.append(group)
                    status[group][fr[].name] = fr[].changed
            _sort_strings(groups)
            for group in groups:
                var set_names = List[String]()
                var unset_names = List[String]()
                for e in status[group].items():
                    if e.value:
                        set_names.append(e.key)
                    else:
                        unset_names.append(e.key)
                _sort_strings(set_names)
                _sort_strings(unset_names)
                var msg = String()
                if kind == 0:
                    if len(set_names) > 0 and len(unset_names) > 0:
                        msg = (
                            "if any flags in the group ["
                            + group
                            + "] are set they must all be set; missing ["
                            + String(" ").join(unset_names)
                            + "]"
                        )
                elif kind == 1:
                    if len(set_names) == 0:
                        msg = (
                            "at least one of the flags in the group ["
                            + group
                            + "] is required"
                        )
                else:
                    if len(set_names) > 1:
                        msg = (
                            "if any flags in the group ["
                            + group
                            + "] are set none of the others can be; ["
                            + String(" ").join(set_names)
                            + "] were all set"
                        )
                if msg != "":
                    return Optional[CobraError](CobraError(ErrorKind.FLAG_GROUP, msg))
        return Optional[CobraError](None)

    # -- debug output (COB-039) ----------------------------------------------

    def _persistent_flag_lookup(
        mut self, id: CommandId, name: String
    ) raises -> Optional[FlagRef]:
        """Upstream `persistentFlag`: own persistent set, then the
        ancestors' persistent cache."""
        var np = self.node(id)
        if np[].pflags != None:
            var own = np[].pflags
            var found = own[][].lookup(name)
            if found != None:
                return found
        self._update_parents_pflags(id)
        var np2 = self.node(id)
        if np2[].parents_pflags != None:
            var pc = np2[].parents_pflags
            return pc[][].lookup(name)
        return Optional[FlagRef](None)

    def debug_flags(mut self, id: CommandId) raises:
        """COB-039: the flag inventory as cobra's DebugFlags prints it
        (`[L]`, `[LP]`, `[P]` markers), to the receiver's OutOrStderr
        writer. Fprintln joins operands with single spaces."""
        var w = self.out_or_stderr(id)
        w.write("DebugFlags called on " + self.name(id) + "\n")
        self._debug_flags_walk(id, id, w)

    def _debug_flags_walk(mut self, root_id: CommandId, id: CommandId, w: Sink) raises:
        var np = self.node(id)
        if self.has_flags(id) or self.has_persistent_flags(id):
            w.write(self.name(id) + "\n")
        if self.has_flags(id):
            var fs = self.flags(id)
            var has_p = self.has_persistent_flags(id)
            for fr in fs[].flags():
                var marker = "L"
                if has_p:
                    var pf = self._persistent_flag_lookup(id, fr[].name)
                    if pf != None:
                        marker = "LP"
                w.write(
                    "  -"
                    + fr[].shorthand
                    + ", --"
                    + fr[].name
                    + " ["
                    + fr[].def_value
                    + "]  "
                    + fv_string(fr[].value)
                    + "   ["
                    + marker
                    + "]\n"
                )
        if self.has_persistent_flags(id):
            var pfs = self.persistent_flags(id)
            var has_f = self.has_flags(id)
            for fr in pfs[].flags():
                if has_f:
                    if self.flags(id)[].lookup(fr[].name) != None:
                        continue
                w.write(
                    "  -"
                    + fr[].shorthand
                    + ", --"
                    + fr[].name
                    + " ["
                    + fr[].def_value
                    + "]  "
                    + fv_string(fr[].value)
                    + "   [P]\n"
                )
        w.write(np[].flag_error_buf.text() + "\n")
        for cid in np[].children:
            self._debug_flags_walk(root_id, cid, w)

    # -- argument validation (COB-130/131 support) ---------------------------

    def validate_args(
        mut self, id: CommandId, args: List[String]
    ) raises -> Optional[CobraError]:
        """COB-130: an unset rule behaves as arbitrary during execution.
        The count validators this wave's goldens pin are implemented;
        `match_all` recurses; custom rules raise until W5.13 (COB-141)."""
        var np = self.node(id)
        if np[].cmd.args == None:
            return Optional[CobraError](None)
        var r = (np[].cmd.args)[].copy()
        var path = self.command_path(id)
        if r.kind == ArgsRule.NO_ARGS:
            if len(args) > 0:
                return Optional[CobraError](
                    CobraError(
                        ErrorKind.UNKNOWN_COMMAND,
                        'unknown command "' + args[0] + '" for "' + path + '"',
                    )
                )
            return Optional[CobraError](None)
        if r.kind == ArgsRule.ARBITRARY:
            return Optional[CobraError](None)
        if r.kind == ArgsRule.MINIMUM_N:
            if len(args) < r.a:
                return Optional[CobraError](
                    CobraError(
                        ErrorKind.ARG_COUNT,
                        "requires at least "
                        + String(r.a)
                        + " arg(s), only received "
                        + String(len(args)),
                    )
                )
            return Optional[CobraError](None)
        if r.kind == ArgsRule.MAXIMUM_N:
            if len(args) > r.a:
                return Optional[CobraError](
                    CobraError(
                        ErrorKind.ARG_COUNT,
                        "accepts at most "
                        + String(r.a)
                        + " arg(s), received "
                        + String(len(args)),
                    )
                )
            return Optional[CobraError](None)
        if r.kind == ArgsRule.EXACT:
            if len(args) != r.a:
                return Optional[CobraError](
                    CobraError(
                        ErrorKind.ARG_COUNT,
                        "accepts "
                        + String(r.a)
                        + " arg(s), received "
                        + String(len(args)),
                    )
                )
            return Optional[CobraError](None)
        if r.kind == ArgsRule.RANGE:
            if len(args) < r.a or len(args) > r.b:
                return Optional[CobraError](
                    CobraError(
                        ErrorKind.ARG_COUNT,
                        "accepts between "
                        + String(r.a)
                        + " and "
                        + String(r.b)
                        + " arg(s), received "
                        + String(len(args)),
                    )
                )
            return Optional[CobraError](None)
        if r.kind == ArgsRule.NO_DUPLICATES:
            for i in range(len(args)):
                for j in range(i + 1, len(args)):
                    if args[i] == args[j]:
                        return Optional[CobraError](
                            CobraError(
                                ErrorKind.DUPLICATE_ARGUMENT,
                                "duplicate argument "
                                + go_quote(args[i])
                                + " for "
                                + go_quote(path),
                            )
                        )
            return Optional[CobraError](None)
        if r.kind == ArgsRule.ONLY_VALID:
            return self._only_valid_args(id, args)
        if r.kind == ArgsRule.EXACT_VALID:
            # ExactValidArgs(n): ExactArgs(n) first, then OnlyValidArgs.
            if len(args) != r.a:
                return Optional[CobraError](
                    CobraError(
                        ErrorKind.ARG_COUNT,
                        "accepts "
                        + String(r.a)
                        + " arg(s), received "
                        + String(len(args)),
                    )
                )
            return self._only_valid_args(id, args)
        if r.kind == ArgsRule.MATCH_ALL:
            var saved = r.copy()
            for sub in r.all.copy():
                var sub_rule = ArgsRule(sub.kind)
                sub_rule.a = sub.a
                sub_rule.b = sub.b
                np[].cmd.args = Optional[ArgsRule](sub_rule^)
                var err = self.validate_args(id, args)
                np[].cmd.args = Optional[ArgsRule](saved.copy())
                if err != None:
                    return err
            return Optional[CobraError](None)
        if r.kind == ArgsRule.CUSTOM:
            return Optional[CobraError](None)  # run via the hook (COB-141)
        raise Error("cobra: unknown ArgsRule kind " + String(r.kind))

    def _only_valid_args(
        mut self, id: CommandId, args: List[String]
    ) raises -> Optional[CobraError]:
        """COB-133 (support): every arg must equal a valid arg's value
        part; the error carries suggestions for `args[0]` (quirk kept)."""
        var np = self.node(id)
        if len(np[].cmd.valid_args) > 0:
            for a in args:
                var ok = False
                for v in np[].cmd.valid_args:
                    if a == valid_arg_value(v):
                        ok = True
                        break
                if not ok:
                    var path = self.command_path(id)
                    return Optional[CobraError](
                        CobraError(
                            ErrorKind.INVALID_ARGUMENT,
                            "invalid argument "
                            + go_quote(a)
                            + " for "
                            + go_quote(path)
                            + self._find_suggestions(id, args[0]),
                        )
                    )
        return Optional[CobraError](None)

    def _legacy_args(
        mut self, id: CommandId, args: List[String]
    ) raises -> Optional[CobraError]:
        """COB-131: no children → accept; a root with children and at
        least one arg → `unknown command` plus suggestions; a non-root
        accepts."""
        if not self.has_sub_commands(id):
            return Optional[CobraError](None)
        if not self.has_parent(id) and len(args) > 0:
            var path = self.command_path(id)
            return Optional[CobraError](
                CobraError(
                    ErrorKind.UNKNOWN_COMMAND,
                    'unknown command "'
                    + args[0]
                    + '" for "'
                    + path
                    + '"'
                    + self._find_suggestions(id, args[0]),
                )
            )
        return Optional[CobraError](None)

    # -- suggestions (COB-220..225 support; formal tests in W5.13) ------------

    def _find_suggestions(mut self, id: CommandId, arg: String) raises -> String:
        if self.node(id)[].cmd.disable_suggestions:
            return ""
        var np = self.node(id)
        if np[].cmd.suggestions_minimum_distance <= 0:
            np[].cmd.suggestions_minimum_distance = 2
        var suggestions = self._suggestions_for(id, arg)
        if len(suggestions) > 0:
            var out = "\n\nDid you mean this?\n"
            for s in suggestions:
                out += "\t" + s + "\n"
            return out
        return ""

    def _suggestions_for(
        mut self, id: CommandId, typed_name: String
    ) raises -> List[String]:
        """Upstream SuggestionsFor (COB-220..223): available children
        within the minimum Levenshtein distance or by prefix, plus
        SuggestFor matches."""
        var np = self.node(id)
        var min_dist = np[].cmd.suggestions_minimum_distance
        var lower_typed = ascii_lower(typed_name)
        var out = List[String]()
        for cid in np[].children:
            if not self.is_available_command(cid):
                continue
            var cname = self.name(cid)
            var dist = _levenshtein(ascii_lower(typed_name), ascii_lower(cname), True)
            var by_lev = dist <= min_dist
            var lower_name = ascii_lower(cname)
            var tlen = lower_typed.byte_length()
            var by_prefix = (
                lower_name.byte_length() >= tlen
                and String(lower_name[byte=0:tlen]) == lower_typed
            )
            if by_lev or by_prefix:
                out.append(cname)
            var cp = self.node(cid)
            for explicit in cp[].cmd.suggest_for:
                var lower_explicit = ascii_lower(explicit)
                if lower_explicit == lower_typed:
                    out.append(cname)
        return out^

    # -- finder (COB-060..COB-075) --------------------------------------------

    def _short_consumes_next(
        mut self, id: CommandId, letter: String, next_word: String, has_next: Bool
    ) raises -> Bool:
        """COB-075 (Deviation, README D6 + D12): a two-character short
        flag without '=' consumes the next word when the shorthand is
        unknown (unknown flags count as needing a value) or has no
        no-value default, and — agreeing with current pflag (FLG-103) —
        also when it has a no-value default but is not bool-like and the
        next word does not start with '-'."""
        var found = self.flags(id)[].shorthand_lookup(letter)
        if found == None:
            return True
        var fr = found[]
        if fr[].no_opt_def_val == "":
            return True
        if not has_next:
            return False
        # FLG-103 parity: an empty next token does not start with '-' and
        # is consumed unless the flag is bool-like.
        if next_word.byte_length() > 0 and next_word.unsafe_ptr()[
            unsafe_offset=0
        ] == UInt8(ord("-")):
            return False
        if fv_is_bool_flag(fr[].value):
            return False
        return True

    def _long_consumes_next(
        mut self, id: CommandId, name: String, next_word: String, has_next: Bool
    ) raises -> Bool:
        """COB-060 long-flag consumption, with the COB-075 D6 fix: a
        known flag without a no-value default consumes the next word
        (pflag would take it as the value, even a flag-like one); an
        UNKNOWN long flag consumes only a plain word — the parser
        rejects the flag before consuming anything, so treating a
        flag-like next word as its value mis-derives the command path
        (the manifest's known-failure row: `--unknown --namespace foo
        child --bar` must report `unknown flag: --unknown`, not
        `unknown command "foo"`). Consuming a plain word after an
        unknown flag stays upstream-identical (find/nested find_10
        pins `unknown command "child"`)."""
        var found = self.flags(id)[].lookup(name)
        if found != None:
            var fr = found[]
            return fr[].no_opt_def_val == ""
        if not has_next:
            return True
        if next_word.byte_length() > 0 and next_word.unsafe_ptr()[
            unsafe_offset=0
        ] == UInt8(ord("-")):
            return False
        return True

    def strip_flags(mut self, id: CommandId, args: List[String]) raises -> List[String]:
        """COB-060: the non-flag words. Stop at '--'; a value-taking
        '--name' or '-x' skips its value (stopping the scan when it is
        the last or second-to-last word, upstream's len(args) <= 1
        break); other non-empty words not starting with '-' are
        commands."""
        self.merge_persistent_flags(id)
        var commands = List[String]()
        var rest = args.copy()
        while len(rest) > 0:
            var s = rest[0]
            rest = _tail(rest, 1)
            var sb = s.byte_length()
            var p = s.unsafe_ptr()
            if s == "--":
                break
            var consume = False
            if (
                sb >= 2
                and p[unsafe_offset=0] == UInt8(ord("-"))
                and p[unsafe_offset=1] == UInt8(ord("-"))
            ):
                if s.find("=").or_else(-1) == -1:
                    var name = String(s[byte=2:sb])
                    var next_word = String()
                    var has_next = len(rest) > 0
                    if has_next:
                        next_word = rest[0]
                    consume = self._long_consumes_next(id, name, next_word, has_next)
            elif (
                sb == 2
                and p[unsafe_offset=0] == UInt8(ord("-"))
                and s.find("=").or_else(-1) == -1
            ):
                var letter = String(s[byte=1:2])
                var next_word = String()
                var has_next = len(rest) > 0
                if has_next:
                    next_word = rest[0]
                consume = self._short_consumes_next(id, letter, next_word, has_next)
            if consume:
                if len(rest) <= 1:
                    break
                rest = _tail(rest, 1)
                continue
            if sb > 0 and p[unsafe_offset=0] != UInt8(ord("-")):
                commands.append(s)
        return commands^

    def args_minus_first_x(
        mut self, id: CommandId, args: List[String], x: String
    ) raises -> List[String]:
        """COB-061: remove only the first occurrence of `x` that is not a
        flag value (same consumption rules as strip_flags, without the
        len(args) <= 1 break); stop at '--'; unchanged when absent."""
        self.merge_persistent_flags(id)
        var pos: Int = 0
        var n = len(args)
        while pos < n:
            var s = args[pos]
            var sb = s.byte_length()
            var p = s.unsafe_ptr()
            if s == "--":
                break
            var consume = False
            if (
                sb >= 2
                and p[unsafe_offset=0] == UInt8(ord("-"))
                and p[unsafe_offset=1] == UInt8(ord("-"))
            ):
                if s.find("=").or_else(-1) == -1:
                    var name = String(s[byte=2:sb])
                    var next_word2 = String()
                    var has_next2 = pos + 1 < n
                    if has_next2:
                        next_word2 = args[pos + 1]
                    consume = self._long_consumes_next(id, name, next_word2, has_next2)
            elif (
                sb == 2
                and p[unsafe_offset=0] == UInt8(ord("-"))
                and s.find("=").or_else(-1) == -1
            ):
                var letter = String(s[byte=1:2])
                var next_word = String()
                var has_next = pos + 1 < n
                if has_next:
                    next_word = args[pos + 1]
                consume = self._short_consumes_next(id, letter, next_word, has_next)
            if consume:
                pos += 2
                continue
            if sb > 0 and p[unsafe_offset=0] != UInt8(ord("-")):
                if s == x:
                    var out = List[String]()
                    for i in range(pos):
                        out.append(args[i])
                    for i in range(pos + 1, n):
                        out.append(args[i])
                    return out^
            pos += 1
        return args.copy()

    def _find_next(mut self, id: CommandId, next: String) raises -> Optional[CommandId]:
        """COB-064: exact name/alias match (case rule) returns the child
        and records `called_as`; prefix matches collect (also recording
        `called_as`); exactly one prefix match wins."""
        var np = self.node(id)
        var matches = List[CommandId]()
        for cid in np[].children:
            var cp = self.node(cid)
            var cname = self.name(cid)
            if self._command_name_matches(cname, next) or self.has_alias(cid, next):
                cp[].called_as = next
                return Optional[CommandId](cid)
            if self.config.enable_prefix_matching and self._has_name_or_alias_prefix(
                cid, next
            ):
                matches.append(cid)
        if len(matches) == 1:
            return Optional[CommandId](matches[0])
        return Optional[CommandId](None)

    def find(mut self, id: CommandId, args: List[String]) raises -> FindResult:
        """COB-062/COB-063: descend while the first stripped word names
        a child; the reached command's unset args rule gets the legacy
        validator (error included in the result)."""
        var current = id
        var current_args = args.copy()
        while True:
            var stripped = self.strip_flags(current, current_args)
            if len(stripped) == 0:
                break
            var next_sub = stripped[0]
            var maybe = self._find_next(current, next_sub)
            if maybe == None:
                break
            var parent = current
            current = maybe[]
            current_args = self.args_minus_first_x(parent, current_args, next_sub)
        var err: Optional[CobraError] = Optional[CobraError](None)
        var np = self.node(current)
        if np[].cmd.args == None:
            err = self._legacy_args(current, self.strip_flags(current, current_args))
        return FindResult(current, current_args^, err)

    def traverse(mut self, id: CommandId, args: List[String]) raises -> FindResult:
        """COB-069/COB-070: walk words, collecting flags; a pending
        value is consumed; the first non-flag word descends (parsing the
        pending flags on the *current* command first). Lookups use the
        command's full set *without* merging persistent flags, exactly
        like upstream, so a persistent short flag with a no-value
        default still marks the next word as its value here."""
        var flags = List[String]()
        var in_flag = False
        var n = len(args)
        var i: Int = 0
        while i < n:
            var arg = args[i]
            var ab = arg.byte_length()
            var p = arg.unsafe_ptr()
            var is_long = (
                ab >= 2
                and p[unsafe_offset=0] == UInt8(ord("-"))
                and p[unsafe_offset=1] == UInt8(ord("-"))
            )
            var is_short = (
                ab == 2
                and p[unsafe_offset=0] == UInt8(ord("-"))
                and p[unsafe_offset=1] != UInt8(ord("-"))
            )
            if is_long and arg.find("=").or_else(-1) == -1:
                # A long flag with a space-separated value (unless it has
                # a no-value default). Lookup on the unmerged full set.
                var name = String(arg[byte=2:ab])
                var found = self.flags(id)[].lookup(name)
                var no_opt = ""
                if found != None:
                    var fr = found[]
                    no_opt = fr[].no_opt_def_val
                in_flag = no_opt == ""
                flags.append(arg)
                i += 1
                continue
            if is_short and arg.find("=").or_else(-1) == -1:
                var letter = String(arg[byte=1:2])
                var found_s = self.flags(id)[].shorthand_lookup(letter)
                var s_no_opt = ""
                if found_s != None:
                    var sfr = found_s[]
                    s_no_opt = sfr[].no_opt_def_val
                if s_no_opt == "":
                    in_flag = True
                flags.append(arg)
                i += 1
                continue
            if in_flag:
                in_flag = False
                flags.append(arg)
                i += 1
                continue
            if _is_flag_arg(arg):
                flags.append(arg)
                i += 1
                continue
            var maybe = self._find_next(id, arg)
            if maybe == None:
                return FindResult(id, args.copy(), Optional[CobraError](None))
            var child = maybe[]
            var err = self.parse_flags(id, flags)
            if err != None:
                return FindResult(CommandId.none(), args.copy(), err)
            return self.traverse(child, _tail(args, i + 1))
        return FindResult(id, args.copy(), Optional[CobraError](None))

    # -- default renderers (COB-173/174/190 support) --------------------------

    def usage_string(mut self, id: CommandId) raises -> String:
        """COB-172: run `usage` with this command's writers pointed at
        one buffer; a usage error is fatal (raises)."""
        var np = self.node(id)
        var saved_out = np[].out
        var saved_err = np[].err
        var bb = Sink.to_buffer()
        np[].out = Optional[Sink](bb)
        np[].err = Optional[Sink](bb)
        # The default renderer (no generic callback needed for defaults).
        # cobra's usage func merges persistent flags first (COB-174).
        self.merge_persistent_flags(id)
        var err = self._default_usage(id, bb)
        np[].out = saved_out
        np[].err = saved_err
        if err != None:
            raise Error(err[].message)
        return bb.text()

    def usage[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None
    ](mut self, id: CommandId, hook_fn: HookFnT) raises -> Optional[CobraError]:
        """COB-171: the nearest custom usage function, else the default
        renderer; output goes to OutOrStderr."""
        var tag = String()
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].usage_data.kind != CMD_FN_NONE:
                var w0 = self.out_or_stderr(id)
                if np[].usage_data.kind == CMD_FN_TEXT:
                    w0.write(np[].usage_data.text)
                return Optional[CobraError](None)
            if np[].usage_fn != "":
                tag = np[].usage_fn
                break
            if np[].parent.is_none():
                break
            cur = np[].parent
        if tag != "":
            var inv = self.make_invocation(id, List[String]())
            hook_fn(SLOT_USAGE, tag, inv)
            return Optional[CobraError](None)
        self.merge_persistent_flags(id)
        var w = self.out_or_stderr(id)
        return self._default_usage(id, w)

    def _nearest_template(self, id: CommandId, which: Int) -> Optional[String]:
        """The nearest custom template up the parent chain (COB-186/190):
        0 help, 1 usage, 2 version."""
        var cur = id
        while True:
            var np = self.node(cur)
            var t = Optional[String](None)
            if which == 0:
                t = np[].help_template
            elif which == 1:
                t = np[].usage_template
            else:
                t = np[].version_template
            if t != None:
                return t
            if np[].parent.is_none():
                return Optional[String](None)
            cur = np[].parent

    def _template_vars(mut self, id: CommandId) raises -> Dict[String, String]:
        """The command fields a custom template may read (COB-184)."""
        var np = self.node(id)
        var v = Dict[String, String]()
        v["UseLine"] = self.use_line(id)
        v["Version"] = np[].cmd.version
        v["Name"] = self.name(id)
        v["CommandPath"] = self.command_path(id)
        v["Short"] = np[].cmd.short
        v["Long"] = np[].cmd.long
        v["Example"] = np[].cmd.example
        v["Runnable"] = "true" if self.runnable(id) else ""
        v["HasExample"] = "true" if self.has_example(id) else ""
        v["HasSubCommands"] = "true" if self.has_sub_commands(id) else ""
        v["HasAvailableSubCommands"] = "true" if self.has_available_sub_commands(
            id
        ) else ""
        v["HasAvailableFlags"] = "true" if self.has_available_flags(id) else ""
        v["DisplayName"] = self.display_name(id)
        return v^

    def _render_template(
        mut self, id: CommandId, tpl: String, w: Sink
    ) raises -> Optional[CobraError]:
        try:
            w.write(render_template(tpl, self._template_vars(id)))
        except e:
            return Optional[CobraError](
                CobraError(ErrorKind.TEMPLATE_UNSUPPORTED, String(e))
            )
        return Optional[CobraError](None)

    def _default_usage(mut self, id: CommandId, w: Sink) raises -> Optional[CobraError]:
        """COB-174: byte-identical port of cobra's defaultUsageFunc."""
        var np = self.node(id)
        var ut = self._nearest_template(id, 1)
        if ut != None:
            return self._render_template(id, ut.value(), w)
        w.write("Usage:")
        if self.runnable(id):
            w.write("\n  " + self.use_line(id))
        if self.has_available_sub_commands(id):
            w.write("\n  " + self.command_path(id) + " [command]")
        if len(np[].cmd.aliases) > 0:
            w.write("\n\nAliases:\n  " + self.name_and_aliases(id))
        if self.has_example(id):
            w.write("\n\nExamples:\n" + np[].cmd.example)
        if self.has_available_sub_commands(id):
            var cmds = self.commands(id)
            if len(np[].groups) == 0:
                w.write("\n\nAvailable Commands:")
                for cid in cmds:
                    if (
                        self.is_available_command(cid)
                        or self.name(cid) == HELP_COMMAND_NAME
                    ):
                        var cp = self.node(cid)
                        w.write(
                            "\n  "
                            + rpad(self.name(cid), self.name_padding(cid))
                            + " "
                            + cp[].cmd.short
                        )
            else:
                for g in np[].groups:
                    w.write("\n\n" + g.title)
                    for cid in cmds:
                        var cp = self.node(cid)
                        if cp[].cmd.group_id == g.id and (
                            self.is_available_command(cid)
                            or self.name(cid) == HELP_COMMAND_NAME
                        ):
                            w.write(
                                "\n  "
                                + rpad(self.name(cid), self.name_padding(cid))
                                + " "
                                + cp[].cmd.short
                            )
                if not self.all_child_commands_have_group(id):
                    w.write("\n\nAdditional Commands:")
                    for cid in cmds:
                        var cp = self.node(cid)
                        if cp[].cmd.group_id == "" and (
                            self.is_available_command(cid)
                            or self.name(cid) == HELP_COMMAND_NAME
                        ):
                            w.write(
                                "\n  "
                                + rpad(self.name(cid), self.name_padding(cid))
                                + " "
                                + cp[].cmd.short
                            )
        if self.has_available_local_flags(id):
            var lf = self.local_flags(id)
            w.write("\n\nFlags:\n" + trim_right_space(lf[].flag_usages()))
        if self.has_available_inherited_flags(id):
            var ifl = self.inherited_flags(id)
            w.write("\n\nGlobal Flags:\n" + trim_right_space(ifl[].flag_usages()))
        if self.has_help_sub_commands(id):
            w.write("\n\nAdditional help topics:")
            for cid in self.commands(id):
                if self.is_additional_help_topic_command(cid):
                    var cp = self.node(cid)
                    w.write(
                        "\n  "
                        + rpad(self.command_path(cid), self.command_path_padding(cid))
                        + " "
                        + cp[].cmd.short
                    )
        if self.has_available_sub_commands(id):
            w.write(
                '\n\nUse "'
                + self.command_path(id)
                + ' [command] --help" for more information about a command.'
            )
        w.write("\n")
        return Optional[CobraError](None)

    def help[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None
    ](mut self, id: CommandId, args: List[String], hook_fn: HookFnT) raises -> Optional[
        CobraError
    ]:
        """COB-170: the nearest custom help function, else the default
        renderer; output goes to OutOrStdout."""
        var tag = String()
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].help_data.kind != CMD_FN_NONE:
                var w0 = self.out_or_stdout(id)
                if np[].help_data.kind == CMD_FN_TEXT:
                    w0.write(np[].help_data.text)
                return Optional[CobraError](None)
            if np[].help_fn != "":
                tag = np[].help_fn
                break
            if np[].parent.is_none():
                break
            cur = np[].parent
        if tag != "":
            var inv = self.make_invocation(id, args.copy())
            hook_fn(SLOT_HELP, tag, inv)
            return Optional[CobraError](None)
        self.merge_persistent_flags(id)
        var w = self.out_or_stdout(id)
        return self._default_help(id, w)

    def _default_help(mut self, id: CommandId, w: Sink) raises -> Optional[CobraError]:
        """COB-173: long or short text (trailing whitespace stripped),
        then the usage string when runnable or with children."""
        var np = self.node(id)
        var ht = self._nearest_template(id, 0)
        if ht != None:
            return self._render_template(id, ht.value(), w)
        var text = np[].cmd.long
        if text == "":
            text = np[].cmd.short
        text = trim_right_space(text)
        if text != "":
            w.write(text + "\n\n")
        if self.runnable(id) or self.has_sub_commands(id):
            w.write(self.usage_string(id))
        return Optional[CobraError](None)

    def _default_version(mut self, id: CommandId, w: Sink) raises -> None:
        """COB-190 support (W5.14 owns the template engine and the
        empty-name deviation COB-179)."""
        var np = self.node(id)
        var vt = self._nearest_template(id, 2)
        if vt != None:
            var err = self._render_template(id, vt.value(), w)
            if err != None:
                self.println(id, err.value().message)
            return
        w.write(self.display_name(id) + " version " + np[].cmd.version + "\n")

    # -- completion engine (COB-280..COB-297) --------------------------------

    def register_flag_completion(
        mut self, id: CommandId, name: String, tag: String
    ) raises:
        """COB-296: tags encode a completion source as
        `kind|directive|v1\\x1fv2` (kinds: nofile, fixed, prefix, echo)."""
        if self.flag(id, name) == None:
            raise Error(
                "RegisterFlagCompletionFunc: flag '" + name + "' does not exist"
            )
        var np = self.node(id)
        if name in np[].flag_comp:
            raise Error(
                "RegisterFlagCompletionFunc: flag '" + name + "' already registered"
            )
        np[].flag_comp[name] = tag

    def _flag_completion_tag(mut self, id: CommandId, name: String) raises -> String:
        var cur = id
        while True:
            var np = self.node(cur)
            if name in np[].flag_comp:
                return np[].flag_comp[name]
            if np[].parent.is_none():
                return String()
            cur = np[].parent

    def _comp_default_directive(mut self, id: CommandId) -> Int:
        var cur = id
        while True:
            var np = self.node(cur)
            if np[].cmd.completion_options.has_default_directive:
                return np[].cmd.completion_options.default_directive
            if np[].parent.is_none():
                return 0
            cur = np[].parent

    def _env_config(mut self, id: CommandId, suffix: String) raises -> String:
        """COB-322."""
        var root = self.root_of(id)
        var name = self.name(root).upper() + "_" + suffix
        var cleaned = String()
        for cp in name.codepoint_slices():
            var c = Int(ord(cp))
            if (c >= 65 and c <= 90) or (c >= 48 and c <= 57) or c == 95:
                cleaned += cp
            else:
                cleaned += "_"
        var v = getenv(cleaned)
        if v == "":
            v = getenv("COBRA_" + suffix)
        return v

    def _active_help_disabled(mut self, id: CommandId) raises -> Bool:
        """COB-321."""
        if getenv("COBRA_ACTIVE_HELP") == "0":
            return True
        return self._env_config(id, "ACTIVE_HELP") == "0"

    def _flag_candidate(self, fr: FlagRef, to_complete: String) -> List[String]:
        """`--name\tusage` then `-x\tusage` when they match the prefix."""
        var out = List[String]()
        var long_form = "--" + fr[].name
        if long_form.startswith(to_complete):
            out.append(long_form + "\t" + fr[].usage)
        if fr[].shorthand != "":
            var short_form = "-" + fr[].shorthand
            if short_form.startswith(to_complete):
                out.append(short_form + "\t" + fr[].usage)
        return out^

    def _comp_source(
        self, tag: String, args: List[String], to_complete: String
    ) raises -> Tuple[List[String], Int]:
        var out = List[String]()
        if tag == "":
            return (out^, 0)
        var parts = tag.split("|", 2)
        var kind = String(parts[0])
        var directive = atol(String(parts[1]))
        var values = List[String]()
        if len(parts) > 2 and String(parts[2]) != "":
            for v in String(parts[2]).split("\x1f"):
                values.append(String(v))
        if kind == "nofile":
            return (out^, 4)
        if kind == "fixed":
            return (values^, directive)
        if kind == "prefix":
            for v in values:
                var val = String(v.split("\t")[0])
                if val.startswith(to_complete):
                    out.append(v)
            return (out^, directive)
        # echo
        var js = String("[")
        for i in range(len(args)):
            if i > 0:
                js += ","
            js += '"' + args[i] + '"'
        js += "]"
        out.append("args=" + js + ' to_complete="' + to_complete + '"')
        return (out^, directive)

    def _complete_candidates(
        mut self, id: CommandId, args_in: List[String], to_complete_in: String
    ) raises -> CompleteResult:
        """COB-281..291 (getCompletions)."""
        var res = CompleteResult()
        var args = args_in.copy()
        var to_complete = to_complete_in
        var root = self.root_of(id)
        # COB-281: resolve the final command.
        var search_args = args.copy()
        var rp = self.node(root)
        var fr = FindResult(root, args.copy(), Optional[CobraError](None))
        if rp[].cmd.traverse_children:
            fr = self.traverse(root, search_args^)
        else:
            if len(rp[].children) == 1 and self.name(rp[].children[0]) == "__complete":
                var saved = rp[].children.copy()
                var saved_child = rp[].children[0]
                rp[].children = List[CommandId]()
                fr = self.find(root, search_args^)
                rp[].children = saved^
                # RemoveCommand clears the parent link (COB-281): the
                # __complete command then reports its bare name.
                self.node(saved_child)[].parent = CommandId.none()
            else:
                fr = self.find(root, search_args^)
        if fr.error != None or fr.command.is_none():
            res.error = "unable to find a command for arguments: " + _go_list(args)
            res.directive = 0
            res.command = root
            return res^
        var fc = fr.command
        res.command = fc
        args = fr.args.copy()
        var fcp = self.node(fc)
        # COB-282: the final command inherits the request command's context.
        var reqp = self.node(id)
        if reqp[].ctx != None:
            fcp[].ctx = Optional[Context]((reqp[].ctx)[].copy())
        if not fcp[].cmd.disable_flag_parsing:
            self.init_default_help_flag(fc)
            self.init_default_version_flag(fc)
        # COB-283: flag-value detection.
        var flag_name = String()
        var flag_found = False
        var flag_value_completion = False
        var flag_completion = True
        var orig_args = args.copy()
        var is_flag_name_completion = False
        if not fcp[].cmd.disable_flag_parsing:
            if to_complete.startswith("-") and "=" in to_complete:
                var eq = to_complete.find("=").or_else(-1)
                var head = String(to_complete[byte=0:eq])
                var tail = String(to_complete[byte = eq + 1 :])
                if head.startswith("--"):
                    flag_name = String(head[byte=2:])
                else:
                    flag_name = String(head[byte = head.byte_length() - 1 :])
                to_complete = tail
                flag_value_completion = True
            elif to_complete.startswith("-"):
                pass
            elif len(args) > 0 and _is_flag_word(args[len(args) - 1]):
                var prev = args[len(args) - 1]
                if not ("=" in prev):
                    if prev.startswith("--"):
                        flag_name = String(prev[byte=2:])
                    else:
                        flag_name = String(prev[byte = prev.byte_length() - 1 :])
                    flag_value_completion = True
                    var trimmed = List[String]()
                    for i in range(len(args) - 1):
                        trimmed.append(args[i])
                    args = trimmed^
            if flag_value_completion:
                var f = Optional[FlagRef](None)
                if flag_name.byte_length() == 1 and not to_complete_in.startswith("--"):
                    f = self.flags(fc)[].shorthand_lookup(flag_name)
                    if f == None:
                        f = self.inherited_flags(fc)[].shorthand_lookup(flag_name)
                else:
                    f = self.flag(fc, flag_name)
                if f == None:
                    # COB-284 reports this only when flag completion is on.
                    res.unknown_flag_error = (
                        "Subcommand '"
                        + self.name(fc)
                        + "' does not support flag '"
                        + flag_name
                        + "'"
                    )
                    flag_value_completion = False
                    args = orig_args.copy()
                else:
                    flag_found = True
                    flag_name = f.value()[].name
                    var no_opt = f.value()[].no_opt_def_val
                    if no_opt != "" and not ("=" in to_complete_in):
                        flag_value_completion = False
                        flag_found = False
                        args = orig_args.copy()
        if to_complete.startswith("-") and not ("=" in to_complete):
            if fcp[].cmd.disable_flag_parsing or not flag_value_completion:
                is_flag_name_completion = True
        # COB-284: interspersed detection.
        var final_args = args.copy()
        if not fcp[].cmd.disable_flag_parsing:
            var with_dash = args.copy()
            with_dash.append("--")
            _ = self.flags(fc)[].parse(with_dash)
            var n1 = self.flags(fc)[].n_arg()
            var perr = self.flags(fc)[].parse(args)
            if perr != None:
                res.error = (
                    "Error while parsing flags from args "
                    + _go_list(args)
                    + ": "
                    + perr.value().message()
                )
                res.directive = 0
                return res^
            var n2 = self.flags(fc)[].n_arg()
            if n1 > n2:
                flag_completion = False
            final_args = self.flags(fc)[].args()
            if res.unknown_flag_error != "" and flag_completion:
                res.error = res.unknown_flag_error
                res.directive = 0
                return res^
        # COB-285.
        if not fcp[].cmd.disable_flag_parsing:
            var hf = self.flags(fc)[].lookup(HELP_FLAG_NAME)
            if (
                hf != None
                and hf.value()[].changed
                and FLAG_SET_BY_COBRA_ANNOTATION in hf.value()[].annotations
            ):
                res.directive = 4
                return res^
            var vf = self.flags(fc)[].lookup("version")
            if (
                vf != None
                and vf.value()[].changed
                and FLAG_SET_BY_COBRA_ANNOTATION in vf.value()[].annotations
            ):
                res.directive = 4
                return res^
        # COB-287: annotation-driven flag values.
        if flag_value_completion and flag_found and flag_completion:
            var ff = self.flag(fc, flag_name)
            if ff != None:
                var ann = ff.value()[].annotations.copy()
                if "cobra_annotation_bash_completion_filename_extensions" in ann:
                    var exts = ann[
                        "cobra_annotation_bash_completion_filename_extensions"
                    ].copy()
                    if len(exts) > 0:
                        res.candidates = exts^
                        res.directive = 8
                        return res^
                if "cobra_annotation_bash_completion_subdirs_in_dir" in ann:
                    var dirs = ann[
                        "cobra_annotation_bash_completion_subdirs_in_dir"
                    ].copy()
                    if len(dirs) == 1:
                        res.candidates.append(dirs[0])
                    res.directive = 16
                    return res^
        # COB-288 (with COB-158 first): flag-name completion.
        if not fcp[].cmd.disable_flag_parsing:
            self._enforce_groups_for_completion(fc)
        if is_flag_name_completion and flag_completion:
            var cands = List[String]()
            var added_required = False
            for fr2 in self.inherited_flags(fc)[].flags():
                if self._flag_is_required(fr2) and not fr2[].changed:
                    cands.extend(self._flag_candidate(fr2, to_complete))
            for fr2 in self.local_flags(fc)[].flags():
                if self._flag_is_required(fr2) and not fr2[].changed:
                    cands.extend(self._flag_candidate(fr2, to_complete))
            if len(cands) == 0:
                for fr2 in self.inherited_flags(fc)[].flags():
                    if self._flag_listable(fr2):
                        cands.extend(self._flag_candidate(fr2, to_complete))
                for fr2 in self.local_flags(fc)[].flags():
                    if self._flag_listable(fr2):
                        cands.extend(self._flag_candidate(fr2, to_complete))
            res.candidates = cands.copy()
            res.directive = 4
            if len(cands) == 1 and cands[0].split("\t")[0].endswith("="):
                res.directive = 2
            if not fcp[].cmd.disable_flag_parsing:
                return res^
        # COB-289.
        res.directive = self._comp_default_directive(fc)
        if not flag_value_completion:
            var local_changed = False
            if not self.node(root)[].cmd.traverse_children:
                for lf in self.local_non_persistent_flags(fc)[].flags():
                    if lf[].changed:
                        local_changed = True
            if len(final_args) == 0 and not local_changed:
                var any_child = False
                for cid in self.commands(fc):
                    var cp = self.node(cid)
                    if self.is_available_command(cid) or fcp[].help_command == cid:
                        any_child = True
                        var nm = self.name(cid)
                        if nm.startswith(to_complete):
                            res.candidates.append(nm + "\t" + cp[].cmd.short)
                if any_child:
                    res.directive = 4
            for fr3 in self.inherited_flags(fc)[].flags():
                if self._flag_is_required(fr3) and not fr3[].changed:
                    res.candidates.extend(self._flag_candidate(fr3, to_complete))
            for fr3 in self.local_flags(fc)[].flags():
                if self._flag_is_required(fr3) and not fr3[].changed:
                    res.candidates.extend(self._flag_candidate(fr3, to_complete))
            if len(fcp[].cmd.valid_args) > 0:
                if len(final_args) == 0:
                    for v in fcp[].cmd.valid_args:
                        if valid_arg_value(v).startswith(to_complete):
                            res.candidates.append(v)
                    res.directive = 4
                    if len(res.candidates) == 0:
                        for a in fcp[].cmd.arg_aliases:
                            if a.startswith(to_complete):
                                res.candidates.append(a)
                return res^
        # COB-250: the help command completes command names.
        if self.has_parent(fc) and self.node(self.parent(fc))[].help_command == fc:
            var hres = self._complete_help_args(fc, final_args, to_complete)
            res.candidates = hres.copy()
            res.directive = 4
            return res^
        # COB-291: the registered source.
        var tag = String()
        if flag_value_completion and flag_found and flag_completion:
            tag = self._flag_completion_tag(fc, flag_name)
        else:
            tag = fcp[].cmd.valid_args_function
        if tag != "":
            var got = self._comp_source(tag, final_args, to_complete)
            res.candidates.extend(got[0].copy())
            res.directive = got[1]
        return res^

    def _complete_help_args(
        mut self, hc: CommandId, args: List[String], to_complete: String
    ) raises -> List[String]:
        var out = List[String]()
        var root = self.root_of(hc)
        var fr = self.find(root, args.copy())
        if fr.error != None or fr.command.is_none():
            return out^
        var target = fr.command
        var tp = self.node(target)
        for cid in self.commands(target):
            var cp = self.node(cid)
            if self.is_available_command(cid) or tp[].help_command == cid:
                var nm = self.name(cid)
                if nm.startswith(to_complete):
                    out.append(nm + "\t" + cp[].cmd.short)
        return out^

    def _enforce_groups_for_completion(mut self, fc: CommandId) raises:
        """COB-158: required-together set -> all required; one-required
        none set -> all required; mutually-exclusive set -> others hidden."""
        var fs = self.flags(fc)
        var kinds = List[String]()
        kinds.append(REQUIRED_IF_OTHERS_SET_ANNOTATION)
        kinds.append(ONE_REQUIRED_ANNOTATION)
        kinds.append(MUTUALLY_EXCLUSIVE_ANNOTATION)
        for kind in range(3):
            var seen = List[String]()
            for fr in fs[].flags():
                var gs = fr[].annotations.get(kinds[kind], List[String]())
                for group in gs:
                    var dup = False
                    for sg in seen:
                        if sg == group:
                            dup = True
                    if dup:
                        continue
                    var names = List[String]()
                    for n in group.split(" "):
                        names.append(String(n))
                    var all_defined = True
                    var any_set = False
                    for n in names:
                        var f = fs[].lookup(n)
                        if f == None:
                            all_defined = False
                        elif f.value()[].changed:
                            any_set = True
                    if not all_defined:
                        continue
                    seen.append(group)
                    if kind == 0 and any_set:
                        for n in names:
                            _ = fs[].set_annotation(
                                n,
                                BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION,
                                [String("true")],
                            )
                    elif kind == 1 and not any_set:
                        for n in names:
                            _ = fs[].set_annotation(
                                n,
                                BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION,
                                [String("true")],
                            )
                    elif kind == 2:
                        for n in names:
                            var f2 = fs[].lookup(n)
                            if f2 != None and f2.value()[].changed:
                                for m in names:
                                    if m != n:
                                        var f3 = fs[].lookup(m)
                                        if f3 != None:
                                            f3.value()[].hidden = True

    def _run_completion_script(mut self, id: CommandId) raises:
        """COB-265: write the shell script to out_or_stdout; descriptions
        are on unless disabled or the `no-descriptions` flag is set."""
        var root = self.root_of(id)
        var include_desc = not self.node(
            root
        )[].cmd.completion_options.disable_descriptions
        var nd = self.flags(id)[].lookup("no-descriptions")
        if nd != None and fv_string(nd.value()[].value) == "true":
            include_desc = False
        var name = self.name(root)
        var shell = self.name(id)
        var w = self.out_or_stdout(id)
        if shell == "bash":
            w.write(gen_bash_completion_v2(name, include_desc))
        elif shell == "zsh":
            w.write(gen_zsh_completion(name, include_desc))
        elif shell == "fish":
            w.write(gen_fish_completion(name, include_desc))
        elif shell == "powershell":
            w.write(gen_powershell_completion(name, include_desc))

    def _flag_is_required(self, fr: FlagRef) raises -> Bool:
        if BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION in fr[].annotations:
            var v = fr[].annotations[BASH_COMP_ONE_REQUIRED_FLAG_ANNOTATION].copy()
            return len(v) > 0 and v[0] == "true"
        return False

    def _flag_listable(self, fr: FlagRef) -> Bool:
        """COB-288: not hidden/deprecated, and unchanged or multi-valued."""
        if fr[].hidden or fr[].deprecated != "":
            return False
        if not fr[].changed:
            return True
        var t = fv_type_name(fr[].value)
        return "Slice" in t or "Array" in t or t.startswith("stringTo") or "slice" in t

    def _run_complete(mut self, id: CommandId, args_in: List[String]) raises:
        """COB-292/293: the `__complete` command body."""
        var args = args_in.copy()
        var to_complete = args[len(args) - 1]
        var rest = List[String]()
        for i in range(len(args) - 1):
            rest.append(args[i])
        var res = self._complete_candidates(id, rest, to_complete)
        var fc = res.command
        if fc.is_none():
            fc = id
        var w = self.out_or_stdout(fc)
        var no_desc = self.called_as(id) == "__completeNoDesc"
        if self._env_config(fc, "COMPLETION_DESCRIPTIONS") != "":
            var dv = self._env_config(fc, "COMPLETION_DESCRIPTIONS")
            if (
                dv == "0"
                or dv == "f"
                or dv == "F"
                or dv == "false"
                or dv == "FALSE"
                or dv == "False"
            ):
                no_desc = True
        var ah_off = self._active_help_disabled(fc)
        for c in res.candidates:
            if ah_off and c.startswith("_activeHelp_ "):
                continue
            var line = c
            if no_desc:
                var l1 = String(line.split("\t")[0])
                line = l1
            var l2 = String(line.split("\n")[0])
            w.write(String(l2.strip()) + "\n")
        w.write(":" + String(res.directive) + "\n")
        if res.error != "":
            print("[Debug] [Error] " + res.error)
        var ew = self.err_or_stderr(fc)
        ew.write(
            "Completion ended with directive: " + _directive_names(res.directive) + "\n"
        )

    # -- default commands (COB-042 steps 3/5/6, COB-049) ----------------------

    def init_default_help_cmd(mut self, id: CommandId) raises:
        """Create (once) and (re-)add the default help command
        (COB-049: removed and re-added on every execute)."""
        if not self.has_sub_commands(id):
            return
        var np = self.node(id)
        if np[].help_command.is_none():
            var hc = Command[Self.S]("help [command]")
            hc.short = "Help about any command"
            hc.long = (
                "Help provides help for any command in the application.\nSimply type "
                + self.display_name(id)
                + " help [path to command] for full details."
            )
            # The run behaviour is library-owned (builtin tag).
            hc.hooks.run = BUILTIN_HELP_RUN
            hc.group_id = np[].help_command_group_id
            np[].help_command = self.add_command(id, hc^)
        var hc_id = np[].help_command
        self.remove_command(id, hc_id)
        self.add_existing_command(id, hc_id)

    def init_default_completion_cmd(mut self, id: CommandId, args: List[String]) raises:
        """Create the default `completion` command (byte-exact listing);
        the shell generators themselves land with W5.15."""
        var np = self.node(id)
        if np[].cmd.completion_options.disable_default_cmd:
            return
        for cid in np[].children:
            var cp = self.node(cid)
            if self.name(cid) == "completion" or self.has_alias(cid, "completion"):
                return
        # A real subcommand is anything except __complete and help.
        var has_sub_commands = False
        for cid in np[].children:
            var cname = self.name(cid)
            if cname != "__complete" and cname != HELP_COMMAND_NAME:
                has_sub_commands = True
                break
        var comp = Command[Self.S]("completion")
        comp.short = "Generate the autocompletion script for the specified shell"
        comp.long = (
            "Generate the autocompletion script for "
            + self.name(self.root_of(id))
            + " for the specified shell.\nSee each sub-command's help for details on"
            " how to use the generated script.\n"
        )
        comp.args = Optional[ArgsRule](ArgsRule.no_args())
        comp.valid_args_function = "nofile|4|"
        comp.hidden = np[].cmd.completion_options.hidden_default_cmd
        comp.group_id = np[].completion_command_group_id
        var comp_id = self.add_command(id, comp^)
        if not has_sub_commands:
            # Created only if actually being called or completed.
            var fr = self.find(id, args.copy())
            var called = False
            if fr.error == None and not fr.command.is_none():
                if self.name(fr.command) == "completion":
                    called = True
                elif self.name(fr.command) == "__complete":
                    if len(fr.args) > 1 and fr.args[0] == "completion":
                        called = True
            if not called:
                self.remove_command(id, comp_id)
                return
        var root_name = self.name(self.root_of(id))
        var have_no_desc = (
            not np[].cmd.completion_options.disable_no_desc_flag
            and not np[].cmd.completion_options.disable_descriptions
        )
        var shells = List[String]()
        shells.append("bash")
        shells.append("zsh")
        shells.append("fish")
        shells.append("powershell")
        for shell in shells:
            var sub = Command[Self.S](shell)
            sub.short = "Generate the autocompletion script for " + shell
            sub.long = completion_long(shell, root_name)
            sub.hooks.run = BUILTIN_COMPLETION_RUN
            sub.args = Optional[ArgsRule](ArgsRule.no_args())
            sub.valid_args_function = "nofile|4|"
            sub.disable_flags_in_use_line = True
            var sub_id = self.add_command(comp_id, sub^)
            if have_no_desc:
                self.add_flag_bool(
                    sub_id,
                    "no-descriptions",
                    False,
                    "disable completion descriptions",
                )

    def init_complete_cmd(mut self, id: CommandId, args: List[String]) raises:
        """Add the hidden `__complete` command only when it is actually
        being invoked (the engine itself lands with W5.15)."""
        var comp_cmd = Command[Self.S]("__complete [command-line]")
        comp_cmd.aliases = [String("__completeNoDesc")]
        comp_cmd.disable_flags_in_use_line = True
        comp_cmd.hidden = True
        comp_cmd.disable_flag_parsing = True
        comp_cmd.args = Optional[ArgsRule](ArgsRule.minimum_n(1))
        comp_cmd.short = (
            "Request shell completion choices for the specified command-line"
        )
        comp_cmd.long = (
            "__complete is a special command that is used by the shell completion"
            " logic\nto request completion choices for the specified command-line."
        )
        comp_cmd.hooks.run = BUILTIN_COMPLETE_RUN
        var comp_id = self.add_command(id, comp_cmd^)
        var fr = self.find(id, args.copy())
        if fr.error != None or self.name(fr.command) != "__complete":
            self.remove_command(id, comp_id)

    def check_command_groups(mut self, id: CommandId) raises:
        """COB-050/COB-414: raise Go's panic text for a descendant whose
        group id is not defined on its parent."""
        var np = self.node(id)
        for cid in np[].children:
            var cp = self.node(cid)
            if cp[].cmd.group_id != "" and not self.contains_group(
                id, cp[].cmd.group_id
            ):
                raise Error(
                    "group id '"
                    + cp[].cmd.group_id
                    + "' is not defined for subcommand '"
                    + self.command_path(cid)
                    + "'"
                )
            self.check_command_groups(cid)

    # -- execution (COB-040..COB-051) -----------------------------------------

    def execute[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self, hook_fn: HookFnT, flag_err_fn: FlagErrFnT, init_fin_fn: InitFinFnT
    ) raises -> Optional[CobraError]:
        """COB-040: `execute` = `execute_c` discarding the command."""
        var res = self.execute_c(hook_fn, flag_err_fn, init_fin_fn)
        return res.error

    def execute_c[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self, hook_fn: HookFnT, flag_err_fn: FlagErrFnT, init_fin_fn: InitFinFnT
    ) raises -> ExecResult:
        """COB-040..COB-048, from the tree root."""
        var start = self.root()
        if not self.valid(start):
            return ExecResult(
                CommandId.none(),
                Optional[CobraError](
                    CobraError(
                        ErrorKind.NIL_COMMAND,
                        "called Execute() on a nil Command",
                    )
                ),
            )
        return self._execute_root(start, hook_fn, flag_err_fn, init_fin_fn)

    def execute_c_from[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self,
        id: CommandId,
        hook_fn: HookFnT,
        flag_err_fn: FlagErrFnT,
        init_fin_fn: InitFinFnT,
    ) raises -> ExecResult:
        """COB-041: execute on a non-root command — set that command's
        context to background if it has none, then run from the root.
        COB-051: an invalid id is Go's nil command."""
        if not self.valid(id):
            return ExecResult(
                CommandId.none(),
                Optional[CobraError](
                    CobraError(
                        ErrorKind.NIL_COMMAND,
                        "called Execute() on a nil Command",
                    )
                ),
            )
        var np = self.node(id)
        if np[].ctx == None:
            np[].ctx = Optional[Context](Context.background())
        return self._execute_root(self.root(), hook_fn, flag_err_fn, init_fin_fn)

    def _execute_root[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self,
        start: CommandId,
        hook_fn: HookFnT,
        flag_err_fn: FlagErrFnT,
        init_fin_fn: InitFinFnT,
    ) raises -> ExecResult:
        """COB-040..COB-048: the ExecuteC sequence on the root."""
        var sp = self.node(start)
        if sp[].ctx == None:
            sp[].ctx = Optional[Context](Context.background())

        # COB-042, in upstream order.
        self.init_default_help_cmd(start)
        var args = List[String]()
        if sp[].preset_args != None:
            args = (sp[].preset_args)[].copy()
        else:
            # COB-416: read the process arguments, dropping element 0.
            var raw = argv()
            var i: Int = 1
            while i < len(raw):
                args.append(raw[i])
                i += 1
        self.init_complete_cmd(start, args.copy())
        self.init_default_completion_cmd(start, args.copy())
        self.check_command_groups(start)

        var target = start
        var flags_args = args.copy()
        var find_err: Optional[CobraError] = Optional[CobraError](None)
        var root_p = self.node(start)
        if root_p[].cmd.traverse_children:
            var fr = self.traverse(start, args.copy())
            if fr.error != None:
                find_err = fr.error
                if not fr.command.is_none():
                    target = fr.command
            else:
                target = fr.command
                flags_args = fr.args.copy()
        else:
            var fr = self.find(start, args.copy())
            if fr.error != None:
                find_err = fr.error
                if not fr.command.is_none():
                    target = fr.command
            else:
                target = fr.command
                flags_args = fr.args.copy()

        if find_err != None:
            # COB-044: report through the found command when there is
            # one; usage is NOT printed on this path.
            var reporting = start
            if not target.is_none():
                reporting = target
            var rp = self.node(reporting)
            if not rp[].cmd.silence_errors:
                self.print_errln(
                    reporting,
                    self.err_prefix(reporting) + " " + find_err[].message,
                )
                self.print_err(
                    reporting,
                    "Run '" + self.command_path(reporting) + " --help' for usage.\n",
                )
            return ExecResult(reporting, find_err)

        # COB-045.
        var tp = self.node(target)
        tp[].called = True
        if tp[].called_as == "":
            tp[].called_as = self.name(target)
        var root_ctx_holder = self.node(start)
        if tp[].ctx == None and root_ctx_holder[].ctx != None:
            tp[].ctx = Optional[Context]((root_ctx_holder[].ctx)[].copy())

        var err = self._execute_cmd(
            target, flags_args, args.copy(), hook_fn, flag_err_fn, init_fin_fn
        )

        if err != None:
            # COB-046: always show help when requested, regardless of
            # silence flags, with the ORIGINAL full argument list.
            if err[].is_help():
                var herr = self.help(target, args.copy(), hook_fn)
                if herr != None:
                    # COB-186 support: a custom-template help source
                    # raises TEMPLATE_UNSUPPORTED instead of rendering.
                    return ExecResult(target, herr)
                return ExecResult(target, Optional[CobraError](None))
            # COB-047.
            var tp2 = self.node(target)
            var rp2 = self.node(start)
            if not tp2[].cmd.silence_errors and not rp2[].cmd.silence_errors:
                self.print_errln(start, self.err_prefix(target) + " " + err[].message)
            if not tp2[].cmd.silence_usage and not rp2[].cmd.silence_usage:
                self.println(start, self.usage_string(target))
        return ExecResult(target, err)

    def execute_context[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self,
        ctx: Context,
        hook_fn: HookFnT,
        flag_err_fn: FlagErrFnT,
        init_fin_fn: InitFinFnT,
    ) raises -> Optional[CobraError]:
        """COB-040: set the root's context (overwriting one set by
        `set_context`) then run `execute`."""
        var rp = self.node(self.root())
        rp[].ctx = Optional[Context](ctx.copy())
        return self.execute(hook_fn, flag_err_fn, init_fin_fn)

    def execute_context_c[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self,
        ctx: Context,
        hook_fn: HookFnT,
        flag_err_fn: FlagErrFnT,
        init_fin_fn: InitFinFnT,
    ) raises -> ExecResult:
        var rp = self.node(self.root())
        rp[].ctx = Optional[Context](ctx.copy())
        return self.execute_c(hook_fn, flag_err_fn, init_fin_fn)

    def _execute_cmd[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self,
        id: CommandId,
        a: List[String],
        orig_args: List[String],
        hook_fn: HookFnT,
        flag_err_fn: FlagErrFnT,
        init_fin_fn: InitFinFnT,
    ) raises -> Optional[CobraError]:
        """COB-080..COB-096: the run chain."""
        var np = self.node(id)

        # COB-080: the deprecation notice still allows the run.
        if np[].cmd.deprecated != "":
            self.print(
                id,
                "Command "
                + go_quote(self.name(id))
                + " is deprecated, "
                + np[].cmd.deprecated
                + "\n",
            )

        # COB-081: user-declared help/version flags win.
        self.init_default_help_flag(id)
        self.init_default_version_flag(id)

        # COB-082: parse, then the flag-error function (nearest set).
        var err = self.parse_flags(id, a)
        if err != None:
            var fe_tag = String()
            var cur = id
            while True:
                var cp = self.node(cur)
                if cp[].flag_error_fn != "":
                    fe_tag = cp[].flag_error_fn
                    break
                if cp[].parent.is_none():
                    break
                cur = cp[].parent
            if fe_tag != "":
                var fe_inv = self.make_invocation(id, a.copy())
                var wrapped = flag_err_fn(fe_tag, fe_inv, err[].copy())
                return Optional[CobraError](wrapped)
            return err

        # COB-083: the bool help flag.
        var help_val = self._flag_bool(id, HELP_FLAG_NAME)
        if help_val == None:
            self.println(
                id, '"help" flag declared as non-bool. Please correct your code'
            )
            return Optional[CobraError](
                CobraError(
                    ErrorKind.FLAG_PARSE,
                    "trying to get bool value of flag of type "
                    + self._flag_type(id, HELP_FLAG_NAME),
                )
            )
        if help_val[] == True:
            return Optional[CobraError](
                CobraError(ErrorKind.HELP_REQUESTED, "pflag: help requested")
            )

        # COB-084: the version flag, only when a version is set.
        if np[].cmd.version != "":
            var version_val = self._flag_bool(id, "version")
            if version_val == None:
                self.println(
                    id, '"version" flag declared as non-bool. Please correct your code'
                )
                return Optional[CobraError](
                    CobraError(
                        ErrorKind.FLAG_PARSE,
                        "trying to get bool value of flag of type "
                        + self._flag_type(id, "version"),
                    )
                )
            if version_val[] == True:
                var w = self.out_or_stdout(id)
                self._default_version(id, w)
                return Optional[CobraError](None)

        # COB-085: a non-runnable command requests help.
        if not self.runnable(id):
            return Optional[CobraError](
                CobraError(ErrorKind.HELP_REQUESTED, "pflag: help requested")
            )

        # COB-086: initializers, then finalizers on every later path.
        for tag in self.config.initializers.copy():
            init_fin_fn(tag, self.state)
        var chain_err = self._run_chain(
            id, a, orig_args, hook_fn, flag_err_fn, init_fin_fn
        )
        for tag in self.config.finalizers.copy():
            init_fin_fn(tag, self.state)
        return chain_err

    def _run_chain[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None,
        FlagErrFnT: def(String, Invocation[Self.S], CobraError) raises -> CobraError,
        InitFinFnT: def(String, ArcPointer[Self.S]) raises -> None,
    ](
        mut self,
        id: CommandId,
        a: List[String],
        orig_args: List[String],
        hook_fn: HookFnT,
        flag_err_fn: FlagErrFnT,
        init_fin_fn: InitFinFnT,
    ) raises -> Optional[CobraError]:
        var np = self.node(id)

        # COB-087: parsed positionals, or the raw input with parsing
        # disabled.
        var arg_wo_flags = List[String]()
        if np[].cmd.disable_flag_parsing:
            arg_wo_flags = a.copy()
        else:
            var fs = self.flags(id)
            arg_wo_flags = fs[].args()

        # COB-088: validators run before any hook.
        if np[].cmd.args != None and (np[].cmd.args)[].kind == ArgsRule.CUSTOM:
            # COB-141: the user's rule runs through the hook; a raised
            # message is returned unchanged with kind USER.
            var rule_tag = (np[].cmd.args)[].tag
            var cinv = self.make_invocation(id, arg_wo_flags.copy())
            try:
                hook_fn(SLOT_ARGS, rule_tag, cinv)
            except e:
                return Optional[CobraError](CobraError(ErrorKind.USER, String(e)))
        else:
            var verr = self.validate_args(id, arg_wo_flags)
            if verr != None:
                return verr

        var inv = self.make_invocation(id, arg_wo_flags.copy())

        # COB-089/COB-090: persistent pre-run. Default mode: nearest
        # set slot walking up. Traverse mode: every ancestor from the
        # root down to this command.
        var up_chain = List[CommandId]()
        var cur = id
        while True:
            up_chain.append(cur)
            var cp = self.node(cur)
            if cp[].parent.is_none():
                break
            cur = cp[].parent
        var chain = List[CommandId]()
        if self.config.enable_traverse_run_hooks:
            var k = len(up_chain) - 1
            while k >= 0:
                chain.append(up_chain[k])
                k -= 1
        else:
            chain = up_chain.copy()
        for pid in chain:
            var pp = self.node(pid)
            var tag = pp[].cmd.hooks.persistent_pre_run
            if tag != "":
                try:
                    hook_fn(SLOT_PPRE, tag, inv)
                except e:
                    return Optional[CobraError](CobraError(ErrorKind.USER, String(e)))
                if not self.config.enable_traverse_run_hooks:
                    break

        # COB-091: pre-run (never inherited).
        var pre_tag = np[].cmd.hooks.pre_run
        if pre_tag != "":
            try:
                hook_fn(SLOT_PRE, pre_tag, inv)
            except e:
                return Optional[CobraError](CobraError(ErrorKind.USER, String(e)))

        # COB-092: required flags, then flag groups (both after the
        # pre-run hooks so hooks can set flags).
        var rerr = self.validate_required_flags(id)
        if rerr != None:
            return rerr
        var gerr = self.validate_flag_groups(id)
        if gerr != None:
            return gerr

        # COB-093: run, then post-run.
        var run_tag = np[].cmd.hooks.run
        if run_tag != "":
            if run_tag == BUILTIN_HELP_RUN:
                self._run_help_command(id, inv, hook_fn)
            elif run_tag == BUILTIN_COMPLETION_RUN:
                self._run_completion_script(id)
            elif run_tag == BUILTIN_COMPLETE_RUN:
                self._run_complete(id, inv.args())
            else:
                try:
                    hook_fn(SLOT_RUN, run_tag, inv)
                except e:
                    return Optional[CobraError](CobraError(ErrorKind.USER, String(e)))
                var np_run = self.node(id)
                if np_run[].cmd.run_error != "":
                    return Optional[CobraError](
                        CobraError(ErrorKind.USER, np_run[].cmd.run_error)
                    )
        var post_tag = np[].cmd.hooks.post_run
        if post_tag != "":
            try:
                hook_fn(SLOT_POST, post_tag, inv)
            except e:
                return Optional[CobraError](CobraError(ErrorKind.USER, String(e)))

        # COB-094: persistent post-run, this command up to the root.
        var post_chain = List[CommandId]()
        cur = id
        while True:
            post_chain.append(cur)
            var cp = self.node(cur)
            if cp[].parent.is_none():
                break
            cur = cp[].parent
        for pid in post_chain:
            var pp = self.node(pid)
            var tag = pp[].cmd.hooks.persistent_post_run
            if tag != "":
                try:
                    hook_fn(SLOT_PPOST, tag, inv)
                except e:
                    return Optional[CobraError](CobraError(ErrorKind.USER, String(e)))
                if not self.config.enable_traverse_run_hooks:
                    break
        return Optional[CobraError](None)

    def _run_help_command[
        HookFnT: def(Int, String, mut Invocation[Self.S]) raises -> None
    ](mut self, id: CommandId, inv: Invocation[Self.S], hook_fn: HookFnT) raises:
        """The default help command's run: find the topic, render its
        help (the `Unknown help topic` path is W5.14's to pin)."""
        var root = self.root_of(id)
        var args = inv.args()
        var fr = self.find(root, args.copy())
        if fr.error != None or fr.command.is_none():
            self.print(id, "Unknown help topic " + _go_quote_slice(args.copy()) + "\n")
            _ = self.usage(root, hook_fn)
        else:
            var target = fr.command
            var tp = self.node(target)
            if tp[].ctx == None:
                var ip = self.node(id)
                if ip[].ctx != None:
                    tp[].ctx = Optional[Context]((ip[].ctx)[].copy())
            self.init_default_help_flag(target)
            self.init_default_version_flag(target)
            _ = self.help(target, List[String](), hook_fn)

    def _flag_bool(mut self, id: CommandId, name: String) raises -> Optional[Bool]:
        """GetBool: None carries pflag's exact error text via
        `_flag_type`."""
        var found = self.flags(id)[].lookup(name)
        if found == None:
            return Optional[Bool](None)
        var fr = found[]
        if not fv_is_bool_flag(fr[].value):
            return Optional[Bool](None)
        return Optional[Bool](fv_string(fr[].value) == "true")

    def _flag_type(mut self, id: CommandId, name: String) raises -> String:
        var found = self.flags(id)[].lookup(name)
        if found == None:
            return ""
        var fr = found[]
        return fv_type_name(fr[].value)


# ---------------------------------------------------------------------------
# Module helpers
# ---------------------------------------------------------------------------


def _tail(src: List[String], from_idx: Int) -> List[String]:
    """`src` from `from_idx` on (List slices are Spans on this
    toolchain)."""
    var out = List[String]()
    var i = from_idx
    while i < len(src):
        out.append(src[i])
        i += 1
    return out^


def _is_flag_arg(arg: String) -> Bool:
    """COB-069: '--x...' of length >= 3 or '-x...' of length >= 2 not
    starting '--' (byte lengths, like upstream)."""
    var n = arg.byte_length()
    var p = arg.unsafe_ptr()
    if (
        n >= 3
        and p[unsafe_offset=0] == UInt8(ord("-"))
        and p[unsafe_offset=1] == UInt8(ord("-"))
    ):
        return True
    if n >= 2 and p[unsafe_offset=0] == UInt8(ord("-")):
        if p[unsafe_offset=1] != UInt8(ord("-")):
            return True
    return False


def _levenshtein(s: String, t: String, ignore_case: Bool) -> Int:
    """cobra's `ld`: rune-based Levenshtein distance."""
    var a = s
    var b = t
    if ignore_case:
        a = ascii_lower(s)
        b = ascii_lower(t)
    var sa = List[Int]()
    for cp in a.codepoints():
        sa.append(Int(cp))
    var tb = List[Int]()
    for cp in b.codepoints():
        tb.append(Int(cp))
    var la = len(sa)
    var lb = len(tb)
    if la == 0:
        return lb
    if lb == 0:
        return la
    var row = List[Int](capacity=lb + 1)
    var i: Int = 0
    while i <= lb:
        row.append(i)
        i += 1
    for i in range(1, la + 1):
        var prev = row[0]
        row[0] = i
        for j in range(1, lb + 1):
            var cur = row[j]
            var cost: Int
            if sa[i - 1] == tb[j - 1]:
                cost = 0
            else:
                cost = 1
            var best = row[j] + 1
            if row[j - 1] + 1 < best:
                best = row[j - 1] + 1
            if prev + cost < best:
                best = prev + cost
            row[j] = best
            prev = cur
    return row[lb]


struct CompleteResult(Copyable, Movable):
    var candidates: List[String]
    var directive: Int
    var error: String
    var unknown_flag_error: String
    var command: CommandId

    def __init__(out self):
        self.candidates = List[String]()
        self.directive = 0
        self.error = String()
        self.unknown_flag_error = String()
        self.command = CommandId.none()


def _go_list(args: List[String]) -> String:
    """Go `%v` of a []string."""
    return "[" + String(" ").join(args) + "]"


def _is_flag_word(arg: String) -> Bool:
    """cobra isFlagArg for completion: `-x...` or `--x...`."""
    return arg.startswith("-") and arg != "-" and arg != "--"


def _directive_names(d: Int) -> String:
    """COB-292."""
    if d >= 64:
        return "ERROR: unexpected ShellCompDirective value: " + String(d)
    if d == 0:
        return "ShellCompDirectiveDefault"
    var names = List[String]()
    if d & 1:
        names.append("ShellCompDirectiveError")
    if d & 2:
        names.append("ShellCompDirectiveNoSpace")
    if d & 4:
        names.append("ShellCompDirectiveNoFileComp")
    if d & 8:
        names.append("ShellCompDirectiveFilterFileExt")
    if d & 16:
        names.append("ShellCompDirectiveFilterDirs")
    if d & 32:
        names.append("ShellCompDirectiveKeepOrder")
    return String(", ").join(names)


def _sort_strings(mut v: List[String]):
    """Insertion sort by byte order (Go's sort.Strings)."""
    for i in range(1, len(v)):
        var x = v[i]
        var j = i - 1
        while j >= 0 and v[j] > x:
            v[j + 1] = v[j]
            j -= 1
        v[j + 1] = x


def _go_quote_slice(args: List[String]) -> String:
    """Go's %#q of a []string: each element is backquoted when it can be,
    else double-quoted (decided per element)."""
    var out = "["
    for i in range(len(args)):
        if i > 0:
            out += " "
        if _backquote_safe(args[i]):
            out += "`" + args[i] + "`"
        else:
            out += go_quote(args[i])
    out += "]"
    return out


def _backquote_safe(s: String) -> Bool:
    if s == "":
        return False
    for cp in s.codepoints():
        var c = Int(cp)
        if c == 0x60:  # backquote itself
            return False
        if c < 0x20 or c == 0x7F:
            return False
        if 0x7F <= c and c < 0xA0:
            return False
        if c == 0xFEFF or c == 0x2028 or c == 0x2029:
            return False
    return True
