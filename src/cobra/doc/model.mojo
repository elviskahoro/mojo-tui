"""tui.cobra.doc.model: the doc-facing command model (09 §4.19 COB-390).

The doc generators operate on a fixture-shaped projection of a cobra command
tree, mirroring the JSON fixture grammar the tui-landscape goldens use
(`tests/goldens/cobra/fixtures/doctree.json` and
`tests/goldens/gen/cmd/cobra/fixture.go`): use/short/long/example,
deprecated/hidden/runnable, flags with kind/default/usage/no_opt_def_val/
persistent/hidden/deprecated/shorthand_deprecated, and owned children.

This indirection is deliberate (decision doc
`docs/decisions/w5-17-doc-generators.md`): the `tui.cobra` core (`Command[S]`,
arena tree, W5.12) lands from a parallel work item, so the doc package owns a
self-contained projection now and adapts when the core lands. Every cobra
semantic the doc rules depend on is ported from the pinned cobra `command.go`
(adbc881) onto this model:

- `name`/`display_name`/`command_path`/`use_line` (command.go Name,
  DisplayName, CommandPath, UseLine),
- `is_available_command` (deprecated/hidden/parent's help command excluded,
  runnable or has available subcommands), `is_additional_help_topic_command`,
  `has_available_sub_commands` (command.go),
- `init_default_help_cmd`/`init_default_help_flag` (the pre-render steps of
  COB-390),
- the local/persistent/inherited flag-set algebra of
  `mergePersistentFlags`/`LocalFlags`/`InheritedFlags` (name-first-wins
  merging; local definitions shadow ancestors' persistent flags),
- `disable_auto_gen_tag` propagation through the SEE ALSO writers'
  `VisitParents` mutation.

`DocTree` is a mutable arena built once per render (the pre-render steps and
the propagation mutate it, exactly like upstream renders on a fresh
`Fixture.Build()`); a recursive value struct is not expressible on this
toolchain (Mojo 1.2: `List[Self]` fields are rejected), so nodes are indices
into parallel lists.

Flags render through `tui.cobra.doc.pflag_usage`, a byte-exact port of
pflag's `FlagUsagesWrapped(0)` over this model.
"""

from std.collections import Dict, List

# ---------------------------------------------------------------------------
# Flags
# ---------------------------------------------------------------------------


struct DocFlag(Copyable, ImplicitlyCopyable, Movable):
    """One flag of the doc model — the fixture grammar's `Flag`.

    `kind` is pflag's `Value.Type()` label ("bool", "string", "int",
    "count", "float64", "duration", "stringSlice", ...); `default` is
    `DefValue` exactly as Go formats it ("two", "false", "[a,b]", "0").
    """

    var name: String
    var shorthand: String
    var kind: String
    var default: String
    var usage: String
    var no_opt_def_val: String
    var persistent: Bool
    var hidden: Bool
    var deprecated: String
    var shorthand_deprecated: String

    def __init__(
        out self,
        name: String,
        shorthand: String = "",
        kind: String = "",
        default: String = "",
        usage: String = "",
        no_opt_def_val: String = "",
        persistent: Bool = False,
        hidden: Bool = False,
        deprecated: String = "",
        shorthand_deprecated: String = "",
    ):
        self.name = name
        self.shorthand = shorthand
        self.kind = kind
        self.default = default
        self.usage = usage
        self.no_opt_def_val = no_opt_def_val
        self.persistent = persistent
        self.hidden = hidden
        self.deprecated = deprecated
        self.shorthand_deprecated = shorthand_deprecated


def doc_bool_flag(name: String, shorthand: String, usage: String) -> DocFlag:
    """A flag defined through pflag's `BoolP`: DefValue "false" and the
    implicit `NoOptDefVal = "true"`."""
    return DocFlag(name, shorthand, "bool", "false", usage, no_opt_def_val="true")


# ---------------------------------------------------------------------------
# The arena tree (fixture grammar)
# ---------------------------------------------------------------------------


