# 06 - CLI layer (Fang port + minimal command/flag parser)

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `charmbracelet/fang` (module `charm.land/fang/v2`) at
`e4b230db8d1536e25c644d19431e777d1e209b69` (HEAD commit: "feat: add WithHelpSections option
to extend help output (#88)"). All citations below are pinned to that SHA unless stated.
Behaviors of cobra v1.9.1 / pflag v1.0.6 / mango-cobra v1.2.0 (versions from
[go.mod#L5-L17](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/go.mod#L5-L17)) were not cloned; statements about them are marked
(inferred) except where they are pinned by fang's golden files, in which case the golden is cited.

Requirement prefix: `CLI-`.

---

## 1. Scope & upstream summary

Fang is a ~500-line "batteries included" wrapper around a user-built `*cobra.Command` tree. It
does not parse arguments itself; cobra (commands) and pflag (flags) do. Fang:

1. Replaces cobra's help function with a styled renderer (title blocks, a "codeblock" for usage
   and examples with lightweight shell syntax highlighting, aligned command/flag tables, command
   groups, user-supplied extra sections). [fang.go#L156-L166](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L156-L166),
   [help.go#L42-L139](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L42-L139)
2. Silences cobra's own usage/error printing and renders errors itself through a pluggable
   `ErrorHandler`, with a "Try --help for usage." hint for usage errors.
   [fang.go#L161-L162](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L161-L162), [fang.go#L199-L203](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L199-L203),
   [help.go#L141-L181](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L141-L181)
3. Sets `root.Version` (enabling cobra's `-v/--version`) from an explicit version/commit or Go
   build info. [fang.go#L163-L165](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L163-L165), [fang.go#L207-L222](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L207-L222)
4. Adds a hidden `man` subcommand that prints a single roff man page (section 1) for the whole
   tree via mango. [fang.go#L168-L187](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L168-L187)
5. Leaves cobra's default `completion` command on unless `WithoutCompletions()`.
   [fang.go#L189-L191](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L189-L191)
6. Optionally wraps the context so given OS signals cancel it. [fang.go#L193-L197](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L193-L197)
7. Theming: a `ColorScheme` (16 color slots) built by a function of a light/dark chooser; the
   chooser is driven by background detection on a TTY. [theme.go#L16-L122](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L16-L122)
8. Enables VT processing on Windows consoles. [fang_windows.go#L14-L30](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang_windows.go#L14-L30)

Layering / dependencies on other Charm packages:

| Dependency | Used for | Mojo spec |
|---|---|---|
| `lipgloss/v2` | Styles, `Width`, `JoinHorizontal`, `LightDark`, `HasDarkBackground`, named ANSI colors | Lip Gloss spec |
| `colorprofile` | `NewWriter(w, environ)`: detect profile, downsample/strip ANSI on write | Lip Gloss / terminal spec |
| `x/ansi` | `Truncate(s, w, "…")` | Lip Gloss / ansi spec |
| `x/term` | `IsTerminal`, `GetSize` | Terminal layer spec |
| `x/exp/charmtone` | Named palette (Charcoal, Ash, Charple, ...) | tone spec (charmtone colors) |
| `x/exp/golden` (tests) | Golden-file assertions | Test infra |
| cobra / pflag (non-Charm) | Command tree, flag parsing, help/version/completion commands | **This spec, section 3.2** |
| mango-cobra + roff (non-Charm) | Man page generation | **This spec, section 3.5** |
| `golang.org/x/text/cases` | `Title` casing of first word | This spec (titleFirstWord) |

Mojo has no cobra/pflag, so they are ported too (decided 2026-11-18):

- `cobra` and `pflag` (Mojo ports): specified in [09-cobra.md](09-cobra.md) and
  [10-pflag.md](10-pflag.md). They replace the minimal `charm.cli` layer this spec first
  proposed; §3.2 and §4.10 remain as the subset fang's goldens exercise and point there.
- `charm.fang`: the styling layer on top (`execute(root, options)`).

## 2. Concepts & key types

| Go | Role | Proposed Mojo shape |
|---|---|---|
| `cobra.Command` | Node in command tree: `Use`, `Short`, `Long`, `Example`, `Aliases`, `GroupID`, `Hidden`, `Args`, `RunE`, `Version`, flags, children, groups | `struct Command` (owned tree; children in `List[Command]`, parent by index path, not pointer) |
| `cobra.Group` | `{ID, Title}` heading for subcommands | `struct Group(id: String, title: String)` |
| `cobra.PositionalArgs` | `func(cmd, args) error` validator (`NoArgs`, `ExactArgs(n)`...) | `enum`-like `struct ArgsRule` (kind + n/m), plus optional custom `fn` pointer |
| `pflag.Flag` | `Name`, `Shorthand`, `Usage`, `DefValue` (string), `Hidden`, typed value | `struct Flag` with `value: FlagValue` (`Variant[Bool, Int, Float64, String, StringList, Duration]`) |
| `pflag.FlagSet` | Local + persistent flags, sorted visit | `struct FlagSet` (`List[Flag]`, name/shorthand index `Dict[String, Int]`) |
| `RunE func(*Command, []string) error` | Handler closure | `fn(ctx: RunContext) raises` function pointer (no captured state; state flows through `RunContext.flags`/`args`) |
| `context.Context` | Cancellation | `struct CancelToken` (atomic flag set by signal handler) inside `RunContext` |
| `fang.Option` (functional option) | Configure settings | `struct Settings` builder with chained `fn with_x(owned self, ...) -> Self` methods |
| `fang.ErrorHandler` | `func(w, Styles, error)` | trait `ErrorHandler` or `fn(mut w: Writer, styles: Styles, err: CliError)` pointer |
| `fang.HelpSectionsFunc` | `func(*Command) []HelpSection` | `fn(cmd: Command) -> List[HelpSection]` pointer, `Optional` |
| `fang.ColorSchemeFunc` | `func(LightDarkFunc) ColorScheme` | `fn(is_dark: Bool) -> ColorScheme` (LightDarkFunc collapses to a Bool + helper `ld(light, dark)`) |
| `fang.ColorScheme` | 16 `color.Color` slots, `ErrorHeader [2]` | `struct ColorScheme` of lipgloss `Color` (with a `NoColor` value) |
| `fang.Styles`, `Codeblock`, `Program` | Prebuilt lipgloss styles | Same structs, fields of lipgloss `Style` |
| `error` | Error values; usage errors detected by message prefix | `struct CliError(kind: ErrorKind, message: String)`; `kind` makes prefix sniffing unnecessary, but `message` text MUST match cobra's |

Go idioms needing redesign:

- **Closures in `RunE`/options**: Mojo function pointers cannot be stored with captured state
  portably (inferred). Use plain `fn` pointers; user state is passed through typed flag lookups
  (`ctx.flags.get_string("name")`) rather than captured `&var` bindings as pflag does
  (`StringVar(&foo, ...)`).
- **Functional options**: replace with a value-type `Settings` builder.
- **Interfaces/`any` (`io.Writer`, `color.Color`)**: a `Writer` trait (`write(s: String)`) with
  `StdoutWriter`, `StderrWriter`, `StringWriter` (tests) impls, plus `is_terminal() -> Bool`.
- **`sync.OnceValue` width**: compute once in `execute()` and store in the render context
  (makes tests independent of process-global caching).
- **`signal.NotifyContext` + goroutines**: install a libc `sigaction` handler that sets an atomic
  flag; handlers poll `ctx.cancelled()`. No threads required.
- **`iter.Seq2`**: use `List[Tuple[String, String]]`.

## 3. Mojo API sketch

### 3.1 Fang layer

```mojo
from charm.cli import Command, CliError, Writer
from charm.lipgloss import Style, Color

struct HelpItem(Copyable, Movable):
    var name: String
    var description: String

struct HelpSection(Copyable, Movable):
    var title: String
    var items: List[HelpItem]
    var text: String

struct ColorScheme(Copyable, Movable):
    var base: Color
    var title: Color
    var description: Color
    var codeblock: Color
    var program: Color
    var dimmed_argument: Color
    var comment: Color
    var flag: Color
    var flag_default: Color
    var command: Color
    var quoted_string: Color
    var argument: Color
    var help: Color
    var dash: Color
    var error_header_fg: Color
    var error_header_bg: Color
    var error_details: Color

alias ColorSchemeFn = fn(is_dark: Bool) -> ColorScheme
alias ErrorHandlerFn = fn(mut w: Writer, styles: Styles, err: CliError)
alias HelpSectionsFn = fn(cmd: Command) -> List[HelpSection]

struct Settings(Copyable, Movable):
    var completions: Bool          # default True
    var manpages: Bool             # default True
    var skip_version: Bool         # default False
    var version: String
    var commit: String
    var colorscheme: ColorSchemeFn # default default_color_scheme
    var err_handler: ErrorHandlerFn  # default default_error_handler
    var help_sections: Optional[HelpSectionsFn]
    var signals: List[Int32]

    fn __init__(out self): ...
    fn without_completions(owned self) -> Self: ...
    fn without_manpage(owned self) -> Self: ...
    fn without_version(owned self) -> Self: ...
    fn with_version(owned self, v: String) -> Self: ...
    fn with_commit(owned self, c: String) -> Self: ...
    fn with_color_scheme(owned self, f: ColorSchemeFn) -> Self: ...
    fn with_error_handler(owned self, f: ErrorHandlerFn) -> Self: ...
    fn with_help_sections(owned self, f: HelpSectionsFn) -> Self: ...
    fn with_notify_signals(owned self, *sigs: Int32) -> Self: ...

fn execute(mut root: Command, settings: Settings = Settings(),
           args: Optional[List[String]] = None) raises -> None:
    """Raises the CliError after the error handler printed it (mirrors Go returning err)."""

fn default_color_scheme(is_dark: Bool) -> ColorScheme: ...
fn ansi_color_scheme(is_dark: Bool) -> ColorScheme: ...
fn default_error_handler(mut w: Writer, styles: Styles, err: CliError): ...
fn make_styles(cs: ColorScheme, width: Int) -> Styles: ...
fn title_first_word(s: String) -> String: ...
fn render_help(cmd: Command, mut w: Writer, styles: Styles, width: Int,
               sections: List[HelpSection]): ...
```

### 3.2 Minimal command/flag layer (`charm.cli`): superseded by 09-cobra.md and 10-pflag.md

```mojo
@value
struct FlagKind:  # closed set; extendable later
    alias BOOL = 0; alias INT = 1; alias FLOAT = 2; alias STRING = 3
    alias STRING_LIST = 4; alias DURATION = 5; alias COUNT = 6
    var v: Int

alias FlagValue = Variant[Bool, Int, Float64, String, List[String]]

struct Flag(Copyable, Movable):
    var name: String          # long name, without "--"
    var shorthand: String     # "" or exactly one ASCII char
    var usage: String
    var kind: FlagKind
    var value: FlagValue
    var def_value: String     # textual default, pflag formatting rules (CLI-228; help rendering CLI-162, CLI-163)
    var hidden: Bool
    var changed: Bool
    var no_opt_def_val: String  # value when given without "=" ("true" for bool)
    var required: Bool
    var persistent: Bool

struct FlagSet(Copyable, Movable):
    fn bool(mut self, name: String, short: String, default: Bool, usage: String): ...
    fn int(mut self, name: String, short: String, default: Int, usage: String): ...
    fn float64(mut self, ...): ...
    fn string(mut self, ...): ...
    fn string_slice(mut self, ...): ...
    fn mark_hidden(mut self, name: String) raises: ...
    fn get_bool(self, name: String) raises -> Bool: ...
    fn get_string(self, name: String) raises -> String: ...
    # ... get_int, get_float64, get_string_slice, changed(name)
    fn sorted(self) -> List[Flag]: ...  # lexicographic by name (pflag VisitAll order)

struct ArgsRule(Copyable, Movable):
    # NoArgs, ArbitraryArgs, ExactArgs(n), MinimumNArgs(n), MaximumNArgs(n), RangeArgs(a,b),
    # OnlyValidArgs (against valid_args)
    var kind: Int; var a: Int; var b: Int

struct RunContext:
    var command_path: List[String]
    var args: List[String]
    var flags: FlagSet          # merged local + inherited persistent
    var out: Writer
    var err: Writer
    var cancel: CancelToken
    fn cancelled(self) -> Bool: ...

alias RunFn = fn(mut ctx: RunContext) raises -> None

struct Command(Copyable, Movable):
    var use: String; var short: String; var long: String; var example: String
    var aliases: List[String]; var group_id: String; var hidden: Bool
    var version: String
    var args: ArgsRule; var valid_args: List[String]
    var run: Optional[RunFn]
    var flags: FlagSet; var persistent_flags: FlagSet
    var groups: List[Group]
    var commands: List[Command]
    var disable_default_completion_cmd: Bool
    var disable_flags_in_use_line: Bool

    fn name(self) -> String: ...           # first field of `use`
    fn use_line(self, parent_path: String) -> String: ...
    fn add_command(mut self, owned c: Command): ...
    fn add_group(mut self, g: Group): ...
    fn runnable(self) -> Bool: ...
    fn is_available(self) -> Bool: ...
    fn has_available_subcommands(self) -> Bool: ...
    fn execute(mut self, args: List[String], mut out: Writer, mut err: Writer) raises: ...

fn gen_bash_completion(root: Command) -> String: ...
fn gen_zsh_completion(root: Command) -> String: ...
fn gen_fish_completion(root: Command) -> String: ...
fn gen_powershell_completion(root: Command) -> String: ...
fn gen_man_page(root: Command, section: Int = 1) -> String: ...  # roff
```

Ownership note: Go builds the tree with pointers and walks `Parent()`. In Mojo, keep the tree
owned top-down and resolve a command by a `List[Int]` index path during traversal, passing the
ancestor chain explicitly to `use_line`, persistent-flag merging and help (inferred design).

### 3.3 Evaluation: existing Mojo CLI libraries (inferred, unverified)

- `thatstoasty/prism` is, to the author's knowledge, a cobra-inspired Mojo command library
  (commands, subcommands, persistent flags, arg validators). Its maintenance status against
  Mojo 1.x and its exact behaviors could not be checked here (no network fetch done).
- `mojo-argparse`-style projects exist in the community (inferred).
- Mojo stdlib provides only `sys.argv()` (inferred for current version).

*Superseded 2026-11-18: cobra and pflag are ported (09, 10).* Original recommendation: write `charm.cli` from scratch per section 3.2. The needed subset is small,
fang's goldens pin cobra's exact strings (help text of built-in flags, error messages, ordering),
and PLAN.md already treats external repos as references, not dependencies. Re-evaluate prism as
a reference implementation only.

## 4. Requirements

Citation shorthand: `fang.go#Lx` etc. are links to `https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/...`. Goldens are under
`testdata/TestSetup/`; all goldens were produced with `__FANG_TEST_WIDTH=45` and output written
to an in-memory buffer (non-TTY, so no ANSI escapes) ([fang_test.go#L355-L375](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang_test.go#L355-L375)).

### 4.1 Execute / wiring

- CLI-001 MUST: `execute` defaults: man pages on, completions on, version on, default color scheme, default error handler, no help sections, no signals. [fang.go#L137-L142](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L137-L142)
- CLI-002 MUST: Settings are applied in order; later settings override earlier ones. [fang.go#L144-L146](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L144-L146)
- CLI-003 MUST: Before running, attempt to enable VT processing on stdout and stderr when they are Windows console TTYs; failures are ignored; no-op elsewhere. [fang.go#L148-L154](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L148-L154), [fang_other.go#L10](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang_other.go#L10), [fang_windows.go#L14-L30](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang_windows.go#L14-L30)
- CLI-004 MUST: Usage output on error is suppressed (root `SilenceUsage`), and the parser itself never prints errors (root `SilenceErrors`); only the error handler prints. [fang.go#L161-L162](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L161-L162)
- CLI-005 MUST: The styled help renderer replaces default help for the root and, by inheritance, all subcommands (including built-in `help`, `completion`, `man`). [fang.go#L166](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L166), golden [complete/man.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/complete/man.golden)
- CLI-006 MUST: Help is written to the command's stdout writer through a color-profile writer built from the process environment; errors go to the root's stderr writer through a color-profile writer. [fang.go#L157](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L157), [fang.go#L200](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L200)
- CLI-007 MUST: When execution fails, call the error handler exactly once with styles built from the color scheme, then return/raise the same error unchanged (caller decides exit code). [fang.go#L199-L203](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L199-L203)
- CLI-008 MUST: On success, nothing extra is written and no error is returned. [fang.go#L204](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L204)
- CLI-009 MUST: Styles (including color scheme light/dark resolution) are built lazily at help/error time, not at `execute` start. [fang.go#L156-L159](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L156-L159), [fang.go#L201](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L201)
- CLI-010 SHOULD: Tests can inject args, stdout and stderr writers (cobra `SetArgs/SetOut/SetErr`). [fang_test.go#L368-L371](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang_test.go#L368-L371)

### 4.2 Version / build info

- CLI-020 MUST: Unless `without_version`, set the root version string, which enables a `--version` flag with shorthand `-v` on the root only. [fang.go#L163-L165](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L163-L165), golden [simple/help.golden#L14](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L14), [complete/man.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/complete/man.golden) (no `-v` on subcommand)
- CLI-021 MUST: `--version` prints exactly `<root name> version <version>\n` to stdout and exits successfully. golden [simple/version.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/version.golden)
- CLI-022 MUST: If `with_version` is empty, fall back to build info: if available and has a module checksum, use its version and the `vcs.revision` setting as commit; otherwise version is `unknown (built from source)`. [fang.go#L207-L217](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L207-L217), golden [simple/version.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/version.golden)
- CLI-023 MUST: If commit length >= 7, append ` (` + first 7 chars + `)`; shorter commits are ignored. [fang.go#L19](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L19), [fang.go#L218-L220](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L218-L220), golden [with_version_and_hash/version.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_version_and_hash/version.golden) (`aaabbb` -> `simple version v1.2.3`)
- CLI-024 MUST: An explicit commit is used when an explicit version is given; when falling back to build info, the build-info revision replaces it; when there is no build info, the explicit commit still applies to `unknown (built from source)`. [fang.go#L208-L220](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L208-L220)
- CLI-025 MUST: Mojo has no `debug.ReadBuildInfo`; the Mojo port MUST obtain build info from compile-time defines (e.g. `-D CHARM_VERSION=... -D CHARM_COMMIT=...`) and treat "no defines" as "no build info" (inferred mapping).
- CLI-026 MUST: With `without_version`, `--version` is an unknown flag error: golden shows `Unknown flag: --version.` plus the usage hint. golden [without_version.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/without_version.golden)
- CLI-027 SHOULD: The version flag's help text is `version for <name>` (rendered `Version for simple`). golden [simple/help.golden#L14](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L14)
- CLI-028 SHOULD: If `-v` is already used by a user flag, `--version` is added without a shorthand (cobra behavior, inferred).

### 4.3 Man pages

- CLI-040 MUST: Unless `without_manpage`, add a hidden subcommand `man`, short `Generates manpages`, no positional args allowed, flags not shown in use line. [fang.go#L168-L175](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L168-L175)
- CLI-041 MUST: `man` writes one roff page, section 1, for the whole root tree (all subcommands in one page) to the process stdout (note: not the command's configured writer). [fang.go#L176-L185](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L176-L185), [README.md#L29-L37](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/README.md#L29-L37)
- CLI-042 MUST: `man` is hidden: absent from the COMMANDS list. golden [complete/help.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/complete/help.golden)
- CLI-043 MUST: `man -h` renders styled help for `man`, with usage `simple man [--flags]` and only `-h --help  Help for man`. golden [complete/man.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/complete/man.golden)
- CLI-044 MUST: Errors from page generation are propagated to the error handler. [fang.go#L177-L184](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L177-L184)
- CLI-045 SHOULD: The roff page contains NAME (`<name> - <short>`), SYNOPSIS, DESCRIPTION (long), OPTIONS (all non-hidden flags, `-s, --long` with usage and default), COMMANDS (each non-hidden subcommand recursively with its flags), and an AUTHOR/HISTORY-free footer, matching mango-cobra v1.2.0 output (inferred; verify with upstream-generated goldens per section 5).
- CLI-046 MUST: roff output escapes `-` as `\-`, leading `.`/`'` on lines, and backslashes (inferred from roff conventions).
- CLI-047 MAY: Ignore `testdata/TestSetup/without_manpage/man.golden`: its test is skipped and its contents (`Unknown flag: --asdf.` / `Try --help for usage details.`) do not match current code; it is a stale artifact. [fang_test.go#L80-L97](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang_test.go#L80-L97), [without_manpage/man.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/without_manpage/man.golden)

### 4.4 Completions

- CLI-060 MUST: By default the root gains a `completion` command (`Generate the autocompletion script for the specified shell`) listed with use `completion [command]`. golden [simple/help.golden#L8](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L8)
- CLI-061 MUST: `without_completions` removes the default completion command; then `completion` is absent from help and root usage drops `[command]` if no other available subcommands exist. [fang.go#L189-L191](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L189-L191), golden [without_completions/help.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/without_completions/help.golden)
- CLI-062 MUST: The completion command has subcommands `bash`, `zsh`, `fish`, `powershell`, each printing a script to stdout (cobra behavior, inferred).
- CLI-063 MUST: A hidden `__complete` command (plus `__completeNoDesc`) returns candidates for a partial command line, one per line as `value\tdescription`, followed by `:<directive>` (cobra protocol, inferred); generated scripts call it. Candidates: non-hidden subcommand names/aliases, flag names (`--long`, `-s`) when the word starts with `-`, and `valid_args`.
- CLI-064 MUST: Completion scripts come from the cobra port (09-cobra.md), adapted from cobra's templates with Apache-2.0 attribution (decided 2026-11-18, open question 1).
- CLI-065 MAY: Support `no-descriptions` flag on per-shell completion commands (inferred, cobra).

### 4.5 Signals / cancellation

- CLI-080 MUST: With `with_notify_signals(sigs...)` non-empty, the run context is cancelled when any of those signals arrives; the handler is uninstalled (signals restored to default) when `execute` returns. [fang.go#L193-L197](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L193-L197)
- CLI-081 MUST: With no signals configured, no signal handlers are installed and the default disposition applies (process dies on SIGINT). [fang.go#L193](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L193)
- CLI-082 MUST: Cancellation is cooperative: `ctx.cancelled()` becomes true; the command's run fn decides how to stop. Its returned error flows through the error handler like any other (inferred from Go context semantics).
- CLI-083 SHOULD: After the first notified signal, a second identical signal SHOULD NOT be swallowed silently forever; Go's `NotifyContext` stops delivering after cancel only when `stop` is called (inferred). Mojo port: keep catching until `execute` returns, document it.

### 4.6 Color schemes and theming

- CLI-100 MUST: `ColorScheme` has the 17 slots listed in section 3.1 (Go's `ErrorHeader [2]` split into fg/bg). [theme.go#L17-L34](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L17-L34)
- CLI-101 MUST: Light/dark: `is_dark` is false unless stdout is a TTY, in which case background detection (query via stdin/stdout) decides. [theme.go#L116-L122](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L116-L122)
- CLI-102 MUST: Default scheme values (light, dark): Base (Charcoal, Ash); Title Charple (both); Codeblock (Salt, `#2F2E36`); Program (Malibu, Guppy); Command (Pony, Cheeky); DimmedArgument (Squid, Oyster); Comment (Squid, `#747282`); Flag (`#0CB37F`, Guac); Argument (Charcoal, Ash); Description (Charcoal, Ash); FlagDefault (Smoke, Squid); QuotedString (Coral, Salmon); ErrorHeader fg Butter, bg Cherry; Help, Dash, ErrorDetails unset (NoColor). Named colors resolve via the charmtone palette. [theme.go#L44-L63](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L44-L63)
- CLI-103 MUST: ANSI scheme: base = (Black, White); Title Blue; Description base; Comment (BrightWhite, BrightBlack); Flag Magenta; FlagDefault BrightMagenta; Command Cyan; QuotedString Green; Argument/Help/Dash base; ErrorHeader (Black fg, Red bg); ErrorDetails Red; Codeblock, Program, DimmedArgument unset. [theme.go#L66-L83](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L66-L83)
- CLI-104 MUST: Unset colors render as no color (no SGR emitted) in every style that uses them. [theme.go#L66-L83](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L66-L83)
- CLI-105 MUST: `make_styles` builds exactly: Text = fg Base; Title = bold, fg Title, uppercase transform, padding (1,0), margin (0,2); FlagDescription = fg Description + `title_first_word` transform; FlagDefault = fg FlagDefault; Codeblock.Base = bg Codeblock, fg Base, margin-left 2, padding (1,2); Codeblock.Text = bg Codeblock; Codeblock.Comment = bg Codeblock fg Comment; Codeblock.Program.* = bg Codeblock + fg of matching slot; Program.* = fg of matching slot (no bg); Span = bg Codeblock; ErrorText = margin-left 2, width `W-4`, `title_first_word` transform; ErrorHeader = fg/bg ErrorHeader, bold, padding (0,1), margin 1 with margin-left 2, string `ERROR`. [theme.go#L124-L200](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L124-L200)
- CLI-106 MUST: Output passes through a color-profile writer: on non-TTY / NO_COLOR-style environments all SGR sequences are stripped; on lower profiles colors are downsampled. Goldens (non-TTY) contain zero escape bytes. [fang.go#L157](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L157), all goldens under [testdata/TestSetup](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup)
- CLI-107 MUST: `with_theme(ColorScheme)` (deprecated) is equivalent to a color-scheme fn that ignores `is_dark`; `default_theme(is_dark)` equals `default_color_scheme`. [fang.go#L84-L90](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang.go#L84-L90), [theme.go#L39-L41](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L39-L41)

### 4.7 `title_first_word`

All MUST, pinned by [theme_test.go#L12-L131](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme_test.go#L12-L131); implementation [theme.go#L202-L222](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L202-L222).

- CLI-120 MUST: Skip leading Unicode whitespace; the first word is the maximal run of non-whitespace runes; only that word is title-cased (first letter upper, remaining letters lower: `ABC def` -> `Abc def`, `ABC` -> `Abc`). [theme_test.go#L105-L113](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme_test.go#L105-L113)
- CLI-121 MUST: Preserve all whitespace exactly, including `\n`, `\t`, and leading mixed whitespace (`"\t\n  hello\tworld"` -> `"\t\n  Hello\tworld"`). [theme_test.go#L79-L83](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme_test.go#L79-L83)
- CLI-122 MUST: Empty string and whitespace-only strings are returned unchanged. [theme_test.go#L39-L48](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme_test.go#L39-L48)
- CLI-123 MUST: `error: something` -> `Error: something`; already-capitalized unchanged; `1234 world` unchanged; `- item` unchanged; `a cat` -> `A cat`; `été chaud` -> `Été chaud`; CJK words unchanged. [theme_test.go#L58-L123](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme_test.go#L58-L123)
- CLI-124 MUST: Title-casing follows `cases.Title(AmericanEnglish)` on the single word: the first cased letter is uppercased and subsequent letters lowercased; letters after an apostrophe within the word stay lowercase (`don't`->`Don't`) (inferred for non-tested cases). The Mojo port needs Unicode simple case mapping tables (Latin-1 + Latin Extended at minimum; full table SHOULD).
- CLI-125 SHOULD: Hyphenated/punctuated words: `pretty-print` -> `Pretty-Print` (x/text title-cases after `-`). golden [with_multiline_flag_descriptions/help.golden#L15](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_multiline_flag_descriptions/help.golden#L15)

### 4.8 Help layout (pinned by goldens; W = render width)

- CLI-140 MUST: Width W = `__FANG_TEST_WIDTH` env var if set (parsed int; non-numeric -> 0), else terminal columns of stdout capped at 120, else 120 when stdout is not a terminal. Computed once per process. [help.go#L30-L40](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L30-L40)
- CLI-141 MUST: Section order: (1) description, (2) USAGE, (3) EXAMPLES if any, (4) default command group `COMMANDS`, (5) each user group in `add_group` order, (6) FLAGS, (7) custom help sections in order, (8) one trailing empty line. [help.go#L42-L139](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L42-L139)
- CLI-142 MUST: Description is `long` if non-empty else `short`; if both empty, nothing (no leading blank line) is printed. Otherwise print an empty line, then the text with style Text, width W, padding-left 2 (each line padded to W columns with trailing spaces). The description is NOT title-cased. [help.go#L183-L189](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L183-L189), goldens [complete/help.golden#L1-L2](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/complete/help.golden#L1-L2) (45 cols), [simple/help.golden#L1](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L1), [with_subcommands/help-sub.golden#L2](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_subcommands/help-sub.golden#L2)
- CLI-143 MUST: Section titles render as three lines: blank line of width len+4, `  TITLE  ` (uppercased, margin 2 each side), blank line of width len+4 (from padding (1,0) inside margins, all spaces). E.g. `USAGE` -> lines of 9 spaces/`  USAGE  `/9 spaces. [theme.go#L128-L133](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme.go#L128-L133), golden [simple/help.golden#L1-L3](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L1-L3)
- CLI-144 MUST: Usage line (complete form) is built from the command's full use line (ancestor path + use): strip tokens `[args]`, `[flags]`, `[--flags]`, `[command]`; extract all remaining bracketed groups with greedy regex `(\[.*\])` as "other args"; trim; then emit: first word styled Program.Name, remaining path words styled Command, then ` [command]` if had `[command]` or has available subcommands, ` [args]` if had `[args]`, each other-arg group, then ` [--flags]` if had flag tokens or the command has any flags (local, persistent or inherited). [help.go#L193-L253](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L193-L253)
- CLI-145 MUST: The greedy bracket regex means `[a] [b]` is captured as one group `[a] [b]` (`simple [args] [something-else]` -> `simple [command] [args] [something-else] [--flags]`). [help.go#L191](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L191), golden [use_with_args/help.golden#L6-L7](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/use_with_args/help.golden#L6-L7)
- CLI-146 MUST: Available subcommand = not hidden and (runnable or has available subcommands) (cobra also excludes deprecated and, in some contexts, the help command; inferred). A non-runnable leaf like `sub2` is NOT available, so `sub1` usage has no `[command]`, while root shows `[command]` because `help`/`completion` are runnable. golden [with_subcommands/help-sub.golden#L6](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_subcommands/help-sub.golden#L6), [without_manpage/help.golden#L6](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/without_manpage/help.golden#L6) (cobra `IsAvailableCommand`, inferred for exact rule)
- CLI-147 MUST: Codeblock width = min(W - 4, maxContentWidth + 4) where maxContentWidth is the widest of usage line and example lines and 4 is Codeblock horizontal padding; content wraps (word-wrap, break after hyphen allowed) to width-4. [help.go#L47-L53](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L47-L53), golden [use_with_args/help.golden#L6-L7](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/use_with_args/help.golden#L6-L7) (`[something-` / `else] [--flags]`)
- CLI-148 MUST: When the output profile is Ascii or lower, or the codeblock background is NoColor, codeblock vertical padding is removed; otherwise it has one padded line above and below. [help.go#L55-L59](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L55-L59)
- CLI-149 MUST: Codeblock lines are: 2 spaces margin, 2 spaces padding, content, right-padded to block width, 2 spaces right padding; e.g. `    simple [command] [--flags]  ` (32 cols). golden [simple/help.golden#L5](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L5)
- CLI-150 MUST: Usage and examples share one block style (same width). [help.go#L61-L72](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L61-L72), golden [with_examples/help.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_examples/help.golden)
- CLI-151 MUST: Example lines wider than (block width - 4) are truncated with ANSI-aware truncation to that width using `…` as tail (tail counts toward width). golden [with_examples/help.golden#L14](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_examples/help.golden#L14) (`FOO=bar ZAZ="quoted value" example -…`)
- CLI-152 MUST: Examples: split `example` on `\n`; trim each line; drop the first and last lines only if empty; interior empty lines are kept (render as blank block rows). [help.go#L257-L275](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L257-L275), golden [with_examples/help.golden#L11-L15](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_examples/help.golden#L11-L15)
- CLI-153 MUST: A line following a line ending in `\` or `|` (line length > 1) is indented by two spaces. golden [with_examples/help.golden#L29-L31](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_examples/help.golden#L29-L31), [with_examples/help.golden#L48-L50](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_examples/help.golden#L48-L50)
- CLI-154 MUST: Example line highlighting (only visible with color): lines starting `# ` -> Comment style whole line; tokens split by whitespace and rejoined with single spaces (DimmedArgument); `\` at end, `|`, `||`, `-`, `&`, `&&` -> DimmedArgument; tokens starting with `>`, `<`, `&>`, `2>`, `1>`, `>>`, `2>>` are redirects -> DimmedArgument and the next token too; before the program name is seen, `K=V` -> Flag(`K=`)+Argument/QuotedString(`V`); the root name or a root alias -> Program.Name; tokens that resolve to a subcommand via traversal of the clean (non-flag, non-quoted) args so far -> Command; quoted spans (start `"`/`'` until a token ending in a quote) -> QuotedString; `--k=v` -> Flag(`--k=`)+Argument(`v`); other flags -> Flag; anything else -> Argument. [help.go#L277-L395](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L277-L395)
- CLI-155 MUST: Whitespace normalization in examples: runs of spaces between tokens collapse to one space (`strings.Fields`). [help.go#L289-L305](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L289-L305)
- CLI-156 MUST: Command rows: for every non-hidden direct child in definition order (cobra sorts children by name by default, inferred: `completion`, `help`, `sub-cmd` appear alphabetically), key = non-complete usage (use string with `[command]` appended if it has available subcommands, `[args]`, other bracket groups, `[--flags]` only if its use string literally contained a flags token); value = Short with FlagDescription style. Hidden check only; non-runnable children ARE listed. [help.go#L447-L464](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L447-L464), golden [with_subcommands/help.golden#L10](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_subcommands/help.golden#L10) (`sub1`), [with_subcommands/help-sub.golden#L14](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_subcommands/help-sub.golden#L14) (`sub2 [args]`)
- CLI-157 MUST: Built-in rows: `completion [command]  Generate the autocompletion script for the specified shell` and `help [command]        Help about any command`; lines are not wrapped to W. golden [simple/help.golden#L8-L9](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L8-L9)
- CLI-158 MUST: Groups: default group (empty id) titled `commands` first, then user groups in `add_group` order with their titles uppercased; a group with no visible commands is skipped entirely (no title). Rows within a group follow the global command order. [help.go#L466-L476](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L466-L476), [help.go#L90-L106](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L90-L106), golden [with_command_groups/help.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_command_groups/help.golden)
- CLI-159 MUST: Flag rows: the command's full flag set (local + inherited persistent) in lexicographic name order, hidden flags skipped; key `-s --name` if shorthand else `--name`. golden [with_flags/help.golden#L13-L27](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_flags/help.golden#L13-L27) (`hidden`/`-z` absent)
- CLI-160 MUST: Built-in `-h --help` flag with usage `help for <name>` appears on every command; it sorts by name `help`. golden [with_flags/help.golden#L19](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_flags/help.golden#L19)
- CLI-161 MUST: Flag description: split usage on `\n`; empty lines stay empty; line 0 rendered with FlagDescription (title-cased first word); later lines with FlagDescription minus transform; then joined by `\n`. golden [with_multiline_flag_descriptions/help.golden#L15-L20](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_multiline_flag_descriptions/help.golden#L15-L20)
- CLI-162 MUST: Default suffix ` (<DefValue>)` in FlagDefault style is appended unless DefValue is `""`, `false`, `0`, or `[]`; it is appended after the last line of a multi-line description. Defaults: float 10 -> `10`, bool true -> `true`, int 10 -> `10`. golden [with_flags/help.golden#L14-L27](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_flags/help.golden#L14-L27), [with_multiline_flag_descriptions/help.golden#L20](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_multiline_flag_descriptions/help.golden#L20) (`(table)`)
- CLI-163 MUST: Float defaults format like Go `strconv.FormatFloat(v,'g',-1,64)` (`0` for 0.0, `10` for 10.0, `1.5`), so `0.0` is suppressed by the `0` rule. golden [with_flags/help.golden#L16-L18](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_flags/help.golden#L16-L18) (pflag formatting inferred)
- CLI-164 MUST: Empty usage yields an empty description; the row is `    --no-help` followed by padding spaces to the column (trailing spaces kept). golden [with_flags/help.golden#L24](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_flags/help.golden#L24)
- CLI-165 MUST: Column alignment: space = max(10, max over all command keys, flag keys and custom-section item keys of (display width + 2)), shared across all tables of one help page. Row = 4 spaces + key + (space - width(key)) spaces + description. [help.go#L478-L499](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L478-L499), [help.go#L88](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L88), golden [without_manpage/help.golden#L10-L11](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/without_manpage/help.golden#L10-L11) (`-v --version` + 2)
- CLI-166 MUST: Multi-line descriptions are joined horizontally with the key column: continuation lines are indented to the description column, and every line of the joined block is right-padded with spaces to the widest line (lipgloss JoinHorizontal). golden [with_multiline_flag_descriptions/help.golden#L15-L20](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_multiline_flag_descriptions/help.golden#L15-L20)
- CLI-167 MUST: Table rows are not wrapped or truncated to W (lines may exceed W). golden [simple/help.golden#L8](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L8) (84 cols at W=45)
- CLI-168 MUST: Custom help sections are obtained per rendered command; sections with no items and no text are skipped; with items -> titled table (names in Program.Flag style, descriptions FlagDescription); without items -> title only; then non-empty text rendered with Text style, width W, padding-left 4. golden [with_help_sections.golden#L18-L23](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_help_sections.golden#L18-L23), [help.go#L78-L136](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L78-L136)
- CLI-169 MUST: Custom section item names participate in the shared column width. [help.go#L82-L87](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L82-L87)
- CLI-170 MUST: Help on a subcommand uses the full path in usage (`simple sub1 sub2 [args] [--flags]`) and that subcommand's own examples/commands/flags. golden [with_subcommands/help-sub-sub.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_subcommands/help-sub-sub.golden)
- CLI-171 MUST: Width measurement everywhere is ANSI-aware display width (wide/CJK = 2, combining = 0). [help.go#L49-L51](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L49-L51)

### 4.9 Errors

- CLI-190 MUST: Default error handler: if the writer is a file that is not a terminal, print `err.message + "\n"` with no styling. [help.go#L142-L150](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L142-L150)
- CLI-191 MUST: Otherwise (TTY, or a non-file writer such as an in-memory buffer) print: ErrorHeader (`ERROR` with margins: a 10-space line, `   ERROR  `, a 10-space line), then ErrorText of `message + "."` (margin-left 2, width W-4, title-first-word), then an empty line. golden [simple/error.golden#L1-L5](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/error.golden#L1-L5)
- CLI-192 MUST: Error text is word-wrapped at W-4 and each line padded to W-4 plus 2-col left margin (43 cols at W=45). golden [simple/error.golden#L4](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/error.golden#L4)
- CLI-193 MUST: For usage errors print `  Try --help for usage.` then an empty line. golden [simple/error.golden#L6-L7](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/error.golden#L6-L7)
- CLI-194 MUST: Usage error = message starts with `flag needs an argument:`, `unknown flag:`, `unknown shorthand flag:`, `unknown command`, or `invalid argument`. In Mojo, set `ErrorKind.USAGE` for those parser errors AND keep a prefix fallback for user-raised errors. [help.go#L167-L181](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L167-L181), [error_test.go#L8-L27](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/error_test.go#L8-L27)
- CLI-195 MUST: Parser error messages match cobra/pflag text exactly, as specified in 09-cobra.md and 10-pflag.md (decided 2026-11-18, open question 2): `unknown flag: --x`, `unknown shorthand flag: 'x' in -x`, `flag needs an argument: --x` / `'x' in -x`, `invalid argument "v" for "--x" flag: <reason>`, `unknown command "nope" for "simple"`, `accepts N arg(s), received M`, `accepts at most N arg(s), received M`, `requires at least N arg(s), only received M`, `accepts between A and B arg(s), received M`, `unknown command "x" for "y"` for NoArgs with args on a command having subcommands. Pinned: golden [simple/error.golden#L4](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/error.golden#L4), [custom_error_handler.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/custom_error_handler.golden); others (inferred from cobra/pflag).
- CLI-196 MUST: A custom error handler fully replaces output: golden is exactly `Custom error handler: unknown command "nope" for "simple"\n`. golden [custom_error_handler.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/custom_error_handler.golden)
- CLI-197 MUST: Args on a non-runnable root with subcommands produce `unknown command "<arg>" for "<root>"` (not "accepts 0 args"). golden [custom_error_handler.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/custom_error_handler.golden)
- CLI-198 SHOULD: cobra appends `\nDid you mean this?\n\t<cmd>` suggestions (Levenshtein <= 2 or prefix) to unknown-command errors (inferred); render as part of the message.

### 4.10 Minimal parser (`charm.cli`) - cobra/pflag subset

*Superseded 2026-11-18:* these requirements are the subset of 09-cobra.md and 10-pflag.md that
fang's goldens exercise. Implement them through the cobra and pflag ports; where they conflict,
09/10 win.

Unless cited, these are (inferred) from cobra v1.9.1 / pflag v1.0.6 behavior and are what fang's
users rely on.

- CLI-220 MUST: Command tree with name = first whitespace-separated token of `use`; aliases resolve to the same command.
- CLI-221 MUST: Traversal: walk args left to right; non-flag tokens matching a child name/alias descend; flags may appear before subcommand names (flags are parsed against the final command's merged set); the first non-matching positional ends traversal.
- CLI-222 MUST: Long flags: `--name`, `--name=value`, `--name value` (non-bool); bool `--name` = true, `--name=false` allowed; `--name value` for bool does NOT consume value.
- CLI-223 MUST: Short flags: `-s`, `-s value`, `-svalue`, `-s=value`, combined bools `-abc`, last in cluster may take value (`-abs Becker`).
- CLI-224 MUST: `--` terminates flag parsing; the rest are positional args. A lone `-` is a positional.
- CLI-225 MUST: Interspersed flags and positionals allowed by default.
- CLI-226 MUST: Persistent flags defined on a command are available to all descendants and listed in their FLAGS; local flags are not inherited.
- CLI-227 MUST: Flag types: bool, int, float64, string, string list (repeatable and comma-separated), duration (`1h2m3s` style), count (`-vvv`). Invalid values produce `invalid argument` errors.
- CLI-228 MUST: Flag default text (`DefValue`): bool `true`/`false`, int decimal, float per CLI-163, string verbatim, string list `[a,b]` (empty `[]`), duration Go style (`0s`, `1m30s`).
- CLI-229 MUST: Auto-add `-h/--help` (bool, usage `help for <name>`) to every command; `-h`/`--help` anywhere triggers help for the resolved command and success exit, even when other flags/args are invalid for positional validation. golden [with_subcommands/help-sub-sub.golden](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_subcommands/help-sub-sub.golden)
- CLI-230 MUST: Auto-add a `help [command]` subcommand (short `Help about any command`) to roots that have subcommands; `help sub1 sub2` renders help for that path. golden [simple/help.golden#L9](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L9)
- CLI-231 MUST: Auto-add `completion` (CLI-060) only when the root has subcommands and it is not disabled (cobra default, inferred); fang roots always have `help`/`man` so it appears. golden [simple/help.golden#L8](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/simple/help.golden#L8)
- CLI-232 MUST: Positional validators: NoArgs, ArbitraryArgs (default), ExactArgs(n), MinimumNArgs(n), MaximumNArgs(n), RangeArgs(a,b), OnlyValidArgs, and combination (all must pass); a custom `fn(cmd, args) raises` MAY be supported.
- CLI-233 MUST: Running a non-runnable command with no args prints its help (exit success); with args -> unknown command error (CLI-197).
- CLI-234 MUST: Required flags: missing -> error `required flag(s) "a", "b" not set`.
- CLI-235 MUST: Hidden commands and hidden flags work when invoked but are omitted from help and completions.
- CLI-236 MUST: Children are listed in sorted name order by default (cobra `EnableCommandSorting`), groups preserve their command membership. golden [with_command_groups/help.golden#L8-L10](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/testdata/TestSetup/with_command_groups/help.golden#L8-L10)
- CLI-237 MUST: `use_line` = ancestor names joined by space + this command's `use`, with ` [flags]` appended when the command has flags and `use` does not already contain `[flags]` and flags-in-use-line are not disabled.
- CLI-238 SHOULD: Pre/post run hooks (persistent pre-run on ancestors) are supported via optional fn pointers.
- CLI-239 SHOULD: Unknown flags that look like negative numbers (`-1`) when a positional is expected SHOULD be treated as positionals only if the command opts in (pflag `ParseErrorsWhitelist`/`SetInterspersed`) (inferred; MAY defer).
- CLI-240 MUST: Flag name collisions (same long name or shorthand on a command and its inherited set) raise at definition/merge time, not silently.
- CLI-241 SHOULD: Unicode: flag/command names are ASCII; positional args and descriptions are arbitrary UTF-8 and rendering widths follow CLI-171.

## 5. Test plan

### 5.1 Golden tests (port all 46 goldens)

Process to (re)generate expected output from upstream Go (cannot run Go in this environment):

1. On a machine with Go >= 1.26, `git clone https://github.com/charmbracelet/fang && git checkout e4b230db8d1536e25c644d19431e777d1e209b69`.
2. `go test ./... -update` (x/exp/golden flag) regenerates `testdata/TestSetup/**`; diff against the committed ones (should be identical).
3. For colored goldens (not covered upstream), add a test that wraps the buffer so the
   colorprofile writer sees TrueColor (e.g. env `CLICOLOR_FORCE=1`, inferred) and capture output;
   repeat for ANSI256 / ANSI and with `is_dark` forced true/false via `with_color_scheme`
   ignoring detection. Store under `testdata/color/`.
4. For man pages, add a test calling `mango.NewManPage(1, root).Build(roff.NewDocument())` on the
   `with_flags`, `with_subcommands`, `with_examples` trees, write outputs as goldens.
5. For completions, run `<bin> completion {bash,zsh,fish,powershell}` and `__complete` with several
   partial lines; store outputs.
6. Copy goldens into the Mojo repo under `tests/cli/golden/` verbatim (byte-exact, trailing
   spaces significant; do not let editors strip them; add `.gitattributes` `-text`).

Mojo harness: `run_fang(root, args, settings, width=45) -> (stdout, stderr, error)` with
in-memory writers (non-TTY -> no ANSI, matching upstream) and width injected (CLI-140).

Upstream cases to port (from [fang_test.go#L15-L322](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/fang_test.go#L15-L322)); each `exercise`
runs `--nope-nope-nope` (error, stderr golden), `--version`, `--help` (stdout goldens):

| Case | Goldens |
|---|---|
| simple | simple/{error,help,version} |
| custom error handler (`nope`) | custom_error_handler |
| complete (+ `man -h`) | complete/{error,help,version,man} |
| use with args | use_with_args/* |
| without completions | without_completions/* (sub-test `completion` skipped upstream; port as an active test expecting unknown-command error) |
| without manpage | without_manpage/{error,help,version}; man.golden stale (CLI-047) - port as active test expecting `unknown command "man" for "simple"` |
| without version | without_version |
| with version and hash | with_version_and_hash/* |
| with flags | with_flags/* |
| with subcommands (+ help-sub, help-sub-sub) | with_subcommands/* |
| with command groups | with_command_groups/* |
| with help sections | with_help_sections |
| with examples | with_examples/* |
| with multiline flag descriptions | with_multiline_flag_descriptions/* |

### 5.2 Unit tests

- `title_first_word`: all 21 cases of [theme_test.go#L18-L123](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/theme_test.go#L18-L123) plus `pretty-print`.
- `is_usage_error`: 5 positive prefixes + 1 negative ([error_test.go](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/error_test.go)).
- `build_version`: (explicit v, no commit), (v, 6-char commit) -> no suffix, (v, 40-char) -> 7-char suffix, (no v, no build info) -> `unknown (built from source)`, (no v, no build info, commit) -> suffix.
- `style_usage`: tokens stripping, greedy bracket group, `[--flags]` added by flags presence.
- `calculate_space`: min 10, max+2, wide chars.
- Example tokenizer: assert the style class per token (expose a `classify_example(line) -> List[(token, class)]` for testing colorless) for every example line in the `with_examples` fixture.
- Parser: table tests for every CLI-22x rule and every error string in CLI-195.
- Flag default formatting (CLI-162/163/228).
- Color schemes: default/ansi values per slot for light and dark.

### 5.3 PTY / process tests

- TTY stderr: default error handler output is styled (contains SGR), non-TTY file stderr: plain `message\n` (CLI-190), via `script -qc` or Python pty driver.
- Width: run in a pty sized 80 and 200 columns -> W = 80 and 120.
- Background detection: pty driver answers OSC 11 query with light/dark color; assert chosen scheme colors.
- Signals: `with_notify_signals(SIGINT)`, run fn loops checking `ctx.cancelled()`; send SIGINT; assert graceful return and that handler is restored after `execute` (second program phase gets default disposition).
- Completion scripts: source the bash script in `bash --norc -i` under pty and test `TAB` completion of subcommands/flags (SHOULD).
- `man`: pipe output through `groff -man -Tutf8` (or `mandoc -T lint`) with zero warnings (SHOULD).

## 6. Non-goals / deferred, and open questions

Non-goals / deferred:

- Full cobra API (template-based help/usage, `SetUsageTemplate`, `TraverseChildren`, `FParseErrWhitelist`, `Deprecated`, `ValidArgsFunction` dynamic completion, `MarkFlagsMutuallyExclusive`, viper-style config). Defer.
- Markdown/YAML doc generators from cobra/doc. Non-goal.
- Per-command man pages (cobra/doc style); fang deliberately uses one page. Non-goal.
- Windows VT enabling (CLI-003): implement as no-op until Windows is a target.
- Python-facing API (per PLAN.md).

Open questions:

1. Completion compatibility: **decided 2026-11-18: port cobra.** The Mojo cobra speaks the
   `__complete` protocol and adapts cobra's shell scripts with Apache-2.0 attribution
   (09-cobra.md).
2. Cobra parity scope: **decided 2026-11-18: full cobra and pflag behaviour** as specified in
   09-cobra.md and 10-pflag.md, not only what fang's goldens pin.
3. Handler and state model without closures: is `fn(mut ctx: RunContext) raises` with typed flag
   lookups acceptable ergonomically, or should commands be a trait (`trait Runnable`) implemented
   by user structs holding their flag values (closer to pflag's `StringVar(&x)`)? Ties into the
   PLAN.md message-type spike. Related: should we adopt/evaluate `prism` (unverified) instead.

Further (lower priority) questions:

- Mango man-page exact format: no upstream golden exists (`complete/man.golden` is `man -h` help,
  not a page); requires generating one (section 5.1 step 4).
- `man` writes to process stdout instead of the command's writer (CLI-041): keep the quirk, or fix
  it so tests can capture output? Recommend fix (deviation noted).
- Unknown-flag error for `--version` without version vs. `-v` shorthand reuse when user defines `-v`.
- Unicode case mapping table size for `title_first_word` (full Unicode vs Latin subset).
