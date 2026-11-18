# 09 - Commands (spf13/cobra) spec for the Mojo port

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `github.com/spf13/cobra` at commit `adbc8813901bba65827259daa8e22ff94ec1f30e` (main HEAD,
"fix: resolve macOS test link failure and update lint rules (#2429)"). All citations are pinned to
that commit unless they say v1.9.1. Base URL: `https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/`.
Fang pins cobra v1.9.1 (`40b5bc1437a564fc795d388b23835e84f54cd1d1`) and pflag v1.0.6
([fang go.mod](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/go.mod#L5-L17)); §1.3 lists what changed since then.

Requirement prefix: `COB-`. Flag parsing is specified in 10-pflag.md (prefix `FLG-`); this file
refers to it by topic ("pflag spec: shorthand parsing", "pflag spec: FlagUsages formatting", ...).
This spec replaces the cobra subset of 06-cli.md (§3.2 and §4.10, CLI-220..CLI-241, and the
cobra parts of §4.4 completions); §3.10 maps each CLI- requirement to its COB- replacement.

Licensing (owner decision 2026-11-18; README.md Cross-cutting decisions): cobra is Apache-2.0 with no NOTICE file. The
default help/usage/version templates (§4.9) and the five completion scripts (§4.17) MAY be
adapted verbatim; each adapted file MUST carry the Apache-2.0 header and "Adapted from
spf13/cobra <file> at adbc881". Everything else is written new from the behaviour described here.

Text marked *(inferred)* was not read directly in source or tests.

---

## 1. Scope & upstream summary

### 1.1 What cobra does

Cobra (about 7.2k lines of Go including doc/, plus 9.6k lines of tests, at this commit) builds a tree of
`*Command` nodes and runs one of them from an argument list:

1. **Tree**: commands with a `Use` line (first word = name), aliases, groups, hidden/deprecated
   flags, lazy name-sorting of children ([command.go#L1332-L1368](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1332-L1368)).
2. **Dispatch**: `ExecuteC` always runs from the root, adds the default `help` command, the
   hidden `__complete` command and the default `completion` command, then finds the target either
   with `Find` (strip flags, walk names) or `Traverse` (parse parent flags level by level)
   ([command.go#L1084-L1170](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1084-L1170)).
3. **Flags**: each command owns a local and a persistent pflag `FlagSet`; persistent flags of
   ancestors are merged into the command's full set before parsing
   ([command.go#L1896-L1923](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1896-L1923)). Parsing itself is pflag's job.
4. **Run chain**: help flag, version flag, runnable check, `OnInitialize` hooks, positional-args
   validation, persistent pre-run, pre-run, required flags, flag groups, run, post-run,
   persistent post-run ([command.go#L905-L1045](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L905-L1045)).
5. **Output**: default help/usage/version text (hard-coded functions equivalent to Go templates;
   user templates use `text/template`), error printing with an `Error:` prefix and usage, and
   "Did you mean this?" suggestions.
6. **Completion**: a protocol (`prog __complete <args> <partial>` prints candidates then
   `:<directive>`), Go-side completion functions, "active help" messages, and generated scripts
   for bash (v1 legacy and v2), zsh, fish and PowerShell.
7. **doc/**: man (via go-md2man), Markdown, reStructuredText and YAML page generators.

### 1.2 Layering and dependencies

| Dependency | Used for | Mojo spec |
|---|---|---|
| `spf13/pflag` (v1.0.9 required at HEAD; fang pins v1.0.6) | `FlagSet`, `Flag`, parsing, `FlagUsages`, annotations, `ErrHelp`, `ParseErrorsAllowlist`, normalization | 10-pflag.md (`FLG-`) |
| `inconshreveable/mousetrap` | Windows "started from Explorer" splash ([command_win.go#L28-L41](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_win.go#L28-L41)) | Deferred (§6) |
| `cpuguy83/go-md2man/v2` | Markdown-to-roff for `doc.GenMan` | Deferred (§4.19) |
| `go.yaml.in/yaml/v3` | `doc.GenYaml` | Deferred (§4.19) |
| Go `text/template` | user-supplied help/usage/version templates | Replaced (§3.6) |
| Go `context` | `Command.Context()` | Replaced (§3.8) |

No Charm package is a dependency. Stack order: 10-pflag → 09-cobra → 06-cli (fang). Fang uses:
`SetHelpFunc`, `SilenceUsage/SilenceErrors`, `Version`, `AddCommand`, `CompletionOptions.DisableDefaultCmd`,
`ExecuteContext`, `OutOrStdout/ErrOrStderr`, `SetOut/SetErr/SetArgs`, `Use/UseLine/Short/Long/Example`,
`Commands`, `Groups`, `GroupID`, `Hidden`, `Root`, `Traverse`, `Aliases`, `Flags().VisitAll`,
`HasFlags/HasPersistentFlags/HasAvailableFlags/HasAvailableSubCommands`, `cobra.NoArgs`
([fang.go#L136-L205](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L136-L205), [help.go#L42-L504](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L42-L504)).

### 1.3 Behaviour changes since v1.9.1 (fang's pin)

`git diff v1.9.1 adbc881` (23 files, +533/-95). User-visible changes:

| # | Change | Where | Can it change fang goldens? |
|---|---|---|---|
| 1 | Default usage function printed `Additional help topcis:` (typo) in v1.9.1; HEAD prints `Additional help topics:`. Only appears for commands with "additional help topic" children (non-runnable, no runnable descendants) and only through the default usage function. | [v1.9.1 command.go#L2023](https://github.com/spf13/cobra/blob/40b5bc1437a564fc795d388b23835e84f54cd1d1/command.go#L2023) → [command.go#L2028](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L2028) | No: fang replaces the help function and silences usage. Visible to plain cobra users. |
| 2 | `help <cmd>` now copies the help command's context into the target command when the target has none, so a custom help function sees the execution context. | [command.go#L1299-L1302](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1299-L1302), test `TestHelpFuncExecuted` [command_test.go#L2925](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2925) | No (fang's help ignores context). |
| 3 | New validator `NoDuplicateArgs`: error `duplicate argument "<a>" for "<path>"`. Additive. | [args.go#L68-L79](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L68-L79) | No. |
| 4 | New `CompletionOptions.DefaultShellCompDirective` (pointer) and `SetDefaultShellCompDirective`; searched from the target command up to root when no other directive applies. Default nil = unchanged behaviour. | [completions.go#L118-L125](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L118-L125), [completions.go#L492-L499](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L492-L499) | No. |
| 5 | `__complete` copies the argument slice before appending `--`, so `os.Args` is no longer overwritten when `TraverseChildren` is on (bug fix for issue 2257). | [completions.go#L320-L323](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L320-L323) vs [v1.9.1 completions.go#L313](https://github.com/spf13/cobra/blob/40b5bc1437a564fc795d388b23835e84f54cd1d1/completions.go#L313) | No. |
| 6 | Fish script escapes every argument after the program name (`string escape`) before `eval`; the generated script text differs. | [fish_completions.go#L56](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/fish_completions.go#L56) vs [v1.9.1](https://github.com/spf13/cobra/blob/40b5bc1437a564fc795d388b23835e84f54cd1d1/fish_completions.go#L56) | Only if a golden of `completion fish` is added (none exists today). |
| 7 | Bash v2 script iterates `"${completions[@]}"` directly instead of `while read` over `printf`; script text differs. | [bash_completionsV2.go#L329](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completionsV2.go#L329) vs [v1.9.1](https://github.com/spf13/cobra/blob/40b5bc1437a564fc795d388b23835e84f54cd1d1/bash_completionsV2.go#L329) | Only if a golden of `completion bash` is added. |
| 8 | `FParseErrWhitelist` is now defined on `pflag.ParseErrorsAllowlist` instead of the deprecated `ParseErrorsWhitelist` (cobra's go.mod now requires pflag v1.0.9); at pflag HEAD the struct also has `UnknownFlagsHandling` (whether v1.0.9 has it was not checked: only the v1.0.6 tag is fetched). The struct is copied into `Flags().ParseErrorsAllowlist`. | [command.go#L42](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L42), [command.go#L1880](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1880) | No for cobra itself; pflag v1.0.6 → HEAD changes are listed in 10-pflag.md and may. |
| 9 | `doc.GenYaml` uses `go.yaml.in/yaml/v3` (fork of `gopkg.in/yaml.v3`); output assumed identical *(inferred)*. Other doc/ edits are `Fprintf` refactors with identical output. | [doc/yaml_docs.go#L27](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc/yaml_docs.go#L27) | No. |
| 10 | `defaultUsageTemplate`, `defaultHelpTemplate`, `defaultVersionTemplate` and the padding minimums became `const`; refactors of boolean conditions in completions are logically equivalent. | [command.go#L560-L588](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L560-L588) | No. |

Conclusion: none of fang's 46 goldens is expected to change from cobra alone *(inferred; Go was
not run)*. Whether pflag changes affect them is answered in 10-pflag.md. The Mojo port targets
HEAD behaviour; item 1 is the only change to default cobra text.

---

## 2. Concepts & key types

| Go | Role | Proposed Mojo shape |
|---|---|---|
| `*Command` (pointer graph with `parent`, `commands`) | Tree node with config, flags, hooks, cached state | Builder value `Command[S]` moved into an arena `CommandTree[S]`; nodes addressed by `CommandId` (index); parent/children are ids (§3.2) |
| `Group{ID, Title}` | Heading for grouped subcommands | `struct Group(id: String, title: String)` |
| `PositionalArgs func(*Command, []string) error` | Positional validator | `ArgsRule` (closed set of built-ins incl. `match_all`) plus optional custom `fn` pointer (§3.4) |
| `Run/RunE/PreRun...` (10 closures) | Hooks | `Hooks[S]`: ten `Optional` non-capturing `fn` pointers taking `mut Invocation[S]` (§3.4) |
| `pflag.FlagSet` / `*pflag.Flag` shared by pointer between local, persistent, merged, inherited sets | Flags | `FlagSet` of `FlagId` from a tree-owned flag arena so one flag is visible through several sets (§3.5, needs 10-pflag.md agreement) |
| `CompletionFunc` | Dynamic completion | `CompletionSource` = `Variant[NoFileComp, Fixed, Func]` (§3.7) |
| `ShellCompDirective` (bit mask int) | Shell instructions | `struct ShellCompDirective(value: Int)` with the six constants |
| `CompletionOptions` | Completion switches | same fields; `default_directive: Optional[ShellCompDirective]` |
| `Completion = string` (`"value\tdesc"`) | Candidate | `String` with the same tab convention |
| `context.Context` | Cancellation/values | `Context` struct: `CancelToken` + `Dict[String, String]` (§3.8) |
| `io.Writer` / `io.Reader` | Out, Err, In | closed `Sink` / `Source` variants (stdout/stderr/stdin, in-memory buffer, fd) (§3.8) |
| `error`, `flag.ErrHelp` sentinel, `errors.Is` | Errors | `CobraError(kind: ErrorKind, message: String)`; `kind == HELP_REQUESTED` replaces `errors.Is(err, flag.ErrHelp)` (§3.8) |
| `text/template` + `FuncMap` | Custom help/usage/version | Default renderers in code; optional mini template engine over a closed value type (§3.6) |
| Package globals (`EnablePrefixMatching`, `EnableCommandSorting`, `EnableCaseInsensitive`, `EnableTraverseRunHooks`, `initializers`, `finalizers`, `templateFuncs`, `flagCompletionFunctions`, `pflag.CommandLine`) | Process-wide config | Fields of `TreeConfig` on the tree (§3.9) |
| `panic(...)` at definition or execute time | Programmer errors | `raises` with the same message text |
| `os.Exit(1)` in `CheckErr` | Fatal helper | `check_err` prints and calls `exit(1)`; library code paths raise instead (§4.10) |

---

## 3. Mojo API sketch

### 3.1 Design constraints and decisions

> **Updated by spike W0.2** (decision doc:
> `docs/decisions/w0-2-commands-callbacks-threads.md` in this repo).

- **No function pointers in structs (W0.2 settled).** Mojo 1.2 has no
  `fn` (everything is `def`); callable trait types (`def(A) -> R`) are
  generic *constraints*, not storable first-class types, and concrete
  function types do not implicitly convert to them. Capturing lambdas
  capture **by reference only**, so they cannot soundly escape their
  defining scope (and cannot cross threads). Every callback slot in this
  spec is therefore a **generic parameter** on the owning struct
  (`Command`/`CommandTree`/`Invocation`), binding a concrete callback at
  instantiation — or pure data. Per-application state still reaches
  callbacks through the state struct `S` carried by `Invocation[S]`, not
  through captures. Go's `StringVar(&x, ...)` bindings remain typed
  lookups (`inv.flags().get_string("name")`) or an explicit "bind" step
  (see D15's shared `Binding[T]`). Note for implementers: cross-module
  trait dispatch through a generic function also crashes today, so
  callbacks passed *as values* into generic library code must be plain
  calls, not trait dispatch.
- **No `any`.** All heterogeneous values are closed `Variant`s: writers, completion sources,
  template values, errors. Annotations are `Dict[String, String]` (command) and
  `Dict[String, List[String]]` (flag, pflag spec).
- **No `text/template`.** Default help, usage and version output are plain Mojo functions that
  are byte-identical to cobra's `defaultHelpFunc`, `defaultUsageFunc`, `defaultVersionFunc`
  (upstream already ships these as code since v1.9.0, so the template engine is not needed for
  defaults: [command.go#L1973-L2072](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1973-L2072)). Custom output is supported by
  replacing the function (`set_help_fn`, `set_usage_fn`, which is what fang does). Custom
  *template strings* are a separate module (§3.6); in v0 per README D9.
- **Arena tree.** Go's pointer graph (child → parent, flags shared between sets, the help command
  pointer, flag → completion function map keyed by pointer) maps onto ids into arenas owned by one
  `CommandTree`. This replaces 06-cli §3.2's "owned top-down `List[Command]`", which cannot express
  shared persistent flags (*inferred* consequence: a persistent flag's value and `changed` state
  must be visible from every descendant's merged set, [command.go#L1896-L1923](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1896-L1923)).
- **Globals become tree config.** Cobra's package variables are per-process; the port puts them on
  the tree so tests do not interfere (§3.9). Default values match upstream.

### 3.2 Tree and command

```mojo
@register_passable("trivial")
struct CommandId(EqualityComparable):
    var index: Int          # into CommandTree.nodes; -1 = none

trait AppState(Movable):    # user state type; `NoState` is the default
    ...

struct NoState(AppState): ...

struct Command[S: AppState](Movable):
    """Builder value. Field names follow cobra's exported fields in snake_case."""
    var use: String
    var aliases: List[String]
    var suggest_for: List[String]
    var short: String
    var group_id: String
    var long: String
    var example: String
    var valid_args: List[String]                 # "value" or "value\tdescription"
    var valid_args_function: Optional[CompletionSource[S]]
    var args: Optional[ArgsRule[S]]              # None == legacy behaviour (COB-131)
    var arg_aliases: List[String]
    var bash_completion_function: String         # legacy bash v1 only
    var deprecated: String
    var annotations: Dict[String, String]
    var version: String
    var hooks: Hooks[S]
    var fparse_err_whitelist: ParseErrorsAllowlist   # pflag spec type
    var completion_options: CompletionOptions
    var traverse_children: Bool
    var hidden: Bool
    var silence_errors: Bool
    var silence_usage: Bool
    var disable_flag_parsing: Bool
    var disable_auto_gen_tag: Bool
    var disable_flags_in_use_line: Bool
    var disable_suggestions: Bool
    var suggestions_minimum_distance: Int        # <= 0 means "use 2" (COB-222)

    fn __init__(out self, use: String): ...      # all other fields zero/empty

struct Node[S: AppState](Movable):
    """Arena entry: the builder fields plus cobra's private state."""
    var cmd: Command[S]
    var parent: CommandId
    var children: List[CommandId]
    var children_sorted: Bool
    var groups: List[Group]
    var flags: FlagSetId            # full set: local + own persistent + inherited (after merge)
    var pflags: FlagSetId           # persistent flags declared here
    var parents_pflags: FlagSetId   # cache of ancestors' persistent flags
    var lflags: FlagSetId           # cache for local_flags()
    var iflags: FlagSetId           # cache for inherited_flags()
    var flag_error_buf: String      # pflag output (deprecation warnings)
    var help_fn: Optional[HelpFn[S]]
    var usage_fn: Optional[UsageFn[S]]
    var help_template: Optional[String]
    var usage_template: Optional[String]
    var version_template: Optional[String]
    var flag_error_fn: Optional[FlagErrorFn[S]]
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
    var preset_args: Optional[List[String]]     # SetArgs

struct CommandTree[S: AppState](Movable):
    var nodes: List[Node[S]]
    var flag_store: FlagStore        # pflag spec: arena of Flag records
    var config: TreeConfig[S]
    var state: S

    fn __init__(out self, owned root: Command[S], owned state: S): ...
    fn root(self) -> CommandId: ...
    fn add_command(mut self, parent: CommandId, owned child: Command[S]) raises -> CommandId: ...
    fn remove_command(mut self, parent: CommandId, child: CommandId): ...
    fn reset_commands(mut self, id: CommandId): ...
    fn add_group(mut self, id: CommandId, *groups: Group): ...
    fn commands(mut self, id: CommandId) -> List[CommandId]: ...   # sorts lazily (COB-024)
    fn groups(self, id: CommandId) -> List[Group]: ...
    fn parent(self, id: CommandId) -> CommandId: ...
    fn root_of(self, id: CommandId) -> CommandId: ...
    fn name(self, id: CommandId) -> String: ...
    fn display_name(self, id: CommandId) -> String: ...
    fn command_path(self, id: CommandId) -> String: ...
    fn use_line(mut self, id: CommandId) -> String: ...
    fn name_and_aliases(self, id: CommandId) -> String: ...
    fn has_alias(self, id: CommandId, s: String) -> Bool: ...
    fn called_as(self, id: CommandId) -> String: ...
    fn runnable(self, id: CommandId) -> Bool: ...
    fn is_available_command(self, id: CommandId) -> Bool: ...
    fn is_additional_help_topic_command(self, id: CommandId) -> Bool: ...
    fn has_available_sub_commands(self, id: CommandId) -> Bool: ...
    # ... every predicate and accessor in §4.2 / §4.6

    # Flags (§3.5)
    fn flags(mut self, id: CommandId) -> FlagSetRef: ...
    fn persistent_flags(mut self, id: CommandId) -> FlagSetRef: ...
    fn local_flags(mut self, id: CommandId) -> FlagSetRef: ...
    fn inherited_flags(mut self, id: CommandId) -> FlagSetRef: ...
    fn local_non_persistent_flags(mut self, id: CommandId) -> FlagSetRef: ...
    fn flag(mut self, id: CommandId, name: String) -> Optional[FlagId]: ...
    fn mark_flag_required(mut self, id: CommandId, name: String) raises: ...
    fn mark_flags_required_together(mut self, id: CommandId, *names: String) raises: ...
    fn mark_flags_one_required(mut self, id: CommandId, *names: String) raises: ...
    fn mark_flags_mutually_exclusive(mut self, id: CommandId, *names: String) raises: ...
    fn register_flag_completion_fn(mut self, id: CommandId, name: String,
                                   src: CompletionSource[S]) raises: ...

    # Execution (§3.3)
    fn set_args(mut self, id: CommandId, args: List[String]): ...
    fn execute(mut self) -> Optional[CobraError]: ...
    fn execute_c(mut self) -> ExecResult: ...
    fn execute_context(mut self, ctx: Context) -> Optional[CobraError]: ...
    fn execute_context_c(mut self, ctx: Context) -> ExecResult: ...
    fn find(mut self, id: CommandId, args: List[String]) -> FindResult: ...
    fn traverse(mut self, id: CommandId, args: List[String]) -> FindResult: ...

struct FindResult:
    var command: CommandId        # -1 when Traverse failed to parse parent flags
    var args: List[String]
    var error: Optional[CobraError]

struct ExecResult:
    var command: CommandId
    var error: Optional[CobraError]
```

Returning `Optional[CobraError]` instead of raising keeps the "returned command plus error" shape
of `ExecuteC` and avoids depending on typed `raises` *(design choice)*. Programmer errors that
panic in Go (`AddCommand` of itself, unknown group id, flag redefinition, marking an unknown flag
in a group) `raise` with Go's panic message.

### 3.3 Execution entry points

```mojo
struct Invocation[S: AppState]:
    """What every hook, run function and custom validator receives."""
    var tree: Pointer[CommandTree[S]]      # mutable borrow for the call's duration (inferred API)
    var command: CommandId                 # the executing command (`cmd` in Go)
    var args: List[String]                 # args after flag parsing (or raw with DisableFlagParsing)
    fn state(mut self) -> ref [self] S: ...
    fn context(self) -> Context: ...
    fn set_context(mut self, ctx: Context): ...
    fn flags(mut self) -> FlagSetRef: ...
    fn out(mut self) -> SinkRef: ...           # OutOrStdout
    fn err(mut self) -> SinkRef: ...           # ErrOrStderr
    fn input(mut self) -> SourceRef: ...       # InOrStdin
    fn print(mut self, s: String): ...         # Print* family, §4.10
    fn print_err(mut self, s: String): ...
```

`Execute`, `ExecuteC`, `ExecuteContext`, `ExecuteContextC` are methods on the tree; calling them
with a non-root id runs from the root (COB-041).

### 3.4 Hooks, validators, function slots

```mojo
alias RunFn[S: AppState] = fn(mut inv: Invocation[S]) raises -> None
alias ArgsFn[S: AppState] = fn(inv: Invocation[S]) raises -> None   # custom PositionalArgs
alias HelpFn[S: AppState] = fn(mut inv: Invocation[S]) raises -> None
alias UsageFn[S: AppState] = fn(mut inv: Invocation[S]) raises -> None
alias FlagErrorFn[S: AppState] = fn(inv: Invocation[S], err: CobraError) -> CobraError
alias InitFn[S: AppState] = fn(mut state: S) -> None                # OnInitialize / OnFinalize
alias CompletionFn[S: AppState] = fn(mut req: CompletionRequest[S]) -> CompletionResult

struct Hooks[S: AppState](Copyable, Movable):
    # Go has a plain and an E variant of each; one raising slot each is enough because a
    # non-raising fn converts to a raising one. `persistent_pre_run` etc. keep Go's names.
    var persistent_pre_run: Optional[RunFn[S]]
    var pre_run: Optional[RunFn[S]]
    var run: Optional[RunFn[S]]
    var post_run: Optional[RunFn[S]]
    var persistent_post_run: Optional[RunFn[S]]

struct ArgsRule[S: AppState](Copyable, Movable):
    alias NO_ARGS = 0; alias ARBITRARY = 1; alias ONLY_VALID = 2; alias MINIMUM_N = 3
    alias MAXIMUM_N = 4; alias EXACT = 5; alias RANGE = 6; alias MATCH_ALL = 7
    alias NO_DUPLICATES = 8; alias CUSTOM = 9
    var kind: Int
    var a: Int
    var b: Int
    var all: List[ArgsRule[S]]          # MATCH_ALL members, in order
    var custom: Optional[ArgsFn[S]]
    @staticmethod
    fn no_args() -> Self: ...
    @staticmethod
    fn exact(n: Int) -> Self: ...
    # minimum_n, maximum_n, range, only_valid, no_duplicates, arbitrary, match_all(*rules), custom(f)
```

Merging Go's `Run`/`RunE` pairs into one slot is safe: Go runs `RunE` if set, else `Run`, and the
same "E wins" rule applies to every pair ([command.go#L985-L1041](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L985-L1041)).
`Runnable()` means "`run` slot set".

### 3.5 Flags (interface to 10-pflag.md)

Cobra needs these pflag capabilities, specified in 10-pflag.md: `FlagSet` with `lookup`,
`shorthand_lookup`, `visit_all` (sorted unless `sort_flags=False`), `add_flag`, `add_flag_set`
(skip names already present), `set_annotation`, `has_flags`, `has_available_flags`,
`flag_usages`, `print_defaults`, `parse`, `args`, `n_arg`, `args_len_at_dash`, `get_bool`,
`set_normalize_func`, `parse_errors_allowlist`, `ErrHelp`, per-flag `name`, `shorthand`,
`usage`, `def_value`, `no_opt_def_val`, `changed`, `hidden`, `deprecated`,
`shorthand_deprecated`, `annotations`, `value.type()`.

Cobra-specific requirement on that design: **the same flag record can belong to several sets**
(own persistent set, own full set, every descendant's full and inherited sets) and a parse
through any of them updates the one record (Go shares `*pflag.Flag`). Proposed shape: a
`FlagStore` arena owned by `CommandTree`, with `FlagSet` = ordered `List[FlagId]` plus name and
shorthand indexes. Open question 1 asks 10-pflag.md to confirm.

### 3.6 Help, usage and version without `text/template`

Three tiers:

1. **Default renderers (MUST).** `default_help(tree, id, w)`, `default_usage(tree, id, w)`,
   `default_version(tree, id, w)` reproduce cobra's code paths byte for byte (§4.9).
2. **Function replacement (MUST).** `set_help_fn`, `set_usage_fn`, `set_flag_error_fn`
   store `fn` pointers looked up from the command toward the root (COB-171). Fang uses this.
3. **Template strings (in v0 per README D9).** `set_help_template`, `set_usage_template`,
   `set_version_template` store the string. Until the engine exists, executing a stored template
   raises `CobraError(kind=TEMPLATE_UNSUPPORTED)` and the getters `help_template()` etc. still
   return the stored or default text (COB-186). The engine, when built, is a small interpreter
   (`cobra.tmpl`), not a general Go template port:

   - Grammar: text; `{{pipeline}}`; `{{if p}}..{{else if p}}..{{else}}..{{end}}`;
     `{{range p}}..{{end}}` and `{{range $v := p}}`; `{{with p}}..{{end}}`; `{{$v := p}}`;
     `{{- ` / ` -}}` trimming; comments `{{/* */}}`; string, int and bool literals;
     parenthesised sub-expressions; `|` pipelines; field chains `.A.B`, `$v.A`.
   - Values: `alias TValue = Variant[NoneV, Bool, Int, String, List[String], CommandRef,
     List[CommandRef], GroupRef, List[GroupRef], FlagSetRef]`. Truthiness follows Go templates:
     false, 0, "", empty list and none are false.
   - Fields: a closed table of `Command` fields and zero-argument methods (every name used by the
     three default templates: `Runnable UseLine HasAvailableSubCommands CommandPath Aliases
     NameAndAliases HasExample Example Commands Groups IsAvailableCommand Name NamePadding Short
     GroupID AllChildCommandsHaveGroup HasAvailableLocalFlags LocalFlags HasAvailableInheritedFlags
     InheritedFlags HasHelpSubCommands IsAdditionalHelpTopicCommand CommandPath CommandPathPadding
     Long HasSubCommands UsageString DisplayName Version`, plus `Group.ID`, `Group.Title`,
     `FlagSet.FlagUsages`, and the remaining exported zero-argument getters of §4.2).
     Unknown names are a parse error raised by `set_*_template`.
   - Functions: Go builtins `and or not len printf index print println` (printf supports `%s %d %v %q`
     and widths), and cobra's FuncMap with cobra's semantics: `trim`, `trimRightSpace`,
     `trimTrailingWhitespaces`, `appendIfNotPresent`, `rpad`, `gt` (cobra `Gt`), `eq` (cobra `Eq`)
     ([cobra.go#L32-L40](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra.go#L32-L40)). User functions (`AddTemplateFunc`) are `fn` pointers
     of one fixed signature `fn(args: List[TValue]) raises -> TValue`.
   - Conformance test: rendering the verbatim default template strings with the engine MUST equal
     the code renderers' output for every §5 fixture.

### 3.7 Completion

```mojo
@register_passable("trivial")
struct ShellCompDirective:
    var value: Int
    alias ERROR = 1; alias NO_SPACE = 2; alias NO_FILE_COMP = 4
    alias FILTER_FILE_EXT = 8; alias FILTER_DIRS = 16; alias KEEP_ORDER = 32
    alias DEFAULT = 0
    fn description(self) -> String: ...   # "ShellCompDirectiveNoFileComp, ..." (COB-292)

struct CompletionResult(Movable):
    var completions: List[String]          # "value", "value\tdesc", or active help lines
    var directive: ShellCompDirective

struct CompletionRequest[S: AppState]:
    var inv: Invocation[S]                 # command = final command, args = parsed args
    var to_complete: String

struct CompletionSource[S: AppState](Copyable, Movable):
    """Replaces CompletionFunc closures: FixedCompletions/NoFileCompletions are data."""
    alias NO_FILE = 0; alias FIXED = 1; alias FUNC = 2
    var kind: Int
    var fixed: List[String]
    var fixed_directive: ShellCompDirective
    var func: Optional[CompletionFn[S]]

struct CompletionOptions(Copyable, Movable):
    var disable_default_cmd: Bool
    var disable_no_desc_flag: Bool
    var disable_descriptions: Bool
    var hidden_default_cmd: Bool
    var default_shell_comp_directive: Optional[ShellCompDirective]

fn completion_with_desc(choice: String, description: String) -> String: ...
fn append_active_help(owned comps: List[String], msg: String) -> List[String]: ...
fn get_active_help_config[S: AppState](tree: CommandTree[S], id: CommandId) -> String: ...

fn gen_bash_completion_v2[S: AppState](tree: CommandTree[S], mut w: Sink, include_desc: Bool) raises: ...
fn gen_bash_completion[S: AppState](mut tree: CommandTree[S], mut w: Sink) raises: ...   # legacy v1
fn gen_zsh_completion[S: AppState](tree: CommandTree[S], mut w: Sink, include_desc: Bool) raises: ...
fn gen_fish_completion[S: AppState](tree: CommandTree[S], mut w: Sink, include_desc: Bool) raises: ...
fn gen_powershell_completion[S: AppState](tree: CommandTree[S], mut w: Sink, include_desc: Bool) raises: ...
```

Flag completion functions are stored on the flag record (`FlagStore` side table keyed by
`FlagId`) instead of a global mutex-protected map keyed by pointer
([completions.go#L37-L41](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L37-L41)).

### 3.8 Writers, context, errors

```mojo
struct Sink(Movable):
    """Closed set of writers (no io.Writer interface)."""
    alias STDOUT = 0; alias STDERR = 1; alias BUFFER = 2; alias FD = 3
    var kind: Int
    var buffer: ArcPointer[String]   # shared so tests can read after execute (inferred API)
    var fd: Int
    fn write(mut self, s: String) raises: ...
    fn is_terminal(self) -> Bool: ...   # fang needs this (06-cli)

struct Source(Movable):
    alias STDIN = 0; alias BUFFER = 1; alias FD = 2
    var kind: Int
    var data: ArcPointer[String]
    var pos: Int
    var fd: Int

struct CancelToken(Copyable):
    var flag: ArcPointer[Atomic[DType.int32]]   # set by a signal handler (06-cli)
    fn cancelled(self) -> Bool: ...

struct Context(Copyable, Movable):
    var cancel: CancelToken
    var deadline_ns: Optional[Int]
    var values: Dict[String, String]     # string-keyed values replace ctx.Value(key) (no `any`)
    fn with_value(self, key: String, value: String) -> Self: ...
    fn value(self, key: String) -> Optional[String]: ...
    @staticmethod
    fn background() -> Self: ...

struct ErrorKind:
    alias USER = 0               # returned by a hook or run fn
    alias HELP_REQUESTED = 1     # flag.ErrHelp
    alias FLAG_PARSE = 2         # any pflag parse error (kind set by pflag spec)
    alias UNKNOWN_COMMAND = 3    # legacyArgs / NoArgs
    alias INVALID_ARGUMENT = 4   # OnlyValidArgs
    alias ARG_COUNT = 5          # Minimum/Maximum/Exact/Range
    alias DUPLICATE_ARGUMENT = 6
    alias REQUIRED_FLAGS = 7
    alias FLAG_GROUP = 8
    alias TEMPLATE_UNSUPPORTED = 9
    alias NIL_COMMAND = 10

struct CobraError(Writable, Copyable, Movable):
    var kind: Int
    var message: String          # exactly Go's err.Error() text
    var wraps_help: Bool         # true if this error wraps ErrHelp (FlagErrorFunc wrapping)
```

A hook that raises a plain Mojo `Error` becomes `CobraError(USER, String(e))`; a raised message
equal to pflag's `ErrHelp` text (`pflag: help requested`) is treated as `HELP_REQUESTED` so
`RunE` returning `flag.ErrHelp` still prints help *(inferred from `errors.Is` at
[command.go#L1152](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1152))*.

### 3.9 Tree configuration (replaces package globals)

```mojo
struct TreeConfig[S: AppState](Movable):
    var enable_prefix_matching: Bool = False      # cobra.go#L55
    var enable_command_sorting: Bool = True       # cobra.go#L59
    var enable_case_insensitive: Bool = False     # cobra.go#L62
    var enable_traverse_run_hooks: Bool = False   # cobra.go#L66
    var initializers: List[InitFn[S]]             # OnInitialize
    var finalizers: List[InitFn[S]]               # OnFinalize
    var template_funcs: Dict[String, TemplateFn]  # in v0 (README D9)
    var global_flags: Optional[FlagSetId]         # stand-in for pflag.CommandLine (COB-117)
    var mousetrap_help_text: String               # deferred, Windows only
```

### 3.10 Replacement map for 06-cli.md

| 06-cli | Replaced by | Notes |
|---|---|---|
| §3.2 sketch (`charm.cli`) | §3.2-§3.9 here and 10-pflag.md §3 | Arena tree instead of owned `List[Command]` |
| CLI-028 | COB-109 | confirmed by `TestLongVersionFlagOnlyInHelpWhenShortPredefined` |
| CLI-062, CLI-065 | COB-260..COB-268 | |
| CLI-063 | COB-280..COB-300 | full algorithm |
| CLI-064 | COB-340..COB-351 | superseded by the owner's licensing decision: scripts adapted verbatim |
| CLI-146 | COB-028 | |
| CLI-195, CLI-197, CLI-198 | COB-131..COB-140, COB-220..COB-225 | exact strings |
| CLI-220 | COB-021, COB-030 | |
| CLI-221 | COB-060..COB-075 | Find vs Traverse |
| CLI-222..CLI-225, CLI-227, CLI-228, CLI-239, CLI-241 | 10-pflag.md | parsing, types, defaults |
| CLI-226 | COB-100..COB-106 | |
| CLI-229 | COB-083, COB-107, COB-108 | |
| CLI-230 | COB-245..COB-252 | |
| CLI-231 | COB-260, COB-261 | precise rule: created only if a "real" subcommand exists or it is being invoked |
| CLI-232 | COB-130..COB-140 | adds `NoDuplicateArgs` |
| CLI-233 | COB-085, COB-131 | correction: only a *root* with `args=None` reports `unknown command` for stray args; a non-runnable non-root command prints help |
| CLI-234 | COB-150 | |
| CLI-235 | COB-028, COB-288 | |
| CLI-236 | COB-024 | |
| CLI-237 | COB-033 | |
| CLI-238 | COB-088..COB-095 | |
| CLI-240 | 10-pflag.md (redefinition panics) and COB-108 | |

---

## 4. Requirements

Citation base: `https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/`. Tests are cited by name and line.

### 4.1 Command fields

- COB-001 MUST: `Command` exposes every exported cobra field with the same default (zero) values: `use, aliases, suggest_for, short, group_id, long, example, valid_args, valid_args_function, args, arg_aliases, bash_completion_function, deprecated, annotations, version`, the run hooks, `fparse_err_whitelist, completion_options, traverse_children, hidden, silence_errors, silence_usage, disable_flag_parsing, disable_auto_gen_tag, disable_flags_in_use_line, disable_suggestions, suggestions_minimum_distance`. [command.go#L54-L260](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L54-L260)
- COB-002 MUST: Fields may be changed after the command is added; derived values (`name`, `use_line`, `command_path`) are computed on each call, not cached (`TestUpdateName`). [command_test.go#L2425](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2425)
- COB-003 MUST: `valid_args` entries may carry a description after a tab (`"value\tdesc"`); validators and bash v1 strip it, completion output keeps it. [command.go#L85-L86](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L85-L86), [args.go#L53-L58](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L53-L58)
- COB-004 MUST: Annotation key `cobra_annotation_command_display_name` overrides the display name; key `cobra_annotation_flag_set_by_cobra` with value `["true"]` marks cobra-created help/version flags. The constant strings are exactly these. [command.go#L33-L39](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L33-L39)
- COB-005 MUST: `FParseErrWhitelist` is pflag's `ParseErrorsAllowlist` (fields `UnknownFlags` and `UnknownFlagsHandling`) and is copied onto the command's full flag set immediately before each parse. [command.go#L42](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L42), [command.go#L1880](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1880)
- COB-006 MUST: Tests `TestFParseErrWhitelist*` pass: an allowlisted unknown flag on the executing command is ignored; allowlisting on a parent or sibling does not affect a child. [command_test.go#L2498-L2601](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2498-L2601)

### 4.2 Tree structure, naming, predicates

- COB-020 MUST: `add_command(parent, child)` raises `Command can't be a child of itself` when child is parent; otherwise sets the child's parent, appends it (no deduplication of names), marks the parent's children unsorted, and propagates the parent's global normalization function to the child. [command.go#L1342-L1368](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1342-L1368)
- COB-021 MUST: `name` = `use` up to the first ASCII space (only `' '`); empty `use` or a leading space gives `""`. [command.go#L1541-L1548](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1541-L1548)
- COB-022 MUST: `add_command` updates the parent's maxima of `len(use)`, `len(command_path)` and `len(name)` measured in bytes; `remove_command` recomputes them from scratch over the remaining children. [command.go#L1348-L1360](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1348-L1360), [command.go#L1414-L1431](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1414-L1431)
- COB-023 MUST: `remove_command(parent, *children)` removes by identity, clears each removed child's parent, keeps the order of the rest (`TestRemoveCommand`, `TestReplaceCommandWithRemove`). [command.go#L1401-L1432](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1401-L1432), [command_test.go#L1585-L1626](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1585-L1626)
- COB-024 MUST: `commands(id)` sorts children by `name` (byte order) the first time it is called after a change when `enable_command_sorting` is true, and remembers that they are sorted; with sorting disabled insertion order is kept (`TestCommandsAreSorted`, `TestEnableCommandSortingIsDisabled`). Equal names: order is unspecified upstream (`sort.Sort` is not stable); the port MUST use a stable sort (Deviation, harmless). [command.go#L1332-L1339](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1332-L1339), [command_test.go#L1913-L1954](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1913-L1954)
- COB-025 MUST: `reset_commands` clears parent, children, help command and the parents' persistent-flag cache. [command.go#L1317-L1322](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1317-L1322)
- COB-026 MUST: `add_group(*groups)` appends without deduplication; `groups()` returns them in insertion order; `contains_group(id)` is a linear search. [command.go#L1371-L1398](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1371-L1398)
- COB-027 MUST: `all_child_commands_have_group` is false iff some child that is available (COB-028) or is the help command has `group_id == ""`. [command.go#L1376-L1383](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1376-L1383)
- COB-028 MUST: `is_available_command` is false if `deprecated` is non-empty, if `hidden`, or if the command is its parent's help command; otherwise true iff `runnable()` or `has_available_sub_commands()`. [command.go#L1607-L1621](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1607-L1621)
- COB-029 MUST: `is_additional_help_topic_command` is true iff the command is not runnable, not deprecated, not hidden, and every child is itself an additional help topic; `has_help_sub_commands` is true iff any child is one; `has_available_sub_commands` iff any child is available; `has_sub_commands` iff it has children. [command.go#L1628-L1674](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1628-L1674)
- COB-030 MUST: `has_alias(s)` compares each alias with `s` using the case rule of COB-072; `name_and_aliases` = name and aliases joined by `", "`. [command.go#L1551-L1558](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1551-L1558), [command.go#L1586-L1588](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1586-L1588)
- COB-031 MUST: `display_name` = the display-name annotation if present (even if empty), else `name`. [command.go#L1474-L1479](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1474-L1479)
- COB-032 MUST: `command_path` = parent's `command_path` + `" "` + `name` for children, and `display_name` for the root (children never use their display name). [command.go#L1465-L1470](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1465-L1470)
- COB-033 MUST: `use_line`: replace the first occurrence of `name` in `use` with `display_name`; prefix with the parent's `command_path` and a space when there is a parent; if `disable_flags_in_use_line`, return that; else append `" [flags]"` when the command has available flags (COB-104) and the line does not contain `"[flags]"`. [command.go#L1482-L1497](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1482-L1497)
- COB-034 MUST: Plugin naming (`TestPlugin`, `TestPluginWithSubCommands`): root `kubectl-plugin` with display name `kubectl plugin` renders `kubectl plugin [flags]`, `kubectl plugin [command]`, `help for kubectl plugin`, `version for kubectl plugin`, `kubectl plugin sub [flags]`, and the help command's long text `kubectl plugin help [path to command]`. [command_test.go#L372-L432](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L372-L432)
- COB-035 MUST: `runnable` iff a run function is set; `has_example` iff `example` is non-empty; `has_parent`, `parent`, `root` (walk to the top), `visit_parents(fn)` (nearest first; `TestVisitParents`). [command.go#L1591-L1603](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1591-L1603), [command.go#L884-L897](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L884-L897), [command_test.go#L1402](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1402)
- COB-036 MUST: Padding helpers: `name_padding` = max(11, parent's max name length), `usage_padding` = max(25, parent's max use length), `command_path_padding` = max(11, parent's max command-path length); a root returns the minimum. [command.go#L560-L588](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L560-L588)
- COB-037 MUST: **Deviation (README D6): fix this quirk; tests assert the fixed behaviour, not the upstream text below.** `rpad(s, n)` left-justifies `s` to `n` *code points* (Go `%-*s` counts runes) and never truncates (`TestRpad`). Combined with COB-022's byte maxima, non-ASCII names may misalign; the port MUST keep both units for byte-identical output. [cobra.go#L174-L177](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra.go#L174-L177), [cobra_test.go#L185](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra_test.go#L185)
- COB-038 MUST: `called_as()` returns the name or alias used to reach the command (including the alias matched by prefix) once the command has been executed, else `""` (`TestCalledAs`: real name, full alias, partial alias with prefix matching, ambiguous prefix fails). [command.go#L1562-L1583](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1562-L1583), [command_test.go#L2433-L2496](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2433-L2496)
- COB-039 SHOULD: `debug_flags()` prints the flag inventory as in cobra (`[L]`, `[LP]`, `[P]` markers). [command.go#L1501-L1538](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1501-L1538)

### 4.3 Execute entry points

- COB-040 MUST: `execute()` = `execute_c()` discarding the command. `execute_context(ctx)` / `execute_context_c(ctx)` set the root's context to `ctx` (overwriting one set by `set_context`, `TestSetContextPreRunOverwrite`) then run `execute_c`. [command.go#L1062-L1081](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1062-L1081), [command_test.go#L2654](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2654)
- COB-041 MUST: `execute_c` on a non-root command sets that command's context to background if it has none and then runs from the root. [command.go#L1085-L1092](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1085-L1092)
- COB-042 MUST: `execute_c` order on the root: (1) context = background if none; (2) Windows pre-exec hook (deferred); (3) `init_default_help_cmd`; (4) args = `set_args` value, else process argv without the program name; (5) `init_complete_cmd(args)`; (6) `init_default_completion_cmd(args)`; (7) `check_command_groups`; (8) `traverse` if root `traverse_children` else `find`. [command.go#L1084-L1124](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1084-L1124)
- COB-043 MUST: `set_args([])` (empty, not unset) means "no arguments"; only an unset value falls back to argv. The Go `cobra.test` binary-name special case is dropped. [command.go#L1102-L1107](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1102-L1107)
- COB-044 MUST: If find/traverse fails: if a command was found, it becomes the reporting command; unless that command's `silence_errors`, print `"<ErrPrefix> <message>\n"` then `"Run '<command_path> --help' for usage.\n"` to its error writer; return (command, error). Usage is not printed on this path even without `silence_usage` (`TestRootExecuteUnknownCommand`, exact output `Error: unknown command "unknown" for "root"\nRun 'root --help' for usage.\n`). [command.go#L1125-L1135](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1125-L1135), [command_test.go#L146-L157](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L146-L157)
- COB-045 MUST: On success: mark the target `called`, default `called_as` to its name, copy the root's context into the target if the target has none, then run `execute(target, flags_and_args)` (§4.5). [command.go#L1137-L1148](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1137-L1148)
- COB-046 MUST: If `execute` returns a help-requested error (directly or wrapped by a flag error function), call the target's help function with the *original* full argument list and return (target, no error), regardless of `silence_errors`. [command.go#L1150-L1155](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1150-L1155)
- COB-047 MUST: Any other error: unless the target's or the root's `silence_errors`, print `"<target ErrPrefix> <message>\n"` to the root's error writer; unless the target's or the root's `silence_usage`, print the target's `usage_string()` followed by `"\n"` to the root's `out_or_stderr` writer; return (target, error). [command.go#L1157-L1169](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1157-L1169)
- COB-048 MUST: `TestRootUnknownCommandSilenced`: with both silences on the root, an unknown command prints nothing. [command_test.go#L262](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L262)
- COB-049 MUST: Executing the same tree repeatedly is supported (fang's tests run one tree three to four times): the help command is removed and re-added each time, the completion command is not duplicated, `__complete` is added only when invoked, flag values and `changed` state persist between executions (tests reset them explicitly, `TestPersistentRequiredFlagsWithDisableFlagParsing`), and a child's context set by an earlier run is kept *(inferred from [command.go#L1144-L1146](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1144-L1146))*. [command_test.go#L896-L925](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L896-L925)
- COB-050 MUST: `check_command_groups` raises `group id '<id>' is not defined for subcommand '<command_path>'` for any descendant whose `group_id` is set but absent from its parent's groups, including the help and completion commands (`TestWrongGroup*`). [command.go#L1205-L1214](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1205-L1214), [command_test.go#L2051-L2127](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2051-L2127)
- COB-051 MUST: Calling execute on a missing command returns `called Execute() on a nil Command` (kind `NIL_COMMAND`) when an invalid id is passed. [command.go#L906-L908](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L906-L908)

### 4.4 Finding the target command

- COB-060 MUST: `strip_flags(args, cmd)` (after merging persistent flags) returns the non-flag words: stop at `--`; for `--name` without `=` whose flag is not a no-option-default flag (unknown flags count as needing a value), skip the next word; for a two-character `-x` without `=` whose shorthand flag is not no-option-default, skip the next word; stop if such a flag is the last or second-to-last word (`len(args) <= 1` after removing it); otherwise keep words that are non-empty and do not start with `-`. Pinned by the 13 cases of `TestStripFlags`. [command.go#L674-L710](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L674-L710), [command_test.go#L643-L714](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L643-L714)
- COB-061 MUST: `args_minus_first_x(args, x)` removes only the first occurrence of `x` that is not a flag value under the same rules as COB-060 (a two-word flag skips its value), stopping at `--`; if not found returns `args` unchanged. [command.go#L715-L748](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L715-L748)
- COB-062 MUST: `find(args)`: from the root, repeatedly take the first word of `strip_flags`; if a child matches (COB-064), descend with `args_minus_first_x(args, word)`; otherwise stop. Return the reached command and its remaining args (flags included). Pinned by the 13 cases of `TestFind`. [command.go#L757-L779](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L757-L779), [command_test.go#L2793-L2880](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2793-L2880)
- COB-063 MUST: After `find`, if the reached command's `args` rule is unset, apply the legacy validator (COB-131) to `strip_flags(remaining)`; its error is `find`'s error. [command.go#L775-L778](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L775-L778)
- COB-064 MUST: `find_next(word)` scans children in current order: an exact name match or alias match returns that child and sets its `called_as` to `word`; with `enable_prefix_matching`, children whose name or any alias starts with `word` are collected (setting `called_as` to the matching name/alias as a side effect); exactly one collected child is returned; zero or several give "no match". [command.go#L798-L817](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L798-L817), [command.go#L1571-L1583](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1571-L1583)
- COB-065 MUST: Flags before the subcommand name are parsed against the final command (`TestFlagBeforeCommand`: `-i7 child`, `--intf=8 child`), and a child's local flag works after its name (`TestChildFlag`). [command_test.go#L562-L641](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L562-L641)
- COB-066 MUST: A parent's *local* (non-persistent) flag is unknown to a child; parsing stops with pflag's `unknown shorthand flag` error after earlier flags were applied (`TestChildFlagWithParentLocalFlag`: `-i7` is set, `-sabc` fails). [command_test.go#L583-L602](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L583-L602)
- COB-067 MUST: Same-name children are resolved by position (`TestChildSameName`, `TestGrandChildSameName`). [command_test.go#L437-L489](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L437-L489)
- COB-068 MUST: Empty-string arguments are ignored for command lookup and passed through to flag parsing (`TestEmptyInputs`, `TestUsageIsNotPrintedTwice`). [command_test.go#L770](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L770), [command_test.go#L1391](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1391)
- COB-069 MUST: `traverse(args)` walks words: `--name` without `=` adds the word to the pending flag list and marks "next word is a value" unless the flag (looked up on the current command's full set, by the text after `--`) is no-option-default; a two-character `-x` without `=` whose shorthand is not no-option-default marks the next word as a value; a pending value word is added to the flag list; other flag-like words (`isFlagArg`: `--x...` of length >= 3 or `-x...` of length >= 2 not starting `--`) are added; the first other word is looked up with `find_next`; no match returns (current command, all args from the start of this level); a match parses the pending flags on the *current* command (error returns (none, args, error)) and recurses into the child with the words after it. [command.go#L821-L860](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L821-L860), [command.go#L750-L753](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L750-L753)
- COB-070 MUST: Traverse tests pass: parent flags before the child are parsed by the parent (`TestTraverseWithParentFlags`), unknown parent flag returns no command and `unknown flag: --str` (`TestTraverseWithBadParentFlags`), the child's own args are not parsed during traverse (`TestTraverseWithBadChildFlag`), nested traversal (`TestTraverseWithTwoSubcommands`). [command_test.go#L2322-L2423](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2322-L2423)
- COB-071 MUST: `traverse` is public and has the side effect of parsing ancestors' flags; fang calls it while rendering help to recognise subcommand words in examples ([help.go#L501-L504](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L501-L504)), so those side effects MUST be the same as upstream. [command.go#L821](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L821)
- COB-072 MUST: Name and alias comparison is exact unless `enable_case_insensitive`, then Unicode case-folding equality (`strings.EqualFold`); prefix matching is always case-sensitive. Pinned by the 15 cases of `TestCaseInsensitive` and `TestCaseSensitivityBackwardCompatibility`. [command.go#L1928-L1934](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1928-L1934), [command_test.go#L1478-L1583](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1478-L1583)
- COB-073 MUST: Prefix matching tests pass (`TestEnablePrefixMatching`: `a` → `aCmd`; `TestAliasPrefixMatching`: `sa` → alias `say`). [command_test.go#L305-L370](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L305-L370)
- COB-074 MUST: Aliases work at any depth (`TestCommandAlias`: `tell times one two`). [command_test.go#L274](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L274)
- COB-075 MUST: **Deviation (README D6): fix this quirk; tests assert the fixed behaviour, not the upstream text below.** Known quirk kept: an option the command does not know yet (for example `--version` before the version flag exists) is treated by `strip_flags` as taking a value, so `root --version sub` resolves to the root and prints the root version (`TestVersionFlagExecutedOnSubcommand`); `TestUnknownFlagShouldReturnSameErrorRegardlessOfArgPosition` has 11 passing cases and one known failure that the port MUST reproduce as a failing (skipped) case. [command_test.go#L1300-L1322](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1300-L1322), [command_test.go#L2882-L2923](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2882-L2923)

### 4.5 The run chain (`execute`)

- COB-080 MUST: If `deprecated` is non-empty, first print `Command "<name>" is deprecated, <deprecated>\n` via `printf` (out writer, default stderr) (`TestDeprecatedCommand`). The command still runs. [command.go#L910-L912](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L910-L912), [command_test.go#L1628](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1628)
- COB-081 MUST: Then `init_default_help_flag` and `init_default_version_flag` (COB-107..COB-110), so user-defined `help`/`version` flags declared earlier win. [command.go#L914-L917](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L914-L917)
- COB-082 MUST: Then `parse_flags(args)`; on error return `flag_error_fn(cmd, err)` (default: the error unchanged; looked up toward the root) (`TestFlagErrorFunc`: `This is expected: unknown flag: --unknown-flag`). [command.go#L919-L922](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L919-L922), [command.go#L547-L558](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L547-L558), [command_test.go#L2218](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2218)
- COB-083 MUST: Then read the bool `help` flag; if reading fails (the user declared a non-bool `help` flag), print `"help" flag declared as non-bool. Please correct your code\n` and return that error; if true, return help-requested. [command.go#L926-L936](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L926-L936)
- COB-084 MUST: Then, only when `version` is non-empty, read the bool `version` flag (non-bool → print `"version" flag declared as non-bool. Please correct your code\n` and return the error); if true, render the version (COB-190) to `out_or_stdout`, print any render error with `println`, and return it (nil on success). Positional args are ignored (`--version arg1` works). [command.go#L938-L953](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L938-L953), [command_test.go#L1168-L1265](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1168-L1265)
- COB-085 MUST: Then, if not runnable, return help-requested (prints help, exit success) even if positional args were given (`TestHelpExecutedOnNonRunnableChild`, `TestNoRootRunCommandExecuted*`). [command.go#L955-L957](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L955-L957), [command_test.go#L1116](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1116)
- COB-086 MUST: Then run every `initializers` entry in order, and arrange for every `finalizers` entry to run when `execute` returns by any path after this point (including errors). Initializers do not run for help/version/non-runnable paths. [command.go#L959-L961](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L959-L961), [command.go#L1047-L1057](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1047-L1057)
- COB-087 MUST: The args passed to validators and hooks are the parser's remaining positionals, or the raw input args when `disable_flag_parsing` (`TestDisableFlagParsing`: `cmd -v -race -file foo.go` is passed through unchanged). [command.go#L963-L966](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L963-L966), [command_test.go#L716](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L716)
- COB-088 MUST: Then validate positionals (COB-130); error returns immediately (no hooks run). [command.go#L968-L970](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L968-L970)
- COB-089 MUST: Persistent pre-run, default mode: walk from the command up to the root and run only the first `persistent_pre_run` found (`TestPersistentHooks` second half: only `child PersistentPreRun`). [command.go#L972-L998](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L972-L998), [command_test.go#L1697-L1718](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1697-L1718)
- COB-090 MUST: Persistent pre-run with `enable_traverse_run_hooks`: run every ancestor's hook from the root down to the command (`parent PersistentPreRun`, `child PersistentPreRun`). A hook error returns immediately. [command.go#L974-L998](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L974-L998), [command_test.go#L1697-L1718](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1697-L1718)
- COB-091 MUST: Then `pre_run` of the command only (never inherited). [command.go#L999-L1005](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L999-L1005)
- COB-092 MUST: Then required flags (COB-150), then flag groups (COB-152); both run *after* the pre-run hooks so hooks can set flags. [command.go#L1007-L1012](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1007-L1012)
- COB-093 MUST: Then `run`, then `post_run`; an error from either returns immediately (skipping later hooks). [command.go#L1014-L1027](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1014-L1027)
- COB-094 MUST: Persistent post-run walks from the command up to the root: default mode runs the first one found; traverse mode runs all (child first, then parent). [command.go#L1028-L1042](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1028-L1042)
- COB-095 MUST: Every hook receives the executing command and the same args (`TestHooks`: all five see `one two`). [command_test.go#L1645-L1695](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1645-L1695)
- COB-096 MUST: A context set by a hook through `set_context` is visible to later hooks and the run function (`TestSetContextPreRun`, `TestSetContextPersistentPreRun`). [command_test.go#L2628-L2707](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2628-L2707)

### 4.6 Flags: local, persistent, inherited

- COB-100 MUST: `flags(id)` lazily creates the full set named after `display_name` in continue-on-error mode with output to the command's flag error buffer; `persistent_flags(id)` likewise. [command.go#L1688-L1698](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1688-L1698), [command.go#L1775-L1784](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1775-L1784)
- COB-101 MUST: `merge_persistent_flags`: refresh the ancestors' persistent cache (nearest ancestor first; the first flag of a given name wins, pflag spec: AddFlagSet), then add own persistent flags and then the ancestors' cache into the full set, skipping names already present (so a local flag shadows an inherited one). [command.go#L1896-L1923](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1896-L1923)
- COB-102 MUST: `local_flags` = flags of the full set plus own persistent set that are not the identical record found in the ancestors' cache; sort order mirrors the full set's `sort_flags`; the global normalization function is applied (`TestSortedFlags`, `TestNormPassedOnLocal`). [command.go#L1716-L1740](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1716-L1740), [command_test.go#L2270](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2270)
- COB-103 MUST: `inherited_flags` = ancestors' persistent flags not shadowed by a local flag of the same name; `non_inherited_flags` = `local_flags`; `local_non_persistent_flags` = local flags minus own persistent ones (`TestChildFlagShadowsParentPersistentFlag`). [command.go#L1702-L1772](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1702-L1772), [command_test.go#L789](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L789)
- COB-104 MUST: `has_flags`, `has_persistent_flags`, `has_local_flags`, `has_inherited_flags`, and the `has_available_*` variants (excluding hidden and deprecated flags, pflag spec) are defined on the corresponding sets. [command.go#L1801-L1841](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1801-L1841)
- COB-105 MUST: `flag(name)` looks in the full set, then own persistent set, then the ancestors' persistent cache. [command.go#L1844-L1865](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1844-L1865)
- COB-106 MUST: `parse_flags(args)`: no-op when `disable_flag_parsing`; else merge, copy the allowlist (COB-005), parse; if the parse succeeded and pflag wrote new text (for example a deprecated-flag warning) to the flag error buffer during this call, print the whole buffer via `print` (out writer, default stderr) (`TestUseDeprecatedFlags`). [command.go#L1868-L1889](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1868-L1889), [command_test.go#L2310](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2310)
- COB-107 MUST: `init_default_help_flag`: after merging, if no flag named `help` exists, add bool `help`, shorthand `h`, default false, usage `help for <display_name>` (or `help for this command` when the display name is empty), annotated set-by-cobra; a user `help` flag (local or inherited persistent) is kept (`TestInitHelpFlagMergesFlags`). [command.go#L1219-L1232](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1219-L1232), [command_test.go#L927](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L927)
- COB-108 MUST: If shorthand `h` is already taken by another flag, adding the help flag raises pflag's shorthand-redefinition error (Go panics) *(inferred from pflag `AddFlag`)*.
- COB-109 MUST: `init_default_version_flag`: only when `version` is non-empty; after merging, if no `version` flag exists add bool `version` with shorthand `v` if `v` is free, else without shorthand; usage `version for <display_name>`, or `version for this command` when `name` (not display name) is empty; annotated set-by-cobra (`TestShorthandVersionFlagOnlyAddedIfShorthandNotDefined`, `...IfVersionNotDefined`, `TestLongVersionFlagOnlyInHelpWhenShortPredefined`). [command.go#L1238-L1258](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1238-L1258), [command_test.go#L1208-L1389](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1208-L1389)
- COB-110 MUST: The version flag exists only on commands with `version` set: `sub --version` and `sub -v` fail with `unknown flag: --version` / `unknown shorthand flag: 'v' in -v` when only the root has a version (`TestVersionFlagOnlyAddedToRoot`, `TestShortVersionFlagOnlyAddedToRoot`). [command_test.go#L1324-L1346](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1324-L1346)
- COB-111 MUST: Without `version`, `--version` fails with `unknown flag: --version` (fang golden `without_version.golden`). [command_test.go#L1348](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1348), [without_version.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/without_version.golden)
- COB-112 MUST: A user `help` flag without shorthand: `-h` still triggers help because pflag reports help-requested for an undefined `-h`/`--help`, and the flag error function's wrapping keeps that kind (`TestFlagErrorFuncHelp`; exact output `Usage:\n  c [flags]\n\nFlags:\n      --help   help for c\n`). [command_test.go#L2235-L2268](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2235-L2268)
- COB-113 MUST: `set_global_normalization_func(f)` sets it on the full and persistent sets, stores it, and applies it recursively to existing children; children added later inherit it (`TestGlobalNormFuncPropagation`, `TestNormPassedOnInherited`, `TestConsistentNormalizedName`). [command.go#L382-L390](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L382-L390), [command_test.go#L1789-L1867](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1789-L1867)
- COB-114 MUST: `reset_flags` replaces the error buffer, full and persistent sets, and clears the caches. [command.go#L1787-L1798](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1787-L1798)
- COB-115 MUST: `args_len_at_dash` returns the full set's value (`TestFlagLong`: 1 for `one -- two`). [command.go#L901-L903](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L901-L903), [command_test.go#L491](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L491)
- COB-116 MUST: Persistent flags work on the defining command itself and on descendants, before or after positionals (`TestPersistentFlagsOnSameCommand`, `TestPersistentFlagsOnChild`). [command_test.go#L740-L851](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L740-L851)
- COB-117 SHOULD: Go merges the process-global `pflag.CommandLine` set into the root's persistent flags (`TestFlagOnPflagCommandLine`, `TestMergeCommandLineToFlags`). The port has no global set; `TreeConfig.global_flags`, when set, is merged the same way. [command.go#L1918](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1918)
- COB-118 MUST: `disable_flag_parsing` skips parsing, required-flag and flag-group validation; a required persistent flag on a parent does not break a child with parsing disabled. [command.go#L1181-L1183](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1181-L1183), [command_test.go#L896](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L896)

### 4.7 Positional argument validators

- COB-130 MUST: `validate_args(args)`: an unset rule behaves as `arbitrary` (accept all) during execution. [command.go#L1172-L1177](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1172-L1177)
- COB-131 MUST: Legacy rule (used by `find`, COB-063): no children → accept; a root with children and at least one arg → error `unknown command "<arg0>" for "<command_path>"` plus suggestions (COB-224); a non-root → accept (`TestRootTakesNoArgs`, `TestLegacyArgsRootAcceptsArgs`, `TestLegacyArgsSubcmdAcceptsArgs`). [args.go#L28-L39](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L28-L39), [args_test.go#L421-L578](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args_test.go#L421-L578)
- COB-132 MUST: `no_args`: any arg → `unknown command "<arg0>" for "<command_path>"` without suggestions (`TestChildTakesNoArgs`: `unknown command "illegal" for "root child"`). [args.go#L42-L47](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L42-L47)
- COB-133 MUST: **Deviation (README D6): fix this quirk; tests assert the fixed behaviour, not the upstream text below.** `only_valid_args`: if `valid_args` is non-empty, each arg must equal a valid arg's value part (text before the first tab); the first failure gives `invalid argument "<arg>" for "<command_path>"` plus suggestions computed for `args[0]` (not the failing arg) against subcommand names (quirk kept). [args.go#L51-L66](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L51-L66)
- COB-134 MUST: `no_duplicate_args`: first repeated value gives `duplicate argument "<arg>" for "<command_path>"`. [args.go#L69-L79](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L69-L79)
- COB-135 MUST: `minimum_n(n)`: `requires at least <n> arg(s), only received <len>`. [args.go#L87-L94](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L87-L94)
- COB-136 MUST: `maximum_n(n)`: `accepts at most <n> arg(s), received <len>`. [args.go#L97-L104](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L97-L104)
- COB-137 MUST: `exact(n)`: `accepts <n> arg(s), received <len>`. [args.go#L107-L114](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L107-L114)
- COB-138 MUST: `range(min, max)`: `accepts between <min> and <max> arg(s), received <len>`. [args.go#L117-L124](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L117-L124)
- COB-139 MUST: `match_all(*rules)` runs rules in order and returns the first error; `exact_valid_args(n)` = `match_all(exact(n), only_valid_args)`. [args.go#L127-L144](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args.go#L127-L144)
- COB-140 MUST: All 58 `args_test.go` cases pass, including combinations with `valid_args` set but unused. [args_test.go](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/args_test.go)
- COB-141 MUST: A custom rule is a `fn` pointer receiving the invocation (command + args) and raising to reject; its message is returned unchanged with kind `USER`.

### 4.8 Required flags and flag groups

- COB-150 MUST: `validate_required_flags`: visit the full set in its order; collect names of flags whose annotation `cobra_annotation_bash_completion_one_required_flag` is `["true"]` (first element) and that are not changed; error `required flag(s) "<a>", "<b>" not set` (names joined by `", "` inside quotes). Sorted visit gives `"bar1", "bar2", "foo1", "foo2"` for mixed local/persistent (`TestRequiredFlags`, `TestPersistentRequiredFlags`). [command.go#L1180-L1201](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1180-L1201), [command_test.go#L853-L894](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L853-L894)
- COB-151 MUST: `mark_flag_required` / `mark_persistent_flag_required` set that annotation on the full / persistent set and return pflag's error for an unknown flag. [shell_completions.go#L24-L40](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/shell_completions.go#L24-L40)
- COB-152 MUST: `mark_flags_required_together`, `mark_flags_one_required`, `mark_flags_mutually_exclusive` merge persistent flags, then for each name append the space-joined group string (caller's order) to that flag's annotation `cobra_annotation_required_if_others_set` / `cobra_annotation_one_required` / `cobra_annotation_mutually_exclusive`; an unknown name raises `Failed to find flag "<n>" and mark it as being required in a flag group` / `... as being in a one-required flag group` / `... as being in a mutually exclusive flag group`. A flag can be in several groups. [flag_groups.go#L25-L77](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/flag_groups.go#L25-L77)
- COB-153 MUST: `validate_flag_groups` (skipped with `disable_flag_parsing`): build each group's set/unset status from the full set, ignoring a group unless all its flags exist on this command; check required-together groups, then one-required, then mutually-exclusive; within each kind visit groups sorted by their group string; return the first error. [flag_groups.go#L81-L142](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/flag_groups.go#L81-L142)
- COB-154 MUST: Required-together error: `if any flags in the group [<group>] are set they must all be set; missing [<sorted unset names, space-separated>]`. [flag_groups.go#L144-L165](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/flag_groups.go#L144-L165)
- COB-155 MUST: One-required error: `at least one of the flags in the group [<group>] is required`. [flag_groups.go#L167-L186](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/flag_groups.go#L167-L186)
- COB-156 MUST: Mutually-exclusive error: `if any flags in the group [<group>] are set none of the others can be; [<sorted set names>] were all set`. [flag_groups.go#L188-L207](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/flag_groups.go#L188-L207)
- COB-157 MUST: All cases of `TestValidateFlagGroups` pass (sorted group order, persistent flags in groups, subcommand use of inherited flags, groups ignored when a member flag is not defined on the invoked command). [flag_groups_test.go#L22-L195](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/flag_groups_test.go#L22-L195)
- COB-158 MUST: For completion only (`enforce_flag_groups_for_completion`): if any flag of a required-together group is set, mark all its flags required; if no flag of a one-required group is set, mark all required; if a flag of a mutually-exclusive group is set, mark the *other* flags hidden. These mutations persist on the flag records. [flag_groups.go#L225-L290](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/flag_groups.go#L225-L290)

### 4.9 Help, usage, version rendering

- COB-170 MUST: `help()` calls the help function with `(command, [])` and returns success. The help function is the nearest one set with `set_help_fn` on the command or an ancestor; the default merges persistent flags and renders the help template (custom template of nearest ancestor, else the default renderer) to `out_or_stdout`, printing a render error with `print_errln`. [command.go#L484-L523](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L484-L523)
- COB-171 MUST: `usage()` calls the nearest usage function; the default merges persistent flags and renders the usage template (nearest custom, else default renderer) to `out_or_stderr`, printing a render error with `print_errln` and returning it. [command.go#L444-L480](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L444-L480)
- COB-172 MUST: `usage_string()` temporarily points this command's out and err writers at one buffer, runs `usage()`, restores both and returns the buffer (`TestUsageStringRedirected`: `[stdout1][stderr2][stdout3]`). A usage error is fatal (`check_err`). [command.go#L526-L542](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L526-L542), [command_test.go#L2161](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2161)
- COB-173 MUST: Default help renderer: text = `long` if non-empty else `short`; strip trailing Unicode whitespace; if the result is non-empty write it, `"\n"`, `"\n"`; then if runnable or has children write `usage_string()`. [command.go#L2047-L2062](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L2047-L2062)
- COB-174 MUST: Default usage renderer writes, in order (each piece only when its condition holds): `Usage:`; `\n  <use_line>` if runnable; `\n  <command_path> [command]` if it has available subcommands; `\n\nAliases:\n  <name_and_aliases>` if it has aliases; `\n\nExamples:\n<example>` if it has an example; the commands block (COB-175) if it has available subcommands; `\n\nFlags:\n<local_flags.flag_usages with trailing whitespace trimmed>` if it has available local flags; `\n\nGlobal Flags:\n<inherited_flags.flag_usages trimmed>` if it has available inherited flags; the help-topics block (COB-176); `\n\nUse "<command_path> [command] --help" for more information about a command.` if it has available subcommands; final `\n`. [command.go#L1974-L2040](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1974-L2040)
- COB-175 MUST: Commands block: with no groups, `\n\nAvailable Commands:` then for each child in `commands()` order that is available or named `help`: `\n  <rpad(name, name_padding)> <short>`; with groups, for each group in insertion order `\n\n<title>` then its matching children (same filter, `group_id == id`), then, unless all children have a group, `\n\nAdditional Commands:` and the ungrouped children (`TestUsageWithGroup`, `TestUsageHelpGroup`, `TestUsageCompletionGroup`, `TestUngroupedCommand`, `TestAddGroup`). [command.go#L1991-L2018](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1991-L2018), [command_test.go#L1956-L2049](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1956-L2049)
- COB-176 MUST: Help-topics block: if any child is an additional help topic, `\n\nAdditional help topics:` then for each such child `\n  <rpad(command_path, command_path_padding)> <short>` (HEAD spelling; v1.9.1 printed `topcis`, §1.3). [command.go#L2027-L2034](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L2027-L2034)
- COB-177 MUST: Flag usage text comes from pflag's `FlagUsages` (pflag spec: FlagUsages formatting). Exact pinned output (`TestHelpCommandExecutedOnChildWithFlagThatShadowsParentFlag`): `Usage:\n  parent child [flags]\n\nFlags:\n      --baz    child baz usage\n      --foo    child foo usage\n  -h, --help   help for child\n\nGlobal Flags:\n      --bar   parent bar usage\n`. [command_test.go#L966-L996](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L966-L996)
- COB-178 MUST: The default template strings are available verbatim from `usage_template()`, `help_template()`, `version_template()` when no custom template is set on the command or an ancestor (COB-186). Text (Apache-2.0, adapted verbatim):

  ```text
  Usage:{{if .Runnable}}
    {{.UseLine}}{{end}}{{if .HasAvailableSubCommands}}
    {{.CommandPath}} [command]{{end}}{{if gt (len .Aliases) 0}}

  Aliases:
    {{.NameAndAliases}}{{end}}{{if .HasExample}}

  Examples:
  {{.Example}}{{end}}{{if .HasAvailableSubCommands}}{{$cmds := .Commands}}{{if eq (len .Groups) 0}}

  Available Commands:{{range $cmds}}{{if (or .IsAvailableCommand (eq .Name "help"))}}
    {{rpad .Name .NamePadding }} {{.Short}}{{end}}{{end}}{{else}}{{range $group := .Groups}}

  {{.Title}}{{range $cmds}}{{if (and (eq .GroupID $group.ID) (or .IsAvailableCommand (eq .Name "help")))}}
    {{rpad .Name .NamePadding }} {{.Short}}{{end}}{{end}}{{end}}{{if not .AllChildCommandsHaveGroup}}

  Additional Commands:{{range $cmds}}{{if (and (eq .GroupID "") (or .IsAvailableCommand (eq .Name "help")))}}
    {{rpad .Name .NamePadding }} {{.Short}}{{end}}{{end}}{{end}}{{end}}{{end}}{{if .HasAvailableLocalFlags}}

  Flags:
  {{.LocalFlags.FlagUsages | trimTrailingWhitespaces}}{{end}}{{if .HasAvailableInheritedFlags}}

  Global Flags:
  {{.InheritedFlags.FlagUsages | trimTrailingWhitespaces}}{{end}}{{if .HasHelpSubCommands}}

  Additional help topics:{{range .Commands}}{{if .IsAdditionalHelpTopicCommand}}
    {{rpad .CommandPath .CommandPathPadding}} {{.Short}}{{end}}{{end}}{{end}}{{if .HasAvailableSubCommands}}

  Use "{{.CommandPath}} [command] --help" for more information about a command.{{end}}
  ```

  Help template: `{{with (or .Long .Short)}}{{. | trimTrailingWhitespaces}}\n\n{{end}}{{if or .Runnable .HasSubCommands}}{{.UsageString}}{{end}}`.
  Version template: `{{with .DisplayName}}{{printf "%s " .}}{{end}}{{printf "version %s" .Version}}\n`.
  (Every line of the fenced block carries two extra leading spaces for Markdown list nesting; strip exactly two to get the template. The template ends with one `\n`.) [command.go#L1942-L1971](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1942-L1971), [command.go#L2042-L2065](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L2042-L2065)
- COB-179 MUST: **Deviation (README D6): fix this quirk; tests assert the fixed behaviour, not the upstream text below.** Default version renderer writes `"<display_name> version <version>\n"`; with an empty display name this is `" version 1.0.0\n"` (leading space), which differs from the template (`"version 1.0.0\n"`); the port follows the renderer (what Go executes) and records the template difference (`TestVersionFlagExecutedWithNoName` only checks containment). [command.go#L2068-L2072](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L2068-L2072), [command_test.go#L1197](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1197)
- COB-180 MUST: Known renderer/template differences are kept on the renderer side: help text `long="  "` prints nothing via the renderer but `"\n\n"` via the template. Both cases get a unit test.
- COB-181 MUST: Version output for display names: `kubectl plugin version 1.0.0` (`TestVersionFlagExecutedDiplayName`); fang's golden `simple version unknown (built from source)`. [command_test.go#L1179](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1179), [complete/version.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/complete/version.golden)
- COB-182 MUST: `set_help_fn` / `set_usage_fn` / `set_flag_error_fn` replace the function for the command and descendants without their own (`TestHelpFuncExecuted`: the child's custom help function runs for `help child` and sees the execution context). [command.go#L313-L335](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L313-L335), [command_test.go#L2925](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2925)
- COB-183 MUST: `set_*_template("")` clears the custom template (falls back to the ancestor's or default) (`TestSetHelpTemplate`, `TestSetUsageTemplate`). [command.go#L318-L373](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L318-L373), [command_test.go#L1021-L1166](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1021-L1166)
- COB-184 MAY: Template engine (§3.6) renders `WORKS {{.UseLine}}` for help and usage, `customized version: {{.Version}}`, and `{{if t}}{{h}}{{end}}{{if f}}{{h}}{{end}} {{w}}` with user functions (`TestSetHelpTemplate`, `TestSetUsageTemplate`, `TestVersionTemplate`, `TestAddTemplateFunctions`). [cobra_test.go#L33-L47](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra_test.go#L33-L47)
- COB-185 MAY: Template functions follow cobra: `trim` = TrimSpace, `trimRightSpace` = `trimTrailingWhitespaces` = trim trailing Unicode whitespace, `appendIfNotPresent(s, t)` = `s` if it contains `t` else `s + " " + t`, `rpad`, `gt(a, b)` compares lengths of lists, ints, or strings parsed as ints (parse failure = 0), `eq(a, b)` compares ints or strings and raises on lists. [cobra.go#L109-L177](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra.go#L109-L177)
- COB-186 MUST: Until the template engine exists, executing a command whose nearest help/usage/version source is a custom template returns `CobraError(TEMPLATE_UNSUPPORTED, "custom templates are not supported: use set_help_fn/set_usage_fn")` *(port-specific)*; getters still return the stored text.
- COB-187 MUST: Help for a command run through `help <cmd>` or `--help` includes `[flags]` even when the command has no own flags (help flag is added first) (`TestHelpFlagInHelp`, `TestFlagsInUsage`). [command_test.go#L1092-L1114](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1092-L1114)
- COB-188 MUST: Help shows `--version` only when `version` is set, both via `help`, `--help` and a non-runnable root (`TestNoRootRunCommandExecuted*`, `TestHelpCommandExecuted*VersionSet`, `TestHelpflagCommandExecuted*`). [command_test.go#L2709-L2791](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2709-L2791)
- COB-189 MUST: Usage on error appears exactly once (`TestUsageIsNotPrintedTwice`). [command_test.go#L1391](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1391)
- COB-190 MUST: The version renderer is the nearest custom version template, else the default renderer; output goes to `out_or_stdout`. [command.go#L631-L640](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L631-L640), [command.go#L946-L951](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L946-L951)

### 4.10 Output writers, printing, error prefix

- COB-200 MUST: `out_or_stdout` / `out_or_stderr` / `err_or_stderr` / `in_or_stdin` return the nearest writer set on the command or an ancestor, else stdout / stderr / stderr / stdin. Setting a writer to "none" reverts to the default (`TestSetOut`, `TestSetErr`, `TestSetIn`, `TestSetOutput`). [command.go#L393-L440](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L393-L440), [command_test.go#L2129-L2159](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2129-L2159)
- COB-201 MUST: `set_output(w)` (deprecated) sets both out and err. [command.go#L289-L292](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L289-L292)
- COB-202 MUST: `print`, `println`, `printf` write to `out_or_stderr` (stderr when no out writer is set); `print_err`, `print_errln`, `print_errf` write to `err_or_stderr`. `println`/`print_errln` join their parts with single spaces and add `\n` (Go `Sprintln`) (`TestCommandPrintRedirection`: err gets `PrintErrPrintErr line\nPrintErr`, out gets `PrintPrint line\nPrint`). [command.go#L1435-L1462](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1435-L1462), [command_test.go#L2177-L2216](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2177-L2216)
- COB-203 MUST: Stream routing summary: help → `out_or_stdout`; usage (default function) → `out_or_stderr`; version → `out_or_stdout`; error lines → `err_or_stderr` of the root (execute errors) or of the found command (find errors); usage after an error → root's `out_or_stderr`; deprecation notices → `out_or_stderr`; completion candidates → final command's `out_or_stdout`; completion debug line → final command's `err_or_stderr`; completion scripts → the root's `out_or_stdout` captured when the completion command is created. [command.go#L496](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L496), [command.go#L454](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L454), [completions.go#L801](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L801)
- COB-204 MUST: `err_prefix()` = nearest non-empty `set_err_prefix` value, else `Error:` (`TestRootErrPrefixExecutedOnSubcommand`, `TestRootAndSubErrPrefix`: `root error prefix: unknown flag: --unknown-flag`, `sub error prefix: ...`). [command.go#L643-L652](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L643-L652), [command_test.go#L1267-L1298](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1267-L1298)
- COB-205 MUST: `check_err(msg)` prints `Error: <msg>\n` to process stderr and exits with status 1 when `msg` is present; library paths that call it in Go (`usage_string`, help command) MUST NOT exit in library-test mode: the port routes them through `check_err` but tests can install an exit hook *(design)*. [cobra.go#L235-L240](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra.go#L235-L240)
- COB-206 MUST: Error message text of every cobra-produced error is byte-identical to Go's `err.Error()`; pflag errors keep pflag's text (pflag spec: error messages). Fang's usage-error detection depends on these prefixes (06-cli CLI-194).

### 4.11 Suggestions

- COB-220 MUST: `ld(s, t, ignore_case)` is the Levenshtein distance over *bytes* after optional Unicode lower-casing of both strings (`TestLevenshteinDistance`: kitten/sitting 3, empty cases). [cobra.go#L192-L223](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra.go#L192-L223), [cobra_test.go#L49-L119](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra_test.go#L49-L119)
- COB-221 MUST: **Deviation (README D6): fix this quirk; tests assert the fixed behaviour, not the upstream text below.** `suggestions_for(typed)`: for each available child in current order, add its name if `ld(typed, name, true) <= suggestions_minimum_distance` or the lower-cased name starts with the lower-cased `typed`; also add its name for each `suggest_for` entry equal to `typed` ignoring case. Duplicates are possible and kept (quirk). [command.go#L863-L881](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L863-L881)
- COB-222 MUST: `find_suggestions(arg)`: `""` if `disable_suggestions`; set `suggestions_minimum_distance` to 2 when it is <= 0 (mutating the command); if any suggestions, return `\n\nDid you mean this?\n` followed by `\t<name>\n` per suggestion. [command.go#L781-L796](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L781-L796)
- COB-223 MUST: `TestSuggestions` (12 typos × suggestions on/off) passes; output with a suggestion is exactly `Error: unknown command "<typo>" for "root"\n\nDid you mean this?\n\t<suggestion>\n\nRun 'root --help' for usage.\n`. [command_test.go#L1431-L1476](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L1431-L1476)
- COB-224 MUST: Suggestions are produced only by the legacy rule (COB-131) and `only_valid_args` (COB-133); hidden, deprecated and help commands are never suggested (availability filter).
- COB-225 MUST: Fang's `custom_error_handler.golden` (`unknown command "nope" for "simple"`, no suggestions because `man` is hidden, `help` is the help command, `completion` is too far) passes. [custom_error_handler.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/custom_error_handler.golden)

### 4.12 Context

- COB-235 MUST: `context()` returns the command's context or none; after any execute the root's context is at least background. `set_context` sets it. [command.go#L269-L277](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L269-L277)
- COB-236 MUST: The executing command, every hook and completion functions see the root's context when the command had none (`TestExecuteContext`, `TestExecuteContextC`, `TestExecute_NoContext`, `TestValidArgsFuncCmdContext`); the `help` command passes its context to the target (§1.3 item 2). [command_test.go#L177-L260](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L177-L260), [completions.go#L349](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L349)
- COB-237 MUST: `Context` carries a cancel token that 06-cli's signal handling sets; cobra itself never cancels. Values are string-keyed strings (no `any`); `TestSetContext*` are ported with string values. [command_test.go#L2603-L2707](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L2603-L2707)

### 4.13 The `help` command

- COB-245 MUST: `init_default_help_cmd` does nothing unless the command has children; otherwise it creates (once) the default help command, then removes and re-adds it so it is last-added. [command.go#L1263-L1314](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1263-L1314)
- COB-246 MUST: Default help command: `use = "help [command]"`, `short = "Help about any command"`, `long = "Help provides help for any command in the application.\nSimply type <root display_name> help [path to command] for full details."`, group id = the value from `set_help_command_group_id` at creation time. [command.go#L1269-L1273](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1269-L1273), [command.go#L1309](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1309)
- COB-247 MUST: Help command run: `find(args)` from the root; if it errors, print `Unknown help topic <args>` where `<args>` is Go `%#q` of the string list (for example ``[`nope`]``; elements containing a backquote use double quotes), then `\n`, then the root's `usage()` (fatal on error); otherwise copy the help command's context into the target if it has none, add the target's help and version flags, and call the target's `help()`. [command.go#L1293-L1308](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1293-L1308)
- COB-248 MUST: Consequence kept: `help` with an unknown word only reports "Unknown help topic" when the root has children and `args` unset (legacy rule); otherwise the closest found command's help is printed (`help sub nope` shows `sub`). *(inferred from COB-063, COB-131)*
- COB-249 MUST: `set_help_command(cmd)` replaces the default (`TestSetHelpCommand`: output `WORKS`); `set_help_command_group_id(id)` sets the existing help command's group and the stored id. [command.go#L338-L349](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L338-L349), [command_test.go#L998](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L998)
- COB-250 MUST: Help command completion: complete the names (with short as description) of children of the command found from the args that are available or are that command's help command and start with the partial word; directive `NO_FILE_COMP`; on find error no candidates and `NO_FILE_COMP` (`TestCompleteHelp`, including `help help`). [command.go#L1274-L1292](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1274-L1292), [completions_test.go#L2381-L2459](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L2381-L2459)
- COB-251 MUST: `help`, `help child` print the long text (`TestHelpCommandExecuted`, `TestHelpCommandExecutedOnChild`). [command_test.go#L941-L964](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go#L941-L964)
- COB-252 MUST: Fang goldens list `help [command]  Help about any command` for every root that has any child, including only a hidden `man` (`simple/help.golden`). [simple/help.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden)

### 4.14 The `completion` command

- COB-260 MUST: `init_default_completion_cmd(args)` does nothing if `completion_options.disable_default_cmd` or a child is named or aliased `completion`. [completions.go#L748-L758](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L748-L758)
- COB-261 MUST: "Real subcommands" = children other than `__complete` and `help` (hidden ones count: fang's hidden `man` makes `completion` appear, `simple/help.golden`). Without real subcommands the completion command is created only if `find(args)` resolves to it, or to `__complete` with at least two args whose first is `completion`; otherwise it is removed again (`TestDefaultCompletionCmd`, `TestCompleteCompletion`). [completions.go#L762-L799](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L762-L799), [completions_test.go#L2461-L2692](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L2461-L2692)
- COB-262 MUST: Completion command: `use = "completion"`, `short = "Generate the autocompletion script for the specified shell"`, `long = "Generate the autocompletion script for <root name> for the specified shell.\nSee each sub-command's help for details on how to use the generated script.\n"`, `args = no_args`, completion source `NO_FILE`, `hidden = completion_options.hidden_default_cmd`, group id = root's completion group id. [completions.go#L772-L783](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L772-L783)
- COB-263 MUST: Subcommands `bash`, `zsh`, `fish`, `powershell` with `short = "Generate the autocompletion script for <shell>"`, the exact `long` texts in source (installation instructions using the root *name*), `args = no_args`, completion source `NO_FILE`; only `bash` sets `disable_flags_in_use_line`. [completions.go#L803-L929](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L803-L929)
- COB-264 MUST: Each shell subcommand gets bool flag `no-descriptions` (default false, usage `disable completion descriptions`) unless `disable_no_desc_flag` or `disable_descriptions` is set. [completions.go#L98-L104](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L98-L104), [completions.go#L835-L927](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L835-L927)
- COB-265 MUST: Descriptions are included unless `disable_descriptions` or the subcommand's `no-descriptions` flag; bash → `gen_bash_completion_v2(include_desc)`, zsh → with/without desc, fish → `include_desc`, powershell → with/without desc. Read the flag at run time from the subcommand's flag set (Go shares one captured variable across the four subcommands; the port has no captures). [completions.go#L831-L923](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L831-L923)
- COB-266 MUST: `set_completion_command_group_id(id)` stores the id on the root (`TestUsageCompletionGroup`). [command.go#L352-L355](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L352-L355)
- COB-267 MUST: `hidden_default_cmd` hides it; `disable_default_cmd` removes it (fang `WithoutCompletions`, golden `without_completions/help.golden`). [without_completions/help.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/without_completions/help.golden)
- COB-268 MUST: `TestInitDefaultCompletionCmd` and `TestDisableDescriptions` pass. [completions_test.go#L3822-L4017](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L3822-L4017)

### 4.15 Completion engine (`__complete`)

- COB-280 MUST: `init_complete_cmd(args)` adds a child `use = "__complete [command-line]"`, alias `__completeNoDesc`, `disable_flags_in_use_line`, `hidden`, `disable_flag_parsing`, `args = minimum_n(1)`, `short = "Request shell completion choices for the specified command-line"`, `long = "__complete is a special command that is used by the shell completion logic\nto request completion choices for the specified command-line."`, and removes it again unless `find(args)` resolves to it. [completions.go#L231-L306](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L231-L306)
- COB-281 MUST: Request handling: `to_complete` = last arg; earlier args are copied (never alias the caller's list, §1.3 item 5). Resolve the final command with `traverse` if the root has `traverse_children`, else `find` from the root after first removing `__complete` if it is the root's only child (so a lone root with legacy args accepts arguments, `TestCompleteWithRootAndLegacyArgs`). A resolve error gives no candidates, directive `DEFAULT` and error `unable to find a command for arguments: [<args>]` (Go `%v` of a list). [completions.go#L316-L348](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L316-L348), [completions_test.go#L2850](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L2850)
- COB-282 MUST: Then copy the request command's context to the final command, add help and version flags unless the final command disables flag parsing, and detect flag-value completion (COB-283). [completions.go#L349-L365](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L349-L365)
- COB-283 MUST: Flag-value detection (skipped with `disable_flag_parsing`): if `to_complete` starts with `-` and contains `=`, the flag is the name between `--` and `=` or the single character before `=` for shorthand clusters (`-asd=` → `d`), and `to_complete` becomes the text after `=`; if it starts with `-` without `=`, it is flag-*name* completion; otherwise, if the previous arg is a flag word (`isFlagArg`) without `=`, the flag is its name (or its last character for shorthand clusters) and that arg is removed from the args. Look the flag up on the final command (shorthand first on its full set, then inherited set); unknown → error `Subcommand '<name>' does not support flag '<flag>'` with the original args. A found flag with a no-option default and no `=` means "not a flag value" (args restored). [completions.go#L657-L741](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L657-L741), [completions.go#L932-L949](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L932-L949)
- COB-284 MUST: Interspersed detection: parse `args + ["--"]`, record `n_arg`, then parse `args` (error → no candidates, `DEFAULT`, error `Error while parsing flags from args <args>: <err>`); if the first count is larger, flag completion is off (a `--` was already present or interspersing is disabled). The unknown-flag error from COB-283 is reported only when flag completion is on (`TestFlagCompletionWithNotInterspersedArgs`). [completions.go#L367-L391](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L367-L391), [completions_test.go#L1821](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L1821)
- COB-285 MUST: If the cobra-created help or version flag is set (`changed`) on the final command: no candidates, `NO_FILE_COMP`. [completions.go#L393-L397](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L393-L397), [completions.go#L587-L597](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L587-L597)
- COB-286 MUST: Positional args for completion functions are the parser's remaining args unless the final command disables flag parsing. [completions.go#L399-L403](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L399-L403)
- COB-287 MUST: Flag-value completion with annotations: `cobra_annotation_bash_completion_filename_extensions` non-empty → the extensions as candidates with `FILTER_FILE_EXT`; empty → ignored; `cobra_annotation_bash_completion_subdirs_in_dir` with one value → that dir with `FILTER_DIRS`, otherwise no candidates with `FILTER_DIRS` (`TestFlagFileExtFilterCompletionInGo`, `TestFlagDirFilterCompletionInGo`). [completions.go#L405-L427](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L405-L427), [completions_test.go#L1038-L1274](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L1038-L1274)
- COB-288 MUST: Then apply COB-158 (flag groups). Flag-name completion (no flag value, `to_complete` starts with `-`, no `=`, flag completion on): first required flags not yet changed (COB-290); if none, all inherited flags then all non-inherited flags (each set in its visit order) that are not changed, or that accept multiple values (value type contains `Slice` or `Array`, starts with `stringTo`, or implements the slice-value capability, pflag spec); each contributes `--name\t<usage>` then `-x\t<usage>` (shorthand only if present), each only if it starts with `to_complete`; the `--name=` form is never offered; hidden and deprecated flags are skipped. Directive `NO_FILE_COMP`, or `NO_SPACE` when there is exactly one candidate ending in `=`. Return unless the final command disables flag parsing (`TestFlagNameCompletionInGo` order `--second -s --help -h --subFlag --version -v` on a child; `TestFlagNameCompletionRepeat`). [completions.go#L432-L490](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L432-L490), [completions.go#L599-L630](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L599-L630), [completions_test.go#L493-L842](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L493-L842)
- COB-289 MUST: Otherwise directive starts at `DEFAULT`, replaced by the first `default_shell_comp_directive` found from the final command up to the root (`TestCustomDefaultShellCompDirective`). If no flag value is being completed: unless the root has `traverse_children`, note whether any local non-persistent flag is `changed`; if there are no positional args and no such flag, add every child that is available or is the help command whose name starts with `to_complete` (as `name\tshort`), and set `NO_FILE_COMP` if any such child exists even when none matches; then add matching required flags (COB-290); then, if `valid_args` is non-empty: when there are no positional args add matching valid args and set `NO_FILE_COMP`, and if still no candidates add matching `arg_aliases`; return (valid args win over the completion function). [completions.go#L491-L565](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L491-L565), [completions_test.go#L4019-L4074](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L4019-L4074)
- COB-290 MUST: Required-flag candidates: inherited then non-inherited flags with the required annotation that are not changed, formatted as in COB-288. [completions.go#L632-L655](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L632-L655)
- COB-291 MUST: Finally call the flag's registered completion source (flag-value case with flag completion on) or the final command's `valid_args_function`; append its candidates and use its directive (`TestValidArgsFunc*`, `TestFlagCompletionInGo*`, `TestValidArgsFuncAndCmdCompletionInGo`). [completions.go#L567-L584](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L567-L584)
- COB-292 MUST: `__complete` output: for each candidate: drop it if active help is disabled (COB-321) and it starts with `_activeHelp_ `; if descriptions are off (invoked as `__completeNoDesc`, or the env setting `<ROOT>_COMPLETION_DESCRIPTIONS` / `COBRA_COMPLETION_DESCRIPTIONS` parses as Go bool false) cut at the first tab; keep only the first line; trim surrounding whitespace; write it plus `\n` to the final command's `out_or_stdout`. Then write `:<directive int>\n`. Then write `Completion ended with directive: <names>\n` to the final command's `err_or_stderr`, where names are the set bits in order Error, NoSpace, NoFileComp, FilterFileExt, FilterDirs, KeepOrder joined by `", "`, `ShellCompDirectiveDefault` for 0, and `ERROR: unexpected ShellCompDirective value: <n>` for values >= 64. [completions.go#L242-L294](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L242-L294), [completions.go#L200-L228](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L200-L228)
- COB-293 MUST: Errors during completion are printed as `[Debug] [Error] <msg>\n` to process stderr (and appended to `$BASH_COMP_DEBUG_FILE` when set) and completion continues so the directive is always printed. [completions.go#L242-L249](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L242-L249), [completions.go#L955-L993](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L955-L993)
- COB-294 MUST: Hidden, deprecated and alias names are never completed as subcommands (`TestCmdNameCompletionInGo`: `aliased completion firstChild help secondChild` then `:4`). [completions_test.go#L55-L155](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L55-L155)
- COB-295 MUST: Subcommands are not completed after a positional arg or a local non-persistent flag (`TestNoCmdNameCompletionInGo`). [completions_test.go#L157-L320](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L157-L320)
- COB-296 MUST: `register_flag_completion_fn(cmd, name, src)` finds the flag with `flag(name)`; unknown → `RegisterFlagCompletionFunc: flag '<name>' does not exist`; second registration → `RegisterFlagCompletionFunc: flag '<name>' already registered`. `get_flag_completion_fn` returns it or none (`TestGetFlagCompletion`, `TestFlagCompletionConcurrentRegistration` becomes a sequential test). [completions.go#L170-L197](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L170-L197), [completions_test.go#L3647-L3735](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L3647-L3735)
- COB-297 MUST: Helpers: `completion_with_desc(c, d)` = `c + "\t" + d`; `NO_FILE` source returns no candidates with `NO_FILE_COMP`; `FIXED` returns its stored list and directive regardless of input (`TestFixedCompletions*`). [completions.go#L142-L164](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L142-L164), [completions_test.go#L2980-L3055](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L2980-L3055)
- COB-298 MUST: Completion tests for flag groups, multiple shorthand clusters, `disable_flag_parsing` (persistent flag names still completed), args that look like flags, and cobra's own flags pass (`TestCompletionForGroupedFlags`, `...OneRequiredGroupFlags`, `...MutuallyExclusiveFlags`, `TestMultipleShorthandFlagCompletion`, `TestCompleteWithDisableFlagParsing`, `TestArgsNotDetectedAsFlagsCompletionInGo`, `TestCompletionCobraFlags`). [completions_test.go#L2694-L3645](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L2694-L3645)
- COB-299 MUST: The process argument list is never modified by completion (`TestCompletionDoesNotMutateOsArgs`). [completions_test.go#L4076](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L4076)
- COB-300 MUST: `comp_debug(msg, to_stderr)`, `comp_debugln`, `comp_error`, `comp_errorln` are public with the `[Debug] ` / `[Error] ` prefixes of COB-293. [completions.go#L955-L993](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L955-L993)

### 4.16 Active help and environment configuration

- COB-320 MUST: `append_active_help(list, msg)` appends `"_activeHelp_ " + msg`. [active_help.go#L22-L40](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/active_help.go#L22-L40)
- COB-321 MUST: `get_active_help_config(cmd)` returns `"0"` when `COBRA_ACTIVE_HELP` is `"0"`, else the value of `<ROOT>_ACTIVE_HELP` (empty if unset); active help is disabled iff the result is `"0"` (`TestDisableActiveHelp`, `TestConfigActiveHelp`). [active_help.go#L47-L60](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/active_help.go#L47-L60), [active_help_test.go#L266-L400](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/active_help_test.go#L266-L400)
- COB-322 MUST: Env var names: upper-case `<name>_<SUFFIX>` then replace each code point outside `[A-Z0-9_]` with `_` (`foo.bar` → `FOO_BAR_TEST`, `quux-BAZ` → `QUUX_BAZ_TEST`); `get_env_config` falls back to `COBRA_<SUFFIX>` when the program variable is empty or unset (`TestGetEnvConfig`). [completions.go#L995-L1024](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L995-L1024), [completions_test.go#L3737-L3820](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions_test.go#L3737-L3820)
- COB-323 MUST: Active help tests pass, including active help for flags and with other completions (`TestActiveHelpAlone`, `TestActiveHelpWithComps`, `TestMultiActiveHelp`, `TestActiveHelpForFlag`). [active_help_test.go#L29-L264](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/active_help_test.go#L29-L264)

### 4.17 Completion script generators

All five scripts are adapted verbatim (Apache-2.0) as Mojo string constants with positional
placeholders filled exactly like Go's `fmt.Sprintf` with `%[n]s` / `%[n]d` / `%-36[1]s`; Go's
`%%` in the source becomes `%` in output.

- COB-340 MUST: Bash v2 (`gen_bash_completion_v2`): placeholders 1 = root `name`, 2 = `__complete` or `__completeNoDesc` (no descriptions), 3-8 = directive values Error, NoSpace, NoFileComp, FilterFileExt, FilterDirs, KeepOrder, 9 = active-help marker; header `# bash completion V2 for <name padded to 36> -*- shell-script -*-`. Output byte-identical to Go at HEAD (golden). [bash_completionsV2.go#L24-L484](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completionsV2.go#L24-L484)
- COB-341 MUST: Bash v2 behaviour notes (for review, enforced by the golden): calls `${words[0]} <compcmd> ${args[*]}` with `''` appended after a complete word; directive = text after the last `:`; descriptions formatted as `comp  (desc)` padded to the longest and truncated with `…` to `$COLUMNS`; active help printed on the second TAB (`COMP_TYPE` 63); `complete -o default -F __start_<name> <name>`, plus `-o nospace` without `compopt`. [bash_completionsV2.go#L56-L460](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completionsV2.go#L56-L460)
- COB-342 MUST: Bash v1 (`gen_bash_completion`, legacy, public but not used by the `completion` command): preamble with placeholders 1 = name, 2 = `__completeNoDesc`, 3-7 = directives Error..FilterDirs, 8 = `<NAME>_ACTIVE_HELP` (set to 0); then the command's `bash_completion_function` text plus `\n` if non-empty; then one function per available command (and the help command), deepest first, named `_<command_path with spaces→_ and :→__>` (`_<root>_root_command` for the root), listing `commands`, aliases (in a bash>3 guard, sorted), `flags`, `two_word_flags`, `local_nonpersistent_flags` (unless the root traverses children), `flags_with_completion`/`flags_completion` from annotations, `must_have_one_flag`, `must_have_one_noun` (valid args sorted, descriptions cut), `has_completion_function=1` when a completion function exists, `noun_aliases`; then the postscript with `__start_<name with :→__>`. [bash_completions.go#L36-L694](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completions.go#L36-L694)
- COB-343 MUST: Bash v1 quirks kept or recorded: Go sorts `valid_args`, `aliases` and `arg_aliases` *in place* while generating (the port sorts copies: Deviation, no output difference); annotation order inside `writeFlagHandler` follows Go map iteration (random) so goldens only use flags with at most one completion annotation; every flag with a registered completion function gets the `BashCompCustom` annotation `__<root>_handle_go_custom_completion`. [bash_completions.go#L459-L493](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completions.go#L459-L493), [bash_completions.go#L536-L549](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completions.go#L536-L549), [bash_completions.go#L615-L650](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completions.go#L615-L650)
- COB-344 MUST: Hidden and deprecated flags are left out of bash v1 (`TestBashCompletionHiddenFlag`, `TestBashCompletionDeprecatedFlag`); with `traverse_children`, `local_nonpersistent_flags` are not written (`TestBashCompletionTraverseChildren`); v1 disables active help (`TestBashCompletionNoActiveHelp`); `TestBashCompletions` substring checks pass. [bash_completions_test.go#L83-L289](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completions_test.go#L83-L289)
- COB-345 MUST: Zsh: placeholders 1 = name, 2 = compcmd, 3-8 = directives, 9 = active-help marker; starts `#compdef <name>\ncompdef _<name> <name>\n`; uses `_describe` with `:` escaping, `-V` for keep-order, `_arguments '*:filename:_files'` fallbacks; active help via `compadd -x` (`TestZshCompletionWithActiveHelp`, `TestCompleteCmdInZshScript`, `TestCompleteNoDesCmdInZshScript`). [zsh_completions.go#L87-L308](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/zsh_completions.go#L87-L308)
- COB-346 MUST: Zsh deprecated no-ops `mark_zsh_comp_positional_argument_file/words` return success and do nothing. [zsh_completions.go#L46-L68](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/zsh_completions.go#L46-L68)
- COB-347 MUST: Fish: placeholders 1 = name with `-` and `:` replaced by `_` (function/variable names), 2 = raw name (for `complete -c`), 3 = compcmd, 4-9 = directives, 10 = `<NAME>_ACTIVE_HELP` (set to 0 in the request); header line written separately with `%-36s`; HEAD escapes args 2.. with `string escape` (§1.3 item 6) (`TestProgWithDash`, `TestProgWithColon`, `TestFishCompletionNoActiveHelp`, `TestCompleteCmdInFishScript`, `TestCompleteNoDesCmdInFishScript`). [fish_completions.go#L25-L273](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/fish_completions.go#L25-L273), [fish_completions_test.go#L26-L99](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/fish_completions_test.go#L26-L99)
- COB-348 MUST: PowerShell: placeholders 1 = raw name (function names, `Register-ArgumentCompleter -CommandName '<name>'`), 2 = name with `-`/`:` → `_` (scriptblock variable), 3 = compcmd, 4-9 = directives, 10 = `<NAME>_ACTIVE_HELP` (set to 0); the `escapeStringWithSpecialChars` filter line and the backtick-quoted empty-argument lines are spliced from Go raw-string concatenations and MUST be reproduced exactly (`TestPwshCompletionNoActiveHelp`). [powershell_completions.go#L28-L311](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/powershell_completions.go#L28-L311)
- COB-349 MUST: Public generator API mirrors Go: `GenBashCompletionV2(w, includeDesc)`, `GenBashCompletion(w)`, `GenZshCompletion(w)`, `GenZshCompletionNoDesc(w)`, `GenFishCompletion(w, includeDesc)`, `GenPowerShellCompletion(w)` (no desc), `GenPowerShellCompletionWithDesc(w)`, and the `*File(filename)` variants that create/truncate the file; a file-creation error is returned (`TestFailGenFishCompletionFile`). [fish_completions.go#L275-L292](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/fish_completions.go#L275-L292), [powershell_completions.go#L330-L350](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/powershell_completions.go#L330-L350)
- COB-350 MUST: Every script reads its debug log path from `BASH_COMP_DEBUG_FILE`.
- COB-351 SHOULD: End-to-end shell tests: for bash (with bash-completion), zsh and fish, drive the generated script against a Mojo test binary in a pty and compare the candidate list with the Go binary's for the same fixture (§5.3).

### 4.18 Flag annotations helpers

- COB-370 MUST: `mark_flag_filename(name, *exts)` / `mark_persistent_flag_filename` set `cobra_annotation_bash_completion_filename_extensions` = exts; `mark_flag_dirname` / `mark_persistent_flag_dirname` set `cobra_annotation_bash_completion_subdirs_in_dir` = `[]`; `mark_flag_custom(name, f)` sets `cobra_annotation_bash_completion_custom` = `[f]` (bash v1 only). Each returns pflag's unknown-flag error. Package-level versions take a flag set. [shell_completions.go#L42-L98](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/shell_completions.go#L42-L98), [bash_completions.go#L29-L34](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/bash_completions.go#L29-L34)

### 4.19 doc/ generators (specified at summary level)

*README D9: in v0. Treat the SHOULDs here as MUSTs and expand them during the task.*

Not needed by fang (fang uses mango, 06-cli §4.3). Implement after the core; outputs are
golden-tested against Go.

- COB-390 SHOULD: Common rules: before rendering, add the default help command and help flag; "see also" exists when the command has a parent or any available child that is not an additional help topic; children are listed sorted by name, skipping unavailable and help-topic commands; a parent's `disable_auto_gen_tag` propagates to the child being rendered (mutating it). Tree variants recurse depth-first over the same children and write one file per command named from `command_path` with spaces → `_` (man: separator option, default `-` for `GenManTree`). [doc/util.go#L26-L52](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc/util.go#L26-L52), [doc/md_docs.go#L125-L158](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc/md_docs.go#L125-L158)
- COB-391 SHOULD: Markdown: `## <path>`, short, `### Synopsis` + long when present, fenced `use_line` if runnable, `### Examples` fenced, `### Options` (non-inherited flags via pflag `PrintDefaults`) and `### Options inherited from parent commands`, `### SEE ALSO` with `* [path](link)\t - short` lines, footer `###### Auto generated by spf13/cobra on <2-Jan-2006 date>` unless disabled; custom link handler `fn(String) -> String`, tree file prepender `fn(String) -> String`. [doc/md_docs.go#L32-L117](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc/md_docs.go#L32-L117)
- COB-392 SHOULD: reST: `.. _<ref>:` anchor, title underlined with `-` of the same byte length, `Synopsis`/`Examples`/`Options`/`SEE ALSO` sections with `~` underlines, examples indented two spaces, default link handler `` `name <ref.rst>`_ ``, footer `*Auto generated by spf13/cobra on <date>*`. [doc/rest_docs.go#L30-L186](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc/rest_docs.go#L30-L186)
- COB-393 SHOULD: **README D13: emit through the shared roff writer; a full go-md2man port is not required, only the output structure below.** Man: build go-md2man Markdown (`% "TITLE" "SECTION" "Mon YYYY" "SOURCE" "MANUAL"`, `# NAME`, `# SYNOPSIS` with bold use line, `# DESCRIPTION`, `# OPTIONS` and `# OPTIONS INHERITED FROM PARENT COMMANDS` with `**-s**, **--long**[=default]`, `# EXAMPLE`, `# SEE ALSO` as `**path-child(section)**`, `# HISTORY`), then convert to roff. Header defaults: title = upper-cased path with spaces → `\-`, section `1`, date from `SOURCE_DATE_EPOCH` (invalid → `invalid SOURCE_DATE_EPOCH: <err>`) or now, source `Auto generated by spf13/cobra` unless disabled. A Markdown-to-roff converter equivalent to go-md2man is required (open question 4). [doc/man_docs.go#L94-L246](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc/man_docs.go#L94-L246)
- COB-394 SHOULD: YAML: fields `name`, `synopsis`, `description`, `usage`, `options`, `inherited_options`, `example`, `see_also` (omitted when empty); strings longer than 60 bytes without a newline get a trailing `\n` (`forceMultiLine`); options with a non-deprecated shorthand include it. Serialization must match yaml.v3 output for the tested fixtures. [doc/yaml_docs.go#L30-L175](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc/yaml_docs.go#L30-L175)
- COB-395 SHOULD: Port the 19 doc tests (`TestGenManDoc`, `TestGenManNoHiddenParents`, `TestGenManNoGenTag`, `TestGenManSeeAlso`, `TestManPrintFlagsHidesShortDeprecated`, `TestGenManTree`, `TestGenMdDoc`, `TestGenMdDocWithNoLongOrSynopsis`, `TestGenMdNoHiddenParents`, `TestGenMdNoTag`, `TestGenMdTree`, `TestGenRSTDoc`, `TestGenRSTNoHiddenParents`, `TestGenRSTNoTag`, `TestGenRSTTree`, `TestGenYamlDoc`, `TestGenYamlNoTag`, `TestGenYamlTree`, `TestGenYamlDocRunnable`). [doc/](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/doc)

### 4.20 Mojo-specific design requirements

- COB-410 MUST: No callback slot stores a capturing closure; all slots are `fn` pointers or data variants (§3.1). State reaches callbacks through `Invocation[S].state()`.
- COB-411 MUST: No `any`-typed value appears in the public API; every heterogeneous value is a closed `Variant` or tagged struct (§3.2-§3.8).
- COB-412 MUST: The default help, usage and version output does not depend on a template engine (§3.6 tier 1); the template engine is an optional module that the core does not import.
- COB-413 MUST: Tree configuration (§3.9) is per tree; two trees in one process do not affect each other. Defaults equal cobra's package defaults. [cobra.go#L45-L66](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra.go#L45-L66)
- COB-414 MUST: Programmer errors that panic in Go raise an error with Go's panic text (self-add, unknown group id, flag-group unknown flag, flag redefinition per pflag spec).
- COB-415 MUST: Flag records are shared, not copied, between a command's persistent set and descendants' merged/inherited sets: setting a persistent flag through a child's parse is visible via the parent's `persistent_flags()` (`TestPersistentRequiredFlagsWithDisableFlagParsing` relies on this).
- COB-416 SHOULD: `execute` without `set_args` reads process arguments with the Mojo stdlib (`sys.argv()`), dropping element 0.
- COB-417 MAY: Windows mousetrap (`MousetrapHelpText`, `MousetrapDisplayDuration`): when started from Explorer print the text, wait or prompt, exit 1. Deferred until Windows is a target. [command_win.go#L28-L41](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_win.go#L28-L41), [cobra.go#L68-L81](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/cobra.go#L68-L81)

---

## 5. Test plan

### 5.1 Golden files from upstream Go (process; Go cannot run here)

On a machine with Go, at cobra `adbc881` with pflag at the 10-pflag.md commit:

1. Write `cmd/cobragold/main.go` that reads fixture trees from `fixtures/*.json` (fields mirror
   §3.2: use, aliases, short, long, example, group_id, groups, hidden, deprecated, version,
   runnable, args rule, valid_args, arg_aliases, flags with type/shorthand/default/usage/
   persistent/hidden/deprecated/required/annotations, flag groups, display-name annotation,
   silence flags, traverse_children, completion options, a fixed completion source per command
   or flag) and a list of argument vectors.
2. For every (fixture, argv) write `testdata/golden/cobra/<fixture>/<case>.json` with `stdout`,
   `stderr`, `error` (string or null), `command_path` of the returned command, using
   `SetOut/SetErr/SetArgs` and `ExecuteC`. Run each case on a fresh tree, plus a "repeat" case
   that executes one tree three times (fang's pattern).
3. For each fixture, dump `UsageString()`, help output, `Find`/`Traverse` results for chosen
   argvs, and `__complete` / `__completeNoDesc` output for chosen partial lines, with
   `COBRA_ACTIVE_HELP`, `<ROOT>_ACTIVE_HELP`, `<ROOT>_COMPLETION_DESCRIPTIONS` variants.
4. For root names `prog`, `prog-dash`, `prog:colon`, `prog.dot` dump all five scripts with and
   without descriptions (`GenBashCompletionV2`, `GenBashCompletion`, `GenZshCompletion[NoDesc]`,
   `GenFishCompletion`, `GenPowerShellCompletion[WithDesc]`).
5. Doc generators (in v0, README D9): set `SOURCE_DATE_EPOCH=0`, `DisableAutoGenTag` on and off; dump
   `GenMarkdown`, `GenReST`, `GenMan`, `GenYaml` per command.
6. Record the Go version and commits in `testdata/golden/cobra/GENERATOR.md`. Also run the
   generator at v1.9.1 to confirm §1.3 (only the help-topics line and two scripts differ).

Minimum fixtures: `simple` (fang's), `nested` (root/child/grandchild with persistent and local
flags, shadowing), `groups` (two groups, ungrouped command, help/completion group ids), `plugin`
(display name), `hooks` (all hooks at two levels), `validators` (one command per rule),
`flaggroups`, `suggest` (`times` with `SuggestFor`), `deprecated`, `help-topics` (non-runnable
leaf), `valid-args` (with descriptions and arg aliases), `unicode` (`Use: "héllo"`, CJK short
text, to pin COB-022/COB-037 padding), `empty-use` (`Use: ""`).

### 5.2 Unit tests to port (one Mojo test per upstream case)

- `command_test.go`: all 125 tests listed in [command_test.go](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command_test.go), including
  table cases (`TestStripFlags` 13, `TestFind` 13, `TestSuggestions` 12×2, `TestCaseInsensitive`
  15×2, `TestCalledAs` 12, `TestUnknownFlagShouldReturnSameErrorRegardlessOfArgPosition` 11 + 1
  skipped). Rewrite global toggles (`EnablePrefixMatching`, `EnableTraverseRunHooks`, ...) as
  `TreeConfig` fields; rewrite `pflag.CommandLine` tests against `global_flags`.
- `args_test.go`: all 58 tests.
- `flag_groups_test.go`: all `TestValidateFlagGroups` cases.
- `completions_test.go`: all 50 tests; `TestFlagCompletionConcurrentRegistration` becomes
  sequential registration of many flags.
- `active_help_test.go`: 6 tests. Env-var tests use a scoped env setter.
- `cobra_test.go`: `TestLevenshteinDistance`, `TestStringInSlice`, `TestRpad`;
  `TestAddTemplateFunctions` only with the template module; `TestDeadcodeElimination` is
  replaced by a check that the core package does not import the template module (COB-412).
- `bash_completions_test.go` (5), `bash_completionsV2_test.go` (1), `zsh_completions_test.go` (1),
  `fish_completions_test.go` (7), `powershell_completions_test.go` (1): keep their substring
  checks and add the §5.1 byte goldens.
- fang: all 46 goldens (06-cli §5.1) run on top of this layer.
- Port-specific: renderer/template parity (COB-178..COB-180), byte/rune padding (COB-037),
  re-execution state (COB-049), flag sharing (COB-415), `TEMPLATE_UNSUPPORTED` (COB-186).

### 5.3 Process / pty tests

- Run a Mojo test binary as a real process: no `set_args` (argv path, COB-416), exit status of
  `check_err` (1), stdout/stderr separation for help (stdout) vs default usage after an error
  (stderr when no writer set).
- Shell completion end-to-end (COB-351): in a pty, `source <(bin completion bash)` with
  bash-completion installed, type `bin <TAB><TAB>` and compare the listed candidates with the Go
  binary built from the same fixture; same for zsh (`compinit`) and fish
  (`complete --do-complete "bin "`). PowerShell is optional (pwsh on Linux).

---

## 6. Non-goals / deferred, and open questions

Non-goals / deferred:

- A general Go `text/template` port. Only the §3.6 subset (in v0 per README D9).
- `pflag.CommandLine` and Go's `flag` package interop (`AddGoFlagSet`); `global_flags` stands in.
- Windows mousetrap (COB-417) and Windows console specifics.
- *Removed (README D9):* doc/ generators (COB-390..COB-395) were listed here as deferred; they
  are in v0 (W5.17) and man pages use the shared roff writer (D13).
- Concurrency guarantees (Go's mutex around the flag completion map): one tree is used from one
  thread.
- `DebugFlags` exact output is a SHOULD only.

Open questions:

1. **Shared flag records.** Cobra relies on one `*pflag.Flag` living in several flag sets
   (COB-415). Does 10-pflag.md adopt the `FlagStore` arena + `FlagId` sets proposed in §3.5, or
   does cobra keep its own arena and give pflag views? Both specs must agree before W5.8.
2. **Golden harness.** 06-cli (decision 2, 2026-11-18) said "no cobra-only golden harness".
   The addendum makes cobra a full layer; §5.1 proposes a harness. **Decided: in scope (README D16).**
3. **Quirks vs D6.** README D6 says "fix upstream bugs". Candidates: suggestions computed for `args[0]` in `only_valid_args`
   (COB-133), duplicate suggestions (COB-221), byte vs rune padding (COB-037), leading space in
   the version line for an empty name (COB-179), `strip_flags` treating unknown flags as taking
   a value (COB-075). **Decided: fix all of them (README D6); the requirements above that
   describe these quirks are Deviations, and tests assert only the fixed behaviour.** Under
   D12, COB-075 must also treat a short flag with a no-value default as consuming the next
   argument, matching current pflag.
4. **Man page converter.** **Decided: shared roff writer (README D13).** `doc.GenMan` depends on go-md2man; fang uses mango + roff instead
   (06-cli §4.3). Share one roff writer between both, or drop `doc.GenMan`?
5. **Typed errors.** §3.2 returns `Optional[CobraError]` from execute because typed `raises` was
   not confirmed for the pinned Mojo version. If typed raises exist, switch?
6. **Generic state parameter.** `CommandTree[S]` makes every fang API generic over `S`. Accept,
   or fix `S` to a small built-in `AppState` holding `Dict[String, String]` for v0?
7. **Closures later.** If W0.2 shows escaping closures can be stored, add closure overloads for
   hooks and completion functions, or keep one style?