struct DocTree(Movable):
    """An owned command tree in arena form: node 0 is the root, children by
    index, parent by index (-1 at the root).

    Build one per render: the pre-render steps (`init_default_help_cmd`/
    `init_default_help_flag`) and the `disable_auto_gen_tag` propagation
    mutate it, exactly like upstream renders on a fresh `Fixture.Build()`.
    The constructor takes the root's fields; `add_command` appends children
    (in definition order — `children_sorted` gives cobra's `Commands()`
    order) and returns their node index.
    """

    var _use: List[String]
    var _short: List[String]
    var _long: List[String]
    var _example: List[String]
    var _deprecated: List[String]
    var _hidden: List[Bool]
    var _runnable: List[Bool]
    var _disable_auto_gen_tag: List[Bool]
    var _disable_flags_in_use_line: List[Bool]
    var _display_name: List[String]
    var _local_flags: List[List[DocFlag]]
    var _persistent_flags: List[List[DocFlag]]
    var _parent: List[Int]
    var _children: List[List[Int]]
    var _is_help_command: List[Bool]

    def __init__(
        out self,
        use: String,
        short: String = "",
        long: String = "",
        example: String = "",
        deprecated: String = "",
        hidden: Bool = False,
        runnable: Bool = False,
        disable_auto_gen_tag: Bool = False,
        disable_flags_in_use_line: Bool = False,
        display_name: String = "",
    ):
        self._use = List[String](capacity=16)
        self._short = List[String](capacity=16)
        self._long = List[String](capacity=16)
        self._example = List[String](capacity=16)
        self._deprecated = List[String](capacity=16)
        self._hidden = List[Bool](capacity=16)
        self._runnable = List[Bool](capacity=16)
        self._disable_auto_gen_tag = List[Bool](capacity=16)
        self._disable_flags_in_use_line = List[Bool](capacity=16)
        self._display_name = List[String](capacity=16)
        self._local_flags = List[List[DocFlag]](capacity=16)
        self._persistent_flags = List[List[DocFlag]](capacity=16)
        self._parent = List[Int](capacity=16)
        self._children = List[List[Int]](capacity=16)
        self._is_help_command = List[Bool](capacity=16)
        _ = self._add(
            use,
            short,
            long,
            example,
            deprecated,
            hidden,
            runnable,
            disable_auto_gen_tag,
            disable_flags_in_use_line,
            display_name,
            -1,
        )

    def _add(
        mut self,
        use: String,
        short: String,
        long: String,
        example: String,
        deprecated: String,
        hidden: Bool,
        runnable: Bool,
        disable_auto_gen_tag: Bool,
        disable_flags_in_use_line: Bool,
        display_name: String,
        parent: Int,
    ) -> Int:
        var idx = len(self._use)
        self._use.append(use)
        self._short.append(short)
        self._long.append(long)
        self._example.append(example)
        self._deprecated.append(deprecated)
        self._hidden.append(hidden)
        self._runnable.append(runnable)
        self._disable_auto_gen_tag.append(disable_auto_gen_tag)
        self._disable_flags_in_use_line.append(disable_flags_in_use_line)
        self._display_name.append(display_name)
        self._local_flags.append(List[DocFlag]())
        self._persistent_flags.append(List[DocFlag]())
        self._parent.append(parent)
        self._children.append(List[Int]())
        self._is_help_command.append(False)
        if parent >= 0:
            self._children[parent].append(idx)
        return idx

    def add_command(
        mut self,
        parent: Int,
        use: String,
        short: String = "",
        long: String = "",
        example: String = "",
        deprecated: String = "",
        hidden: Bool = False,
        runnable: Bool = False,
        disable_auto_gen_tag: Bool = False,
        disable_flags_in_use_line: Bool = False,
        display_name: String = "",
    ) raises -> Int:
        """Append a child command (fixture declaration order) and return its
        node index."""
        if parent < 0 or parent >= len(self._use):
            raise Error("doc model: add_command with invalid parent index")
        return self._add(
            use,
            short,
            long,
            example,
            deprecated,
            hidden,
            runnable,
            disable_auto_gen_tag,
            disable_flags_in_use_line,
            display_name,
            parent,
        )

    def add_flag(mut self, node: Int, flag: DocFlag) raises:
        """Add a flag to a node (local unless `flag.persistent`)."""
        if node < 0 or node >= len(self._use):
            raise Error("doc model: add_flag with invalid node index")
        if flag.persistent:
            self._persistent_flags[node].append(flag)
        else:
            self._local_flags[node].append(flag)

    def set_disable_auto_gen_tag(mut self, node: Int, value: Bool) raises:
        """The generators' `DisableAutoGenTag` setter (the golden generator
        sets it on the root of a fresh build)."""
        if node < 0 or node >= len(self._use):
            raise Error("doc model: set_disable_auto_gen_tag on bad node")
        self._disable_auto_gen_tag[node] = value

    def root(self) -> Int:
        return 0

    def node_count(self) -> Int:
        return len(self._use)

    # -- identity and paths (command.go Name/DisplayName/CommandPath) ------

    def name(self, node: Int) -> String:
        """`Name()`: `Use` up to the first space."""
        var use = self._use[node]
        var i = use.find(" ").or_else(-1)
        if i < 0:
            return use
        return String(use[byte=0:i])

    def display_name(self, node: Int) -> String:
        """`DisplayName()`: the display-name annotation when set, else
        `Name()`."""
        var dn = self._display_name[node]
        if dn != "":
            return dn
        return self.name(node)

    def command_path(self, node: Int) -> String:
        """`CommandPath()`: the parent chain plus the display name."""
        var p = self._parent[node]
        if p >= 0:
            return self.command_path(p) + " " + self.display_name(node)
        return self.display_name(node)

    def has_parent(self, node: Int) -> Bool:
        return self._parent[node] >= 0

    def parent(self, node: Int) -> Int:
        return self._parent[node]

    def visit_parents(self, node: Int) -> List[Int]:
        """`VisitParents`: the ancestor chain, nearest first."""
        var chain = List[Int]()
        var cur = self._parent[node]
        while cur >= 0:
            chain.append(cur)
            cur = self._parent[cur]
        return chain^

    # -- availability (command.go) -----------------------------------------

    def runnable(self, node: Int) -> Bool:
        return self._runnable[node]

    def has_sub_commands(self, node: Int) -> Bool:
        return len(self._children[node]) > 0

    def is_help_command(self, node: Int) -> Bool:
        return self._is_help_command[node]

    def parent_help_command(self, node: Int) -> Bool:
        """True when this node is its parent's auto-generated help command
        (`c.Parent().helpCommand == c` in IsAvailableCommand)."""
        var p = self._parent[node]
        if p < 0:
            return False
        return self._is_help_command[node]

    def is_available_command(self, node: Int) -> Bool:
        """`IsAvailableCommand()`: not deprecated/hidden, not the parent's
        help command, runnable or with an available subcommand."""
        var n_deprecated = self._deprecated[node]
        if n_deprecated != "" or self._hidden[node]:
            return False
        if self.parent_help_command(node):
            return False
        if self._runnable[node] or self.has_available_sub_commands(node):
            return True
        return False

    def is_additional_help_topic_command(self, node: Int) -> Bool:
        """`IsAdditionalHelpTopicCommand()`: not runnable/deprecated/hidden
        and no non-help-topic child, recursively."""
        if self._runnable[node] or self._deprecated[node] != "" or self._hidden[node]:
            return False
        for c in self._children[node]:
            if not self.is_additional_help_topic_command(c):
                return False
        return True

    def has_available_sub_commands(self, node: Int) -> Bool:
        for c in self._children[node]:
            if self.is_available_command(c):
                return True
        return False

    def children_sorted(self, node: Int) -> List[Int]:
        """`Commands()`: children sorted by name (EnableCommandSorting)."""
        var kids = List[Int]()
        for c in self._children[node]:
            kids.append(c)
        for i in range(len(kids)):
            var j = i
            while j > 0 and self.name(kids[j]) < self.name(kids[j - 1]):
                var tmp = kids[j]
                kids[j] = kids[j - 1]
                kids[j - 1] = tmp
                j -= 1
        return kids^

    def has_see_also(self, node: Int) -> Bool:
        """doc/util.go `hasSeeAlso`: a parent, or any child that is available
        and not an additional help topic."""
        if self.has_parent(node):
            return True
        for c in self._children[node]:
            if not self.is_available_command(
                c
            ) or self.is_additional_help_topic_command(c):
                continue
            return True
        return False

    # -- flag-set algebra (command.go mergePersistentFlags/Local/Inherited) --

    def _ancestors_persistent(self, node: Int) -> List[DocFlag]:
        """`parentsPflags`: ancestors' persistent flags, nearest ancestor
        first, name-first-wins (AddFlagSet skips existing names)."""
        var merged = List[DocFlag]()
        var seen = Dict[String, Bool]()
        var chain = self.visit_parents(node)
        for p in chain:
            for f in self._persistent_flags[p]:
                if f.name not in seen:
                    seen[f.name] = True
                    merged.append(f)
        return merged^

    def merged_flags(self, node: Int) -> List[DocFlag]:
        """`Flags()` after `mergePersistentFlags`: local flags, own
        persistent flags, then ancestors' persistent flags, name-first-wins
        in that order."""
        var merged = List[DocFlag]()
        var seen = Dict[String, Bool]()
        for f in self._local_flags[node]:
            if f.name not in seen:
                seen[f.name] = True
                merged.append(f)
        for f in self._persistent_flags[node]:
            if f.name not in seen:
                seen[f.name] = True
                merged.append(f)
        for f in self._ancestors_persistent(node):
            if f.name not in seen:
                seen[f.name] = True
                merged.append(f)
        return merged^

    def non_inherited_flags(self, node: Int) -> List[DocFlag]:
        """`NonInheritedFlags()` == `LocalFlags()`: the flags defined on this
        command (local + own persistent). Upstream's identity check
        (`f != parentsPflags.Lookup(f.Name)`) excludes a merged-in ancestor
        record unless this command's own definition shadows it — with
        per-command definitions that is exactly the flags declared here."""
        var merged = List[DocFlag]()
        var seen = Dict[String, Bool]()
        for f in self._local_flags[node]:
            if f.name not in seen:
                seen[f.name] = True
                merged.append(f)
        for f in self._persistent_flags[node]:
            if f.name not in seen:
                seen[f.name] = True
                merged.append(f)
        return merged^

    def inherited_flags(self, node: Int) -> List[DocFlag]:
        """`InheritedFlags()`: ancestors' persistent flags whose name is not
        locally defined (shadowing wins)."""
        var local_names = Dict[String, Bool]()
        for f in self._local_flags[node]:
            local_names[f.name] = True
        for f in self._persistent_flags[node]:
            local_names[f.name] = True
        var merged = List[DocFlag]()
        var seen = Dict[String, Bool]()
        for f in self._ancestors_persistent(node):
            if f.name not in local_names and f.name not in seen:
                seen[f.name] = True
                merged.append(f)
        return merged^

    def has_available_flags(self, node: Int) -> Bool:
        """`HasAvailableFlags()`: the merged set has a non-hidden flag."""
        for f in self.merged_flags(node):
            if not f.hidden:
                return True
        return False

    def has_flags(self, node: Int) -> Bool:
        """`HasFlags()`: any flag at all (hidden included)."""
        if len(self._local_flags[node]) > 0 or len(self._persistent_flags[node]) > 0:
            return True
        return len(self._ancestors_persistent(node)) > 0

    def lookup(self, node: Int, flag_name: String) -> DocFlag:
        """The merged-set flag with this name, or an all-empty DocFlag when
        absent (callers check `name != ""`)."""
        for f in self.merged_flags(node):
            if f.name == flag_name:
                return f
        return DocFlag("", "", "", "", "")

    # -- pre-render steps (COB-390, command.go InitDefaultHelp*) -----------

    def init_default_help_flag(mut self, node: Int):
        """`InitDefaultHelpFlag()`: a local `help` bool flag with `-h` when
        the merged set has none. Usage is `help for <display name>` (or
        `help for this command` for an empty name)."""
        var existing = self.lookup(node, "help")
        if existing.name != "":
            return
        var usage = "help for "
        if self.display_name(node) == "":
            usage += "this command"
        else:
            usage += self.display_name(node)
        self._local_flags[node].append(doc_bool_flag("help", "h", usage))

    def init_default_help_cmd(mut self, node: Int):
        """`InitDefaultHelpCmd()`: a runnable `help [command]` child for a
        command that has subcommands. The child is marked so
        `is_available_command` excludes it from SEE ALSO (the
        `c.Parent().helpCommand == c` check)."""
        if not self.has_sub_commands(node):
            return
        var help_long = String(
            "Help provides help for any command in the application.\nSimply type "
        )
        help_long += self.display_name(node)
        help_long += " help [path to command] for full details."
        var idx = self._add(
            "help [command]",
            "Help about any command",
            help_long,
            "",
            "",
            False,
            True,
            False,
            False,
            "",
            node,
        )
        self._is_help_command[idx] = True

    # -- use line (command.go UseLine) --------------------------------------

    def use_line(self, node: Int) -> String:
        """`UseLine()`: the parent path plus `Use` (first name occurrence
        replaced by the display name), with ` [flags]` appended when the
        merged set has a visible flag and the line does not mention it."""
        var use = self._use[node]
        var nm = self.name(node)
        var dn = self.display_name(node)
        if dn != nm and nm != "":
            var i = use.find(nm).or_else(-1)
            if i == 0:
                var head = dn + String(use[byte = nm.byte_length() : use.byte_length()])
                use = head^
            elif i > 0:
                var mid = (
                    String(use[byte=0:i])
                    + dn
                    + String(use[byte = i + nm.byte_length() : use.byte_length()])
                )
                use = mid^
        var useline: String
        var p = self._parent[node]
        if p >= 0:
            useline = self.command_path(p) + " " + use
        else:
            useline = use
        if self._disable_flags_in_use_line[node]:
            return useline
        if self.has_available_flags(node) and useline.find("[flags]").or_else(-1) < 0:
            useline += " [flags]"
        return useline

    # -- autogen-tag propagation (doc/*.go VisitParents) --------------------

    def propagate_disable_auto_gen_tag(mut self, node: Int):
        """The SEE ALSO writers' `VisitParents` mutation: any ancestor with
        `DisableAutoGenTag` disables it for the rendered command."""
        var chain = self.visit_parents(node)
        for p in chain:
            if self._disable_auto_gen_tag[p]:
                self._disable_auto_gen_tag[node] = True

    def disable_auto_gen_tag(self, node: Int) -> Bool:
        return self._disable_auto_gen_tag[node]
