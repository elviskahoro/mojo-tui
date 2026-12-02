# 10 - pflag (spf13/pflag) spec for the Mojo port

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `github.com/spf13/pflag` (BSD-3-Clause) at commit
`d77ebfaebd65f3d860d1351b6b4b01827e54e8e5` (main HEAD, 2026-11-17: "Merge pull request #511 from
Rayan-and-beyond/fix/short-noopt-explicit-value"). All `pflag` citations are pinned to that commit.
Base URL: `https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/`.
Cobra citations are pinned to cobra `adbc8813901bba65827259daa8e22ff94ec1f30e`, fang citations to
fang `e4b230db8d1536e25c644d19431e777d1e209b69`.

Requirement prefix: `FLG-`.

Licensing: pflag is BSD-3-Clause. Per the 2026-11-18 decision, only cobra's completion scripts and
help/usage templates may be adapted verbatim. Everything in this package is written new from the
behaviour described here. Error-message strings are reproduced because they are user-visible
behaviour.

This spec replaces the "minimal parser" subset in 06-cli.md §3.2 and §4.10 (CLI-220..CLI-241).
Where they disagree, this spec wins (see §1.4).

---

## 1. Scope & upstream summary

pflag is a POSIX/GNU-style command-line flag parser: a superset of Go's `flag` package.
About 6.6k lines of Go source and 7.0k lines of tests. Main parts:

- **`FlagSet`**: a named set of flag definitions, plus the parse state (positional args,
  `--` position, the flags that were set) ([flag.go#L174-L210](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L174-L210)).
- **`Flag`**: a definition plus its state: `Name`, `Shorthand`, `Usage`, `Value`, `DefValue`,
  `Changed`, `NoOptDefVal`, `Deprecated`, `Hidden`, `ShorthandDeprecated`, `Annotations`
  ([flag.go#L212-L225](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L212-L225)).
- **`Value`**: the interface `String() / Set(string) error / Type() string`
  ([flag.go#L227-L233](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L227-L233)), plus the optional interfaces `SliceValue` ([flag.go#L235-L245](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L235-L245)) and
  `IsBoolFlag()` ([bool.go#L10-L20](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool.go#L10-L20)). There are 39 built-in implementations, one file per type.
- **Parsing**: long flags `--name[=v]`, shorthand clusters `-abc`, `-n5`, `-n 5`, `-n=5`. The
  `--` terminator. Interspersed or non-interspersed positionals. `NoOptDefVal` (a value used when
  the flag is given without one). Three policies for unknown flags. Three error-handling modes.
  Implicit `-h`/`--help` ([flag.go#L1069-L1339](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1069-L1339)).
- **Name normalization**: a pluggable function that maps the names users type to canonical
  names ([flag.go#L263-L298](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L263-L298)).
- **Help text**: `FlagUsages` / `FlagUsagesWrapped(cols)` render aligned two-column help, with
  back-quoted placeholder names, hiding of zero-value defaults, and word wrap
  ([flag.go#L614-L856](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L614-L856)).
- **Go `flag` interop** (`golangflag.go`), a process-global `CommandLine` set, and package-level
  wrapper functions.

Layering: pflag has no Charm dependencies, and it uses no terminal. It depends only on Go's standard
library: `strconv`, `time`, `net`, `encoding/csv`, `encoding/hex`, `encoding/base64` and `fmt`
quoting. The Mojo port needs those behaviours in a shared Go-compatibility module (§3.8). 05-log
needs them too (Go time layouts, LOG-159), as does 03-components (Go duration format,
CMP-TMR-008). The cobra port (09-cobra.md) sits on top. fang (06-cli.md) reads `Flag` fields
directly to render help ([fang/help.go#L396-L441](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L396-L441)).

### 1.1 Who uses what

| Consumer | pflag surface used |
|---|---|
| fang `evalFlags` | `VisitAll`, `Flag.Hidden`, `Shorthand`, `Name`, `Usage`, `DefValue` ([fang/help.go#L400-L437](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L400-L437)) |
| cobra parse | `Parse`, `ParseErrorsAllowlist`, `SetOutput`, `SetNormalizeFunc`, `SortFlags`, `AddFlagSet`, `Lookup`, `ShorthandLookup`, `NoOptDefVal`, `Changed`, `Annotations`, `ArgsLenAtDash` ([cobra/command.go#L654-L671](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L654-L671), [cobra/command.go#L1880-L1888](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1880-L1888), [cobra/command.go#L1905-L1918](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1905-L1918)) |
| cobra usage template | `FlagUsages` ([cobra/command.go#L1962](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1962)) |
| cobra completions | `NoOptDefVal`, `Annotations`, `ShorthandLookup` ([cobra/completions.go#L937-L941](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/completions.go#L937-L941)) |
| cobra root | merges the global `pflag.CommandLine` into root persistent flags ([cobra/command.go#L1918](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1918)) |

### 1.2 Version skew

fang pins pflag v1.0.6 ([fang/go.mod#L15](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/go.mod#L15)). Cobra HEAD pins v1.0.9 ([cobra/go.mod#L8](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/go.mod#L8)). This spec pins
pflag HEAD `d77ebfa`. Only the `v1.0.6` tag was fetched, so the changes below are cumulative from
v1.0.6 to `d77ebfa`. Which release (v1.0.7..v1.0.9 or later) introduced each change is unknown.

### 1.3 User-visible behaviour changes since v1.0.6 (from `git diff v1.0.6 HEAD`)

Impact on fang: **none of fang's current goldens change.** They exercise only
`unknown flag: --nope-nope-nope` (text unchanged) and the `DefValue` of bool/int/float/string flags
(formatting unchanged). The changes in **bold** are visible through fang in situations its goldens
don't cover.

| # | Change | Where | fang impact |
|---|---|---|---|
| 1 | **Invalid-value causes for scalar types are now short English text instead of raw Go errors.** bool: `must be true or false` (was `strconv.ParseBool: parsing "x": invalid syntax`). int*: `must be an integer`. uint*: `must be a non-negative integer`. float*: `must be a number`. duration: `must be a duration like "30s" or "5m"` (was `time: invalid duration "x"`). Count, slices, maps, ip and bytes still return raw errors. | [int.go#L16-L23](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int.go#L16-L23), [flag_test.go#L777-L809](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L777-L809) | fang prints `invalid argument "x" for "--n" flag: must be an integer.` (title-cased, with a period). A new error golden would differ from one made with v1.0.6. |
| 2 | **A shorthand with `NoOptDefVal` given alone (`-f x`) now consumes the next token as its value when that token doesn't start with `-` and the flag isn't bool-like.** This includes **count** flags: `-v file.txt` now fails with `invalid argument "file.txt" for "-v, --verbose" flag: strconv.ParseInt: parsing "file.txt": invalid syntax`, where v1.0.6 incremented the count and left `file.txt` as a positional. Cobra's command finder still assumes such flags take no value ([cobra/command.go#L691-L700](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L691-L700)). | [flag.go#L1196-L1202](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1196-L1202) | User-visible for any fang CLI with a count or optional-value shorthand flag. See Q1. |
| 3 | **A deprecation warning names the flag as typed** (alias before normalization): `Flag --dir has been deprecated, ...`. | [flag.go#L569-L571](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L569-L571), [flag_test.go#L1416-L1442](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1416-L1442) | cobra forwards the warning to stdout ([cobra/command.go#L1882-L1886](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1882-L1886)). |
| 4 | **Getters on undefined flags**: the error text is now `flag "x" does not exist` (was `flag accessed but not defined: x`). `GetTime` and `GetText` still use the old text. | [flag.go#L458-L462](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L458-L462), [time.go#L60-L64](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/time.go#L60-L64) | Visible when a `RunE` returns this error. |
| 5 | **`stringToString.String()` sorts keys**, and keeps trailing whitespace (`TrimSuffix("\n")` instead of `TrimSpace`). Before, the order was random. | [string_to_string.go#L76-L96](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string.go#L76-L96) | fang shows `DefValue` as `(a=1,b=2)`, which is now deterministic. |
| 6 | `stringToString.Set` rejects a second CSV record (`must be a single CSV record; quote fields containing newlines`). The first `Set` clears the default map in place. | [string_to_string.go#L26-L69](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string.go#L26-L69) | none |
| 7 | Bool flags in `FlagUsages` now render as `--name[=true\|false]`. Custom `IsBoolFlag` values get `NoOptDefVal="true"` automatically and render `[=true]`. | [flag.go#L797-L801](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L797-L801), [flag.go#L960-L962](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L960-L962) | Only cobra's default usage template. fang renders its own help, so none. |
| 8 | `FlagUsagesWrapped`: a word wider than the column goes on its own line and wrapping continues after it. When the width is too narrow, the original indent is kept (#501). | [flag.go#L702-L751](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L702-L751) | cobra default usage only |
| 9 | `defaultIsZeroValue` compares `DefValue` (not the current value) for unknown types, and treats every bool-like value the same way. | [flag.go#L614-L645](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L614-L645) | cobra default usage only |
| 10 | `ExitOnError`: errors go to `Output()` (was stdout) and are printed once (before, both `failf` and `Parse` printed them). `ErrHelp` exits 0. `fail` prints usage before the error. | [flag.go#L1015-L1022](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1015-L1022), [flag.go#L1328-L1333](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1328-L1333) | none (cobra uses `ContinueOnError`) |
| 11 | `Parse([])` now resets `Args()` (before, args from an earlier parse were kept). | [flag.go#L1313-L1317](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1313-L1317) | none |
| 12 | New: `UnknownFlagsHandling` with `PassUnknownFlagToArgs`; `ParseErrorsWhitelist` renamed to `ParseErrorsAllowlist` (old name kept as a deprecated alias). Cobra HEAD writes `ParseErrorsAllowlist`. | [flag.go#L140-L168](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L140-L168), [cobra/command.go#L1880](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1880) | none |
| 13 | New value types: `Func`, `BoolFunc`, `TextVar`, `Time`. New Go interop: `CopyToGoFlagSet`, `ParseSkippedFlags`. Typed error structs (`NotExistError`, ...) whose message text is unchanged. | [func.go#L1-L37](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/func.go#L1-L37), [errors.go#L1-L145](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L1-L145) | none |
| 14 | `uintSlice` accepts `0x`/`0o`/`0b` prefixes. `ipSlice` and `ipNetSlice` reject invalid entries in `Append`/`Replace`. `ParseIPv4Mask` rejects IPv6. `GetIP` on a nil default no longer errors. | [uint_slice.go#L22-L39](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/uint_slice.go#L22-L39), [ipmask.go#L55-L61](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipmask.go#L55-L61), [ip.go#L34-L43](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip.go#L34-L43) | none |

### 1.4 Relation to 06-cli.md §4.10

| 06 requirement | Replaced by | Note |
|---|---|---|
| CLI-222 long flags | FLG-090..FLG-097 | Agrees. |
| CLI-223 short flags | FLG-100..FLG-113 | Agrees. Adds the HEAD consumption rule for `NoOptDefVal` (FLG-103). |
| CLI-224 `--`, lone `-` | FLG-081, FLG-084 | Agrees. |
| CLI-225 interspersed | FLG-082, FLG-083 | Agrees. |
| CLI-227 flag types | FLG-170..FLG-227 | The full type set. |
| CLI-228 `DefValue` text | FLG-020, FLG-170..FLG-227 | Agrees. |
| CLI-235 hidden flags | FLG-052, FLG-053, FLG-242 | Agrees. |
| CLI-239 negative numbers | FLG-103, FLG-109 | No special case. `-1` is shorthand `1`. Required-value flags consume `-1` (`-n -1`, `--n -1`). |
| CLI-240 collisions raise | FLG-023..FLG-026, FLG-073 | **Conflict:** pflag's `AddFlagSet` silently skips a flag whose long name already exists (first definition wins). Only shorthand collisions raise. |
| CLI-241 ASCII names | FLG-024, FLG-028 | Shorthands are 1 byte. Long names are not validated. |

## 2. Concepts & key types

| Go | Role | Proposed Mojo shape |
|---|---|---|
| `*FlagSet` | Definitions + parse state | `struct FlagSet(Movable)`, owned by its command. Flags inside are shared handles. |
| `*Flag` (shared by pointer between sets via `AddFlagSet`) | Definition + state | `struct Flag` held as `FlagRef = ArcPointer[Flag]`, so mutations are visible in every set holding it (FLG-075) |
| `Value` interface (`any` implementations) | Dynamic typed value | **Closed** `FlagValue` = `Variant` of 39 built-in value structs + `AnyValue` (a type-erased custom value with a hand-written vtable). `trait Value` is the extension point (§3.2) |
| `boolFlag` interface (`IsBoolFlag`) | "Can be given without a value" | `Value.is_bool_flag() -> Bool` (default `False`) |
| `SliceValue` interface | Append/replace/get as strings | `trait SliceValue(Value)`, implemented by the 12 built-in slice kinds; custom values opt in |
| `StringVar(&x, ...)`, `String(...) *string` | Pointer binding | `Binding[T]` (shared `ArcPointer[T]` cell, same type as 04-forms §3.3). `string(...)` returns a new `Binding[String]`; `string_var(cell, ...)` binds a caller's cell |
| `GetString`, `GetInt8`, ... (40 getters) | Typed read with type check | One generic `get[K: Kind](name) raises -> K.Native` over zero-size kind markers (`KString`, `KInt8`, ...), plus thin named wrappers |
| `NormalizedName` + `func(*FlagSet, string) NormalizedName` | Name canonicalization | `alias NormalizeFn = fn(name: String) -> String` (no `FlagSet` argument; see §3.6) |
| `ErrorHandling` | Continue / Exit / Panic | `struct ErrorHandling` with aliases `CONTINUE_ON_ERROR`, `EXIT_ON_ERROR`, `PANIC_ON_ERROR` |
| `UnknownFlagsHandling`, `ParseErrorsAllowlist` | Unknown flag policy | Same names, snake_case; deprecated `ParseErrorsWhitelist` dropped (§6) |
| `NotExistError`, `ValueRequiredError`, `InvalidValueError`, `InvalidSyntaxError`, `ErrHelp` | Typed errors | One `struct FlagError` with a `kind` tag and the same accessors; `message()` reproduces upstream text |
| `Usage func()` closure field | Custom usage printer | `Optional[UsageFn]`, `alias UsageFn = fn(fs: FlagSet) -> None` |
| `Visit/VisitAll(func(*Flag))` | Iteration | `visit_all[f: fn(FlagRef) capturing -> None]()` parameter closure **and** `flags() -> List[FlagRef]` |
| `ParseAll(args, func(*Flag, string) error)` | Custom setter | `parse_all[cb: fn(FlagRef, String) capturing raises -> None](args)` |
| `Func(name, usage, func(string) error)` | Callback flags | `FuncValue` holding `fn(String) raises -> None` (no captures); stateful callbacks use a custom `Value` |
| `io.Writer` output | Messages, usage | `AnyWriter` from 05-log §3.5 / 06-cli `Writer` trait; `None` means stderr |
| `os.Exit`, `panic` | Error modes | `sys.exit(code)`; `abort(message)` (cannot be recovered, see FLG-135) |
| `goflag.*` interop, `-test.` skipping | Go-specific | Non-goal (FLG-261) |
| `CommandLine` global + package funcs | Process-global set | `command_line() -> ArcPointer[FlagSet]` lazily created (FLG-260, Q3) |

Go idioms that need a different design:

- **`any` / interfaces**: the built-in values form a closed `Variant`. A Go type switch (in
  `defaultIsZeroValue` or `CopyToGoFlagSet`, for example) becomes a `kind()` tag match. User
  types go through `AnyValue`. If Mojo gains existential trait objects, `AnyValue` can become
  `Box[dyn Value]` without changing the public API (inferred).
- **Pointer binding** (`&x`): a Go `*T` aliases the caller's variable. Mojo can't keep a mutable
  reference to a caller's local in a long-lived struct, so every built-in value lives in a
  `Binding[T]` cell. The user either gets the cell back or passes one in.
- **Shared `*Flag`**: cobra merges parent persistent flags into child sets with `AddFlagSet`. A
  parse on the child must update the parent's flag (value and `Changed`), so flags are
  `ArcPointer[Flag]`.
- **Panics at definition time** (redefinition, bad shorthand): these become `raises` on the
  definer functions. The upstream message is still written to `output()` first.
- **`(T, error)` returns**: getters use `raises`. `parse` returns `Optional[FlagError]` so the
  structured error doesn't depend on typed `raises` (inferred: typed raises may not be available,
  Q2).
- **Many typed definer and getter functions**: generic over a `Kind` trait with associated
  aliases. Mojo has keyword arguments and defaults, so the `P` variants (`IntP`, `IntVarP`)
  collapse into one function with `short: String = ""`.

## 3. Mojo API sketch

Package `pflag` (module path `charm/pflag/`, inferred naming). All code is a sketch. Mojo
features marked (inferred) need checking against the pinned Mojo version (PLAN.md: 1.0.0 / 1.2.0).

### 3.1 Bindings and kinds

```mojo
# Shared mutable cell. Same type as 04-forms §3.3 Binding[T]; define it once in a shared module.
struct Binding[T: Copyable & Movable](Copyable, Movable):
    var _cell: ArcPointer[T]
    fn __init__(out self, owned initial: T): ...
    fn __getitem__(ref self) -> ref [self._cell] T: ...      # read/write current value (inferred API)

# Zero-size kind markers. One per pflag Type() string.
trait Kind:
    alias Native: Copyable & Movable        # Mojo type of the value (associated alias, inferred support)
    alias TYPE_NAME: StaticString           # exact pflag Type() string
    @staticmethod
    fn make_value(cell: Binding[Self.Native]) -> FlagValue
    @staticmethod
    fn read(v: FlagValue) raises -> Self.Native     # getter semantics (FLG-231)

struct KBool(Kind):          alias Native = Bool;              alias TYPE_NAME = "bool"
struct KInt(Kind):           alias Native = Int;               alias TYPE_NAME = "int"
struct KInt8(Kind):          alias Native = Int8;              alias TYPE_NAME = "int8"
# KInt16 "int16", KInt32 "int32", KInt64 "int64",
# KUint (UInt) "uint", KUint8 "uint8", KUint16 "uint16", KUint32 "uint32", KUint64 "uint64",
# KFloat32 (Float32) "float32", KFloat64 (Float64) "float64", KString "string",
# KCount (Int) "count", KDuration (GoDuration) "duration",
# KIP (IP) "ip", KIPMask (IPMask) "ipMask", KIPNet (IPNet) "ipNet",
# KBytesHex (List[UInt8]) "bytesHex", KBytesBase64 (List[UInt8]) "bytesBase64",
# KTime (GoTime) "time",
# KBoolSlice "boolSlice", KIntSlice "intSlice", KInt32Slice "int32Slice", KInt64Slice "int64Slice",
# KUintSlice "uintSlice", KFloat32Slice "float32Slice", KFloat64Slice "float64Slice",
# KDurationSlice "durationSlice", KIPSlice "ipSlice", KIPNetSlice "ipNetSlice",
# KStringSlice "stringSlice", KStringArray "stringArray",
# KStringToString (Dict[String,String]) "stringToString",
# KStringToInt (Dict[String,Int]) "stringToInt", KStringToInt64 (Dict[String,Int64]) "stringToInt64"
# Func ("func") and BoolFunc ("boolfunc") have no Native/getter (callback only).
```

### 3.2 Values

```mojo
trait Value(Movable):
    fn set(mut self, text: String) raises       # raise Error(cause); the cause text appears after "flag: "
    fn string(self) -> String                   # also produces DefValue at definition time
    fn type_name(self) -> String
    fn is_bool_flag(self) -> Bool:              # default method (inferred: Mojo trait default impls)
        return False

trait SliceValue(Value):
    fn append(mut self, text: String) raises
    fn replace(mut self, texts: List[String]) raises
    fn get_slice(self) -> List[String]

# Built-in value structs. Each holds the user-visible cell plus kind-specific state.
struct BoolValue(Value):            var cell: Binding[Bool]
struct CountValue(Value):           var cell: Binding[Int]
struct SignedValue[dt: DType](Value):   var cell: Binding[Scalar[dt]]    # int8..int64
struct NativeIntValue(Value):       var cell: Binding[Int]
struct UnsignedValue[dt: DType](Value): var cell: Binding[Scalar[dt]]    # uint8..uint64
struct NativeUintValue(Value):      var cell: Binding[UInt]
struct FloatValue[dt: DType](Value):    var cell: Binding[Scalar[dt]]    # float32/float64
struct StringValue(Value):          var cell: Binding[String]
struct DurationValue(Value):        var cell: Binding[GoDuration]
struct IPValue(Value):              var cell: Binding[IP]
struct IPMaskValue(Value):          var cell: Binding[IPMask]
struct IPNetValue(Value):           var cell: Binding[IPNet]
struct BytesValue(Value):           var cell: Binding[List[UInt8]]; var base64: Bool
struct TimeValue(Value):            var cell: Binding[GoTime]; var formats: List[String]
struct ListValue[E: SliceElem](SliceValue):          # 12 instantiations, E encodes parse/format rules
    var cell: Binding[List[E.Native]]
    var changed: Bool                                # "first Set replaces default" (FLG-200)
struct MapValue[E: MapElem](Value):                  # stringToString / stringToInt / stringToInt64
    var cell: Binding[Dict[String, E.Native]]
    var changed: Bool
struct FuncValue(Value):            var callback: fn(String) raises -> None; var is_bool: Bool

# Type-erased user value: a hand-written vtable over a heap object (until Mojo has trait objects).
struct AnyValue(Copyable, Movable):
    var _obj: ArcPointer[_ErasedBox]        # owns the user's Binding[T]; frees it with T's destructor
    var _set: fn(OpaquePointer, String) raises -> None
    var _string: fn(OpaquePointer) -> String
    var _type_name: fn(OpaquePointer) -> String
    var _is_bool: fn(OpaquePointer) -> Bool
    var _slice: Optional[_SliceVTable]      # filled when T: SliceValue
    @staticmethod
    fn wrap[T: Value](cell: Binding[T]) -> AnyValue: ...

alias _Builtin = Variant[
    BoolValue, CountValue, NativeIntValue, SignedValue[DType.int8], SignedValue[DType.int16],
    SignedValue[DType.int32], SignedValue[DType.int64], NativeUintValue, UnsignedValue[DType.uint8],
    UnsignedValue[DType.uint16], UnsignedValue[DType.uint32], UnsignedValue[DType.uint64],
    FloatValue[DType.float32], FloatValue[DType.float64], StringValue, DurationValue,
    IPValue, IPMaskValue, IPNetValue, BytesValue, TimeValue,
    ListValue[EBool], ListValue[EInt], ListValue[EInt32], ListValue[EInt64], ListValue[EUint],
    ListValue[EFloat32], ListValue[EFloat64], ListValue[EDuration], ListValue[EIP], ListValue[EIPNet],
    ListValue[EStringCSV], ListValue[EStringRaw],
    MapValue[MString], MapValue[MInt], MapValue[MInt64], FuncValue, AnyValue]

struct FlagValue(Copyable, Movable, Value):     # dispatching wrapper
    var _v: _Builtin
    fn kind(self) -> ValueKind: ...             # closed tag; replaces Go type switches
    fn as_slice(mut self) -> Optional[SliceOps]: ...   # Some for the 12 slice kinds and AnyValue slices
```

### 3.3 Flag and FlagSet

```mojo
@fieldwise_init
struct Flag(Copyable, Movable):
    var name: String                 # normalized name
    var shorthand: String            # "" or exactly 1 byte
    var usage: String
    var value: FlagValue
    var def_value: String            # value.string() at definition
    var changed: Bool
    var no_opt_def_val: String
    var deprecated: String
    var hidden: Bool
    var shorthand_deprecated: String
    var annotations: Dict[String, List[String]]

alias FlagRef = ArcPointer[Flag]

@fieldwise_init
struct UnknownFlagsHandling(EqualityComparable, Copyable, Movable):
    var _v: UInt8
    alias ERROR_ON_UNKNOWN_FLAG = UnknownFlagsHandling(0)
    alias IGNORE_UNKNOWN_FLAG = UnknownFlagsHandling(1)
    alias PASS_UNKNOWN_FLAG_TO_ARGS = UnknownFlagsHandling(2)

@fieldwise_init
struct ParseErrorsAllowlist(Copyable, Movable):
    var unknown_flags: Bool                      # deprecated upstream; kept (FLG-120)
    var unknown_flags_handling: UnknownFlagsHandling

alias NormalizeFn = fn(name: String) -> String
alias UsageFn = fn(fs: FlagSet) -> None

struct FlagSet(Movable):
    var sort_flags: Bool
    var parse_errors_allowlist: ParseErrorsAllowlist
    var usage: Optional[UsageFn]
    var _name: String
    var _parsed: Bool
    var _formal: Dict[String, FlagRef]
    var _ordered_formal: List[FlagRef]
    var _actual: Dict[String, FlagRef]
    var _ordered_actual: List[FlagRef]
    var _shorthands: Dict[UInt8, FlagRef]
    var _args: List[String]
    var _args_len_at_dash: Int
    var _error_handling: ErrorHandling
    var _output: Optional[AnyWriter]
    var _interspersed: Bool
    var _normalize: Optional[NormalizeFn]

    fn __init__(out self, name: String, error_handling: ErrorHandling): ...
    fn init(mut self, name: String, error_handling: ErrorHandling): ...

    # generic definers (one implementation for all 37 valued kinds)
    fn add[K: Kind](mut self, name: String, default: K.Native, usage: String,
                    short: String = "") raises -> Binding[K.Native]: ...
    fn add_var[K: Kind](mut self, cell: Binding[K.Native], name: String, default: K.Native,
                        usage: String, short: String = "") raises -> FlagRef: ...
    # named wrappers, one per kind (generated): bool, bool_var, int, int_var, int8, ..., string_to_int64_var
    fn count(mut self, name: String, usage: String, short: String = "") raises -> Binding[Int]: ...
    fn time(mut self, name: String, default: GoTime, formats: List[String], usage: String,
            short: String = "") raises -> Binding[GoTime]: ...
    fn func(mut self, name: String, usage: String, callback: fn(String) raises -> None,
            short: String = "") raises: ...
    fn bool_func(mut self, name: String, usage: String, callback: fn(String) raises -> None,
                 short: String = "") raises: ...
    fn var[T: Value](mut self, cell: Binding[T], name: String, usage: String,
                     short: String = "") raises -> FlagRef: ...          # Var / VarP / VarPF
    fn add_flag(mut self, owned flag: Flag) raises -> FlagRef: ...
    fn add_flag_ref(mut self, flag: FlagRef) raises: ...                 # shares an existing flag
    fn add_flag_set(mut self, other: FlagSet) raises: ...

    # lookup / state
    fn lookup(self, name: String) -> Optional[FlagRef]: ...
    fn shorthand_lookup(self, name: String) raises -> Optional[FlagRef]: ...
    fn set(mut self, name: String, value: String) -> Optional[FlagError]: ...
    fn changed(self, name: String) -> Bool: ...
    fn set_annotation(mut self, name: String, key: String, values: List[String]) -> Optional[FlagError]: ...
    fn mark_deprecated(mut self, name: String, message: String) -> Optional[FlagError]: ...
    fn mark_shorthand_deprecated(mut self, name: String, message: String) -> Optional[FlagError]: ...
    fn mark_hidden(mut self, name: String) -> Optional[FlagError]: ...
    fn set_normalize_func(mut self, f: NormalizeFn) raises: ...
    fn normalize(self, name: String) -> String: ...                      # GetNormalizeFunc()(name)
    fn set_interspersed(mut self, b: Bool): ...
    fn set_output(mut self, w: Optional[AnyWriter]): ...
    fn output(self) -> AnyWriter: ...
    fn name(self) -> String: ...
    fn has_flags(self) -> Bool: ...
    fn has_available_flags(self) -> Bool: ...

    # parse
    fn parse(mut self, arguments: List[String]) -> Optional[FlagError]: ...
    fn parse_all[cb: fn(FlagRef, String) capturing raises -> None](
        mut self, arguments: List[String]) -> Optional[FlagError]: ...
    fn parsed(self) -> Bool: ...
    fn args(self) -> List[String]: ...
    fn arg(self, i: Int) -> String: ...
    fn n_arg(self) -> Int: ...
    fn n_flag(self) -> Int: ...
    fn args_len_at_dash(self) -> Int: ...

    # iteration
    fn flags(self) -> List[FlagRef]: ...            # VisitAll order
    fn set_flags(self) -> List[FlagRef]: ...        # Visit order
    fn visit_all[f: fn(FlagRef) capturing -> None](self): ...
    fn visit[f: fn(FlagRef) capturing -> None](self): ...

    # typed getters
    fn get[K: Kind](self, name: String) raises -> K.Native: ...
    # named wrappers: get_bool, get_int, ..., get_ipv4_mask, get_ip_net, get_bytes_hex, get_time, ...

    # usage
    fn flag_usages(self) -> String: ...
    fn flag_usages_wrapped(self, cols: Int) -> String: ...
    fn print_defaults(self): ...

fn unquote_usage(flag: Flag) -> Tuple[String, String]: ...   # (placeholder, usage)
fn parse_ipv4_mask(s: String) -> Optional[IPMask]: ...
fn command_line() -> ArcPointer[FlagSet]: ...               # FLG-260
```

### 3.4 Errors

```mojo
@fieldwise_init
struct FlagErrorKind(EqualityComparable, Copyable, Movable):
    var _v: UInt8
    alias NOT_EXIST = ...          # flag "x" does not exist
    alias NO_SUCH_FLAG = ...       # no such flag -x
    alias UNKNOWN_FLAG = ...       # unknown flag: --x
    alias UNKNOWN_SHORTHAND = ...  # unknown shorthand flag: 'x' in -xyz
    alias VALUE_REQUIRED = ...     # flag needs an argument: ...
    alias INVALID_VALUE = ...      # invalid argument "v" for "--x" flag: cause
    alias INVALID_SYNTAX = ...     # bad flag syntax: ---x
    alias HELP = ...               # pflag: help requested
    alias TYPE_MISMATCH = ...      # trying to get int value of flag of type duration
    alias NOT_DEFINED = ...        # flag accessed but not defined: x  (get_time only)
    alias DEPRECATION_MESSAGE = ...# deprecated message for flag "x" must be set
    alias CALLBACK = ...           # error raised by a parse_all callback (message passed through)

struct FlagError(Copyable, Movable, Writable):
    var kind: FlagErrorKind
    var name: String                 # GetSpecifiedName
    var specified_shorthands: String # GetSpecifiedShortnames
    var specified_flag: String       # GetSpecifiedFlag (INVALID_SYNTAX)
    var value: String                # GetValue (INVALID_VALUE)
    var cause: String                # Unwrap() text (INVALID_VALUE)
    var flag: Optional[FlagRef]      # GetFlag (VALUE_REQUIRED, INVALID_VALUE)
    var raw: String                  # message for CALLBACK
    fn message(self) -> String: ...  # exact upstream text (FLG-140..FLG-146)
    fn is_usage_error(self) -> Bool: ...   # feeds CLI-194
```

### 3.5 Example

```mojo
var fs = FlagSet("app", ErrorHandling.CONTINUE_ON_ERROR)
var verbose = fs.count("verbose", "verbosity", short="v")            # Binding[Int]
var name = fs.string("name", "world", "who to `greet`", short="n")   # Binding[String]
var port = Binding[Int](0)
_ = fs.int_var(port, "port", 8080, "listen port")
var level = Binding(MyLevel.INFO)                                    # MyLevel: Value
_ = fs.var(level, "level", "log `level`")
fs.lookup("name").value()[].no_opt_def_val = "anonymous"
var err = fs.parse(argv_tail)
if err:
    print(err.value().message())
print(name[], port[], verbose[], fs.get[KInt]("port"), fs.get_int("port"))
```

### 3.6 Callbacks without captured state

- `NormalizeFn` drops the upstream `*FlagSet` argument. Normalization runs inside
  `add_flag(mut self)`, so passing `self` to the callback would alias a mutable borrow. No
  upstream test or cobra code uses the argument (cobra passes plain functions,
  [cobra/command.go#L383-L384](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L383-L384)).
- `UsageFn` takes the set by immutable reference. Writing to `output()` works because the writer
  is a shared handle.
- `parse_all`, `visit` and `visit_all` take compile-time `capturing` closures, so callers can
  accumulate state. `flags()` and `set_flags()` return lists for code that would rather loop.
- `Func`/`BoolFunc` callbacks are plain function pointers. Use a custom `Value` to capture state.
  Switch to `escaping` closures if the D2 spike shows they can be stored (Q6).

### 3.7 Error modes in Mojo

`EXIT_ON_ERROR` calls `sys.exit(0)` for help and `sys.exit(2)` otherwise. `PANIC_ON_ERROR` calls
`abort()` with the message. Go can `recover` from a panic, but Mojo can't (README D7). Tests cover
it only as a subprocess.

### 3.8 Shared Go-compatibility module (`gocompat`, inferred name)

pflag's observable text comes from the Go standard library. These functions belong in a shared
module (also used by 05-log and 03-components), and each one needs its own golden table (§5.1):

- `go_quote(s) -> String` (strconv.Quote / `%q`), `go_quote_rune(c) -> String` (`%q` on a rune)
- `parse_int(s, base, bits) raises NumError`, `parse_uint`, `parse_float(s, bits)`,
  `parse_bool`, `atoi`; `NumError.message()` = `strconv.<Func>: parsing <go_quote(s)>: <reason>`
- `format_float_g_shortest(x, bits)` (`strconv.FormatFloat(x,'g',-1,bits)`),
  `format_float_f6(x, bits)` (`%f`)
- `GoDuration`: `parse_duration`, `__str__` (03-components CMP-TMR-008)
- `GoTime`: Go layout parse and format (05-log LOG-159), `RFC3339Nano`, `RFC1123Z`, `is_zero`
- `IP`, `IPMask`, `IPNet`: `parse_ip`, `parse_cidr`, `__str__` (Go `net` formatting)
- `csv_read_record(s) raises CsvError`, `csv_write_record(fields) -> String` (Go `encoding/csv`
  defaults)
- `hex_decode`, `hex_encode_upper`, `base64_std_decode`, `base64_std_encode`

## 4. Requirements

Requirements say MUST, SHOULD or MAY. "Deviation" marks a deliberate difference from upstream
(README D6). Tests assert only the fixed behaviour; no upstream golden is kept. Citations
are to pflag `d77ebfa` unless prefixed.

### 4.1 FlagSet construction and configuration

- FLG-001 MUST: `FlagSet(name, error_handling)` starts with `sort_flags=True`, interspersed on, `args_len_at_dash=-1`, `parsed=False`, no flags and the default usage printer. [flag.go#L1410-L1420](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1410-L1420)
- FLG-002 MUST: `init(name, error_handling)` sets the name and error handling, resets `args_len_at_dash` to -1 and installs the default usage printer. It keeps defined flags. A default-constructed set behaves as `ContinueOnError` with an empty name. [flag.go#L1427-L1436](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1427-L1436), [flag_test.go#L1817-L1834](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1817-L1834)
- FLG-003 MUST: there are three error-handling modes: `ContinueOnError`, `ExitOnError` and `PanicOnError`, in that order. [flag.go#L128-L138](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L128-L138)
- FLG-004 MUST: `name()` returns the set's name. [flag.go#L309-L312](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L309-L312), [flag_test.go#L197-L204](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L197-L204)
- FLG-005 MUST: `output()` returns the configured writer, or stderr when none is set or it was set to `None`. [flag.go#L300-L318](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L300-L318), [flag_test.go#L1157-L1168](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1157-L1168)
- FLG-006 MUST: the default usage printer writes `Usage of <set name>:\n` and then `flag_usages()` to `output()`. [flag.go#L863-L867](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L863-L867), [flag_test.go#L1799-L1815](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1799-L1815)
- FLG-007 MUST: `has_flags()` is true iff at least one flag is defined, hidden ones included. `has_available_flags()` is true iff at least one flag is not hidden. [flag.go#L343-L357](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L343-L357)
- FLG-008 MUST: `set_interspersed(b)` controls FLG-082/FLG-083. Default `True`. [flag.go#L1423-L1425](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1423-L1425)
- FLG-009 MUST: `parsed()` is false until `parse` or `parse_all` is called, then true, even if parsing failed. [flag.go#L1311](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1311), [flag.go#L1349](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1349), [flag.go#L1374-L1377](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1374-L1377)

### 4.2 Defining flags

- FLG-020 MUST: defining a flag records `def_value = value.string()` at that moment. Later changes to the value never change `def_value`. [flag.go#L926-L938](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L926-L938)
- FLG-021 MUST: the stored `name` is the normalized form of the given name. [flag.go#L947](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L947), [flag.go#L959](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L959), [flag_test.go#L1018-L1040](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1018-L1040)
- FLG-022 MUST: adding a flag calls the normalize function exactly once. [flag_test.go#L1444-L1454](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1444-L1454)
- FLG-023 MUST: defining a second flag with the same normalized name raises a definition error whose message is `<set name> flag redefined: <name>`. The message plus `\n` is first written to `output()`. Upstream panics instead. [flag.go#L949-L954](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L949-L954)
- FLG-024 MUST: a shorthand longer than one byte raises `"<shorthand>" shorthand is more than one ASCII character` (Go `%q`). The message is first written to `output()` without a trailing newline. [flag.go#L969-L973](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L969-L973)
- FLG-025 MUST: a shorthand already used by another flag in the set raises ``unable to redefine '<c>' shorthand in "<set name>" flagset: it's already used for "<other name>" flag`` (byte formatted as a Go `%q` rune). It is written to `output()` first, without a newline. [flag.go#L977-L983](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L977-L983)
- FLG-026 SHOULD: Deviation: check every definition error before changing the set, so a failed definition leaves the set unchanged. Upstream registers the long name before the shorthand check panics. [flag.go#L963-L983](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L963-L983)
- FLG-027 MUST: when a flag is added with empty `no_opt_def_val` and its value is bool-like (`is_bool_flag()`), `no_opt_def_val` becomes `"true"`. [flag.go#L960-L962](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L960-L962), [bool_test.go#L155-L181](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_test.go#L155-L181)
- FLG-028 MUST: long names are not validated. Any string is accepted, including names that can't be typed on the command line (with `=`, empty, starting with `-`). An empty shorthand means "no shorthand". [flag.go#L945-L967](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L945-L967) (inferred from the absence of checks)
- FLG-029 MUST: `var(cell, name, usage, short)` registers a custom `Value` (Go `Var`/`VarP`/`VarPF`) and returns the flag handle. `add_flag(flag)` registers a pre-built `Flag` and keeps any `no_opt_def_val`, `hidden` and similar fields the caller set. [flag.go#L916-L985](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L916-L985)
- FLG-030 MUST: bool definers set `no_opt_def_val="true"` explicitly. Count definers take no default parameter: the default is 0 and `no_opt_def_val="+1"`. [bool.go#L67-L70](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool.go#L67-L70), [count.go#L53-L61](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/count.go#L53-L61)
- FLG-031 MUST: every built-in kind in §3.1 has a definer that returns a new `Binding`. Its `_var` form takes the caller's `Binding`, overwrites it with the default and returns the flag handle. Both accept an optional shorthand. [flag.go#L27-L72](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L27-L72)
- FLG-032 MUST: `func(name, usage, callback, short)` and `bool_func(...)` define callback flags with `def_value=""`. There is no `_var` form. [func.go#L12-L24](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/func.go#L12-L24), [bool_func.go#L14-L26](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_func.go#L14-L26)
- FLG-033 MUST: the time definer takes the list of accepted Go layouts in the order they are tried. [time.go#L79-L111](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/time.go#L79-L111)

### 4.3 Lookup, set, changed, annotations, marking

- FLG-040 MUST: `lookup(name)` normalizes `name` and returns the flag, or `None`. [flag.go#L425-L449](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L425-L449)
- FLG-041 MUST: `shorthand_lookup("")` returns `None`. A one-byte name returns the flag or `None`. A longer name raises `can not look up shorthand which is more than one ASCII character: "<name>"`, written to `output()` first without a newline. [flag.go#L430-L444](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L430-L444), [flag_test.go#L733-L767](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L733-L767)
- FLG-042 MUST: `set(name, value)` with an unknown name returns NO_SUCH_FLAG `no such flag -<name>`. The name is shown as given, after a single dash. [flag.go#L543-L548](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L543-L548)
- FLG-043 MUST: `set` calls `value.set(text)`. On failure it returns INVALID_VALUE carrying the flag, the text and the cause, and leaves `changed` alone. Built-in values stay unchanged on failure. [flag.go#L550-L557](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L550-L557), [count_test.go#L58-L80](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/count_test.go#L58-L80), [native_int_range_test.go#L8-L55](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/native_int_range_test.go#L8-L55), [ipmask_test.go#L22-L31](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipmask_test.go#L22-L31), [string_to_string_test.go#L162-L174](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string_test.go#L162-L174)
- FLG-044 MUST: the first successful `set` of a flag marks `changed=True` and appends the flag to the "actual" map (normalized key) and to the ordered actual list. Later sets don't add it again. [flag.go#L559-L567](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L559-L567)
- FLG-045 MUST: after a successful `set` of a flag with non-empty `deprecated`, write `Flag --<name> has been deprecated, <deprecated>\n` to `output()`, where `<name>` is the name argument as passed (not normalized). [flag.go#L569-L571](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L569-L571), [flag_test.go#L1363-L1442](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1363-L1442)
- FLG-046 MUST: `changed(name)` is true iff the flag exists and `changed` is set. An unknown name gives false. [flag.go#L591-L600](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L591-L600), [flag_test.go#L881-L913](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L881-L913)
- FLG-047 MUST: `n_flag()` is the number of distinct flags set. [flag.go#L883-L884](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L883-L884)
- FLG-048 MUST: `args()` returns the positional arguments, `n_arg()` their count, and `arg(i)` returns `""` for `i < 0` or `i >= n_arg()`. [flag.go#L889-L914](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L889-L914)
- FLG-049 MUST: `set_annotation(name, key, values)` creates the annotation map if needed and replaces the list for `key` (an empty list is stored as given). An unknown flag returns `no such flag -<name>`. [flag.go#L575-L589](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L575-L589), [flag_test.go#L161-L195](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L161-L195)
- FLG-050 MUST: `mark_deprecated(name, msg)`: an unknown flag returns NOT_EXIST `flag "<name>" does not exist`. An empty `msg` returns `deprecated message for flag "<name>" must be set`. Otherwise it sets `deprecated=msg` and `hidden=True`. [flag.go#L488-L502](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L488-L502)
- FLG-051 MUST: `mark_shorthand_deprecated(name, msg)` returns the same two errors and otherwise sets only `shorthand_deprecated`. [flag.go#L504-L517](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L504-L517)
- FLG-052 MUST: `mark_hidden(name)` returns NOT_EXIST for an unknown flag and otherwise sets `hidden=True`. [flag.go#L519-L528](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L519-L528)
- FLG-053 MUST: hidden flags parse normally, and using one prints nothing. [flag_test.go#L1470-L1483](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1470-L1483)
- FLG-054 MUST: `args_len_at_dash()` is `len(args())` at the moment `--` was consumed, or -1 if there was no `--`. [flag.go#L481-L486](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L481-L486), [flag_test.go#L710-L712](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L710-L712), [flag_test.go#L1280-L1282](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1280-L1282), [flag_test.go#L907-L909](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L907-L909)
- FLG-055 SHOULD: Deviation: reset `args_len_at_dash` to -1 at the start of every `parse`/`parse_all`. Upstream keeps the value from an earlier parse that had `--`. [flag.go#L1305-L1317](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1305-L1317)

### 4.4 Normalization

- FLG-060 MUST: the default normalize function is the identity. `normalize(name)` applies the current function. [flag.go#L286-L298](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L286-L298)
- FLG-061 MUST: `set_normalize_func(f)` renames every existing flag whose normalized name differs: it updates `flag.name`, re-keys the formal map and (if set) the actual map, and keeps definition order. [flag.go#L263-L284](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L263-L284), [flag_test.go#L1018-L1040](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1018-L1040), [flag_test.go#L1076-L1122](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1076-L1122)
- FLG-062 MUST: a flag shared by two sets is renamed once and stays consistent. After both sets get the same normalizer, both have the same keys and order. [flag_test.go#L1043-L1074](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1043-L1074)
- FLG-063 MUST: `lookup`, `set`, `changed`, the getters, the marking functions and parse matching all normalize the name first. For example, with a `-`/`_`-to-`.` normalizer, `--with_dash_flag` sets the flag defined as `with-dash-flag`, and an alias normalizer maps `old_valid_flag` to `valid-flag`. [flag_test.go#L956-L1016](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L956-L1016)
- FLG-064 SHOULD: Deviation: if `set_normalize_func` would merge two flags into one name, raise a definition error. Upstream silently keeps one of them, chosen by map iteration order. [flag.go#L271-L283](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L271-L283) (inferred)

### 4.5 Ordering, visiting, merging

- FLG-070 MUST: with `sort_flags=True`, `visit_all`/`flags()` and `visit`/`set_flags()` order flags by normalized name, ascending, comparing bytes (so `A`..`Z` sort before `a`). [flag.go#L247-L261](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L247-L261), [flag.go#L320-L341](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L320-L341), [flag_test.go#L1486-L1508](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1486-L1508)
- FLG-071 MUST: with `sort_flags=False`, `visit_all` follows definition order and `visit` follows the order of first successful set. [flag.go#L334-L336](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L334-L336), [flag.go#L409-L411](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L409-L411), [flag_test.go#L1615-L1655](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1615-L1655)
- FLG-072 MUST: `visit` covers only changed flags. `visit_all` covers every flag, hidden ones included. [flag.go#L395-L416](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L395-L416), [flag_test.go#L43-L120](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L43-L120)
- FLG-073 MUST: `add_flag_set(other)` walks `other` in its `visit_all` order and adds every flag whose name, normalized by this set, is not yet defined here. A flag that already exists is skipped silently. Added flags are shared, not copied. A missing `other` is a no-op. [flag.go#L987-L998](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L987-L998), [flag_test.go#L144-L159](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L144-L159)
- FLG-074 MUST: a shorthand collision while merging raises FLG-025. Flags added before the collision stay added. [flag.go#L993-L997](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L993-L997)
- FLG-075 MUST: a change made through any set holding a shared flag (value, `changed`, `hidden`, `deprecated`, `no_opt_def_val`, annotations) is visible through every other set holding it. Cobra's persistent flags rely on this. (inferred from Go pointer sharing, [flag.go#L995](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L995))

### 4.6 Parse: tokens, positionals, terminator

- FLG-080 MUST: `parse(arguments)` takes arguments without the program name. It sets `parsed`, then resets `args()` to empty, even when `arguments` is empty. It does not reset flag values or `changed` from earlier parses (inferred). [flag.go#L1305-L1317](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1305-L1317), [flag_test.go#L841-L879](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L841-L879), [flag_test.go#L122-L126](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L122-L126)
- FLG-081 MUST: a token is positional when it is empty, doesn't start with `-`, or is exactly `-`. [flag.go#L1264](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1264)
- FLG-082 MUST: when interspersed, positionals are collected in order and parsing continues. [flag.go#L1270-L1271](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1270-L1271), [flag_test.go#L668-L708](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L668-L708)
- FLG-083 MUST: when not interspersed, the first positional and every token after it go to `args()` verbatim, including tokens that look like known flags and `--`. `args_len_at_dash` stays -1 in that case. [flag.go#L1265-L1268](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1265-L1268), [flag_test.go#L1233-L1246](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1233-L1246), [example_test.go#L61-L73](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/example_test.go#L61-L73)
- FLG-084 MUST: a token that is exactly `--` ends flag parsing: `args_len_at_dash = len(args())`, then every remaining token is appended verbatim. [flag.go#L1274-L1279](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1274-L1279), [flag_test.go#L1248-L1290](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1248-L1290)
- FLG-085 MUST: other tokens starting with `--` are long flags (§4.7). Other tokens starting with `-` are shorthand clusters (§4.8). [flag.go#L1274-L1283](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1274-L1283)
- FLG-086 MUST: parsing stops at the first error. Flags set before it keep their values and `changed`, and positionals already collected stay in `args()`. [flag.go#L1260-L1299](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1260-L1299) (inferred from the loop)

### 4.7 Long flags

- FLG-090 MUST: a long token whose name part starts with `-` or `=` (`---x`, `--=x`, `--=`) returns INVALID_SYNTAX `bad flag syntax: <token>`, where `specified_flag` is the whole token. [flag.go#L1070-L1075](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1070-L1075), [errors_test.go#L59-L67](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors_test.go#L59-L67)
- FLG-091 MUST: the name part is split at the first `=`. In `--name=value` the value may be empty or contain more `=`. [flag.go#L1077-L1078](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1077-L1078), [flag.go#L1106-L1108](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1106-L1108)
- FLG-092 MUST: `--name` with a non-empty `no_opt_def_val` uses that value and never consumes the next token (`--bool`, `--optional-int-no-value` → `9`). [flag.go#L1109-L1111](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1109-L1111), [flag_test.go#L229-L255](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L229-L255)
- FLG-093 MUST: `--name value` (no `=`, no `no_opt_def_val`) consumes the next token whatever it is, including `-x`, `--` and `""`. [flag.go#L1112-L1115](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1112-L1115), [flag_test.go#L244](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L244)
- FLG-094 MUST: `--name` as the last token, without `no_opt_def_val`, returns VALUE_REQUIRED `flag needs an argument: --<name as typed>`. [flag.go#L1116-L1122](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1116-L1122), [errors.go#L68-L75](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L68-L75), [flag_test.go#L405-L413](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L405-L413)
- FLG-095 MUST: an unknown long name equal to `help` (`--help`, `--help=x`) invokes usage, in every error mode including `ContinueOnError`, and returns HELP. This check runs before the unknown-flag policy. A defined `help` flag disables it. [flag.go#L1083-L1086](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1083-L1086), [flag_test.go#L1191-L1231](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1191-L1231)
- FLG-096 MUST: the value is applied through `set(<name as typed>, value)`, so normalization happens there and a deprecation warning names the alias typed (FLG-045). [flag.go#L1125-L1127](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1125-L1127), [flag.go#L1319-L1321](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1319-L1321)
- FLG-097 MUST: errors from applying the value go through the failure path (FLG-132). [flag.go#L1128-L1130](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1128-L1130)

### 4.8 Shorthand clusters

- FLG-100 MUST: a cluster `-xyz` is processed left to right, one byte at a time. Each step consumes the current letter and possibly the rest of the cluster or the next token. [flag.go#L1224-L1258](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1224-L1258)
- FLG-101 MUST: if the byte after the letter is `=` and at least one byte follows it (`-f=VALUE`), the value is everything after `=` and the cluster ends. [flag.go#L1188-L1191](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1188-L1191)
- FLG-102 MUST: otherwise, if bytes follow the letter and the flag has no `no_opt_def_val`, the value is the rest of the cluster (`-n5`, `-Ifile`, `-abcn1234`, `-abcs hello` with bool `a`,`b`,`c`). [flag.go#L1192-L1195](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1192-L1195), [flag.go#L86-L94](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L86-L94)
- FLG-103 MUST: otherwise, if the letter is the last byte of the cluster, a next token exists, and either the flag has no `no_opt_def_val`, or the next token doesn't start with `-` and the flag isn't bool-like, then the next token is consumed as the value. So `-n -1` and `-s -pattern` work for required-value flags, and `-v explicit` sets an optional-value string flag to `explicit`. [flag.go#L1196-L1199](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1196-L1199), [flag_test.go#L1657-L1709](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1657-L1709) (see Q1 for count flags)
- FLG-104 MUST: otherwise, a flag with `no_opt_def_val` takes that value and the cluster continues with the next byte (`-vb`, `-vvv`, `-ab`). [flag.go#L1200-L1202](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1200-L1202), [flag_test.go#L1670-L1687](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1670-L1687), [count_test.go#L14-L57](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/count_test.go#L14-L57)
- FLG-105 MUST: in short form, a bool-like flag never consumes the next token: `-t maybe` sets `true` and leaves `maybe` as a positional. [bool_test.go#L102-L117](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_test.go#L102-L117)
- FLG-106 MUST: otherwise, return VALUE_REQUIRED `flag needs an argument: '<c>' in -<rest>`, where `<rest>` is the cluster from this letter to the end (`-as` with bool `a` gives `'s' in -s`). [flag.go#L1203-L1210](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1203-L1210), [errors.go#L69-L72](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L69-L72), [flag_test.go#L722-L730](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L722-L730)
- FLG-107 MUST: `-s=` (the letter followed only by `=`) is not the FLG-101 form. A required-value flag gets the value `=`. For a flag with `no_opt_def_val`, `=` is parsed as the next shorthand letter, which usually gives `unknown shorthand flag: '=' in -=`. (derived from [flag.go#L1188-L1202](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1188-L1202))
- FLG-108 MUST: an unknown letter `h` when no flag has shorthand `h` invokes usage and returns HELP, before the unknown-flag policy applies. [flag.go#L1148-L1152](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1148-L1152)
- FLG-109 MUST: any other unknown letter, under the default policy, returns UNKNOWN_SHORTHAND `unknown shorthand flag: '<c>' in -<rest>`, with `<rest>` as in FLG-106 (`-ukn` gives `'u' in -ukn`). `name` is the letter and `specified_shorthands` is `<rest>`. [flag.go#L1177-L1183](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1177-L1183), [errors.go#L38-L40](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L38-L40), [flag_test.go#L713-L721](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L713-L721)
- FLG-110 MUST: each time a flag with non-empty `shorthand_deprecated` is reached through its shorthand, write `Flag shorthand -<s> has been deprecated, <msg>\n` to `output()` before the value is applied. [flag.go#L1213-L1215](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1213-L1215), [flag_test.go#L1380-L1396](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1380-L1396)
- FLG-111 MUST: values given through a shorthand are applied with the flag's canonical name, so the FLG-045 warning names `--<canonical>`. [flag.go#L1217](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1217)
- FLG-112 MUST: Deviation: no special case for clusters starting with `test.`. Upstream silently ignores any token beginning `-test.` (Go test harness flags). [flag.go#L1137-L1139](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1137-L1139), [golangflag.go#L14-L21](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/golangflag.go#L14-L21)
- FLG-113 SHOULD: Deviation: when the unknown byte starts a multi-byte UTF-8 character, quote the whole character in the UNKNOWN_SHORTHAND/VALUE_REQUIRED message (`'é'`). Upstream converts the single byte to a rune (`'Ã'`). Clusters are still walked byte by byte on a byte span, so they never slice a `String` mid-character. [errors.go#L38-L40](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L38-L40), [errors.go#L69-L71](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L69-L71)

### 4.9 Unknown-flag policies (allowlist)

- FLG-120 MUST: the policy is resolved as: `parse_errors_allowlist.unknown_flags_handling` if it isn't `ERROR_ON_UNKNOWN_FLAG`; else `IGNORE_UNKNOWN_FLAG` if `parse_errors_allowlist.unknown_flags`; else `ERROR_ON_UNKNOWN_FLAG`. (Upstream then repeats the check on the deprecated `ParseErrorsWhitelist` field, which this port drops.) [flag.go#L359-L386](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L359-L386), [flag_test.go#L816-L835](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L816-L835)
- FLG-121 MUST: under ERROR, an unknown long flag returns UNKNOWN_FLAG `unknown flag: --<name>`, where `<name>` is the part before `=`. [flag.go#L1099-L1101](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1099-L1101), [errors.go#L35-L36](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L35-L36), [flag_test.go#L128-L142](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L128-L142)
- FLG-122 MUST: under IGNORE, `--x=v` is dropped alone. `--x` is dropped, and so is the next token if it exists and doesn't start with `-` (an empty `""` next token is dropped). That token is assumed to be the unknown flag's value. [flag.go#L1087-L1094](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1087-L1094), [flag.go#L1036-L1056](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1036-L1056), [flag_test.go#L469-L543](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L469-L543)
- FLG-123 MUST: under IGNORE, an unknown letter followed by `=` and at least one byte drops the rest of the cluster. Any other unknown letter is skipped and the cluster continues. The token after the cluster is dropped (same rule as FLG-122) only if the **last** letter processed was an unknown letter not in the `x=` form. Upstream recomputes the remaining tokens from the original list for every letter. [flag.go#L1153-L1162](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1153-L1162), [flag.go#L1229-L1231](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1229-L1231)
- FLG-124 MUST: under PASS, an unknown long token is appended to `args()` verbatim (`=value` included) at its position. The next token is not consumed and is parsed normally, usually as a positional. [flag.go#L1095-L1098](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1095-L1098), [flag.go#L1284-L1292](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1284-L1292), [flag_test.go#L545-L653](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L545-L653)
- FLG-125 MUST: under PASS, a cluster's known letters are applied. Its unknown letters are joined into one token `-` + letters (in order), appended after the cluster is processed. An unknown letter in `x=v` form adds `x=v` verbatim and ends the cluster. Examples: `-fcgs=xx` with known `c`,`s` sets them and appends `-fg`; `-u=val` appends `-u=val`; `-uuuuu` appends `-uuuuu`. [flag.go#L1163-L1176](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1163-L1176), [flag.go#L1224-L1258](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1224-L1258), [flag_test.go#L569-L631](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L569-L631)
- FLG-126 MUST: under PASS with interspersed off, the first unknown flag ends parsing. For a long flag, append it and every remaining token. For a cluster, append `-` + the unknown letter + the unprocessed rest of the cluster, then every remaining token. Known letters before the unknown one are applied (`-ku --after` gives `k=true`, args `[-u, --after]`; `-uk --known` gives args `[-uk, --known]`). [flag.go#L1243-L1246](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1243-L1246), [flag.go#L1287-L1291](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1287-L1291), [flag_test.go#L1711-L1781](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1711-L1781)
- FLG-127 MUST: help detection (FLG-095, FLG-108) takes precedence over IGNORE and PASS. [flag.go#L1083-L1101](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1083-L1101), [flag.go#L1148-L1183](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1148-L1183)
- FLG-128 MUST: under PASS with interspersed off, `parse_all` doesn't call the callback for anything after the stop point. [flag_test.go#L1782-L1796](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1782-L1796)

### 4.10 Help, failure modes, output

- FLG-130 MUST: HELP's message is `pflag: help requested`. [flag.go#L125-L126](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L125-L126)
- FLG-131 MUST: "invoke usage" calls the set's `usage` callback if present, otherwise the default printer (FLG-006). For the process-global set (FLG-260), it prints `Usage of <argv[0]>:\n` plus defaults. [flag.go#L1024-L1034](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1024-L1034), [flag.go#L869-L881](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L869-L881)
- FLG-132 MUST: on any parse error other than HELP and PASS bookkeeping, sets not in `ContinueOnError` invoke usage before the error is handled. A `ContinueOnError` set never invokes usage on errors (only for help, FLG-095). [flag.go#L1015-L1022](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1015-L1022), [flag_test.go#L128-L142](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L128-L142)
- FLG-133 MUST: under `ContinueOnError`, `parse` returns the error. [flag.go#L1324-L1327](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1324-L1327)
- FLG-134 MUST: under `ExitOnError`, HELP exits with status 0. Any other error writes `<message>\n` to `output()` and exits with status 2. Usage (FLG-132) is printed before the message. [flag.go#L1328-L1333](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1328-L1333)
- FLG-135 MUST: under `PanicOnError`, `abort(<message>)`. This can't be recovered in Mojo, so it is a documented difference in mechanism. [flag.go#L1334-L1335](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1334-L1335)
- FLG-136 MUST: everything the set writes (deprecation warnings, definition errors, usage, exit errors) goes to `output()`. [flag_test.go#L1141-L1155](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1141-L1155), [flag_test.go#L1449-L1483](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1449-L1483)
- FLG-137 MUST: `print_defaults()` writes `flag_usages()` to `output()`. [flag.go#L607-L612](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L607-L612)

### 4.11 Errors and exact message text

- FLG-140 MUST: NOT_EXIST message is `flag "<name>" does not exist` (Go `%q`). NO_SUCH_FLAG is `no such flag -<name>`. UNKNOWN_FLAG is `unknown flag: --<name>`. UNKNOWN_SHORTHAND is `unknown shorthand flag: '<c>' in -<shorthands>`. [errors.go#L27-L44](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L27-L44)
- FLG-141 MUST: VALUE_REQUIRED reads `flag needs an argument: '<c>' in -<shorthands>` when `specified_shorthands` is non-empty, otherwise `flag needs an argument: --<name>`. [errors.go#L68-L75](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L68-L75)
- FLG-142 MUST: INVALID_VALUE reads `invalid argument <%q value> for <%q flag-name> flag: <cause>`. The flag name is `-<s>, --<name>` when the flag has a shorthand that isn't deprecated, otherwise `--<name>`. Example: `invalid argument "x" for "-n, --number" flag: must be an integer`. [errors.go#L104-L113](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L104-L113), [flag_test.go#L777-L809](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L777-L809)
- FLG-143 MUST: INVALID_SYNTAX reads `bad flag syntax: <token>`. TYPE_MISMATCH reads `trying to get <wanted type> value of flag of type <actual type>`. [errors.go#L137-L139](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L137-L139), [flag.go#L464-L467](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L464-L467)
- FLG-144 MUST: accessors match upstream. `name` (GetSpecifiedName) and `specified_shorthands` (GetSpecifiedShortnames, `""` outside clusters) exist on NOT_EXIST and VALUE_REQUIRED. `flag` exists on VALUE_REQUIRED and INVALID_VALUE. `value` and `cause` (Unwrap) exist on INVALID_VALUE. `specified_flag` (dashes included) exists on INVALID_SYNTAX. [errors.go#L46-L145](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors.go#L46-L145), [errors_test.go#L8-L67](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/errors_test.go#L8-L67)
- FLG-145 MUST: the PASS bookkeeping error (`unknown flag: <token>`) never escapes `parse`. [flag.go#L1058-L1067](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1058-L1067), [flag.go#L1284-L1295](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1284-L1295)
- FLG-146 MUST: `%q` formatting is Go's: strings in double quotes with `\"`, `\\`, `\n`, `\t`, `\xNN` and `\uNNNN` escapes, printable Unicode left as is. Runes in single quotes, with `'` escaped as `\'`. (FLG-270, inferred from Go `fmt`)
- FLG-147 MUST: `is_usage_error()` is true for UNKNOWN_FLAG, UNKNOWN_SHORTHAND, VALUE_REQUIRED, INVALID_VALUE and INVALID_SYNTAX. This lets the cobra/fang layers set `ErrorKind.USAGE` without matching on message prefixes (06-cli CLI-194). Their message prefixes still match CLI-194's list. [fang/help.go#L167-L181](https://github.com/charmbracelet/fang/blob/e4b230db8d1536e25c644d19431e777d1e209b69/help.go#L167-L181)

### 4.12 parse_all

- FLG-150 MUST: `parse_all(args, cb)` tokenizes exactly like `parse`. For each occurrence it calls `cb(flag, value_text)` instead of `set`, so it doesn't mark `changed`, doesn't print the FLG-045 warning and doesn't validate the value. The FLG-110 shorthand warning is still printed. [flag.go#L1348-L1372](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1348-L1372), [flag.go#L1213-L1218](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1213-L1218)
- FLG-151 MUST: the value text passed is the explicit, consumed or `no_opt_def_val` text. Test case: `-ab -cs=xx --stringz=something -d=true -x -y ee` with `x`'s `no_opt_def_val="1"` produces the pairs `boola true, boolb true, boolc true, stringa xx, stringz something, boold true, stringx 1, stringy ee`. [flag_test.go#L416-L467](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L416-L467)
- FLG-152 MUST: a callback error goes through the failure path and ends parsing. Its message is passed through unchanged (CALLBACK kind). [flag.go#L1125-L1131](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1125-L1131)

### 4.13 Value trait and custom values

- FLG-160 MUST: `trait Value` has `set(text) raises`, `string() -> String`, `type_name() -> String`, and `is_bool_flag() -> Bool` (default false). All built-ins implement it through `FlagValue`. [flag.go#L227-L233](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L227-L233), [bool.go#L10-L20](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool.go#L10-L20)
- FLG-161 MUST: `trait SliceValue` (`append`, `replace`, `get_slice`) is implemented by all 12 built-in slice kinds and reachable through `FlagValue.as_slice()`. A custom value that implements it is reachable too. [flag.go#L235-L245](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L235-L245), [string_slice_test.go#L255-L311](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice_test.go#L255-L311)
- FLG-162 MUST: `var(cell, ...)` stores the custom value in an `AnyValue`. The caller keeps access through `cell`, and `def_value` is `cell[].string()` at registration. A custom list value receiving `--v=1 -v2 -v 3` gets three `set` calls. [flag.go#L916-L943](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L916-L943), [flag_test.go#L1124-L1139](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1124-L1139)
- FLG-163 MUST: a custom value with `is_bool_flag()=True` parses like a bool: it gets `no_opt_def_val="true"` automatically (FLG-027), never consumes the next token in short form (FLG-103/FLG-105), and has no placeholder in usage (FLG-241). [bool_test.go#L58-L181](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_test.go#L58-L181), [flag_test.go#L1585-L1613](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1585-L1613)
- FLG-164 MUST: a custom value's `set` error text becomes the INVALID_VALUE cause verbatim. [flag.go#L550-L557](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L550-L557), [bool_test.go#L183-L192](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_test.go#L183-L192)
- FLG-165 MUST: the tri-state example works: `--tristate=maybe` gives maybe, `--tristate` and `-t` give true, `--tristate=false` gives false. [bool_test.go#L66-L153](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_test.go#L66-L153)

### 4.14 Scalar built-ins

- FLG-170 MUST: `bool` set accepts exactly `1 t T TRUE true True 0 f F FALSE false False`. Anything else fails with cause `must be true or false`. `string()` is `true`/`false`, type `bool`, bool-like. [bool.go#L30-L45](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool.go#L30-L45), [flag_test.go#L396-L404](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L396-L404)
- FLG-171 MUST: `int` (64-bit native) parses with Go `ParseInt(s, 0, 64)` rules: optional sign; `0x`/`0X`, `0o`/`0O`, `0b`/`0B` prefixes; a leading `0` means octal; `_` separators only as Go literal syntax allows. Out-of-range or malformed input fails with cause `must be an integer`. `string()` is decimal, type `int`. The extremes `-9223372036854775808` and `9223372036854775807` are accepted, and one past either end is rejected without changing the value. [int.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int.go#L16-L29), [native_int_range_test.go#L8-L33](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/native_int_range_test.go#L8-L33), [flag_test.go#L243](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L243)
- FLG-172 MUST: `int8`, `int16`, `int32` and `int64` follow FLG-171 with their bit range. Types are `int8`, `int16`, `int32`, `int64`. [int8.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int8.go#L16-L29), [int16.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int16.go#L16-L29), [int32.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int32.go#L16-L29), [int64.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int64.go#L16-L29)
- FLG-173 MUST: `uint` and `uint8`..`uint64` parse with Go `ParseUint(s, 0, bits)`: base prefixes as in FLG-171, no sign allowed (inferred for `+`). Failures give cause `must be a non-negative integer`. Decimal `string()`. Types are `uint`, `uint8`, `uint16`, `uint32`, `uint64`. `18446744073709551615` is accepted for `uint`, `18446744073709551616` is rejected. [uint.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/uint.go#L16-L29), [uint64.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/uint64.go#L16-L29), [native_int_range_test.go#L34-L55](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/native_int_range_test.go#L34-L55), [flag_test.go#L785-L786](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L785-L786)
- FLG-174 MUST: `float32`/`float64` parse with Go `ParseFloat(s, bits)`: decimal, exponent, hex floats, case-insensitive `inf`/`infinity`/`nan` with optional sign, Go `_` rules (inferred). Out-of-range or malformed input fails with cause `must be a number`. `string()` is Go's shortest round-trip `'g'` format at the type's precision: `2.7`, `10`, `1e+06`, `2.718e+31`, `-1.72e+14`, `0`. Types are `float32`, `float64`. [float32.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/float32.go#L16-L29), [float64.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/float64.go#L16-L29), [flag_test.go#L250-L251](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L250-L251)
- FLG-175 MUST: `string` set stores the text verbatim (no trimming) and never fails. `string()` is verbatim, type `string`. [string.go#L11-L20](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string.go#L11-L20)
- FLG-176 MUST: `count` set: `+1` increments. Any other text is parsed with Go `ParseInt(s, 0, 64)` and replaces the count. Failures use the raw Go text as cause (`strconv.ParseInt: parsing "a": invalid syntax`, `... value out of range`) and leave the count unchanged. Decimal `string()`, type `count`. `-v=3 -v` gives 4, `--verbose=0` gives 0, `-v --verbose -v` gives 3. [count.go#L13-L31](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/count.go#L13-L31), [count_test.go#L14-L80](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/count_test.go#L14-L80)
- FLG-177 MUST: `duration` parses with Go `ParseDuration`: sign, then one or more `<decimal><unit>` with units `ns us µs μs ms s m h`; `0` alone is allowed. Failures give cause `must be a duration like "30s" or "5m"`. `string()` is Go `Duration.String()` (`0s`, `2m0s`, `1h2m3.5s`, `1.5µs`). Type `duration`. [duration.go#L16-L29](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/duration.go#L16-L29), [flag_test.go#L254](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L254), [flag_test.go#L55](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L55)
- FLG-178 MUST: every built-in `set` is atomic: when it fails, the stored value and the per-value "changed" state don't change. [count_test.go#L58-L80](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/count_test.go#L58-L80), [native_int_range_test.go#L23-L31](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/native_int_range_test.go#L23-L31), [ipmask_test.go#L22-L31](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipmask_test.go#L22-L31)

### 4.15 Network values

- FLG-180 MUST: `ip` set of `""` succeeds without changing the value (the flag is still marked changed). Otherwise it trims surrounding whitespace and parses with Go `net.ParseIP` (IPv4 dotted-quad, IPv6, IPv4-in-IPv6). Failure cause: `failed to parse IP: <%q original text>`. `string()`: dotted form for IPv4 and IPv4-mapped addresses, RFC 5952 for IPv6, `<nil>` for an empty value. Type `ip`. Accepted: `0.0.0.0`, ` 0.0.0.0 `, `255.255.255.255`. Rejected: `0`, `localhost`, `0.0.0`, `0.0.0.`, `0.0.0.0.`, `0.0.0.256`, `0 . 0 . 0 . 0`. [ip.go#L17-L32](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip.go#L17-L32), [ip_test.go#L16-L63](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip_test.go#L16-L63)
- FLG-181 MUST: an `ip` flag with an empty default has `def_value` `<nil>`, and its getter returns the empty IP without error. The bound cell stays empty. [ip.go#L34-L43](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip.go#L34-L43), [ip_test.go#L65-L80](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip_test.go#L65-L80)
- FLG-182 MUST: `ipMask` set uses `parse_ipv4_mask`. It accepts an IPv4 dotted form, an IPv4-mapped IPv6 form, or exactly 8 hex digits (`ffffff00`). Contiguity isn't checked. It rejects IPv6 (`::`, `2001:db8::1`) and doesn't trim. Failure cause: `failed to parse IP mask: <%q text>`. `string()` is lowercase hex (`ffffff00`), or `<nil>` when empty. Type `ipMask`. The getter is `get_ipv4_mask`, and its conversion error is `unable to parse <s> as net.IPMask`. [ipmask.go#L17-L80](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipmask.go#L17-L80), [ipmask_test.go#L9-L31](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipmask_test.go#L9-L31)
- FLG-183 MUST: `ipNet` set trims and parses with Go `net.ParseCIDR`: prefix ≤32 (v4) or ≤128 (v6), no spaces inside. It stores the network address with host bits cleared (`1.2.3.4/8` → `1.0.0.0/8`). The failure cause is the raw Go error `invalid CIDR address: <trimmed text>` (inferred text). `string()` is `<ip>/<prefix>`, or `<nil>` when empty. Type `ipNet`. Rejected: `""`, `/0`, `0`, `0/0`, `0.0.0.0 /20`, `0.0.0.0/ 24`, `0.0.0.0/33`. [ipnet.go#L12-L41](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipnet.go#L12-L41), [ipnet_test.go#L17-L70](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipnet_test.go#L17-L70)

### 4.16 Bytes

- FLG-185 MUST: `bytesHex` set trims, then hex-decodes (either case). `""` gives empty bytes. Odd length or a non-hex character fails with the raw Go error (`encoding/hex: odd length hex string`, `encoding/hex: invalid byte: U+0071 'q'`; inferred texts). `string()` is uppercase hex. Type `bytesHex`. `-B  01` (spaces inside the value) is accepted. [bytes.go#L14-L48](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bytes.go#L14-L48), [bytes_test.go#L17-L73](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bytes_test.go#L17-L73)
- FLG-186 MUST: `bytesBase64` set trims, then decodes standard padded base64. Failures use the raw Go error (`illegal base64 data at input byte <n>`; inferred). `string()` is standard padded base64. Type `bytesBase64`. [bytes.go#L109-L145](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bytes.go#L109-L145), [bytes_test.go#L82-L134](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bytes_test.go#L82-L134)

### 4.17 Time and callback values

- FLG-190 MUST: `time` set trims whitespace, then tries each layout in order with Go layout parsing (shared with 05-log LOG-159). The first success wins. If all fail, the cause is ``invalid time format `<trimmed>` must be one of: `<layout1>`, `<layout2>` ``. `string()` is RFC3339Nano, or `""` for the zero time. Type `time`. Cases with layouts `[RFC3339Nano, RFC1123Z]`: `2022-01-01T01:01:01.01+02:00` and `Sat, 01 Jan 2022 01:01:01 +0200` are accepted; `2022-01-01 01:01:01` and `Sat, 01 Jan 2022 01:01:01` are rejected. [time.go#L24-L56](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/time.go#L24-L56), [time_test.go#L16-L73](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/time_test.go#L16-L73)
- FLG-191 MUST: a zero-time default shows no `(default ...)` in usage. A non-zero one does. [time_test.go#L75-L88](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/time_test.go#L75-L88)
- FLG-192 MUST: `get_time` on an undefined flag fails with `flag accessed but not defined: <name>`. This text differs from the other getters (FLG-230). [time.go#L59-L77](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/time.go#L59-L77)
- FLG-193 MUST: `func` flags call the callback on every occurrence with the value text. `string()` is `""`, type `func`, and the usage placeholder is `value`. Usage line: `--flag1 value   usage message`, with no default. [func.go#L4-L24](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/func.go#L4-L24), [func_test.go#L20-L90](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/func_test.go#L20-L90)
- FLG-194 MUST: `boolfunc` flags are bool-like: `--flag`/`-f` call the callback with `"true"` and `--flag=x` calls it with `"x"`. `string()` is `""`, type `boolfunc`, and there is no placeholder unless a backquoted name is given. [bool_func.go#L4-L26](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_func.go#L4-L26), [bool_func_test.go#L8-L76](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_func_test.go#L8-L76)

### 4.18 Slice values

- FLG-200 MUST: the first successful `set` on a slice replaces the default. Later sets append. This per-value state is separate from `Flag.changed` and isn't affected by `append`/`replace`. [string_slice.go#L42-L54](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice.go#L42-L54), [string_slice_test.go#L140-L176](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice_test.go#L140-L176), [string_array_test.go#L85-L154](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_array_test.go#L85-L154)
- FLG-201 MUST: `stringSlice` set parses the text as one Go `encoding/csv` record (comma separator, RFC 4180 quoting, `""` escape, leading spaces kept, `\r\n` → `\n` inside quotes). Only the first record is used; later lines are ignored. `""` gives zero elements. CSV errors are raw Go text (`parse error on line 1, column N: bare " in non-quoted field`; inferred). Type `stringSlice`. Examples: `"one,two"` `"three"` `"four,five",six` → `[one,two, three, four,five, six]`; `"[a-z]"` stays `[a-z]`. [string_slice.go#L22-L54](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice.go#L22-L54), [string_slice_test.go#L178-L253](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice_test.go#L178-L253)
- FLG-202 MUST: `stringSlice`/`stringArray` `string()` is `[` + the Go CSV encoding of the elements + `]`. A field is quoted iff it contains `"`, `,`, `\r` or `\n`, starts with a Unicode space, or equals `\.`. Inner quotes are doubled. The trailing newline is removed. `[]` when empty. [string_slice.go#L31-L40](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice.go#L31-L40), [string_slice.go#L60-L63](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice.go#L60-L63), [string_array.go#L48-L51](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_array.go#L48-L51) (quoting rules inferred from Go)
- FLG-203 MUST: `stringArray` set appends the text as exactly one element (no splitting or CSV). `--sa=` stores one empty element. Type `stringArray`. [string_array.go#L16-L24](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_array.go#L16-L24), [string_array_test.go#L156-L256](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_array_test.go#L156-L256)
- FLG-204 MUST: `intSlice` splits on every `,` (no CSV, no trimming) and parses each piece with Go `Atoi` (base 10 only). An empty piece is an error (`strconv.Atoi: parsing "": invalid syntax`). Type `intSlice`. `string()` is `[1,2,3]`. [int_slice.go#L22-L52](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int_slice.go#L22-L52)
- FLG-205 MUST: `int32Slice` and `int64Slice` split on `,` and parse with `ParseInt(s, 0, 32|64)` (base prefixes allowed). Raw errors. Types `int32Slice`, `int64Slice`. Decimal `string()`. [int32_slice.go#L22-L54](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int32_slice.go#L22-L54), [int64_slice.go#L22-L52](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int64_slice.go#L22-L52)
- FLG-206 MUST: `uintSlice` splits on `,` and parses with `ParseUint(s, 0, 64)`, so `0x1,0x2,0x10` works. Type `uintSlice`. [uint_slice.go#L22-L51](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/uint_slice.go#L22-L51), [uint_slice_test.go#L73-L105](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/uint_slice_test.go#L73-L105)
- FLG-207 MUST: `float32Slice` and `float64Slice` split on `,` and use `ParseFloat`. Raw errors. `string()` formats each element as Go `%f` (6 decimals: `[1.500000,2.000000]`). Types `float32Slice`, `float64Slice`. [float32_slice.go#L22-L54](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/float32_slice.go#L22-L54), [float64_slice.go#L22-L52](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/float64_slice.go#L22-L52)
- FLG-208 MUST: `durationSlice` splits on `,` and uses `ParseDuration` with raw errors (`time: invalid duration "x"`, `time: missing unit in duration "1"`, `time: unknown unit "x" in duration "1x"`; inferred texts). `string()` joins `Duration.String()` values. Type `durationSlice`. [duration_slice.go#L21-L51](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/duration_slice.go#L21-L51)
- FLG-209 MUST: `boolSlice` first removes every `"`, `'` and `` ` `` from the text, CSV-reads it, trims each field and parses it with `ParseBool` (raw errors). `string()` is the CSV of `true`/`false`. Type `boolSlice`. `"true,false,false,1,0,     T", false ` gives `[true,false,false,true,false,true,false]`. [bool_slice.go#L24-L70](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_slice.go#L24-L70), [bool_slice_test.go#L186-L237](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_slice_test.go#L186-L237)
- FLG-210 MUST: `ipSlice` removes quote characters, CSV-reads, trims each field and parses it as an IP. Failure: `invalid string being converted to IP address: <untrimmed field>`. `string()` is the CSV of IP strings. Type `ipSlice`. [ip_slice.go#L25-L71](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip_slice.go#L25-L71), [ip_slice_test.go#L167-L283](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip_slice_test.go#L167-L283)
- FLG-211 MUST: `ipNetSlice` works like `ipSlice` but parses CIDRs (network address stored). Failure: `invalid string being converted to CIDR: <untrimmed field>`. Type `ipNetSlice`. [ipnet_slice.go#L25-L70](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipnet_slice.go#L25-L70), [ipnet_slice_test.go#L158-L300](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ipnet_slice_test.go#L158-L300)
- FLG-212 MUST: `append(text)` parses exactly one element with the element rules (no splitting; `ip`/`ipNet` trim, `bool` doesn't) and appends it. `replace(list)` parses every element and replaces the value atomically. `get_slice()` returns element strings formatted as in `string()` (floats `%f`). All three leave the FLG-200 state alone. [string_slice.go#L65-L77](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice.go#L65-L77), [bool_slice.go#L72-L108](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool_slice.go#L72-L108), [ip_slice.go#L73-L113](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip_slice.go#L73-L113), [ip_slice_test.go#L247-L283](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/ip_slice_test.go#L247-L283)
- FLG-213 MUST: a slice with an empty default has `def_value` `[]`. [int_slice.go#L46-L52](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/int_slice.go#L46-L52)

### 4.19 Map values

- FLG-220 MUST: `stringToString` set: text with no `=` fails with `<text> must be formatted as key=value`. Exactly one `=` makes the whole text, with leading/trailing `"` removed, one pair, so `a=1,2` gives `{a: "1,2"}`. Two or more `=` parse the text as one CSV record; a second record fails with `must be a single CSV record; quote fields containing newlines`. Each field splits at its first `=`; a field without `=` fails with `<field> must be formatted as key=value`. [string_to_string.go#L26-L53](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string.go#L26-L53), [string_to_string_test.go#L16-L190](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string_test.go#L16-L190)
- FLG-221 MUST: the first successful `stringToString` set clears the default entries. Later sets merge, later keys overwriting earlier ones. `=,=,=` gives `{"": ""}`; `--arg a=1,b=2 --arg c=3 --arg a=2` gives `{a:2,b:2,c:3}`. [string_to_string.go#L55-L69](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string.go#L55-L69), [string_to_string_test.go#L41-L126](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string_test.go#L41-L126)
- FLG-222 MUST: a failed `stringToString` set leaves the map and `changed` unchanged. [string_to_string_test.go#L162-L174](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string_test.go#L162-L174)
- FLG-223 MUST: `stringToString` `string()` sorts keys by byte value, encodes the `k=v` records as one CSV record (FLG-202 quoting), removes only the trailing newline and wraps it in `[...]`. Trailing spaces, tabs and NBSPs in values are kept: `[key=value ]`, `["key=a,b "]`. Type `stringToString`. [string_to_string.go#L76-L96](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string.go#L76-L96), [string_to_string_test.go#L416-L448](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string_test.go#L416-L448)
- FLG-224 MUST: `stringToInt`/`stringToInt64` split on every `,` (no CSV). Each pair splits at its first `=` (otherwise `<pair> must be formatted as key=value`). The value is parsed with `Atoi` or `ParseInt(v, 10, 64)` (raw errors). The first set **replaces** the map entirely; later sets merge. Types `stringToInt`, `stringToInt64`. [string_to_int.go#L24-L51](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_int.go#L24-L51), [string_to_int64.go#L24-L51](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_int64.go#L24-L51), [string_to_int_test.go#L41-L156](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_int_test.go#L41-L156)
- FLG-225 MUST: `stringToInt`/`stringToInt64` `string()` is `[k=v,k2=v2]` without CSV quoting. Deviation: keys are sorted by byte value. Upstream uses Go's random map order, which makes the `DefValue` of a multi-key default non-deterministic. [string_to_int.go#L53-L66](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_int.go#L53-L66), [string_to_int64.go#L53-L66](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_int64.go#L53-L66)
- FLG-226 MUST: `get_string_to_string` returns the current map, or an empty map when the default was empty or missing. [string_to_string.go#L98-L116](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string.go#L98-L116), [string_to_string_test.go#L402-L414](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string_test.go#L402-L414)
- FLG-227 MUST: a map with an empty default has `def_value` `[]`, which usage shows as `(default [])` (FLG-248). [flag.go#L632-L644](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L632-L644)

### 4.20 Typed getters

- FLG-230 MUST: `get[K](name)` fails with NOT_EXIST `flag "<name>" does not exist` when the flag is missing. When the flag's `type_name()` isn't `K.TYPE_NAME` it fails with TYPE_MISMATCH: `get_int("duration")` gives `trying to get int value of flag of type duration`. [flag.go#L451-L479](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L451-L479), [flag_test.go#L373-L375](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L373-L375)
- FLG-231 MUST: getters return the value upstream would return by converting `string()` back. For every built-in that equals the stored value, with one exception: a `stringSlice`/`stringArray` holding exactly one empty element returns an empty list (`--sa=` → `[]`). [flag.go#L473-L478](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L473-L478), [string_array.go#L53-L72](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_array.go#L53-L72), [string_array_test.go#L41-L56](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_array_test.go#L41-L56)
- FLG-232 MUST: Deviation: `float32Slice`/`float64Slice` getters return the stored values exactly. Upstream converts through `%f` and loses every digit past the sixth decimal (`1e-7` comes back as `0`). [float64_slice.go#L46-L52](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/float64_slice.go#L46-L52), [float64_slice.go#L96-L127](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/float64_slice.go#L96-L127)
- FLG-233 MUST: kinds are told apart by type name only. `count` isn't `int` (`get_int` on a count flag fails), and `func`/`boolfunc` have no getter. [count.go#L41-L48](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/count.go#L41-L48)
- FLG-234 MUST: getters work before and without `parse` and then return defaults. [string_slice_test.go#L25-L40](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_slice_test.go#L25-L40), [string_to_string_test.go#L305-L320](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/string_to_string_test.go#L305-L320)
- FLG-235 MUST: named getter wrappers exist for every valued kind and follow upstream names in snake_case: `get_bool`, `get_int`..`get_int64`, `get_uint`..`get_uint64`, `get_float32`, `get_float64`, `get_string`, `get_count`, `get_duration`, `get_ip`, `get_ipv4_mask`, `get_ip_net`, `get_bytes_hex`, `get_bytes_base64`, `get_time`, `get_<slice kind>`, `get_string_array`, `get_string_to_string`, `get_string_to_int`, `get_string_to_int64`. [flag.go#L451-L479](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L451-L479)

### 4.21 Usage formatting

- FLG-240 MUST: `unquote_usage(flag)` finds the first pair of backquotes in `usage`. The placeholder is the text between them, and the returned usage has those two backquotes removed (later pairs are left alone). With a single backquote, usage is unchanged and the placeholder falls back to FLG-241. [flag.go#L647-L666](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L647-L666)
- FLG-241 MUST: the fallback placeholder is the type name, or `""` for bool-like values. It is then mapped: `bool`,`boolfunc` → `""`; `func` → `value`; `float64` → `float`; `int64` → `int`; `uint64` → `uint`; `stringSlice` → `strings`; `intSlice` → `ints`; `uintSlice` → `uints`; `boolSlice` → `bools`. Every other type name is used as is (`duration`, `count`, `stringArray`, `float32`, `int32Slice`, `stringToString`, `ipMask`, `ipNet`, `time`, custom names). [flag.go#L668-L693](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L668-L693)
- FLG-242 MUST: `flag_usages_wrapped(cols)` emits one line per non-hidden flag, in `visit_all` order. Deprecated flags are hidden unless their `hidden` was reset. [flag.go#L784-L788](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L784-L788), [flag_test.go#L1292-L1323](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1292-L1323), [flag_test.go#L1456-L1468](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1456-L1468)
- FLG-243 MUST: the line prefix is `  -<s>, --<name>` when the flag has a shorthand that isn't deprecated, otherwise `      --<name>` (6 spaces). [flag.go#L789-L794](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L789-L794), [flag_test.go#L1325-L1340](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1325-L1340)
- FLG-244 MUST: next, a bool-like value with type `bool` appends `[=true|false]` and ignores any backquoted placeholder. Otherwise a non-empty placeholder appends ` <placeholder>`. [flag.go#L796-L801](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L796-L801), [printusage_test.go#L9-L15](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/printusage_test.go#L9-L15)
- FLG-245 MUST: a non-empty `no_opt_def_val` then appends a suffix: type `string` → `[="<v>"]` (no escaping); `bool`/`boolfunc` → `[=<v>]` only if `v != "true"`; `count` → `[=<v>]` only if `v != "+1"`; any other type → `[=<v>]`. So a custom bool-like type shows `[=true]` and a bool with `no_opt_def_val="false"` shows `[=true|false][=false]`. [flag.go#L803-L818](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L803-L818), [flag_test.go#L1486-L1508](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1486-L1508), [flag_test.go#L1599-L1613](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1599-L1613)
- FLG-246 MUST: alignment uses **byte** lengths. With `M` the longest prefix (FLG-243 to FLG-245), each line is `prefix + " " + (M + 1 - len(prefix)) spaces + " " + wrapped_usage + "\n"`, so descriptions start at column `M + 3`. This is upstream's deliberate off-by-one. [flag.go#L820-L847](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L820-L847), [flag_test.go#L1486-L1508](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1486-L1508)
- FLG-247 MUST: the usage text gets ` (default <def_value>)` unless the default is a zero value (FLG-248). For type `string` the value is Go-`%q` quoted (`(default "foo")`). Then ` (DEPRECATED: <msg>)` is added when `deprecated` is non-empty. [flag.go#L827-L837](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L827-L837), [flag_test.go#L1304-L1323](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1304-L1323)
- FLG-248 MUST: a default is a zero value when: bool-like and `def_value` is `false` or `""`; `duration` and `0` or `0s`; `int`,`int8`,`int32`,`int64`,`uint`..`uint64`,`count`,`float32`,`float64` and `0`; `string` and `""`; `ip`,`ipMask`,`ipNet` and `<nil>`; `intSlice`,`stringSlice`,`stringArray` and `[]`; any other kind (including `int16`, the other slices, maps, bytes, time, func and custom values) when `def_value` is `false`, `<nil>`, `""` or `0`. So `float64Slice` or `stringToString` with an empty default show `(default [])`. The test uses `def_value`, never the current value. [flag.go#L614-L645](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L614-L645), [flag_test.go#L1537-L1583](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1537-L1583)
- FLG-249 MUST: with `cols == 0`, each `\n` in the usage text becomes `\n` plus `M+3` spaces. [flag.go#L727-L730](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L727-L730), [printusage_test.go#L9-L35](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/printusage_test.go#L9-L35)
- FLG-250 MUST: with `cols > 0`, the available width is `cols - (M+3)`. If it's under 24, the description moves to the next line at indent 16 (available `cols - 16`). If that's still under 24, the text isn't wrapped at all and is formatted as in FLG-249 with the original indent. [flag.go#L732-L751](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L732-L751), [printusage_test.go#L92-L101](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/printusage_test.go#L92-L101)
- FLG-251 MUST: wrapping works on bytes, with a 5-byte "slop" so short orphan words are avoided. Each chunk is taken by `wrapN(width-5, 5, rest)`: (a) if `width-5+5 > len(rest)` the rest is emitted whole; (b) otherwise break at the last space, tab or newline within the first `width-5` bytes. If that is at index ≤0, emit the rest up to the first whitespace (an over-wide word on its own line) and continue after it, or the whole rest if there is no whitespace. (c) A newline before that break point (index >0) breaks at the newline instead. The separator byte is dropped. Chunks after the first start with `\n` plus the indent, and newlines inside a chunk also get the indent. [flag.go#L696-L722](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L696-L722), [flag.go#L753-L772](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L753-L772), [printusage_test.go#L50-L90](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/printusage_test.go#L50-L90)
- FLG-252 MUST: the output is the concatenation of the lines, each ending in `\n`. A flag with empty usage keeps its trailing spaces. `flag_usages()` equals `flag_usages_wrapped(0)`. [flag.go#L842-L856](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L842-L856)
- FLG-253 MUST: the TestPrintDefaults golden output (23 flags covering bool, shorthand, backquoted names, `NoOptDefVal` for string/int, IP types, slices, count and custom values, one of them set before rendering) is reproduced byte for byte. [flag_test.go#L1486-L1583](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L1486-L1583)
- FLG-254 SHOULD: keep byte-length alignment for parity even though non-ASCII placeholders then misalign (Q4).

### 4.22 Process-global set and Go interop

- FLG-260 SHOULD: `command_line()` returns a lazily created, process-global `ArcPointer[FlagSet]` named `argv[0]` with `ExitOnError`, and `parse_command_line()` parses `argv[1:]`. Cobra merges this set into every root's persistent flags. [flag.go#L1379-L1405](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L1379-L1405), [cobra/command.go#L1918](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1918)
- FLG-261 MUST NOT: implement Go `flag` interop (`AddGoFlag`, `AddGoFlagSet`, `PFlagFromGoFlag`, `CopyToGoFlagSet`, `ParseSkippedFlags`, the skipping of `-test.*`) or `TextVar`/`GetText` (they depend on Go reflection type names such as `*time.Time`). A custom `Value` replaces `TextVar`. [golangflag.go#L14-L160](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/golangflag.go#L14-L160), [text.go#L1-L80](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/text.go#L1-L80)
- FLG-262 MAY: provide package-level wrappers (`pflag.parse()`, `pflag.bool(...)`, ...) that delegate to `command_line()`. Upstream has them for every method. [flag.go#L388-L423](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L388-L423)

### 4.23 Go-compatibility helpers (shared module, §3.8)

- FLG-270 MUST: `go_quote` matches Go `strconv.Quote` byte for byte: `\a \b \f \n \r \t \v \\ \"`, `\xNN` for invalid UTF-8 bytes and for control bytes without a short escape, `\uNNNN`/`\UNNNNNNNN` for non-printable runes, printable runes literal. `go_quote_rune` is the same inside single quotes, with `\'`. (inferred from Go stdlib)
- FLG-271 MUST: `NumError.message()` is `strconv.<Func>: parsing <go_quote(input)>: <invalid syntax|value out of range>` with `Func` one of `ParseInt`, `ParseUint`, `ParseFloat`, `ParseBool`, `Atoi`. `Atoi` reports `Atoi` even when it falls back to `ParseInt` internally. (inferred from Go stdlib)
- FLG-272 MUST: `parse_duration` errors read `time: invalid duration <q>`, `time: missing unit in duration <q>` and `time: unknown unit <q-unit> in duration <q>`, where `<q>` uses Go `time`'s own quoting (`\xNN` for non-ASCII and control bytes). (inferred)
- FLG-273 MUST: `csv_read_record`/`csv_write_record` match Go `encoding/csv` defaults, including error text and the line/column numbering in messages. (inferred)
- FLG-274 MUST: `parse_ip`, `parse_cidr` and the IP/mask/network formatting match Go `net`. IPv4 parts with leading zeros are rejected (inferred: Go ≥1.17).
- FLG-275 MUST: `format_float_g_shortest` matches Go `strconv.FormatFloat(x,'g',-1,bits)`: shortest round-trip digits, exponent form iff the decimal exponent is < -4 or ≥ 6 (`100000`, `1e+06`, `1.234567e+06`, `0.0001`, `1e-05`), exponent with sign and at least 2 digits. `format_float_f6` matches Go `%f` (6 decimals, correctly rounded from the exact binary value). (inferred; checked by the §5.1 step 6 tables)
- FLG-276 MUST: Go layout time parsing and formatting is the shared implementation from 05-log (LOG-159), extended with parsing. `RFC3339Nano` formatting drops trailing zero nanoseconds. (inferred)

### 4.24 Mojo API shape

- FLG-280 MUST: values bound to caller storage use `Binding[T]` (an `ArcPointer` cell). There is no raw pointer binding. A definer without `_var` returns the new cell; a `_var` definer stores the default into the caller's cell. [bool.go#L25-L28](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool.go#L25-L28), [bool.go#L86-L95](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/bool.go#L86-L95)
- FLG-281 MUST: built-in values are a closed `Variant` (§3.2). Custom values enter only through `AnyValue.wrap[T: Value]`. Code that branches on value kind (zero-default test, usage suffix, getter type check) matches on `FlagValue.kind()` or `type_name()`, never on a user type. [flag.go#L614-L645](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag.go#L614-L645)
- FLG-282 MUST: flags are `ArcPointer[Flag]` handles shared between sets (FLG-075). `lookup` returns the handle, so the Go idiom `Lookup(n).NoOptDefVal = "x"` works as `lookup(n).value()[].no_opt_def_val = "x"`. [flag_test.go#L228-L231](https://github.com/spf13/pflag/blob/d77ebfaebd65f3d860d1351b6b4b01827e54e8e5/flag_test.go#L228-L231)
- FLG-283 MUST: definition-time errors (FLG-023..FLG-025, FLG-041, FLG-064) raise instead of panicking, after writing the upstream text to `output()`.
- FLG-284 MUST: `parse`/`parse_all`/`set` return `Optional[FlagError]`. Getters `raise` an `Error` whose message is `FlagError.message()`.
- FLG-285 MUST: one generic `add[K]`/`add_var[K]`/`get[K]` implementation covers every valued kind. The named wrappers are thin and generated, with no hand-copied logic per type.

## 5. Test plan

### 5.1 Golden files from upstream Go (process; Go can't run here)

Run on another machine with Go ≥1.21:

1. Create `gen/pflaggolden/` with a `go.mod` that requires `github.com/spf13/pflag` and adds
   `replace github.com/spf13/pflag => github.com/spf13/pflag d77ebfaebd65f3d860d1351b6b4b01827e54e8e5`.
   Record the Go version in the output header.
2. `cases.json` describes cases. Each case has: a flag set (name, error handling, `sort_flags`,
   interspersed, unknown-flag policy, normalizer chosen from a fixed list
   `identity | word_sep_dot | alias_old_valid`, and a list of flags `{kind, name, short, default
   text, usage, no_opt_def_val?, hidden?, deprecated?, shorthand_deprecated?}`), plus an argument
   vector. Defaults are given as text and applied with `Set` on a temporary value, so Go and Mojo
   build identical defaults.
3. The generator runs `Parse` with `SetOutput(&buf)` and writes per case: each flag's `String()`,
   `Changed`, `DefValue`, `NoOptDefVal`; `Args()`, `ArgsLenAtDash()`, `NFlag()`; the error's
   message, Go type and accessor values; the output buffer; `FlagUsagesWrapped(c)` for
   `c ∈ {0, 20, 40, 60, 80, 120}`; and every typed getter result or error. Files go to
   `testdata/golden/pflag/<case>.json`.
4. Case families: every upstream test scenario in §5.2 rewritten as data; one case per value kind
   × {valid, invalid, empty, whitespace, boundary}; every shorthand rule in §4.8 × {bool, count,
   string with `NoOptDefVal`, int with `NoOptDefVal`, required int}; every unknown-flag policy ×
   interspersed on/off × {long, `--x=v`, `-x`, `-x=v`, mixed cluster}; help with and without a
   defined `help`/`h`; deprecation and shorthand deprecation with the alias normalizer.
5. A differential fuzz set: 2,000 random argument vectors over a fixed 12-flag set, built from the
   token alphabet `{--, -, "", -a, -ab, -n5, -n, -n=, --name, --name=, --name=v, --unknown,
   -u, -h, --help, value, -1, ---x}` with fixed seeds. Store inputs and outputs.
6. Go stdlib tables for §3.8, shared with 05-log/03-components: `strconv.Quote`/`QuoteRune` on
   500 strings (ASCII, controls, invalid UTF-8, emoji, combining marks); `ParseInt/ParseUint/
   ParseFloat/ParseBool/Atoi` results and errors on 300 inputs; `FormatFloat('g',-1)` and `%f`
   on 300 floats (32- and 64-bit); `ParseDuration`/`Duration.String`; csv read/write on 100
   records; `net.ParseIP`/`ParseCIDR`/`String`; hex/base64 errors.
7. Deviations (FLG-026, FLG-055, FLG-064, FLG-112, FLG-113, FLG-225, FLG-232): test the fixed
   expectation only (README D6).

### 5.2 Unit tests to port (one Mojo test per upstream test)

- `flag_test.go`: TestEverything, TestNoArgument, TestUsage, TestAddFlagSet, TestAnnotation,
  TestName, testParse via TestParse/TestFlagSetParse, TestInvalidArgumentMessages,
  testParseAll/TestParseAll, TestIgnoreUnknownFlags(+BackwardsCompat as a single test),
  TestIgnoreUnknownFlagsAndPassToArgs, TestParseRepeated, TestShorthand, TestShorthandLookup,
  TestChangedHelper, TestWordSepNormalizedNames, TestCustomNormalizedNames,
  TestNormalizationFuncShouldChangeFlagName, TestNormalizationSharedFlags,
  TestNormalizationSetFlags, TestUserDefined, TestSetOutput, TestOutput, TestHelp,
  TestNoInterspersed, TestTermination, TestDeprecatedFlagInDocs, TestUnHiddenDeprecatedFlagInDocs,
  TestDeprecatedFlagShorthandInDocs, TestDeprecatedFlagUsage, TestDeprecatedFlagShorthandUsage,
  TestDeprecatedFlagUsageNormalized, TestDeprecatedFlagUsageAlias,
  TestMultipleNormalizeFlagNameInvocations, TestHiddenFlagInUsage, TestHiddenFlagUsage,
  TestPrintDefaults (byte-exact), TestCustomIsBoolFlagDefaultIsZeroValue,
  TestPrintDefaultsCustomIsBoolFlagOmitsDefault, TestVisitAllFlagOrder, TestVisitFlagOrder,
  TestShortFlagNoOptDefValWithExplicitValue, TestShortFlagNoOptDefValInClusterKeepsCurrentSemantics,
  TestShortRequiredFlagAcceptsDashPrefixedValue, TestPassUnknownFlagToArgsWithNonInterspersed,
  TestNewFlagSetDefaultUsage, TestFlagSetInitDefaultUsage. TestChangingArgs/TestBoolP need
  FLG-260; skip them if Q3 drops the global.
- `printusage_test.go`: TestPrintUsage, TestPrintUsage_2,
  TestFlagUsagesWrappedContinuesAfterUnbreakableWord, TestFlagUsagesWrappedTooNarrowKeepsMultilineIndent.
- `errors_test.go`: all 4. `bool_test.go`: all 11 (tri-state custom value).
  `count_test.go`: TestCount, TestCountPreservesValueOnError. `native_int_range_test.go`.
- Value files: `bytes_test` (2), `ip_test` (2), `ipnet_test`, `ipmask_test` (2), `time_test` (3),
  `func_test` (3), `bool_func_test` (3), `string_slice_test` (10), `string_array_test` (8),
  `string_to_string_test` (11), `string_to_int_test` (5), `string_to_int64_test` (5),
  `bool_slice_test` (7), `int_slice_test` (5), `int32_slice_test` (6), `int64_slice_test` (6),
  `uint_slice_test` (7), `float32_slice_test` (6), `float64_slice_test` (6),
  `duration_slice_test` (6), `ip_slice_test` (9), `ipnet_slice_test` (9).
- `example_test.go`: ExampleFlagSet_ShorthandLookup, ExampleFlagSet_StringToString (string form
  `map[a:2 b:2 d:4]` becomes a dict comparison), ExampleFlagSet_SetInterspersed.
- Not ported (non-goals): `golangflag_test.go`, `func_go1.21_test.go`, `bool_func_go1.21_test.go`
  (Go stdlib `flag` compatibility), `text_test.go` (TextVar). Re-express TestText's cases as a
  custom `Value` test for FLG-162.

New Mojo-only tests:

- `Binding` semantics: a `_var` definer writes the default into the caller's cell, and parse
  updates it (FLG-280).
- Shared flags: after `child.add_flag_set(parent)` and `child.parse([...])`, `parent.changed(...)`
  and the parent's value reflect the parse (FLG-075).
- `AnyValue` with a slice-capable custom type: `as_slice()` works; dropping the set frees the
  value exactly once (FLG-161, FLG-162).
- Definition errors raise and leave the set unchanged (FLG-026). Their text is written to output
  (FLG-023..FLG-025).
- `get[K]` and the named wrappers agree for all 37 kinds (FLG-285).
- Every deviation, against its fixed expectation.
- The 06-cli fang goldens, re-run through the cobra port backed by this package: they must stay
  byte-identical (§1.3).

### 5.3 Process tests (no pty needed)

pflag never touches a terminal. Only the error modes need a subprocess. A small Mojo binary with
`EXIT_ON_ERROR` is run on `--help` (exit 0, usage on stderr), on `--nope` (exit 2, stderr is the
usage followed by `unknown flag: --nope\n`) and on `-h`. A `PANIC_ON_ERROR` binary must exit
non-zero (abort) with the message on stderr. Python's `subprocess` in the pixi env is enough.

## 6. Non-goals / deferred, and open questions

Non-goals:

- Go `flag` interop and `-test.*` skipping (FLG-261, FLG-112). `TextVar`/`GetText`: use a custom
  `Value`.
- The deprecated `ParseErrorsWhitelist` field. It is an alias of the allowlist struct, and cobra
  HEAD already writes `ParseErrorsAllowlist` ([cobra/command.go#L1880](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L1880)).
- `Get()` on values and reflection-based type names.
- Thread safety. Upstream isn't safe for concurrent use either (inferred: no locks).

Deferred:

- `escaping` closures for `Func`/`BoolFunc`/`UsageFn` (Q6).
- Unicode-width alignment in usage (Q4).

Open questions:

1. **Q1, `NoOptDefVal` consumption for count flags (behaviour change #2).** HEAD makes `-v file`
   fail for count flags, and cobra's command finder disagrees with it (stripFlags assumes no
   value, [cobra/command.go#L691-L700](https://github.com/spf13/cobra/blob/adbc8813901bba65827259daa8e22ff94ec1f30e/command.go#L691-L700)). The options: (a) follow HEAD exactly (this spec's default,
   FLG-103); (b) Deviation: exclude `count` from FLG-103 so `-v x` keeps v1.0.6 behaviour and
   matches cobra. **Decided 2026-11-18: (a), follow HEAD (README D12).** FLG-103 stands as
   written; the cobra port fixes its command finder to match (09-cobra.md Q3).
2. **Q2, error transport.** Are typed `raises FlagError` available in the pinned Mojo? If so,
   `parse` can raise instead of returning `Optional[FlagError]`. Either way the message text is
   fixed by §4.11.
3. **Q3, process-global `CommandLine`.** Does Mojo support module-level mutable globals well
   enough (inferred: limited)? If not, cobra drops the `AddFlagSet(CommandLine)` merge
   (09-cobra.md) and FLG-260/FLG-262 become non-goals.
4. **Q4, byte vs display-width alignment** in `flag_usages_wrapped` (FLG-246, FLG-251). Parity
   says bytes. README D5 offers a width function. Only cobra's default usage template is affected
   (fang computes its own widths).
5. **Q5, custom values: vtable `AnyValue` or a generic `FlagSet[Ext: Value]`.** The vtable keeps
   `FlagSet` and cobra's `Command` non-generic. A generic parameter is type-safe but spreads
   through cobra. Decide together with 05-log Q3 and 04-forms Q3 (trait objects).
6. **Q6, closures.** `Func`/`BoolFunc` callbacks and `usage` are plain `fn` pointers here. If the
   README D2 spike shows `escaping` closures can be stored, switch, so callbacks can capture
   state.
7. **Q7, Go stdlib error texts.** csv, hex, base64, net, ParseDuration and strconv texts are
   inferred from memory of the Go standard library. Confirm them with the §5.1 step 6 tables
   before implementing. Alternatively, approve shorter, non-Go causes for the raw-error kinds
   (count, slices, maps, ipNet, bytes) as a Deviation. Recommendation: match Go. They show up in
   CLI error output.
8. **Q8, version alignment for goldens.** fang pins pflag v1.0.6 and cobra HEAD pins v1.0.9. The
   09-cobra and 06-cli goldens must be regenerated against pflag `d77ebfa` (same `replace`
   directive as §5.1), or the inherited fang goldens must be checked to be unaffected (§1.3 says
   they are).
9. **Q9, approve the deviations**: FLG-026 (atomic definition errors), FLG-055 (`ArgsLenAtDash`
   reset), FLG-064 (normalize collisions raise), FLG-112 (no `-test.` skipping), FLG-113 (UTF-8
   character in messages), FLG-225 (sorted `stringToInt` output), FLG-232 (exact float-slice
   getters).
