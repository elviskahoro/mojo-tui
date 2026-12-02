# 05 - Log (charmbracelet/log) spec for the Mojo port

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `charm.land/log/v2` at commit `394fd9b15aba02cf7dd118b345248855174a90a4`.
All citations below are pinned to that commit. Base URL:
`https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/`.

Requirement prefix: `LOG-`.

## 1. Scope & upstream summary

`log` is a small (about 1.4k lines of Go, 3.6k with tests) leveled, structured,
human-readable logger. One `Logger` type does everything:

- Filters records by integer `Level` (Debug -4, Info 0, Warn 4, Error 8, Fatal 12, plus an
  internal "no level" used by `Print`).
- Builds a flat key/value list per record: timestamp, level, caller, prefix, message,
  logger fields, call-site key/values, in that order
  ([logger.go#L83-L122](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L83-L122)).
- Hands that list to one of three formatters: Text (styled, default), JSON, logfmt.
- Writes the whole record to an `io.Writer` with one `Write` call, under a per-logger mutex.
- Provides sub-loggers (`With`, `WithPrefix`), a lazily created global default logger with
  package-level wrappers, an adapter that turns it into a Go std-lib `*log.Logger`, a
  `slog.Handler` implementation, and `context.Context` helpers.

Dependencies on other Charm packages:

- **Lip Gloss** (`charm.land/lipgloss/v2`): every text-formatter element is rendered through a
  `lipgloss.Style` (`Styles` struct, [styles.go#L10-L40](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/styles.go#L10-L40)). The level
  badge relies on `Style.SetString`, `Width(5)`, `Bold`, `Foreground(Color("63"))`.
  The Mojo port depends on the Lip Gloss spec (style rendering, `width` padding, ANSI-aware
  width) - see the Lip Gloss spec file in this directory.
- **colorprofile** (`github.com/charmbracelet/colorprofile`): the output writer is wrapped in a
  `colorprofile.Writer` that downsamples or strips ANSI sequences according to a detected or
  forced profile ([logger.go#L26](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L26),
  [pkg.go#L64-L66](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L64-L66)). The Mojo port needs an equivalent "profile writer"
  (this belongs to the terminal / color layer, shared with Lip Gloss).
- Third-party: `github.com/go-logfmt/logfmt` for the logfmt encoder
  ([logfmt.go#L8](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt.go#L8)); `encoding/json` for JSON values; `log/slog`.

No dependency on Bubble Tea, Bubbles or Ultraviolet. Log is a leaf library usable outside TUIs;
in the build order of PLAN.md it comes after Lip Gloss.

## 2. Concepts & key types

| Go original | Purpose | Proposed Mojo shape |
|---|---|---|
| `type Level int` + consts ([level.go#L10-L26](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level.go#L10-L26)) | Ordered severity; custom levels allowed | `@register_passable("trivial") struct Level(Comparable, Writable)` wrapping `Int`, with `alias DEBUG/INFO/WARN/ERROR/FATAL`, and `NO_LEVEL = Int.MAX` (internal) |
| `Formatter uint8` ([formatter.go#L3-L14](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/formatter.go#L3-L14)) | Output format enum | `struct Formatter` with `alias TEXT=0, JSON=1, LOGFMT=2` |
| `TimestampKey`, `MessageKey`, ... package vars ([formatter.go#L16-L27](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/formatter.go#L16-L27)) | Reserved key names, mutable globally | Per-logger `ReservedKeys` struct (default `"time","msg","level","caller","prefix"`); see open question Q4 |
| `Options` struct ([options.go#L39-L61](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options.go#L39-L61)) | Constructor config | `@fieldwise_init struct Options` with defaults; Mojo keyword args replace the struct-literal idiom |
| `TimeFunction func(time.Time) time.Time` | Clock transform (e.g. `NowUTC`) | `TimeFunction = fn (Timestamp) -> Timestamp` (non-capturing function pointer) |
| `CallerFormatter func(file, line, fn) string` | Caller rendering | `CallerFormatter = fn (StringSlice, Int, StringSlice) -> String` |
| `[]any` keyvals | Heterogeneous key/value pairs | `List[Field]` where `Field = (key: String, value: Value)`; call sites use a variadic of `Field` built by a `kv("k", v)` helper, or variadic `*args: LogValue` pairs (Section 3) |
| `any` values formatted by `fmt` `%+v` / `encoding/json` | Arbitrary user data | `Value` = `Variant[NoneValue, Bool, Int, UInt, Float64, String, ErrorValue, Timestamp, Duration, Bytes, ValueList, ValueMap, Group, Opaque]` + trait `LogValuer` |
| `Styles` ([styles.go#L10-L40](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/styles.go#L10-L40)) | Text formatter styles | `struct Styles` with `lipgloss.Style` fields and `Dict[Int, Style]` for levels, `Dict[String, Style]` for `keys` / `values` |
| `*Logger` with `*sync.RWMutex`, `*sync.Map`, atomics ([logger.go#L24-L47](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L24-L47)) | Shared mutable logger | `Logger` = handle holding `ArcPointer[LoggerCore]`; core holds config behind a lock, and an `ArcPointer[Sink]` shared by all sub-loggers |
| `colorprofile.Writer` | ANSI downsampling writer | `ProfileWriter[W: Writer]` from the color layer |
| `stdLogWriter` ([stdlog.go#L8-L45](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog.go#L8-L45)) | `io.Writer` -> leveled log | `StdLogWriter` implementing the Mojo `Writer` trait; `Logger.standard_writer(force_level)` |
| `slog.Handler` methods ([logger_121.go#L23-L70](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121.go#L23-L70)) | Backend for Go's structured logging API | `trait Handler` (enabled/handle/with_attrs/with_group) and `Record` struct; `Logger` implements it |
| `context.WithValue` helpers ([context.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/context.go)) | Pass a logger via context | Deferred (no Mojo context type). See Section 6 |

## 3. Mojo API sketch

Mojo syntax targets Mojo 1.x as pinned in PLAN.md. Names are proposals.

### 3.1 Levels

```mojo
@register_passable("trivial")
struct Level(Comparable, Writable, Stringable):
    var value: Int
    alias DEBUG = Level(-4)
    alias INFO  = Level(0)
    alias WARN  = Level(4)
    alias ERROR = Level(8)
    alias FATAL = Level(12)
    alias _NO_LEVEL = Level(Int.MAX)   # Print / Printf only, never exported

    fn __str__(self) -> String: ...    # "debug"/"info"/"warn"/"error"/"fatal", else ""

fn parse_level(s: StringSlice) raises -> Level   # case-insensitive; raises InvalidLevel
```

Go returns `(0, err)`; Mojo `raises` an `Error` whose message is `invalid level: "<input>"`
(Go `%q` quoting of the original input).

### 3.2 Values (replacing `any`)

Go accepts `any` for keys, values and the message, and relies on `fmt` (`%+v`, `Sprint`),
`fmt.Stringer`, `error`, `json.Marshaler` and `slog.LogValuer` dynamic dispatch. Mojo has no
`any`; the port uses a closed `Variant` plus one open trait.

```mojo
trait LogValuer:
    """User types implement this to become loggable (replaces Stringer/LogValuer/Marshaler)."""
    fn log_value(self) -> Value: ...

struct ErrorValue(Copyable, Movable):        # Go `error`
    var message: String

struct Group(Copyable, Movable):             # slog.Group / KindGroup
    var fields: List[Field]

struct Opaque(Copyable, Movable):            # user type pre-rendered for each formatter
    var text: String                         # Go %+v equivalent (text, logfmt)
    var json: Optional[String]               # raw JSON, None -> encode `text` as JSON string

alias Value = Variant[
    NoneValue, Bool, Int, UInt, Float64, String,
    ErrorValue, Timestamp, Duration, Bytes,
    List[Value],                   # needs boxing: see note
    List[Tuple[String, Value]],    # ordered map
    Group, Opaque,
]

@fieldwise_init
struct Field(Copyable, Movable):
    var key: String
    var value: Value

fn kv[T: ToValue](key: StringSlice, value: T) -> Field
```

Notes:
- Recursive `Variant` needs indirection (`ArcPointer` / `OwnedPointer` boxing of the list and
  map arms) (inferred: Mojo Variant cannot directly contain itself).
- `ToValue` is a trait with conformances for built-ins and a blanket path for `LogValuer`.
- Go maps print in sorted key order in both `fmt` and `encoding/json`; the Mojo ordered map arm
  MUST be sorted by key at render time to match (LOG-075, LOG-104).
- Go struct printing (`{foo:bar}`) is reflection-driven. Mojo has no runtime reflection in
  stable form; user structs log via `LogValuer` returning `Opaque` or `Group`. Exact parity for
  arbitrary structs is a non-goal (Section 6).

### 3.3 Logger and options

Go uses an `Options` struct plus ~13 setters; `LoggerOption = func(*Logger)` exists but is
unused (functional options are vestigial, [logger.go#L21-L22](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L21-L22)). Mojo
keyword arguments with defaults replace the struct literal:

```mojo
@fieldwise_init
struct Options(Copyable, Movable):
    var time_function: Optional[TimeFunction]     # None -> identity
    var time_format: String                       # "" -> DEFAULT_TIME_FORMAT
    var level: Level                              # default INFO
    var prefix: String
    var report_timestamp: Bool
    var report_caller: Bool
    var caller_formatter: Optional[CallerFormatter]   # None -> short_caller_formatter
    var caller_offset: Int
    var fields: List[Field]
    var formatter: Formatter

alias DEFAULT_TIME_FORMAT = "2006/01/02 15:04:05"   # Go layout; see Q1

struct Logger(Copyable, Movable):                # cheap handle; copies share state
    var _core: ArcPointer[LoggerCore]

    @staticmethod
    fn new[W: Writer & Movable](owned w: W) -> Logger
    @staticmethod
    fn with_options[W: Writer & Movable](owned w: W, opts: Options) -> Logger

    # emitting
    @always_inline
    fn log(self, level: Level, msg: StringSlice, *fields: Field)
    fn debug(self, msg: StringSlice, *fields: Field)   # also info/warn/error/print
    fn fatal(self, msg: StringSlice, *fields: Field)   # logs, then exit(1)
    fn logf[*Ts: Writable](self, level: Level, fmt: StringSlice, *args: *Ts)  # + debugf..printf

    # config (all thread-safe)
    fn set_level(self, l: Level);  fn get_level(self) -> Level
    fn set_prefix(self, p: String); fn get_prefix(self) -> String
    fn set_report_timestamp(self, b: Bool); fn set_report_caller(self, b: Bool)
    fn set_time_format(self, f: String);   fn set_time_function(self, f: TimeFunction)
    fn set_output[W: Writer & Movable](self, owned w: W)
    fn set_discard(self)                                      # replaces `w == io.Discard`
    fn set_color_profile(self, p: ColorProfile)
    fn set_formatter(self, f: Formatter)
    fn set_caller_formatter(self, f: CallerFormatter); fn set_caller_offset(self, n: Int)
    fn set_styles(self, s: Optional[Styles])                  # None -> default_styles()

    # derivation
    fn with_fields(self, *fields: Field) -> Logger            # Go `With`
    fn with_prefix(self, prefix: String) -> Logger
```

`Logger` methods take `self` (not `mut self`) because state is behind the shared core; Mojo
copy of the handle aliases the same logger, matching Go `*Logger` semantics.

### 3.4 Caller reporting (replacing `runtime.Callers` + `Helper()`)

Go walks the goroutine stack at log time, skipping `callerOffset + 2` frames and any frame
whose function was registered via `Helper()`
([logger.go#L65-L79](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L65-L79), [logger.go#L151-L162](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L151-L162)).
Mojo has no portable stack-walking API. Proposal:

- Logging entry points are `@always_inline` and capture the call site with Mojo's
  `__call_location()` (from `builtin._location`), producing `SourceLocation(file, line, col)`
  (inferred: this intrinsic exists and works only inside `@always_inline` functions; verify on
  the pinned Mojo version).
- `Helper()` is replaced by propagation: a user helper that wants its own caller reported marks
  itself `@always_inline` and calls `logger.log_at(loc, ...)` with `__call_location[inline_count=N]()`.
  There is no runtime registry. `caller_offset` maps to `inline_count` and is compile-time only
  (inferred design).
- The function name argument to `CallerFormatter` is `""` in Mojo unless a future intrinsic
  provides it (see Q2).

### 3.5 Concurrency (replacing `sync.RWMutex`, atomics, `sync.Map`)

Go: per-logger `*sync.RWMutex` guards config and the shared `bytes.Buffer`; `level` and
`isDiscard` are read atomically on the hot path; `With` gives the child a **new** mutex and
buffer but shares the underlying `io.Writer` ([logger.go#L331-L344](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L331-L344)).
Consequence: parent and child are not serialized against each other; each record still reaches
the writer as one `Write` call, so line-level interleaving relies on the writer.

Mojo design:

```mojo
struct Sink:                           # shared by a logger and all its sub-loggers
    var lock: Mutex                    # see below
    var writer: ProfileWriter[AnyWriter]
    var discard: Atomic[DType.uint8]

struct LoggerCore:
    var level: Atomic[DType.int64]     # lock-free hot-path filter
    var config: RWLock[Config]         # prefix, formats, flags, styles, fields
    var sink: ArcPointer[Sink]
```

- Records are formatted into a **local** `String` buffer per call (no shared buffer), then
  written under `sink.lock` in one write. This removes the Go shared-buffer hazard and makes
  parent/child output strictly line-atomic (stronger than Go; allowed, LOG-142).
- `Mutex` / `RWLock`: if the Mojo stdlib at the pinned version lacks a public mutex, implement a
  spinlock on `os.atomic.Atomic` with backoff, or wrap `pthread_mutex_t` via FFI (inferred:
  stdlib availability not verified).
- `AnyWriter`: type-erased writer (boxed trait object or `Variant[FileDescriptor, StringBuffer,
  CustomWriterPtr]`) because Mojo has no `io.Writer` interface value (see Q3).
- Config snapshot: `log()` copies (or ref-counts) the config under a read lock before
  formatting so setters never block formatting of an in-flight record for long.

### 3.6 Global default logger

```mojo
fn default() -> Logger                 # lazily creates stderr logger, report_timestamp=True
fn set_default(l: Logger)
# package-level wrappers: set_level, get_level, set_prefix, ..., info, debugf, with_fields, ...
```

Go uses `atomic.Pointer[Logger]` + `sync.Once` ([pkg.go#L16-L39](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L16-L39)). Mojo
global mutable state: use a module-level `_GLOBAL` behind an atomic pointer initialized on
first use (inferred: Mojo global variable support is limited; may need `_get_global` /
`external_call`-based storage - see Q5).

### 3.7 Std-lib adapters

Go `StandardLog()` returns a `*log.Logger` whose writer parses level prefixes. Mojo has no
standard logger type but does have the stdlib `logger` module and the `Writer` trait. Proposal:

```mojo
struct StdLogWriter(Writer):           # parse "DEBUG"/"INFO"/"WARN"/"ERROR"/"ERR" prefixes
    var logger: Logger
    var force_level: Optional[Level]
    fn write_bytes(mut self, bytes: Span[Byte, _]): ...

fn standard_writer(self, force_level: Optional[Level] = None) -> StdLogWriter
```

The `slog.Handler` surface becomes a small Mojo trait so other libraries can target it:

```mojo
@fieldwise_init
struct Record: var time: Timestamp; var level: Level; var message: String
               var fields: List[Field]; var location: Optional[SourceLocation]

trait Handler:
    fn enabled(self, level: Level) -> Bool
    fn handle(self, record: Record) raises
    fn with_attrs(self, attrs: List[Field]) -> Self
    fn with_group(self, name: String) -> Self
```

## 4. Requirements

Notation: (T) = pinned by an upstream test; otherwise read from source. "(inferred)" = not
directly read/tested upstream. Exact strings use Go escapes; `\x1b` is ESC.

### 4.1 Levels

- LOG-001 MUST: level constants are Debug=-4, Info=0, Warn=4, Error=8, Fatal=12. [level.go#L13-L23](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level.go#L13-L23)
- LOG-002 MUST: the zero/default level is Info. (T) [level_test.go#L10-L13](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level_test.go#L10-L13)
- LOG-003 MUST: level string names are `debug`, `info`, `warn`, `error`, `fatal`; any other value stringifies to `""`. [level.go#L29-L44](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level.go#L29-L44)
- LOG-004 MUST: `parse_level` is case-insensitive (`"Info"`, `"WARN"`, `"FATAL"` parse). (T) [level_test.go#L22-L51](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level_test.go#L22-L51)
- LOG-005 MUST: `parse_level` of `""` or an unknown name fails with an InvalidLevel error whose text is `invalid level: "<input>"` (input Go-quoted, original case); any fallback value is Info. (T) [level_test.go#L52-L63](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level_test.go#L52-L63), [level.go#L62-L63](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level.go#L62-L63)
- LOG-006 MUST: a record is emitted iff `record_level >= logger_level` (integer compare). [logger.go#L60-L63](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L60-L63)
- LOG-007 MUST: setting logger level 999 suppresses Info; setting -999 allows Info. (T) [logger_test.go#L64-L91](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L64-L91)
- LOG-008 MUST: arbitrary integer levels are accepted by `log`/`logf`; with logger level 500, `logf(500,"foo")` prints `foo\n` (no level badge because none is styled). (T) [logger_test.go#L282-L289](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L282-L289)
- LOG-009 MUST: `print`/`printf` use the internal max-int level, so they pass every level filter (including Fatal) and emit no level element. (T) [pkg_test.go#L77-L103](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L77-L103), [level.go#L24-L25](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level.go#L24-L25)
- LOG-010 MUST: the level key/value is included in a record only if the level has an entry in `styles.levels`; this gate applies to ALL formatters (JSON/logfmt too). (T) [logger.go#L89-L92](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L89-L92), [pkg_test.go#L233-L244](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L233-L244)
- LOG-011 MUST: in JSON, a custom level with no style yields no `level` key: `{"msg":"info"}`. (T) [pkg_test.go#L243](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L243)
- LOG-012 SHOULD: a custom level that IS styled emits `"level":""` in JSON and `level=` in logfmt because its string name is empty (inferred from [json.go#L38-L41](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L38-L41)).
- LOG-013 MUST: `fatal`/`fatalf` emit the record (subject to level filter) and then terminate the process with exit status 1, even if the record was filtered. (T) [logger.go#L374-L377](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L374-L377), [text_test.go#L228-L245](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L228-L245)
- LOG-014 SHOULD: before exiting, `fatal` flushes the sink (inferred; Go writes are unbuffered so this is implicit).

### 4.2 Logger construction and options

- LOG-020 MUST: `Options` defaults: level Info, no prefix, report_timestamp false, report_caller false, caller formatter short, caller offset 0, no fields, Text formatter. (T) [options.go#L39-L61](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options.go#L39-L61), [options_test.go#L14-L28](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go#L14-L28)
- LOG-021 MUST: empty time format becomes `DEFAULT_TIME_FORMAT` (`2006/01/02 15:04:05` layout, i.e. `YYYY/MM/DD HH:MM:SS`). (T) [pkg.go#L78-L80](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L78-L80), [options_test.go#L26](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go#L26)
- LOG-022 MUST: missing time function becomes identity (local time); missing caller formatter becomes the short formatter. (T) [pkg.go#L70-L76](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L70-L76), [options_test.go#L27](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go#L27)
- LOG-023 MUST: `Options.fields` are kept verbatim (including order) as the logger's base fields. (T) [options_test.go#L24](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go#L24)
- LOG-024 MUST: `new(w)` is `with_options(w, Options())`. [pkg.go#L42-L44](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L42-L44)
- LOG-025 MUST: construction detects the color profile from the writer and environment (NO_COLOR, TERM, tty-ness); non-tty buffers get a profile that strips all ANSI. (T, indirectly: every test using `colorprofile.NewWriter(&buf, env)` expects plain text) [pkg.go#L65-L66](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L65-L66)
- LOG-026 MUST: `set_color_profile` forces the profile, overriding detection. (T) [text_test.go#L413-L424](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L413-L424)
- LOG-027 MUST: `set_output(None)` (Go nil) resets output to stderr. [logger.go#L280-L282](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L280-L282)
- LOG-028 MUST: a discard sink short-circuits `log` before any formatting or caller capture. [logger.go#L56-L58](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L56-L58)
- LOG-029 MUST: `set_styles(None)` installs `default_styles()`; result equals a fresh default. (T) [text_test.go#L25-L31](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L25-L31)
- LOG-030 MUST: getters `get_level`, `get_prefix` return the last set values. (T) [pkg_test.go#L199-L215](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L199-L215)
- LOG-031 MUST: an unknown formatter value falls back to Text. [logger.go#L126-L135](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L126-L135)
- LOG-032 MUST: `NowUTC`-style helper `now_utc(t)` converts to UTC, usable as time function. [options.go#L21-L23](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options.go#L21-L23)

### 4.3 Record assembly (all formatters)

- LOG-040 MUST: element order is: timestamp, level, caller, prefix, message, logger fields, call-site fields. [logger.go#L83-L122](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L83-L122)
- LOG-041 MUST: timestamp is included only if report_timestamp is true AND the (time-function-transformed) time is non-zero. [logger.go#L85-L87](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L85-L87)
- LOG-042 MUST: the time function is applied to the current time for every record, and to `record.time` for handler records. [logger.go#L80](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L80), [logger_121.go#L46](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121.go#L46)
- LOG-043 MUST: caller is included only if report_caller is true, a location is available, and its file is non-empty. [logger.go#L94-L100](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L94-L100)
- LOG-044 MUST: prefix is included only if non-empty. [logger.go#L102-L104](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L102-L104)
- LOG-045 MUST: message is included only if it stringifies to a non-empty string; a None message is omitted. [logger.go#L106-L110](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L106-L110)
- LOG-046 MUST: if logger fields have odd length, a value `ErrorValue("missing value")` is appended after them (before call-site fields). [logger.go#L113-L116](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L113-L116)
- LOG-047 MUST: if call-site fields have odd length, `ErrorValue("missing value")` is appended. (T) [text_test.go#L147-L153](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L147-L153)
- LOG-048 MUST: user fields whose key equals a reserved key (`time`, `level`, `caller`, `prefix`, `msg`) are routed through the reserved-key rendering path in every formatter (e.g. a user `"msg","x"` renders as a second message in Text; a user `"level","x"` with a non-Level value is silently dropped in Text/JSON). [text.go#L175-L216](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L175-L216), [json.go#L33-L56](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L33-L56)
- LOG-049 SHOULD: the Mojo port keep LOG-048 behavior for parity, but SHOULD implement reserved elements as typed record slots internally and only emulate the collision (see Q4).
- LOG-050 MUST: reserved key names are configurable (Go: mutable package vars); changing the timestamp key to `other-time` changes the JSON key. (T) [json_test.go#L196-L209](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L196-L209)
- LOG-051 MUST: each record is written to the sink with exactly one write call, ending in `\n`. [logger.go#L137-L145](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L137-L145)
- LOG-052 SHOULD: write errors are swallowed (logging never raises to the caller); on a short write the record buffer is discarded. [logger.go#L138-L145](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L138-L145)
- LOG-053 MAY: Go leaves unwritten bytes in the shared buffer on non-short-write errors, which then prefix the next record (inferred quirk); the Mojo port MUST NOT replicate this (local buffers, LOG-140).
- LOG-054 MUST: `logf(level, fmt, args)` formats first and passes the result as the message with no fields; format-and-filter order means formatting happens even if filtered (Go) - Mojo SHOULD check the level before formatting (inferred optimization, output-identical). [logger.go#L50-L52](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L50-L52)

### 4.4 Text formatter - exact format

Default styles render to plain text when the profile strips ANSI; examples below are plain.

- LOG-060 MUST: elements are separated by a single space; no leading space before the first element; the record ends with `\n`. [text.go#L161-L165](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L161-L165), [text.go#L271](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L271)
- LOG-061 MUST: default level badge is the uppercase level name, bold, padded to width 5, with ANSI-256 foreground Debug 63, Info 86, Warn 192, Error 204, Fatal 134. [styles.go#L53-L79](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/styles.go#L53-L79)
- LOG-062 MUST: `info("info")` prints `INFO  info\n` (badge `INFO ` + space); Error prints `ERROR info\n`; Debug `DEBUG ...`; Warn `WARN  ...`. (T) [text_test.go#L112-L139](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L112-L139), [logger_test.go#L93-L140](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L93-L140)
- LOG-063 MUST: an empty message with no fields prints `INFO \n` (badge only, padding kept, no trailing separator). (T) [logger_test.go#L152-L158](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L152-L158)
- LOG-064 MUST: empty message with fields: `INFO  foo=bar\n`. (T) [logger_test.go#L159-L172](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L159-L172)
- LOG-065 MUST: timestamp renders via the time format and `styles.timestamp`, e.g. `0002/01/01 00:00:00 INFO  info\n`; with Go `time.Kitchen` layout: `12:00AM ERROR error foo\n`. (T) [pkg_test.go#L35-L75](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L35-L75), [pkg_test.go#L175-L185](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L175-L185)
- LOG-066 MUST: caller renders as `<` + caller + `>` with `styles.caller`, e.g. `INFO  <log/text_test.go:52> info\n`. (T) [text.go#L197-L203](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L197-L203), [text_test.go#L33-L100](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L33-L100)
- LOG-067 MUST: prefix renders as prefix + `:` with `styles.prefix`, e.g. `INFO  prefix: info\n`. (T) [logger_test.go#L183-L207](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L183-L207)
- LOG-068 MUST: message is rendered with `styles.message`, NOT escaped or quoted; embedded newlines are written raw. [text.go#L210-L216](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L210-L216)
- LOG-069 MUST: the level element is skipped if the level has no style, and also skipped if the style's set string renders empty. [text.go#L183-L196](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L183-L196)
- LOG-070 MUST: a custom styled level renders its style; with TrueColor and `Bold().SetString("FUNKY")`: `\x1b[1mFUNKY\x1b[m foobar\n`. (T) [text_test.go#L413-L424](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L413-L424)
- LOG-071 MUST: a field renders as `key=value` (`=` via `styles.separator`), key via `styles.keys[key]` if present else `styles.key`, value via `styles.values[key]` if present else `styles.value`. (T) [text.go#L217-L266](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L217-L266), [text_test.go#L247-L411](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L247-L411)
- LOG-072 MUST: fields with an empty key (after stringification) are skipped entirely. [text.go#L228-L230](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L228-L230)
- LOG-073 MUST: an empty value renders as `key=""` (literal two quotes, not otherwise escaped). [text.go#L224-L227](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L224-L227)
- LOG-074 MUST: values are stringified like Go `%+v`: strings verbatim; errors as their message (`key1="error value"`); booleans `true`/`false`; integers decimal; floats in Go `%v` shortest form (inferred: e.g. `1e+06`, `0.5`). (T for strings/errors) [text_test.go#L154-L160](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L154-L160)
- LOG-075 MUST: lists render as `[a b]` (space-separated, elements formatted recursively) and maps as `map[k1:v1 k2:v2]` with keys sorted; both then quoted if they contain spaces: `key1="[foo bar]"`, `key1="map[baz:qux foo:bar]"`. (T) [text_test.go#L175-L202](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L175-L202)
- LOG-076 MUST: struct-like `Opaque` values render their text form; a struct `{foo:bar}` is unquoted; `{foo:bar baz}` is quoted. (T) [text_test.go#L161-L174](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L161-L174)
- LOG-077 MUST: a value is quoted (`"` + escaped + `"`) iff it is non-empty, has no `\n`, and `needs_quoting` is true. [text.go#L249-L266](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L249-L266)
- LOG-078 MUST: `needs_quoting` is true if any ASCII byte is `"`, `=`, a space char (Unicode `IsSpace`: `\t \n \v \f \r` and space), or non-printable (controls, DEL); or any non-ASCII rune is invalid UTF-8 (RuneError), a Unicode space (e.g. U+00A0, U+2003), or non-printable per Go `unicode.IsPrint`. [text.go#L128-L159](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L128-L159)
- LOG-079 MUST: note Go `unicode.IsPrint` treats only ASCII space U+0020 as printable among spaces; quoting is triggered by U+0020 because of the explicit IsSpace check. Emoji and CJK are printable and not quoted (T: `INFO  👍 🐱\n` for message) [logger_test.go#L47-L53](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L47-L53)
- LOG-080 MUST: inside quoted values, escaping (escape_quotes=true): `"` -> `\"`; printable runes verbatim (backslash is NOT escaped); `\a \b \f \n \r \t \v` -> two-char escapes; other runes < 0x20 -> `\xHH` lowercase; invalid runes -> `�`; other non-printable < 0x10000 -> `\uHHHH`; else `\UHHHHHHHH`, all lowercase hex. [text.go#L70-L126](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L70-L126)
- LOG-081 MUST: escaping is a no-op (string returned unchanged) when no rune is non-printable and none is `"`. [text.go#L50-L58](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L50-L58), [text.go#L72-L74](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L72-L74)
- LOG-082 MUST: a value containing `\n` renders in block form: `\n  ` + key + sep + `\n`, then each line as indent-sep `  │ ` (U+2502, styled with `styles.separator`) + escaped line (quotes NOT escaped) + `\n`; the final line gets `\n` only if more fields follow. Example: `ERROR info\n  key1=\n  │ val1\n  │ val2\n`. (T) [text.go#L249-L253](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L249-L253), [text_test.go#L140-L146](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L140-L146), [text_test.go#L288-L300](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L288-L300)
- LOG-083 MUST: in block form, non-final lines use `styles.value` while the final line uses `styles.values[key]` if set (upstream inconsistency, keep for golden parity). [text.go#L26-L46](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L26-L46)
- LOG-084 MUST: in block form, empty trailing segment (value ending in `\n`) emits nothing for that segment; empty middle lines emit indent + empty value + `\n`. [text.go#L22-L47](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L22-L47)
- LOG-085 MUST: a field following a block-form field starts with a single space at the beginning of the new line (e.g. `  │ b\n k2=v\n`) (inferred from write order [text.go#L253-L256](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L253-L256)).
- LOG-086 MUST: odd keyvals render as `key3="missing value"`, styled with `styles.values["key3"]` when set. (T) [text_test.go#L148-L153](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L148-L153), [text_test.go#L313-L325](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L313-L325)
- LOG-087 MUST: keys are stringified but never quoted or escaped in Text (inferred from [text.go#L222](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text.go#L222)).
- LOG-088 MUST: with a styled profile, each piece is rendered separately: `<lvl> info <Key(k1)><Sep(=)><Value(v1)> ...`; quoting happens before styling, so quotes are inside the style span. (T) [text_test.go#L276-L336](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L276-L336)
- LOG-089 MUST: default styles: timestamp plain, caller faint, prefix bold+faint, message plain, key faint, value plain, separator faint, `keys`/`values` empty. [styles.go#L43-L83](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/styles.go#L43-L83)
- LOG-090 SHOULD: level badge width is display-cell width (Lip Gloss `Width`), so a custom badge wider than 5 is not truncated (inferred from Lip Gloss semantics).

### 4.5 JSON formatter - exact format

- LOG-100 MUST: output is a single-line JSON object, keys in record order (not sorted), no spaces, terminated by `\n`: `{"level":"info","msg":"info"}\n`. (T) [json_test.go#L27-L33](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L27-L33)
- LOG-101 MUST: timestamp is the time-format string (`{"time":"0002/01/01 00:00:00",...}`), level is the lowercase name, caller is the formatted caller without `<>`, prefix verbatim. (T) [json_test.go#L135-L194](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L135-L194)
- LOG-102 MUST: strings use Go `encoding/json` escaping with HTML escaping disabled: `"` -> `\"`, `\\`, `\n`, `\r`, `\t`, other controls `\u00XX`, U+2028/U+2029 -> ` `/` `, invalid UTF-8 -> `�`; `<>&` NOT escaped. (T for `\n` and `\"` in keys) [json.go#L144-L157](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L144-L157), [json_test.go#L49-L61](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L49-L61), [json_test.go#L282-L289](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L282-L289)
- LOG-103 MUST: error values encode as their message string; values implementing the string hook (Go `Stringer`) encode as that string; checks in that order: error, LogValuer, slog Value, Stringer, default. (T) [json.go#L68-L79](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L68-L79), [json_test.go#L69-L75](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L69-L75)
- LOG-104 MUST: lists encode as JSON arrays (`[1,2,3]`, `["foo","bar"]`), string-keyed maps as objects with sorted keys (`{"a":"b","foo":"bar"}`). (T) [json_test.go#L83-L117](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L83-L117)
- LOG-105 MUST: byte strings encode as standard base64 (`[]byte{0,1}` -> `"AAE="`). (T) [json_test.go#L235-L243](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L235-L243)
- LOG-106 MUST: odd keyvals -> `"baz":"missing value"`. (T) [json_test.go#L62-L68](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L62-L68)
- LOG-107 MUST: a value that fails to encode is replaced by `"invalid value"`, discarding partial output; a key that fails -> `"invalid key"`. (T) [json.go#L120-L142](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L120-L142), [json_test.go#L308-L316](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L308-L316)
- LOG-108 MUST: an empty object is `{}`. (T) [json_test.go#L244-L251](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L244-L251)
- LOG-109 MUST: nested map values encode recursively (`{"a":{"b":123}}`); optional/pointer-like values encode their target (`ptr(ptr("pointer"))` -> `"pointer"`). (T) [json_test.go#L272-L307](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L272-L307)
- LOG-110 MUST: Group values encode as nested objects (`"g":{"b":true}`); a top-level Group field consumes one slot (no separate key). (T) [json.go#L14-L26](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L14-L26), [logger_121_test.go#L237-L241](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L237-L241)
- LOG-111 MUST: LogValuer values are resolved before encoding: `lv` -> `42`, or a group -> `{"first":"hello","last":"world"}`. (T) [logger_121_test.go#L242-L258](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L242-L258)
- LOG-112 MUST: typed values: bool `false`, Duration as integer nanoseconds (`10800000000000` for 3h), Float64 123 -> `123` (Go shortest float formatting), UInt -> `42`, Timestamp value -> RFC 3339 with nanos (`"1970-01-01T00:00:00Z"`). (T) [logger_121_test.go#L196-L236](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L196-L236)
- LOG-113 MUST: an error wrapped as a generic value encodes as its message (`"error":"error message"`), unless the value also has a JSON hook. (T) [json.go#L90-L97](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L90-L97), [json_test.go#L118-L124](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L118-L124)
- LOG-114 MUST: keys are stringified via (string hook, error message, generic text) then JSON-encoded. [json.go#L59-L67](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json.go#L59-L67)
- LOG-115 SHOULD: a record whose call-site fields duplicate a key emits the key twice (no de-duplication) (inferred from append-only writer).
- LOG-116 MAY: Go-specific behaviors - structs with unexported fields encode `{}`, error slices encode `[{},{}]` - are reflection artifacts; the Mojo port MAY instead encode `Opaque.json` or the text form (T documents Go behavior: [json_test.go#L76-L110](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L76-L110)). Deviation must be listed in the port's parity notes.
- LOG-117 MUST: Float NaN/Inf cannot be JSON-encoded and therefore render as `"invalid value"` (inferred from Go `encoding/json` behavior + LOG-107).

### 4.6 logfmt formatter - exact format

- LOG-120 MUST: output is space-separated `key=value` pairs terminated by `\n`: `level=info msg=info foo=bar\n`. (T) [logfmt_test.go#L24-L44](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt_test.go#L24-L44)
- LOG-121 MUST: timestamp is pre-formatted with the time format; level renders via its name (`level=info`). [logfmt.go#L16-L19](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt.go#L16-L19)
- LOG-122 MUST: values containing space, `=`, `"`, control characters or non-printables are quoted with JSON-style escaping: `foo="bar\nbaz"`, `msg="info\nfoo"`, `err="foo: bar"`. (T) [logfmt_test.go#L45-L65](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt_test.go#L45-L65)
- LOG-123 MUST: odd keyvals -> `baz="missing value"`. (T) [logfmt_test.go#L66-L72](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt_test.go#L66-L72)
- LOG-124 MUST: values unsupported by the logfmt encoder (structs, slices, maps) fall back to the `%+v` text form, then quoted if needed: `foo="{bar:foo bar}"`, `foo={bar:baz}`, `foo="[bar baz]"`, `foo="[error1 error2]"`, `foo=map[bar:baz]`. (T) [logfmt.go#L25-L29](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt.go#L25-L29), [logfmt_test.go#L73-L121](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt_test.go#L73-L121)
- LOG-125 MUST: non-reserved keys are stringified; empty keys are passed through unchanged to the encoder, which rejects them (pair omitted) (inferred from go-logfmt `ErrInvalidKey` behavior, [logfmt.go#L21-L24](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt.go#L21-L24)).
- LOG-126 MUST: keys containing space, `=`, `"` or non-printables are invalid; go-logfmt drops such pairs (inferred; verify by golden generation).
- LOG-127 SHOULD: None values render as `null`, empty strings as `key=` (inferred from go-logfmt v0.6 encoder; verify by golden generation).
- LOG-128 MUST: logfmt output is never styled (no ANSI) regardless of profile. [logfmt.go#L11-L32](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt.go#L11-L32)

### 4.7 Fields, sub-loggers, prefixes

- LOG-130 MUST: `with_fields(...)` returns a new logger whose fields are parent fields followed by the new ones; the parent is unchanged. (T) [logger_test.go#L16-L62](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L16-L62)
- LOG-131 MUST: `with_fields()` with no args yields output identical to the parent (`INFO  info\n`). (T) [logger_test.go#L27-L32](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L27-L32)
- LOG-132 MUST: sub-logger fields precede call-site fields: `INFO  info foo=bar foobar=baz\n`. (T) [logger_test.go#L40-L46](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L40-L46)
- LOG-133 MUST: a sub-logger snapshots parent config (level, prefix, formatter, time settings, caller settings, styles); later parent setter calls do not affect the child and vice versa. [logger.go#L331-L344](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L331-L344)
- LOG-134 MUST: a sub-logger shares the parent's output sink; `set_output` on either rebinds only that logger (inferred from Go copying the `colorprofile.Writer` struct by value).
- LOG-135 MUST: styles are copied on derivation (top-level struct); Go shares the inner maps (`levels`/`keys`/`values`) by reference - Mojo SHOULD deep-copy (value semantics) and document the deviation (inferred quirk).
- LOG-136 MUST: `with_prefix(p)` = `with_fields()` then `set_prefix(p)`; it replaces, not appends to, the parent prefix. (T) [logger.go#L347-L351](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L347-L351), [pkg_test.go#L228-L231](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L228-L231)
- LOG-137 MUST: helper registrations are not inherited by sub-loggers (Go creates a fresh `helpers` map) - N/A in Mojo given Section 3.4. [logger.go#L339](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L339)
- LOG-138 MUST: a context-attached sub-logger keeps its fields: `DEBUG test foo=bar\n`. (T, port only if a context facility exists) [context_test.go#L24-L33](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/context_test.go#L24-L33)

### 4.8 Concurrency

- LOG-140 MUST: formatting uses a per-call buffer; no buffer is shared between concurrent calls (Mojo design; Go uses a mutex-guarded shared buffer, [logger.go#L124-L145](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L124-L145)).
- LOG-141 MUST: concurrent `log` calls from many threads on one logger and on sub-loggers derived concurrently (100 x 2 tasks, 1000 base fields) complete without data races or crashes. (T) [logger_test.go#L209-L247](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L209-L247)
- LOG-142 MUST: each record reaches the writer atomically (no interleaving within a line), including between a logger and its sub-loggers sharing a sink (stronger than Go, which only serializes per logger).
- LOG-143 MUST: all setters/getters are safe to call concurrently with logging (`set_output`, `set_level`, `set_time_format`, `set_formatter`, `get_level`, `get_prefix`, standard writer use). (T) [logger_test.go#L249-L280](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L249-L280)
- LOG-144 MUST: the level check and discard check are lock-free atomic loads. [logger.go#L56-L63](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L56-L63)
- LOG-145 MUST: `set_default` and `default()` are safe under concurrent use; concurrent `set_default(new(discard)); default().info("foo")` does not race. (T) [pkg_test.go#L19-L33](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L19-L33)
- LOG-146 SHOULD: a record observes a consistent config snapshot (no torn prefix/format mid-record) (inferred design goal).

### 4.9 Caller and timestamp

- LOG-150 MUST: short caller formatter returns the last 2 `/`-separated path segments + `:` + line (`log/text_test.go:52`). (T) [options.go#L28-L32](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options.go#L28-L32), [options_test.go#L42-L46](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go#L42-L46)
- LOG-151 MUST: path trimming: n<=0 returns path; no `/` returns path; fewer than n segments returns path; always splits on `/` (not OS separator). [logger.go#L185-L218](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L185-L218)
- LOG-152 MUST: long caller formatter returns full file path + `:` + line. (T) [options_test.go#L47-L51](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go#L47-L51)
- LOG-153 MUST: custom caller formatters receive (file, line, function) and their return value is wrapped in `<...>` in Text (`INFO  <foo> hi\n`). (T) [options_test.go#L52-L58](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go#L52-L58)
- LOG-154 MUST: the reported line is the user's call site of `info`/`debugf`/etc., including package-level wrappers (`Debugf` at line N reports N). (T) [pkg_test.go#L139-L150](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L139-L150)
- LOG-155 MUST: a mechanism exists so a helper function can attribute its log line to its own caller (Go `Helper()`; nested and double-nested helpers resolve to the outermost non-helper caller). (T) [text_test.go#L55-L99](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L55-L99), [text_test.go#L213-L226](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L213-L226)
- LOG-156 SHOULD: Mojo implements LOG-155 with `@always_inline` + `__call_location[inline_count]` (Section 3.4) rather than a runtime registry (inferred design).
- LOG-157 MUST: `caller_offset` shifts the reported frame outward by N levels. [logger.go#L66-L68](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger.go#L66-L68)
- LOG-158 MUST: time format supports at least the Go layout tokens used by defaults and tests: `2006 01 02 15 04 05` and `time.Kitchen` (`3:04PM`); year 2 renders as `0002`. (T) [pkg_test.go#L48](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L48), [pkg_test.go#L182-L184](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L182-L184)
- LOG-159 MUST: implement the full Go reference-time layout language (decided 2026-11-18; see Q1).
- LOG-160 MUST: timestamps are wall-clock at log time passed through the time function; tests inject a constant clock. (T) [text_test.go#L21-L23](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L21-L23)

### 4.10 Global default logger

- LOG-170 MUST: `default()` lazily creates a logger writing to stderr with report_timestamp=true, created at most once. (T) [pkg.go#L22-L34](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L22-L34), [pkg_test.go#L46-L52](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L46-L52)
- LOG-171 MUST: `set_default(l)` replaces the global atomically; subsequent package-level calls use it. [pkg.go#L37-L39](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L37-L39)
- LOG-172 MUST: package-level wrappers exist for every setter/getter, `with_fields`, `with_prefix`, `log/logf`, `debug..fatal`, `debugf..fatalf`, `print/printf`, `standard_writer`. [pkg.go#L85-L248](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg.go#L85-L248)
- LOG-173 MUST: package-level `with_fields("foo","bar").info("info")` -> `0002/01/01 00:00:00 INFO  info foo=bar\n` with the test clock. (T) [pkg_test.go#L187-L197](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L187-L197)
- LOG-174 MUST: package-level formatter switch to JSON -> `{"level":"info","msg":"info"}\n`. (T) [pkg_test.go#L217-L226](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L217-L226)
- LOG-175 MUST: package-level `fatal`/`fatalf` exit with status 1. (T) [pkg_test.go#L105-L137](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L105-L137)
- LOG-176 MAY: `from_context`/`with_context` returning `default()` when absent. (T) [context_test.go#L14-L22](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/context_test.go#L14-L22)

### 4.11 Std-lib log adapter -> Mojo `StdLogWriter`

- LOG-180 MUST: each write strips exactly one trailing `\n` and becomes one record. [stdlog.go#L14](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog.go#L14)
- LOG-181 MUST: without force level, prefix detection is case-sensitive in this order: `DEBUG`, `INFO`, `WARN`, `ERROR`, `ERR`; matched prefix is removed and the remainder whitespace-trimmed; no prefix -> Info, message untouched. (T) [stdlog.go#L28-L41](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog.go#L28-L41), [stdlog_test.go#L17-L50](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog_test.go#L17-L50)
- LOG-182 MUST: prefix matching has no word boundary (`INFORMATION x` -> Info `RMATION x`; `ERRORS` -> Error `S`) (inferred from `HasPrefix`, keep for parity).
- LOG-183 MUST: with force level Debug/Info/Warn/Error, the text is logged verbatim at that level; Debug is filtered at default level (`""`). (T) [stdlog_test.go#L52-L84](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog_test.go#L52-L84)
- LOG-184 MUST: force level Fatal or any custom level produces no output (Go switch has no case) [stdlog.go#L17-L26](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog.go#L17-L26); Mojo SHOULD instead log at the given level and document the deviation (see Q6).
- LOG-185 MUST: Go's `StandardLogOptions{}` zero value forces Info; Mojo uses `Optional[Level]` where None means "detect" (deviation, documented).
- LOG-186 MUST: the writer reports `len(bytes)` written and never errors. [stdlog.go#L44](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog.go#L44)
- LOG-187 MUST: caller reporting through the adapter points at the user's write/print call (Go adds offset 3). (T) [stdlog_test.go#L86-L121](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog_test.go#L86-L121), [stdlog.go#L56-L59](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog.go#L56-L59)
- LOG-188 SHOULD: the adapter is built from a `with_fields()` child so adapter-specific offsets do not mutate the source logger. [stdlog.go#L56](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog.go#L56)
- LOG-189 MAY: provide a bridge from the Mojo stdlib `logger` module (if present at the pinned version) to `Logger` (inferred; see Q6).

### 4.12 slog Handler -> Mojo `Handler` trait

- LOG-190 MUST: `enabled(level)` is `logger_level <= level`. [logger_121.go#L26-L28](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121.go#L26-L28)
- LOG-191 MUST: `handle(record)` re-checks enabled, converts attrs to fields in order, uses `record.time` (through the time function) and record location; zero time -> no timestamp; missing location -> no caller. [logger_121.go#L33-L48](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121.go#L33-L48)
- LOG-192 MUST: handler records for standard levels produce identical Text output to direct calls (`DEBUG slog debug\n`, `ERROR slog error foo=bar\n`). (T) [logger_121_test.go#L18-L74](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L18-L74)
- LOG-193 MUST: `with_attrs(attrs)` == `with_fields(attrs...)`; attrs precede record attrs (`a=b foo=bar`). (T) [logger_121_test.go#L76-L125](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L76-L125)
- LOG-194 MUST: `with_group(name)` sets prefix to `name`, or `prefix + "." + name` if a prefix exists: `INFO  charm.bracelet: message\n`; with empty message `INFO  charm.bracelet:\n`. (T) [logger_121.go#L65-L70](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121.go#L65-L70), [logger_121_test.go#L127-L154](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L127-L154)
- LOG-195 MUST: groups do NOT namespace attribute keys (only the prefix changes) [logger_121.go#L65-L70](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121.go#L65-L70).
- LOG-196 MUST: custom handler level 500 is dropped when logger level is 600 and printed as `foo\n` when it is 100. (T) [logger_121_test.go#L156-L186](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L156-L186)
- LOG-197 MUST: JSON output through the handler equals direct-call JSON output for every typed value case. (T) [logger_121_test.go#L261-L277](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go#L261-L277)
- LOG-198 SHOULD: in Text, a top-level Group field occupies one slot and pairs with the next item (Go quirk: produces `g=[b=true]="missing value"`-like output) (inferred); Mojo SHOULD instead render groups as `g.b=true` and document the deviation (see Q7).

## 5. Test plan

### 5.1 Golden files from upstream Go (process; cannot run Go here)

1. In a separate, clean checkout of `charmbracelet/log` at `394fd9b`, add a throwaway
   `golden_test.go` (never committed upstream) that iterates over a table of cases
   (`name, options, profile, calls`) and writes each output to `testdata/golden/<name>.txt`
   as raw bytes. Fix the clock with `_zeroTime`-style functions and force profiles with
   `SetColorProfile(colorprofile.{NoTTY,ANSI,ANSI256,TrueColor})`.
2. Run `go test -run TestGolden` with Go 1.25 (go.mod says `go 1.25.8`) and `NO_COLOR` unset.
3. Copy `testdata/golden/*.txt` and a `cases.json` describing each case into the Mojo repo under
   `tests/log/golden/`. Record the upstream SHA and Go version in a `GOLDEN_SOURCE` file.
4. Caller-dependent goldens: replace the caller with a fixed `CallerFormatter` returning
   `"file.go:1"` so goldens are location-independent; test real locations separately (5.3).
5. Mojo test loads each case, reproduces it via the Mojo API, and compares bytes exactly.

Golden case matrix (minimum): every formatter x {plain, ANSI256, TrueColor} x
{message only, empty message, prefix, timestamp, caller, odd kvs, multiline value (last and
middle), value needing quoting for each trigger in LOG-078, each escape class in LOG-080,
emoji/CJK/combining marks, U+00A0, U+2028, invalid UTF-8, empty value, empty key, custom
styled level, unstyled custom level, Print, reserved-key collision (LOG-048), nested group,
duration, float edge values (0.1, 1e21, -0, NaN), byte strings, sorted maps}.

### 5.2 Unit tests to port (one Mojo test per upstream case)

| Upstream test | File | Port notes |
|---|---|---|
| TestDefaultLevel, TestParseLevel (7 cases) | [level_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/level_test.go) | error message text exact |
| TestTextLogger (13 cases) | [text_test.go#L102-L211](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L102-L211) | struct/slice/map cases via `Opaque`/List/Map |
| TestTextValueStyles (13 cases) | [text_test.go#L247-L411](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L247-L411) | build expected by rendering styles in Mojo, plus golden bytes |
| TestCustomLevelStyle | [text_test.go#L413-L424](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L413-L424) | exact `\x1b[1mFUNKY\x1b[m foobar\n` |
| TestNilStyles | [text_test.go#L25-L31](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L25-L31) | needs `Styles.__eq__` |
| TestTextCaller (4), TestTextHelper | [text_test.go#L33-L226](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/text_test.go#L33-L226) | re-express helpers with `@always_inline` locations |
| TestJson (14), TestJsonCaller, TestJsonTime, TestJsonPrefix, TestJsonCustomKey | [json_test.go#L16-L209](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L16-L209) | reflection cases per LOG-116 |
| TestJsonWriter (11) | [json_test.go#L211-L326](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/json_test.go#L211-L326) | test the Mojo `JsonWriter` directly |
| TestLogfmt (14) | [logfmt_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logfmt_test.go) | |
| TestSubLogger, TestWrongLevel, TestLogFormatter, TestEmptyMessage, TestLogWithPrefix, TestCustomLevel | [logger_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go) | |
| TestLogWithRaceCondition, TestRace | [logger_test.go#L209-L280](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_test.go#L209-L280) | Mojo threads via `parallelize`/runtime tasks; run under a sanitizer build if available |
| TestOptions, TestCallerFormatter (4) | [options_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/options_test.go) | function name arg empty in Mojo (Q2) |
| TestGlobal, TestPrint, TestPrintf, TestDebugf..TestErrorf, TestWith, TestGetLevel, TestPrefix, TestFormatter, TestWithPrefix, TestGlobalCustomLevel, TestDefaultRace | [pkg_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go) | global state: run serially, reset default between tests |
| TestFatal, TestFatalf, TestTextFatal | [pkg_test.go#L105-L137](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/pkg_test.go#L105-L137) | subprocess: build a tiny Mojo binary that calls fatal, assert exit 1 and stderr content |
| TestStdLog (3), TestStdLog_forceLevel (3), TestStdLog_writer (3) | [stdlog_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/stdlog_test.go) | |
| TestSlogSimple (5), TestSlogWith (4), TestSlogWithGroup (2), TestSlogCustomLevel (2), TestSlogAttr (10) | [logger_121_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_121_test.go) | against the Mojo `Handler` trait |
| TestLogContext_* (3) | [context_test.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/context_test.go) | only if a context facility is built |

Additional Mojo-only unit tests: `needs_quoting` and `escape` tables per rune class;
`trim_caller_path` table (n=0, no slash, fewer segments, Windows-style backslashes untouched);
Go-layout time formatting table; JSON string escaper table vs Go output; logfmt key validity.

### 5.3 Process / pty tests

- Color profile detection: run a Mojo example under a pty (`script -qc`) with `TERM=xterm-256color`
  and expect ANSI256 output; with `NO_COLOR=1` expect plain; piped to a file expect plain.
- Default logger writes to stderr, not stdout (capture fds separately).
- Fatal exit code and that the record is flushed before exit.
- Concurrency stress: N threads x M records to a shared file; assert every line parses (JSON
  formatter) and line count = N x M (validates LOG-142).

## 6. Non-goals / deferred, and open questions

Non-goals / deferred:
- Reflection-based formatting of arbitrary user structs (`{foo:bar}`) - users implement `LogValuer`.
- `context.Context` integration (LOG-138, LOG-176) - deferred until the port has a context type.
- Runtime `Helper()` registry and function names in caller info (depends on Mojo intrinsics).
- `golang.org/x/exp/slog` pre-1.21 build split ([logger_no121.go](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/logger_no121.go)) - irrelevant.
- Light/dark adaptive default styles (upstream TODO, [styles.go#L44](https://github.com/charmbracelet/log/blob/394fd9b15aba02cf7dd118b345248855174a90a4/styles.go#L44)).
- Bit-for-bit replication of Go buffer-leak quirk (LOG-053) and unforced-Fatal stdlog drop (LOG-184).

Open questions:
- Q1 Time format language: **decided 2026-11-18: Go reference-time layouts** (`2006/01/02 15:04:05`,
  `3:04PM`), for drop-in parity with upstream docs. No strftime layer in v0.
- Q2 Caller capture: confirm `__call_location()` behavior (inline_count, availability, file path
  form) on the pinned Mojo version; no function-name intrinsic means the third
  `CallerFormatter` argument is always empty. Accept, or drop the argument?
- Q3 Type-erased writer and values: Mojo lacks interface values. Choose between a closed
  `Variant` of supported writers / values (fast, closed) and boxed trait objects via
  `ArcPointer` + function-pointer vtables (open, more code). This decision is shared with
  Bubble Tea's message type spike in PLAN.md.
- Q4 Reserved keys: keep Go's global mutable key names and reserved-key collision behavior
  (LOG-048/050) or make keys per-logger and treat reserved elements as typed slots?
- Q5 Global state: does the pinned Mojo support mutable module-level globals safely for
  `default()`, or does it need an FFI-backed global slot?
- Q6 Std-lib bridge: what is the Mojo analogue of Go's `*log.Logger` (stdlib `logger` module?)
  and should force-level Fatal/custom levels follow Go (drop) or log?
- Q7 Group rendering in Text/logfmt: replicate Go's accidental output or adopt `g.b=true`?
