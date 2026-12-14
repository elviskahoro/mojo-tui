# 03 - Components (Bubbles)

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Spec for a from-scratch Mojo reimplementation of `charm.land/bubbles/v2`, pinned at
`charmbracelet/bubbles@1deada954e6eead9c054837f1cd3d669e912cd4d`. Every citation below links to
that commit. Line numbers are 1-based and point at the first line of the cited construct.

> **Vendored snapshot (task W0.5, 2026-11-18).** Vendored into the port repo
> (`elviskahoro/tui`, `spec/`) from
> `SanhedrinTech/bristol-ventures@309e712a129401063d1f7bf742498f2386f1c5d6` with the
> W0.5 dependency pins and source confirmations applied: CMP-PRG-009 is confirmed from
> pinned harmonica v0.2.0, the fuzzy matcher behaviour in CMP-LST-017 is confirmed from
> pinned sahilm/fuzzy v0.1.3, and Q9/Q15 are resolved. bristol-ventures remains the
> source of truth (D14). Pinned clones: `upstream/harmonica` (v0.2.0), `upstream/fuzzy`
> (v0.1.3), `upstream/x` (ansi/v0.11.9).

Requirement IDs use the prefix `CMP-<NAME>-NNN`:

| Prefix | Package | Upstream path |
|---|---|---|
| `CMP-CORE` | shared component contract (this spec's design, plus cross-cutting upstream behavior) | all |
| `CMP-KEY` | key bindings | `key/` |
| `CMP-HLP` | help | `help/` |
| `CMP-RU` | rune sanitizer (internal) | `internal/runeutil/` |
| `CMP-MEMO` | LRU memo cache (internal) | `internal/memoization/` |
| `CMP-CUR` | virtual cursor | `cursor/` |
| `CMP-SPN` | spinner | `spinner/` |
| `CMP-TMR` | timer | `timer/` |
| `CMP-SW` | stopwatch | `stopwatch/` |
| `CMP-PRG` | progress bar | `progress/` |
| `CMP-PAG` | paginator | `paginator/` |
| `CMP-VP` | viewport | `viewport/` |
| `CMP-TI` | text input | `textinput/` |
| `CMP-TA` | text area | `textarea/` |
| `CMP-TBL` | table | `table/` |
| `CMP-LST` | list | `list/` |
| `CMP-FP` | file picker | `filepicker/` |
| `CMP-TREE` | tree | `tree/` |

The root `bubbles.go` holds only the package doc comment [bubbles.go#L1-L4](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/bubbles.go#L1-L4); there is no
other package in the tree (enumerated with `find . -name '*.go'` at the pinned SHA).

## 1. Scope & upstream summary

Bubbles is a library of reusable Bubble Tea components. Each component is a value type
(`Model`) with an Elm-style `Update(msg) (Model, Cmd)` and a `View() string` (help's `View`
takes a `KeyMap` argument; `ViewAs` exists on progress). Components never own the terminal:
the parent application model embeds them, forwards messages to them, batches the commands
they return, and concatenates their views into its own.

Layering (from `go.mod` and imports):

```text
            bubbletea (Msg, Cmd, KeyPressMsg, MouseWheelMsg, PasteMsg, WindowSizeMsg,
                       FocusMsg, BlurMsg, Tick, Batch, Sequence, Quit, Cursor)
                 ^
lipgloss (Style, Color, LightDark, Width/Height, Join*, StyleRanges, StyleRunes,
          Blend1D, tree)                      x/ansi (StringWidth, Truncate, Cut, Strip,
                 ^                                    Wordwrap, Hardwrap)
                 |                            uniseg / go-runewidth (grapheme + cell width)
  key  <- help                                 harmonica (spring physics, progress)
  key  <- paginator                            sahilm/fuzzy (list filtering)
  cursor <- textinput <- list                  go-humanize (filepicker sizes)
  cursor + viewport + memoization + runeutil <- textarea
  viewport + help <- table, tree               atotto/clipboard (textinput, textarea)
  spinner + paginator + textinput + help <- list
```

Components in dependency order (build order for Gas City):

1. Leaf utilities: `key`, `runeutil`, `memoization`.
2. Leaf components (no child components): `cursor`, `spinner`, `timer`, `stopwatch`,
   `progress`, `paginator`, `help`, `viewport`, `filepicker`.
3. Composite: `textinput` (cursor), `textarea` (cursor, viewport, memoization, runeutil),
   `table` (viewport, help), `tree` (viewport, help, lipgloss tree), `list` (spinner,
   paginator, textinput, help).

External algorithms that must be ported (or replaced with a documented equivalent) because
pinned behavior depends on them:

- Go `time.Duration.String()` formatting (timer and stopwatch views).
- Go `os.FileMode.String()` and `go-humanize.Bytes` (filepicker rows).
- `harmonica` damped spring (progress animation); cloned and pinned W0.5
  (`upstream/harmonica`, v0.2.0).
- `sahilm/fuzzy` `Find` / `FindNoSort` scoring and matched indexes (list `DefaultFilter`);
  cloned and pinned W0.5 (`upstream/fuzzy`, v0.1.3).
- `uniseg.StringWidth`, `go-runewidth.RuneWidth`, `ansi.StringWidth/Truncate/Cut/Strip`
  (assumed provided by the terminal/style specs; see the Lip Gloss spec).
- Go `fmt` verbs used in user-overridable format strings: paginator `ArabicFormat` (`%d/%d`)
  and progress `PercentFormat` (`" %3.0f%%"`).

## 2. Concepts & key types

| Go original | Role | Proposed Mojo shape |
|---|---|---|
| `tea.Msg` (`any`) | message passed to `Update` | `Msg[A]`: a closed `Variant` of terminal events, `BubblesMsg`, and the app's own message type `A` (see 3.1) |
| `tea.Cmd` (`func() tea.Msg`) | deferred effect | `Cmd[A]`: data description (tick, emit, batch, sequence, quit, effect) interpreted by the runtime |
| `Model` value + `Update` returning a copy | component state | `struct XModel` with `fn update(mut self, msg) -> Cmd[A]` (in-place mutation) |
| `View() string` | rendering | `fn view(self) -> String` (read-only `self`) |
| `key.Binding`, `KeyMap` structs | user-rebindable keys | `struct Binding`; per-component `struct KeyMap` of `Binding` fields |
| `help.KeyMap` interface | help source | `trait HelpKeyMap` |
| functional options `func(*Model)` | constructor config | keyword arguments with defaults on `__init__`, plus builder methods `with_x(owned self, ...) -> Self` |
| package-level `nextID()` atomic counters | message routing | one process-wide `fn next_component_id() -> Int` backed by an atomic |
| `id` + `tag` in tick messages | drop stale/foreign ticks | same fields on Mojo message structs |
| closures (`ValidateFunc`, `ColorFunc`, `GutterFunc`, `StyleLineFunc`, `FilterFunc`, `promptFunc`, delegate funcs, tree `StyleFunc`) | user hooks | non-capturing `fn` pointer types where stateless; trait-typed generic parameters where state is needed (see 3.4) |
| `list.Item`, `list.ItemDelegate` interfaces | heterogeneous items | generic `ListModel[I: ListItem, D: ItemDelegate[I]]` |
| `tree.Node` with `value any` and `*Node` children | tree data | arena (`List[TreeNodeData[T]]` + indices) generic over `T: Stringable` |
| `context.WithTimeout` + goroutine (cursor blink) | timed message | `Cmd.tick(duration, BubblesMsg)`; staleness by tag only |
| `time.Timer` (list status message) | timed message | `Cmd.tick` + tag |
| clipboard read/write | side effect | `Cmd.effect(ClipboardRead/ClipboardWrite)` with result messages; backend chosen by the runtime (open question) |
| `os.ReadDir` in a Cmd | blocking I/O | `Cmd.effect(ReadDir(path, show_hidden, id))` returning `FilePickerReadDir` or `FilePickerError` |
| `*viewport.Model` inside textarea | shared mutable child | plain owned field (see CMP-TA-063 on the aliasing quirk) |

## 3. Mojo API sketch

The sketch fixes names and shapes so that Gas City workers can implement components in
parallel. It assumes the Bubble Tea spec provides `Msg`, `Cmd`, the key/mouse event types,
`Duration`, and `Cursor`; and the Lip Gloss spec provides `Style`, `Color`, `width()`,
`height()`, `join_horizontal/vertical`, `style_ranges`, `style_runes`, `blend_1d`, and the
`ansi` helpers. Where those specs choose different names, they win and this sketch follows.

### 3.1 The component contract (no `any`)

Go relies on `tea.Msg = any` and type switches. Mojo has no `any`, so the contract is:

1. Every message a component can receive is one of: a terminal event (key press, mouse wheel,
   paste, window size, focus, blur), a `BubblesMsg` (the closed union of all internal
   component messages in this spec), or an app message `A` that components ignore.
2. Every command a component returns produces only `BubblesMsg` values (or terminal-level
   actions such as quit). Because `Msg[A]` already contains `BubblesMsg`, a component command
   is valid in any app without mapping.
3. Components are generic over `A` only at the `update` method, so one compiled component
   type serves every app.

```mojo
# Provided by the Bubble Tea spec (shape assumed here).
alias Event = Variant[KeyPressMsg, KeyReleaseMsg, MouseClickMsg, MouseReleaseMsg,
                      MouseMotionMsg, MouseWheelMsg, PasteMsg, WindowSizeMsg,
                      FocusMsg, BlurMsg]

# Defined by this spec: every message any Bubbles component emits.
alias BubblesMsg = Variant[
    CursorInitialBlink, CursorBlink,                 # cursor
    SpinnerTick,                                     # spinner
    TimerTick, TimerStartStop, TimerTimeout,         # timer
    StopwatchTick, StopwatchStartStop, StopwatchReset,
    ProgressFrame,                                   # progress
    ClipboardText, ClipboardError,                   # textinput/textarea paste, textarea copy
    ListFilterMatches, ListStatusTimeout,            # list
    FilePickerReadDir, FilePickerError,              # filepicker
]

struct Msg[A: Movable & Copyable]:
    var value: Variant[Event, BubblesMsg, A]

trait Component:
    fn update[A: Movable & Copyable](mut self, msg: Msg[A]) -> Cmd[A]: ...
    fn view(self) -> String: ...
```

Parent composition (the Mojo equivalent of `m.spinner, cmd = m.spinner.Update(msg)`):

```mojo
@value
struct AppMsg:            # the application's own messages
    var kind: Int

struct App:
    var spinner: SpinnerModel
    var input: TextInputModel
    var quitting: Bool

    fn update(mut self, msg: Msg[AppMsg]) -> Cmd[AppMsg]:
        var cmds = List[Cmd[AppMsg]]()
        if msg.is_key_press() and msg.key_press().string() == "ctrl+c":
            return Cmd[AppMsg].quit()
        cmds.append(self.spinner.update(msg))   # each child filters by its own id/tag
        cmds.append(self.input.update(msg))
        return Cmd[AppMsg].batch(cmds^)

    fn view(self) -> String:
        return self.spinner.view() + " " + self.input.view()
```

Third-party components that need their own messages put them in the app's `A` (or in a
user-level union nested inside `A`) and expose `fn update(mut self, msg: Msg[A], lift: fn(MyMsg) -> A)`.
Whether `BubblesMsg` should instead be an open, registered union is an open question (Q1).

### 3.2 Commands as data

Go commands are closures that capture `id`/`tag` at creation time; the cursor race test
[cursor/cursor_test.go#L9-L50](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor_test.go#L9-L50) shows why the captured value must be the value at creation.
Mojo commands are values, which gives that property for free and makes unit tests able to
inspect commands without running them:

```mojo
struct Cmd[A: Movable & Copyable]:
    # Variant of: NoneCmd, Emit(Msg[A]), Tick(Duration, Msg[A]), Batch(List[Cmd[A]]),
    #             Sequence(List[Cmd[A]]), Quit, Effect(EffectRequest)
    @staticmethod
    fn none() -> Self: ...
    @staticmethod
    fn emit(msg: BubblesMsg) -> Self: ...
    @staticmethod
    fn tick(d: Duration, msg: BubblesMsg) -> Self: ...      # runtime fills the fire time
    @staticmethod
    fn batch(owned cmds: List[Self]) -> Self: ...           # drops NoneCmd; 0 -> none, 1 -> it
    @staticmethod
    fn sequence(owned cmds: List[Self]) -> Self: ...
    @staticmethod
    fn effect(req: EffectRequest) -> Self: ...              # ReadDir, ClipboardRead, ClipboardWrite
    fn is_none(self) -> Bool: ...
```

`EffectRequest` is a closed `Variant` of I/O requests the runtime knows how to execute off the
UI thread and turn into a `BubblesMsg`. This replaces arbitrary user closures inside
Bubbles; apps may still have their own closure-style commands if the Bubble Tea spec allows.

### 3.3 Shared types

```mojo
@value
struct Help:                      # key.Help
    var key: String
    var desc: String

@value
struct Binding:                   # key.Binding
    var keys: List[String]
    var help: Help
    var disabled: Bool
    var unbound: Bool             # models Go's `keys == nil` (see CMP-KEY-004)

    fn __init__(out self, keys: List[String] = List[String](), help_key: String = "",
                help_desc: String = "", disabled: Bool = False): ...
    fn enabled(self) -> Bool: ...
    fn set_enabled(mut self, v: Bool): ...
    fn set_keys(mut self, owned keys: List[String]): ...
    fn set_help(mut self, key: String, desc: String): ...
    fn unbind(mut self): ...

fn matches(k: KeyPressMsg, *bindings: Binding) -> Bool: ...

trait HelpKeyMap:
    fn short_help(self) -> List[Binding]: ...
    fn full_help(self) -> List[List[Binding]]: ...

fn next_component_id() -> Int: ...   # starts at 1, strictly increasing, thread-safe
```

### 3.4 Replacing Go idioms

| Go idiom | Where | Mojo design |
|---|---|---|
| Functional options `New(opts ...Option)` | spinner, progress, timer, stopwatch, paginator, viewport, table | `__init__` with keyword defaults for every option, plus chainable `with_*` methods. Option order matters upstream only in progress (`WithColors` vs `WithColorFunc`) and table (`WithHeight` reads header height); the Mojo builders apply in call order and keep those effects (CMP-PRG-012, CMP-TBL-006). |
| Value receivers that mutate a copy inside `View` | textinput `View` sets `virtualCursor` char/style; textarea `view()` sets cursor char | `view(self)` builds a local copy of the cursor (`var c = self.virtual_cursor; c.set_char(...)`) and renders it. No observable state change. |
| Pointer receivers on getters (`func (m *Model) YOffset()`) | viewport, textinput suggestion getters | ordinary `fn x(self)` |
| `interface{ Hash() string }` + generics | memoization | `trait Hasher: fn hash(self) -> String`; cache generic `MemoCache[H: Hasher, V: Copyable & Movable]` |
| `ValidateFunc func(string) error` | textinput | `alias ValidateFn = fn(String) -> Optional[String]` (error message or none) |
| `ColorFunc func(total, current float64) color.Color` | progress | `alias ColorFn = fn(Float64, Float64) -> Color` |
| `GutterFunc`, `StyleLineFunc` | viewport | `alias GutterFn = fn(GutterContext) -> String`, `alias StyleLineFn = fn(Int) -> Style`, both `Optional` |
| `promptFunc func(PromptInfo) string` | textarea | `alias PromptFn = fn(PromptInfo) -> String` |
| `FilterFunc` | list | `alias FilterFn = fn(String, List[String]) -> List[Rank]` |
| `AdditionalShortHelpKeys func() []key.Binding` | list, tree | store `List[Binding]` directly (value, not thunk); if dynamic help is needed the app reassigns it in its `update` (open question Q6) |
| `ItemDelegate` interface with `Update(msg, *Model)` | list | `trait ItemDelegate[I]` whose `update` returns `DelegateResult` (a `Cmd` plus optional list mutations such as `set_status`, `remove(index)`, `select(index)`) instead of receiving `*Model`, avoiding a recursive generic; see CMP-LST-045 and Q4 |
| `io.Writer` render target | list delegate | `fn render(self, list: ListView[I], index: Int, item: I) -> String` |
| `value any` in tree nodes, type switch on `fmt.Stringer`/`string` | tree | generic `T: Stringable`; root label formatting rules kept (CMP-TREE-011) |
| `sync.Mutex` in memo cache | textarea | not needed if components are single-threaded (they run on the UI thread); keep the cache non-thread-safe and document it |
| goroutine + `context` for cursor blink; `time.Timer` for list status | cursor, list | `Cmd.tick` + tag comparison |
| struct embedding / `interface` assertion (`m.delegate.(help.KeyMap)`) | list help | `ItemDelegate` has `short_help`/`full_help` with empty defaults |

### 3.5 Per-component Mojo shapes (abridged)

```mojo
struct SpinnerFrames:          # spinner.Spinner
    var frames: List[String]
    var fps: Duration          # interval between frames, not a rate

struct SpinnerModel(Component):
    var spinner: SpinnerFrames
    var style: Style
    var _frame: Int
    var _id: Int
    var _tag: Int
    fn __init__(out self, spinner: SpinnerFrames = LINE, style: Style = Style()): ...
    fn id(self) -> Int: ...
    fn tick(self) -> SpinnerTick: ...          # Go: Model.Tick() tea.Msg
    fn tick_cmd(self) -> Cmd[...]: ...         # convenience: Cmd.emit(self.tick())

struct CursorModel(Component):
    var style: Style
    var text_style: Style
    var blink_speed: Duration      # 530 ms
    var is_blinked: Bool
    var _char: String
    var _id: Int
    var _focus: Bool
    var _blink_tag: Int
    var _mode: CursorMode          # Blink | Static | Hide
    fn focus(mut self) -> Cmd[...]: ...
    fn blur(mut self): ...
    fn set_mode(mut self, mode: CursorMode) -> Cmd[...]: ...
    fn blink(mut self) -> Cmd[...]: ...
    fn set_char(mut self, ch: String): ...

struct TimerModel(Component):
    var timeout: Duration
    var interval: Duration
    var _id: Int
    var _tag: Int
    var _running: Bool
    fn init(self) -> Cmd[...]: ...
    fn start(mut self) -> Cmd[...]: ...
    fn stop(mut self) -> Cmd[...]: ...
    fn toggle(mut self) -> Cmd[...]: ...
    fn running(self) -> Bool: ...
    fn timedout(self) -> Bool: ...

struct ProgressModel(Component):
    var full: Codepoint; var full_color: Color
    var empty: Codepoint; var empty_color: Color
    var show_percentage: Bool
    var percent_format: String
    var percentage_style: Style
    var _width: Int; var _id: Int; var _tag: Int
    var _spring: Spring; var _percent_shown: Float64
    var _target_percent: Float64; var _velocity: Float64
    var _blend: List[Color]; var _scale_blend: Bool
    var _color_fn: Optional[ColorFn]
    fn set_percent(mut self, p: Float64) -> Cmd[...]: ...
    fn view_as(self, percent: Float64) -> String: ...

struct TextInputModel(Component):
    var err: Optional[String]
    var prompt: String; var placeholder: String
    var echo_mode: EchoMode; var echo_character: Codepoint
    var char_limit: Int
    var key_map: TextInputKeyMap
    var validate: Optional[ValidateFn]
    var show_suggestions: Bool
    var _value: List[Codepoint]
    var _pos: Int; var _offset: Int; var _offset_right: Int
    var _width: Int; var _focus: Bool
    var _styles: TextInputStyles
    var _use_virtual_cursor: Bool
    var _virtual_cursor: CursorModel
    var _suggestions: List[List[Codepoint]]
    var _matched: List[List[Codepoint]]
    var _suggestion_index: Int
    fn cursor(self) -> Optional[Cursor]: ...   # real terminal cursor when virtual cursor off

struct TextAreaModel(Component): ...       # fields as in CMP-TA-001
struct ViewportModel(Component): ...       # fields as in CMP-VP-001
struct TableModel(Component): ...
struct ListModel[I: ListItem, D: ItemDelegate[I]](Component): ...
struct FilePickerModel(Component): ...
struct TreeModel[T: Stringable & Copyable & Movable](Component): ...

trait ListItem(Copyable, Movable):
    fn filter_value(self) -> String: ...

trait DefaultItem(ListItem):
    fn title(self) -> String: ...
    fn description(self) -> String: ...
```

Code points: Go uses `[]rune` for edit buffers. Mojo buffers SHOULD be `List[Codepoint]`
(or `List[UInt32]`), not `String` byte offsets, because every position in textinput and
textarea is a rune index (CMP-CORE-012).

## 4. Requirements

Conventions: "MUST" items are pinned by upstream code or tests; "SHOULD" items are upstream
behavior we believe is accidental or are deliberate deviations; "MAY" items are optional.
"Deviation" marks a place where this spec asks for different behavior than upstream, always
with a reason. "(inferred)" marks behavior read from code paths that no test pins.

### 4.0 Shared contract (CMP-CORE)

- CMP-CORE-001 MUST: every component exposes `update(mut self, msg: Msg[A]) -> Cmd[A]` and `view(self) -> String` (help: `view(self, keymap)`), mirroring Go's `Update`/`View` [spinner/spinner.go#L131](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L131) [spinner/spinner.go#L160](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L160).
- CMP-CORE-002 MUST: `update` ignores message kinds it does not handle and returns `Cmd.none()`; it never fails on an unknown message (all Go `Update`s fall through to `return m, nil`, e.g. [spinner/spinner.go#L154-L156](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L154-L156)).
- CMP-CORE-003 MUST: components that emit timed messages carry a component `id` obtained from a process-wide, strictly increasing counter starting at 1, shared semantics with Go's per-package `atomic.AddInt64(&lastID, 1)` [spinner/spinner.go#L14-L18](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L14-L18) [cursor/cursor.go#L18-L22](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L18-L22) [timer/timer.go#L11-L15](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L11-L15) [stopwatch/stopwatch.go#L11-L15](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L11-L15) [progress/progress.go#L26-L30](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L26-L30) [filepicker/filepicker.go#L20-L24](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L20-L24). A single shared counter is acceptable (ids only need uniqueness per component kind).
- CMP-CORE-004 MUST: id/tag values in a scheduled message are captured when the command is created, never read later from the model [cursor/cursor_test.go#L9-L50](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor_test.go#L9-L50) [progress/progress.go#L352](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L352).
- CMP-CORE-005 MUST: `BubblesMsg` is a closed `Variant` covering every message listed in section 3.1; adding a component message requires adding a variant (design decision, see Q1).
- CMP-CORE-006 MUST: component commands are data (`Cmd` variants) so tests can assert on them without a runtime; `Cmd.batch` of all-none commands is none (matches `tea.Batch` dropping nils, assumed from the Bubble Tea spec).
- CMP-CORE-007 MUST: key matching uses the key press's string form: the event's text when it is non-empty and not a single space, otherwise its keystroke name (`ctrl+`, `alt+`, `shift+`, `meta+`, `hyper+`, `super+` prefixes in that order, then the key name such as `space`, `tab`, `enter`, `pgdown`) [key/key.go#L130-L140](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L130-L140); key naming is defined by the terminal spec (ultraviolet `Key.String`, ultraviolet/key.go L391-L396).
- CMP-CORE-008 MUST: every `DefaultStyles(isDark)` uses Lip Gloss `LightDark(isDark)(light, dark)` to choose colors; defaults are the dark variant where upstream calls `DefaultDarkStyles()` (help [help/help.go#L98](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L98), textinput [textinput/textinput.go#L162](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L162), textarea [textarea/textarea.go#L404](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L404), list [list/list.go#L210](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L210), tree [tree/tree.go#L157](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L157)).
- CMP-CORE-009 MUST: widths are terminal cell widths computed with grapheme-aware, ANSI-aware width functions (wide CJK = 2, emoji = 2, combining marks = 0); the specific function used at each site is named in that component's requirements.
- CMP-CORE-010 MUST: a `view()` call never mutates observable component state, even where Go's value-receiver `View` mutates a throwaway copy (textinput [textinput/textinput.go#L700](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L700), textarea [textarea/textarea.go#L1483](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1483)).
- CMP-CORE-011 MUST: no component panics/aborts on zero or negative sizes, empty content, or out-of-range indices that upstream tests exercise (viewport 0x0/1x0/0x1 [viewport/viewport_test.go#L717-L734](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L717-L734), placeholder overflow [textinput/textinput_test.go#L44-L49](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput_test.go#L44-L49), empty filepicker [filepicker/filepicker_test.go#L37-L57](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker_test.go#L37-L57)); where upstream Go would panic on an index error that no test exercises, the Mojo port SHOULD clamp or ignore and the requirement says so (Deviation).
- CMP-CORE-012 MUST: edit positions (`pos`, `col`, selection columns, list filter matched indexes) are code point (rune) indices, not byte or cell indices, as in Go `[]rune` buffers [textinput/textinput.go#L123](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L123) [textarea/textarea.go#L361](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L361) [list/list.go#L66](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L66).
- CMP-CORE-013 MUST: invalid UTF-8 in input is dropped, not replaced, before insertion (sanitizer drops `utf8.RuneError`) [internal/runeutil/runeutil.go#L67-L68](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/runeutil/runeutil.go#L67-L68).
- CMP-CORE-014 SHOULD: components expose the same public getters/setters as upstream (snake_case), so ports of upstream examples translate mechanically.
- CMP-CORE-015 MUST: `KeyMap` structs and `Styles` structs are plain public value fields the app can replace wholesale or per field, as upstream (`m.KeyMap = ...`, `SetStyles`).

### 4.1 key (CMP-KEY)

State: `Binding{keys []string, help Help, disabled bool}` [key/key.go#L43-L47](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L43-L47); `Help{Key, Desc}` [key/key.go#L124-L127](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L124-L127).

- CMP-KEY-001 MUST: `NewBinding(opts...)` applies options in order to a zero binding [key/key.go#L54-L60](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L54-L60); options are `WithKeys(keys...)` (replaces keys) [key/key.go#L63-L67](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L63-L67), `WithHelp(key, desc)` [key/key.go#L70-L74](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L70-L74), `WithDisabled()` [key/key.go#L77-L81](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L77-L81).
- CMP-KEY-002 MUST: `SetKeys`, `Keys`, `SetHelp`, `Help` get/set the fields verbatim [key/key.go#L84-L101](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L84-L101).
- CMP-KEY-003 MUST: `Enabled()` is `!disabled && keys != nil` [key/key.go#L106-L108](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L106-L108); a zero `Binding{}` is therefore disabled.
- CMP-KEY-004 MUST: Mojo models Go's nil-vs-empty distinction: a binding created with no `WithKeys` or after `Unbind()` is disabled; a binding whose key list was explicitly set (even empty) is enabled unless disabled (inferred: Go `WithKeys()` with zero args stores a nil slice, so it is disabled too; Mojo MAY treat any empty key list as disabled, see Q7).
- CMP-KEY-005 MUST: `SetEnabled(v)` sets `disabled = !v` and does not restore keys removed by `Unbind` [key/key.go#L111-L113](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L111-L113) [key/key_test.go#L21-L25](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key_test.go#L21-L25).
- CMP-KEY-006 MUST: `Unbind()` clears keys and help [key/key.go#L118-L121](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L118-L121); afterwards `Enabled()` is false even after `SetEnabled(true)` [key/key_test.go#L7-L26](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key_test.go#L7-L26).
- CMP-KEY-007 MUST: `Matches(k, bindings...)` returns true iff some enabled binding has a key string exactly equal (case-sensitive) to `k.String()` [key/key.go#L130-L140](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/key/key.go#L130-L140).
- CMP-KEY-008 MUST: disabled bindings never match and are skipped by help rendering (CMP-HLP-004).

### 4.2 help (CMP-HLP)

State: `ShowAll bool`, `ShortSeparator`, `FullSeparator`, `Ellipsis`, `Styles`, private `width` [help/help.go#L77-L90](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L77-L90). Styles: `Ellipsis, ShortKey, ShortDesc, ShortSeparator, FullKey, FullDesc, FullSeparator` [help/help.go#L31-L43](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L31-L43).

- CMP-HLP-001 MUST: `New()` defaults: `ShortSeparator=" • "`, `FullSeparator="    "` (4 spaces), `Ellipsis="…"`, `Styles=DefaultDarkStyles()`, width 0 [help/help.go#L93-L100](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L93-L100).
- CMP-HLP-002 MUST: default colors: key `LightDark(#909090, #626262)`, desc `(#B2B2B2, #4A4A4A)`, separator and ellipsis `(#DADADA, #3C3C3C)`; Short* and Full* share these [help/help.go#L48-L64](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L48-L64).
- CMP-HLP-003 MUST: `Update` is a no-op returning no command [help/help.go#L103-L105](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L103-L105); `View(k)` renders `FullHelpView(k.FullHelp())` when `ShowAll`, else `ShortHelpView(k.ShortHelp())` [help/help.go#L108-L113](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L108-L113).
- CMP-HLP-004 MUST: `ShortHelpView` returns "" for an empty list; skips disabled bindings; each item is `sep + ShortKey(help.key) + " " + ShortDesc(help.desc)` rendered inline, where `sep` is the styled short separator only when something was already written [help/help.go#L128-L167](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L128-L167).
- CMP-HLP-005 MUST: width limiting: when `width > 0` and `total + itemWidth > width`, compute `tail = " " + Ellipsis(ellipsis)`; append the tail only if `total + width(tail) < width`; then stop rendering further items [help/help.go#L234-L244](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L234-L244) [help/help.go#L155-L160](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L155-L160).
- CMP-HLP-006 MUST: `FullHelpView` returns "" for no groups; skips groups that are nil or have no enabled binding [help/help.go#L246-L253](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L246-L253); each column is `JoinHorizontal(Top, sep, FullKey(keys joined by "\n"), " ", FullDesc(descs joined by "\n"))` using only enabled bindings; columns are joined with `JoinHorizontal(Top, ...)` [help/help.go#L171-L232](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L171-L232).
- CMP-HLP-007 MUST: full help applies the same width/ellipsis rule per column (CMP-HLP-005) [help/help.go#L220-L225](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L220-L225).
- CMP-HLP-008 MUST: the stripped output of `TestFullHelp` at widths 20, 30, 40 with `FullSeparator=" | "` equals the goldens in `help/testdata/TestFullHelp/` [help/help_test.go#L12-L39](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help_test.go#L12-L39) (e.g. width 20 yields `enter continue …`).
- CMP-HLP-009 MUST: `SetWidth`/`Width` set and read the max width; 0 means unlimited [help/help.go#L116-L123](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L116-L123).
- CMP-HLP-010 MUST: the `KeyMap` trait has `ShortHelp() []Binding` and `FullHelp() [][]Binding` [help/help.go#L18-L28](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/help/help.go#L18-L28); list, table, and tree implement it.

### 4.3 runeutil (CMP-RU)

- CMP-RU-001 MUST: `NewSanitizer()` defaults: newline replacement `"\n"`, tab replacement four spaces [internal/runeutil/runeutil.go#L24-L33](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/runeutil/runeutil.go#L24-L33).
- CMP-RU-002 MUST: options `ReplaceTabs(s)` and `ReplaceNewlines(s)` override the replacements [internal/runeutil/runeutil.go#L39-L52](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/runeutil/runeutil.go#L39-L52).
- CMP-RU-003 MUST: `Sanitize` drops `RuneError` (invalid UTF-8), maps both `\r` and `\n` to the newline replacement (so `\r\n` becomes two replacements), maps `\t` to the tab replacement, drops every other Unicode control character (`unicode.IsControl`, e.g. ESC `\x1b`), keeps everything else in order [internal/runeutil/runeutil.go#L54-L97](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/runeutil/runeutil.go#L54-L97).
- CMP-RU-004 MUST: pass the `TestSanitize` table (newline -> "XX", tab -> "") including `"hel\x1blo" -> "hello"` and `"hello\xc2" -> "hello"` [internal/runeutil/runeutil_test.go#L8-L44](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/runeutil/runeutil_test.go#L8-L44).
- CMP-RU-005 MAY: the Go in-place aliasing optimization is not required; returning a new list is fine.

### 4.4 memoization (CMP-MEMO)

- CMP-MEMO-001 MUST: `MemoCache[H: Hasher, T]` with `capacity`, `Capacity()`, `Size()`, `Get(h) -> (T, found)`, `Set(h, v)` keyed by `h.Hash()` [internal/memoization/memoization.go#L28-L109](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/memoization/memoization.go#L28-L109).
- CMP-MEMO-002 MUST: `Get` hit moves the entry to most-recently-used [internal/memoization/memoization.go#L63-L74](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/memoization/memoization.go#L63-L74).
- CMP-MEMO-003 MUST: `Set` on an existing key updates the value and moves it to front; on a new key at capacity evicts the least-recently-used first [internal/memoization/memoization.go#L79-L109](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/memoization/memoization.go#L79-L109).
- CMP-MEMO-004 MUST: `HString` and `HInt` hash as lowercase hex SHA-256 of the string / decimal text [internal/memoization/memoization.go#L111-L125](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/memoization/memoization.go#L111-L125); the Mojo port MAY use a cheaper hash for textarea's internal `line` key as long as collisions are impossible in practice (e.g. key on the full content) (Deviation-permitted, internal only).
- CMP-MEMO-005 MUST: pass the `TestCache` action tables (capacity 2/3/5/10 cases: eviction, LRU after get, overwrite, empty-string value) [internal/memoization/memoization_test.go#L31-L124](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/internal/memoization/memoization_test.go#L31-L124).
- CMP-MEMO-006 SHOULD: capacity 0 behaves like Go: every `Set` on a new key evicts nothing (list empty) then inserts, so size grows to 1 and stays bounded by 1 eviction per insert (inferred from `Len() >= capacity` with capacity 0).

### 4.5 cursor (CMP-CUR)

State [cursor/cursor.go#L64-L97](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L64-L97): `Style`, `TextStyle`, `BlinkSpeed`, `IsBlinked` (true = cursor currently hidden, i.e. showing plain text), private `char`, `id`, `focus`, `blinkTag`, `mode`. Messages: `initialBlinkMsg` (unexported), `BlinkMsg{id, tag}`, `blinkCanceled` [cursor/cursor.go#L25-L35](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L25-L35).

- CMP-CUR-001 MUST: `New()` sets a fresh id, `BlinkSpeed=530ms`, `IsBlinked=true`, mode `CursorBlink`, unfocused [cursor/cursor.go#L14](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L14) [cursor/cursor.go#L100-L111](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L100-L111).
- CMP-CUR-002 MUST: `Mode` values `CursorBlink=0`, `CursorStatic=1`, `CursorHide=2`; `String()` gives `"blink"`, `"static"`, `"hidden"` [cursor/cursor.go#L44-L61](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L44-L61).
- CMP-CUR-003 MUST: `SetMode(mode)` ignores out-of-range modes (returns none); otherwise sets mode, sets `IsBlinked = (mode == Hide) || !focus`, and returns the initial-blink command only for `CursorBlink` [cursor/cursor.go#L169-L180](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L169-L180).
- CMP-CUR-004 MUST: `Focus()` sets focus, sets `IsBlinked = (mode == Hide)`, and returns `Blink()` when in blink mode [cursor/cursor.go#L214-L222](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L214-L222); `Blur()` clears focus and sets `IsBlinked = true` [cursor/cursor.go#L225-L228](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L225-L228).
- CMP-CUR-005 MUST: `Blink()` returns none unless in blink mode; otherwise increments `blinkTag` and returns a command that delivers `BlinkMsg{id, tag}` after `BlinkSpeed` [cursor/cursor.go#L183-L206](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L183-L206). Superseded blinks are dropped by tag mismatch (Mojo: no cancellation needed; the stale tick is ignored).
- CMP-CUR-006 MUST: package-level `Blink()` produces the initial-blink message [cursor/cursor.go#L209-L211](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L209-L211); on receipt `Update` calls `Blink()` only if mode is blink and focused [cursor/cursor.go#L116-L124](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L116-L124).
- CMP-CUR-007 MUST: `Update(FocusMsg)` acts as `Focus()`; `Update(BlurMsg)` as `Blur()` [cursor/cursor.go#L126-L131](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L126-L131).
- CMP-CUR-008 MUST: `Update(BlinkMsg)` is ignored unless mode is blink, focused, and `msg.id == id && msg.tag == blinkTag`; otherwise toggles `IsBlinked` and schedules the next blink [cursor/cursor.go#L133-L152](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L133-L152).
- CMP-CUR-009 MUST: `View()` renders `TextStyle.Inline(true).Render(char)` when `IsBlinked`, else `Style.Inline(true).Reverse(true).Render(char)` [cursor/cursor.go#L236-L241](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L236-L241).
- CMP-CUR-010 MUST: `SetChar(s)` sets the character under the cursor [cursor/cursor.go#L231-L233](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor.go#L231-L233).
- CMP-CUR-011 MUST: a blink command created before a later `Blink()` call still carries its original tag when executed (port of `TestBlinkCmdDataRace` as a deterministic test: create cmd A, call `blink()` again, deliver A's message, assert it is ignored) [cursor/cursor_test.go#L34-L50](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/cursor/cursor_test.go#L34-L50).

### 4.6 spinner (CMP-SPN)

- CMP-SPN-001 MUST: built-in spinners with exact frames and intervals [spinner/spinner.go#L27-L84](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L27-L84): `Line` (`| / - \`, 1s/10), `Dot` (8 braille frames each followed by a space, 1s/10), `MiniDot` (10 frames, 1s/12), `Jump` (7, 1s/10), `Pulse` (`█▓▒░`, 1s/8), `Points` (`∙∙∙ ●∙∙ ∙●∙ ∙∙●`, 1s/7), `Globe` (3 emoji, 1s/4), `Moon` (8 emoji, 1s/8), `Monkey` (3 emoji, 1s/3), `Meter` (7 frames, 1s/7), `Hamburger` (`☱☲☴☲`, 1s/3), `Ellipsis` (`"" . .. ...`, 1s/3). Durations use Go integer division in nanoseconds (1s/12 = 83,333,333 ns).
- CMP-SPN-002 MUST: `New(opts...)` defaults to `Line`, zero `Style`, frame 0, tag 0, fresh id [spinner/spinner.go#L110-L121](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L110-L121); options `WithSpinner`, `WithStyle` [spinner/spinner.go#L200-L211](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L200-L211); `TestSpinnerNew` passes [spinner/spinner_test.go#L9-L61](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner_test.go#L9-L61).
- CMP-SPN-003 MUST: `TickMsg{Time, ID, tag}` [spinner/spinner.go#L124-L128](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L124-L128). `Update(TickMsg)` ignores the tick when `msg.ID > 0 && msg.ID != id`, or when `msg.tag > 0 && msg.tag != tag` [spinner/spinner.go#L133-L145](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L133-L145).
- CMP-SPN-004 MUST: an accepted tick advances the frame, wrapping to 0 at `len(frames)`, increments `tag`, and returns a tick command after `spinner.FPS` carrying the new id/tag [spinner/spinner.go#L147-L153](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L147-L153) [spinner/spinner.go#L184-L192](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L184-L192).
- CMP-SPN-005 MUST: `Tick()` returns a `TickMsg` with the current time, this id, and the current tag (used to start the spinner) [spinner/spinner.go#L170-L182](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L170-L182).
- CMP-SPN-006 MUST: a tick with `ID == 0` is accepted by every spinner (global tick) (inferred from the `> 0` guard).
- CMP-SPN-007 MUST: `View()` returns `"(error)"` when `frame >= len(frames)` (including an empty frame list), else `Style.Render(frames[frame])` [spinner/spinner.go#L160-L166](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L160-L166).
- CMP-SPN-008 MUST: `ID()` returns the id [spinner/spinner.go#L105-L107](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/spinner/spinner.go#L105-L107).

### 4.7 timer (CMP-TMR)

State: `Timeout`, `Interval`, private `id`, `tag`, `running` [timer/timer.go#L90-L100](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L90-L100). Messages: `StartStopMsg{ID, running}`, `TickMsg{ID, Timeout bool, tag}`, `TimeoutMsg{ID}` [timer/timer.go#L58-L87](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L58-L87).

- CMP-TMR-001 MUST: `New(timeout, opts...)` sets `Interval = 1s`, `running = true`, fresh id [timer/timer.go#L103-L114](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L103-L114); option `WithInterval` [timer/timer.go#L24-L28](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L24-L28).
- CMP-TMR-002 MUST: `Timedout()` is `Timeout <= 0`; `Running()` is `!Timedout() && running` [timer/timer.go#L124-L134](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L124-L134).
- CMP-TMR-003 MUST: `Init()` returns a tick command [timer/timer.go#L137-L139](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L137-L139); the tick carries `ID`, the current tag, and `Timeout = Timedout()` evaluated when the command is created [timer/timer.go#L189-L193](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L189-L193).
- CMP-TMR-004 MUST: `Update(StartStopMsg)` ignores foreign ids (`ID != 0 && ID != id`), sets `running = msg.running`, and returns a tick command even when stopping [timer/timer.go#L144-L149](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L144-L149).
- CMP-TMR-005 MUST: `Update(TickMsg)` does nothing when not `Running()` or for a foreign non-zero id, or when `msg.tag > 0 && msg.tag != tag`; otherwise `Timeout -= Interval` and returns `Batch(tick, timedout)` where `timedout` emits `TimeoutMsg{id}` only if now timed out [timer/timer.go#L150-L164](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L150-L164) [timer/timer.go#L195-L202](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L195-L202).
- CMP-TMR-006 MUST: the timer never increments `tag` (inferred: no write to `m.tag` exists in timer.go), so the tag guard is inert; the Mojo port MUST keep tag at 0 to match, and SHOULD document that duplicate tick chains (e.g. calling `Start` while running) speed the timer up, as upstream (inferred).
- CMP-TMR-007 MUST: `Start()`, `Stop()`, `Toggle()` return commands that emit `StartStopMsg{id, true/false/!Running()}` [timer/timer.go#L175-L187](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L175-L187) [timer/timer.go#L204-L208](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L204-L208).
- CMP-TMR-008 MUST: `View()` is Go `time.Duration.String()` of `Timeout` (e.g. `"10s"`, `"1m0s"`, `"1.5s"`, `"500ms"`, `"0s"`, negative values like `"-500ms"` when the interval overshoots) [timer/timer.go#L170-L172](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/timer/timer.go#L170-L172).
- CMP-TMR-009 MUST: `TimeoutMsg` is emitted at most once per timeout because later ticks are ignored once `Running()` is false (inferred from CMP-TMR-005).

### 4.8 stopwatch (CMP-SW)

State: private `d`, `id`, `tag`, `running`; public `Interval` [stopwatch/stopwatch.go#L55-L63](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L55-L63). Messages `TickMsg{ID, tag}`, `StartStopMsg{ID, running}`, `ResetMsg{ID}` [stopwatch/stopwatch.go#L31-L52](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L31-L52).

- CMP-SW-001 MUST: `New(opts...)` assigns a fresh id; option `WithInterval` [stopwatch/stopwatch.go#L24-L28](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L24-L28) [stopwatch/stopwatch.go#L66-L75](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L66-L75).
- CMP-SW-002 SHOULD (Deviation): default `Interval` to 1s as the doc comments state [stopwatch/stopwatch.go#L61-L65](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L61-L65); upstream code leaves it at 0, which makes `tea.Tick(0)` spin and never advance `d` (inferred). See Q8.
- CMP-SW-003 MUST: `Init()` = `Start()`; `Start()` = `Sequence(emit StartStopMsg{id,true}, tick(id, tag, Interval))` [stopwatch/stopwatch.go#L83-L92](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L83-L92); `Stop()` emits `StartStopMsg{id,false}`; `Toggle()` picks by `Running()`; `Reset()` emits `ResetMsg{id}` [stopwatch/stopwatch.go#L95-L114](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L95-L114).
- CMP-SW-004 MUST: `Update(StartStopMsg)` and `Update(ResetMsg)` require `msg.ID == id` exactly (no zero wildcard, unlike timer) [stopwatch/stopwatch.go#L124-L133](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L124-L133); reset sets elapsed to 0 without changing `running`.
- CMP-SW-005 MUST: `Update(TickMsg)` ignores when not running or `ID != id`, or `tag > 0 && tag != m.tag`; otherwise `d += Interval`, `tag++`, schedule next tick with the new tag [stopwatch/stopwatch.go#L134-L149](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L134-L149).
- CMP-SW-006 MUST: `Elapsed()` returns `d`; `View()` is `d.String()` (Go duration format, CMP-TMR-008) [stopwatch/stopwatch.go#L155-L162](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L155-L162); `Running()` and `ID()` getters [stopwatch/stopwatch.go#L78-L80](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L78-L80) [stopwatch/stopwatch.go#L117-L119](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/stopwatch/stopwatch.go#L117-L119).

### 4.9 progress (CMP-PRG)

State [progress/progress.go#L187-L229](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L187-L229): `Full` rune, `FullColor`, `Empty` rune, `EmptyColor`, `ShowPercentage`, `PercentFormat`, `PercentageStyle`; private `id`, `tag`, `width`, spring state (`spring`, `springCustomized`, `percentShown`, `targetPercent`, `velocity`), `blend []Color`, `scaleBlend`, `colorFunc`. Message `FrameMsg{id, tag}` [progress/progress.go#L181-L184](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L181-L184).

- CMP-PRG-001 MUST: constants `DefaultFullCharHalfBlock='▌'`, `DefaultFullCharFullBlock='█'`, `DefaultEmptyCharBlock='░'`, fps 60, default width 40, spring frequency 18.0, damping 1.0 [progress/progress.go#L32-L52](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L32-L52).
- CMP-PRG-002 MUST: default colors: blend start `#5A56E0`, blend end `#EE6FF8`, full `#7571F9`, empty `#606060` [progress/progress.go#L54-L59](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L54-L59).
- CMP-PRG-003 MUST: `New(opts...)` defaults: width 40, `Full='▌'`, `FullColor=#7571F9`, `Empty='░'`, `EmptyColor=#606060`, `ShowPercentage=true`, `PercentFormat=" %3.0f%%"`, then applies options, then sets the default spring only if no option customized it [progress/progress.go#L232-L253](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L232-L253).
- CMP-PRG-004 MUST: `WithColors()` with 0 colors resets to solid default and clears blend and color func; with 1 color sets solid `FullColor` and clears blend and color func; with 2+ sets `blend` only (does NOT clear a previously set color func) [progress/progress.go#L88-L106](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L88-L106).
- CMP-PRG-005 MUST: `WithDefaultBlend()` = `WithColors(#5A56E0, #EE6FF8)` [progress/progress.go#L74-L79](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L74-L79); `WithColorFunc(fn)` sets the func and clears blend [progress/progress.go#L125-L130](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L125-L130); `WithFillCharacters(full, empty)` [progress/progress.go#L134-L139](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L134-L139); `WithoutPercentage()` [progress/progress.go#L142-L146](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L142-L146); `WithWidth(w)` [progress/progress.go#L151-L155](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L151-L155); `WithSpringOptions(freq, damp)` marks the spring customized [progress/progress.go#L162-L167](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L162-L167); `WithScaled(bool)` [progress/progress.go#L174-L178](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L174-L178).
- CMP-PRG-006 MUST: `SetPercent(p)` clamps target to [0,1], increments tag, returns a frame command firing after 1s/60 with the new tag [progress/progress.go#L304-L308](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L304-L308) [progress/progress.go#L351-L356](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L351-L356); `IncrPercent(v)`/`DecrPercent(v)` = `SetPercent(Percent() ± v)` where `Percent()` is the target [progress/progress.go#L296-L324](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L296-L324).
- CMP-PRG-007 MUST: `Update(FrameMsg)` ignores messages unless `id` and `tag` both equal the model's; stops (no command) when not animating; otherwise advances `(percentShown, velocity)` by one spring step toward the target and schedules the next frame [progress/progress.go#L264-L282](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L264-L282).
- CMP-PRG-008 MUST: `IsAnimating()` is `!(|shown - target| < 0.001 && velocity < 0.01)`; note velocity is compared signed (inferred quirk, keep it) [progress/progress.go#L436-L439](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L436-L439).
- CMP-PRG-009 MUST: the spring is harmonica's `NewSpring(FPS(60), frequency, damping)` and `Update(pos, vel, target)`; the Mojo port MUST reproduce harmonica's damped-harmonic-oscillator coefficients (under-, critically-, over-damped cases) bit-for-bit within 1e-9 (confirmed W0.5 against pinned harmonica v0.2.0 `spring.go`: `NewSpring(deltaTime, angularFrequency, dampingRatio)` clamps both parameters to >= 0 and returns identity coefficients when the angular frequency is below machine epsilon; with epsilon the machine epsilon (`math.Nextafter(1,2)-1`), `dampingRatio > 1+epsilon` is over-damped, `< 1-epsilon` under-damped, otherwise critically damped, each case with its own closed-form posPos/posVel/velPos/velVel coefficients; `Update(pos, vel, target)` computes in target-relative space and returns (newPos, newVel); the algorithm is Ryan Juckett's damped spring and `spring.go` carries his license notice — credit him when porting; Q9 resolved) [progress/progress.go#L288-L290](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L288-L290).
- CMP-PRG-010 MUST: `View()` = `ViewAs(percentShown)` [progress/progress.go#L328-L330](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L328-L330); `ViewAs(p)` = bar followed by percentage text, where the bar width is `max(0, width - StringWidth(percentText))` [progress/progress.go#L333-L339](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L333-L339).
- CMP-PRG-011 MUST: percentage text is "" when hidden; else `sprintf(PercentFormat, clamp(p,0,1)*100)` rendered with `PercentageStyle.Inline(true)` [progress/progress.go#L424-L432](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L424-L432); with defaults 0.5 renders `"  50%"` (leading space, width-3 number).
- CMP-PRG-012 MUST: filled cells `fw = clamp(round(tw * p), 0, tw)` using `math.Round` (half away from zero) on the unclamped `p` [progress/progress.go#L358-L364](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L358-L364).
- CMP-PRG-013 MUST: rendering precedence: color func, else blend (2+ colors), else solid [progress/progress.go#L368-L415](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L368-L415).
- CMP-PRG-014 MUST: color-func mode renders each filled cell separately with foreground `fn(p, i/tw)`; when `Full` is the half block, background `fn(p, min(i/tw + 0.5/tw, 1))` [progress/progress.go#L368-L379](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L368-L379).
- CMP-PRG-015 MUST: blend mode computes `Blend1D(n * m, colors...)` with `m = 2` for half block else 1 and `n = fw` when scaled else `tw`; full-block cells use `blend[i]` as foreground; half-block cells use `blend[2i]` fg and `blend[2i+1]` bg, each cell rendered by its own style [progress/progress.go#L380-L409](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L380-L409).
- CMP-PRG-016 MUST: solid mode renders all filled cells in one `Foreground(FullColor).Render(repeat(Full, fw))` [progress/progress.go#L410-L415](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L410-L415); empty cells are always one `Foreground(EmptyColor).Render(repeat(Empty, tw - fw))` [progress/progress.go#L418-L421](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L418-L421).
- CMP-PRG-017 MUST: `TestBlend` goldens match byte-for-byte (truecolor SGR per cell, `ESC[m` resets) for the six cases [progress/progress_test.go#L10-L94](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress_test.go#L10-L94); goldens are in `progress/testdata/TestBlend/`.
- CMP-PRG-018 MUST: `SetWidth`/`Width` [progress/progress.go#L342-L349](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/progress/progress.go#L342-L349); width smaller than the percentage text yields an empty bar, never a negative repeat.

### 4.10 paginator (CMP-PAG)

State [paginator/paginator.go#L39-L57](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L39-L57): `Type` (Arabic=0, Dots=1), `Page`, `PerPage`, `TotalPages`, `ActiveDot`, `InactiveDot`, `ArabicFormat`, `KeyMap{PrevPage, NextPage}`.

- CMP-PAG-001 MUST: `New(opts...)` defaults: Arabic, page 0, `PerPage=1`, `TotalPages=1`, `ActiveDot="•"`, `InactiveDot="○"`, `ArabicFormat="%d/%d"` [paginator/paginator.go#L128-L145](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L128-L145); options `WithTotalPages`, `WithPerPage` [paginator/paginator.go#L148-L159](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L148-L159); `TestNew` [paginator/paginator_test.go#L9-L33](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator_test.go#L9-L33).
- CMP-PAG-002 MUST: default keys: PrevPage `pgup`, `left`, `h`; NextPage `pgdown`, `right`, `l`; no help text [paginator/paginator.go#L31-L36](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L31-L36).
- CMP-PAG-003 MUST: `SetTotalPages(items)` returns the current total unchanged when `items < 1`; else sets and returns `ceil(items / PerPage)` [paginator/paginator.go#L63-L73](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L63-L73) [paginator/paginator_test.go#L35-L60](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator_test.go#L35-L60).
- CMP-PAG-004 SHOULD (Deviation): when `PerPage < 1`, `SetTotalPages` and `GetSliceBounds` treat `PerPage` as 1 instead of dividing by zero (upstream would panic; untested).
- CMP-PAG-005 MUST: `GetSliceBounds(n)` = `(Page*PerPage, min(Page*PerPage + PerPage, n))` [paginator/paginator.go#L92-L96](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L92-L96); `ItemsOnPage(n)` = 0 when `n < 1`, else `end - start` [paginator/paginator.go#L77-L83](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L77-L83) [paginator/paginator_test.go#L160-L180](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator_test.go#L160-L180).
- CMP-PAG-006 SHOULD (Deviation): `ItemsOnPage` returns `max(0, end - start)` and `GetSliceBounds` clamps `start <= end`, because upstream can return negative counts / invalid slices when `Page` is past the data (inferred).
- CMP-PAG-007 MUST: `PrevPage()` decrements when `Page > 0`; `NextPage()` increments unless `OnLastPage()`; `OnLastPage()` is `Page == TotalPages-1`; `OnFirstPage()` is `Page == 0` [paginator/paginator.go#L100-L122](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L100-L122) [paginator/paginator_test.go#L62-L158](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator_test.go#L62-L158).
- CMP-PAG-008 MUST: `Update(KeyPress)` checks NextPage before PrevPage and returns no command [paginator/paginator.go#L162-L174](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L162-L174).
- CMP-PAG-009 MUST: `View()` in Dots mode concatenates `ActiveDot` at `Page` and `InactiveDot` elsewhere for `TotalPages` dots; otherwise `sprintf(ArabicFormat, Page+1, TotalPages)` [paginator/paginator.go#L177-L200](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/paginator/paginator.go#L177-L200).
- CMP-PAG-010 MUST: the Mojo `ArabicFormat` supports Go's `%d` verb (with optional width/flags) for the two integer arguments and `%%`; other verbs MAY be rejected at assignment with a clear error (see Q10).

### 4.11 viewport (CMP-VP)

State [viewport/viewport.go#L52-L116](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L52-L116): private `width`, `height`; `KeyMap`; `SoftWrap`; `FillHeight`; `MouseWheelEnabled`; `MouseWheelDelta`; private `yOffset`, `xOffset`, `horizontalStep`; `YPosition` (unused by rendering, kept for compatibility); `Style`; `LeftGutterFunc`; private `initialized`, `lines`, `longestLineWidth`; `HighlightStyle`; `SelectedHighlightStyle`; `StyleLineFunc`; private `highlights`, `hiIdx`. `GutterContext{Index, TotalLines, Soft}` [viewport/viewport.go#L131-L146](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L131-L146).

Construction and sizing:

- CMP-VP-001 MUST: `New(WithWidth(w), WithHeight(h))` applies options then initial values: default keymap, mouse wheel enabled, wheel delta 3, horizontal step 6, gutter func `NoGutter` (returns ""), `initialized=true` [viewport/viewport.go#L15-L49](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L15-L49) [viewport/viewport.go#L148-L155](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L148-L155) [viewport/viewport_test.go#L51-L75](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L51-L75).
- CMP-VP-002 MUST: a zero-value model is usable: `Update` lazily applies the initial values if not initialized [viewport/viewport.go#L663-L666](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L663-L666) [viewport/viewport_test.go#L77-L90](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L77-L90).
- CMP-VP-003 MUST: default keys [viewport/keymap.go#L23-L58](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/keymap.go#L23-L58): PageDown `pgdown`,`space`,`f` (help `f/pgdn`,`page down`); PageUp `pgup`,`b`; HalfPageUp `u`,`ctrl+u`; HalfPageDown `d`,`ctrl+d`; Up `up`,`k`; Down `down`,`j`; Left `left`,`h`; Right `right`,`l`.
- CMP-VP-004 MUST: `Width/SetWidth/Height/SetHeight` set raw outer size without re-clamping offsets [viewport/viewport.go#L163-L180](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L163-L180).
- CMP-VP-005 MUST: content area: `maxWidth = max(0, width - Style.HorizontalFrameSize - StringWidth(LeftGutterFunc(GutterContext{})))`, `maxHeight = max(0, height - Style.VerticalFrameSize)` [viewport/viewport.go#L316-L328](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L316-L328).

Content:

- CMP-VP-006 MUST: `SetContent(s)` = `SetContentLines(split(s, "\n"))` [viewport/viewport.go#L226-L228](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L226-L228).
- CMP-VP-007 MUST: `SetContentLines` stores lines; a single line of width 0 becomes no lines; otherwise any line containing `\r` or `\n` is normalized (`\r\n` -> `\n`) and split in place into multiple lines [viewport/viewport.go#L233-L254](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L233-L254) [viewport/viewport_test.go#L706-L715](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L706-L715).
- CMP-VP-008 MUST: `SetContentLines` recomputes `longestLineWidth` (ANSI-aware), clears highlights, and if `YOffset > maxYOffset` calls `GotoBottom()` [viewport/viewport.go#L256-L262](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L256-L262).
- CMP-VP-009 MUST: `GetContent()` joins lines with `"\n"` [viewport/viewport.go#L266-L268](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L266-L268).

Line accounting:

- CMP-VP-010 MUST: without soft wrap, total lines = `len(lines)` and the first visible line index = `min(yOffset, len(lines))` [viewport/viewport.go#L273-L278](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L273-L278).
- CMP-VP-011 MUST: with soft wrap, each line's height is `max(1, ceil(StringWidth(line) / maxWidth))`; total is the sum; the first visible logical line and the wrapped-row offset inside it are found by walking heights [viewport/viewport.go#L280-L298](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L280-L298).
- CMP-VP-012 SHOULD (Deviation): when `maxWidth == 0` with soft wrap, treat every line as height 1 (upstream divides by zero in float and converts +Inf to int; `view-0x0` only asserts no panic) [viewport/viewport_test.go#L717-L734](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L717-L734).
- CMP-VP-013 MUST: `maxYOffset = max(0, total - height + Style.VerticalFrameSize)`; `maxXOffset = max(0, longestLineWidth - width)` [viewport/viewport.go#L303-L312](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L303-L312).
- CMP-VP-014 MUST: `TotalLineCount()` = total (wrapped rows under soft wrap); `VisibleLineCount()` = number of lines `visibleLines()` returns [viewport/viewport.go#L570-L578](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L570-L578).

Visible lines:

- CMP-VP-015 MUST: `visibleLines()` returns nothing when `maxHeight == 0 || maxWidth == 0` [viewport/viewport.go#L332-L338](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L332-L338) [viewport/viewport_test.go#L209-L230](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L209-L230).
- CMP-VP-016 MUST: otherwise takes `lines[ridx : clamp(ridx+maxHeight, ridx, len)]`, applies `StyleLineFunc(absoluteIndex).Render` per line if set, then highlights; with `FillHeight` appends empty lines up to `maxHeight` [viewport/viewport.go#L340-L349](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L340-L349) [viewport/viewport.go#L368-L376](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L368-L376).
- CMP-VP-017 MUST: if `xOffset == 0 && longestLineWidth <= maxWidth`, return lines with gutter applied (no cutting) [viewport/viewport.go#L352-L354](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L352-L354).
- CMP-VP-018 MUST: with soft wrap (and the previous rule not applying), each line wider than `maxWidth` is cut into `ansi.Cut(line, k*maxWidth, (k+1)*maxWidth)` pieces; gutter context `Soft` is true for continuation pieces; the result is sliced `[voffset : min(voffset+maxHeight, len)]` [viewport/viewport.go#L356-L358](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L356-L358) [viewport/viewport.go#L406-L445](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L406-L445).
- CMP-VP-019 MUST: without soft wrap each line is `ansi.Cut(line, xOffset, xOffset+maxWidth)` then gutter-prefixed [viewport/viewport.go#L361-L364](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L361-L364); lines wider than the viewport are cut to width when not scrolled [viewport/viewport_test.go#L232-L250](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L232-L250); cutting respects double-width characters as pinned by the "2 cells symbols" case [viewport/viewport_test.go#L327-L387](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L327-L387).
- CMP-VP-020 MUST: gutter: when `LeftGutterFunc` is set, every output line is prefixed with `LeftGutterFunc(GutterContext{Index: absolute line, TotalLines: total, Soft})` [viewport/viewport.go#L448-L461](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L448-L461).

Scrolling:

- CMP-VP-021 MUST: `SetYOffset(n)` clamps to `[0, maxYOffset]` [viewport/viewport.go#L464-L466](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L464-L466); `AtTop` is `yOffset <= 0`; `AtBottom` is `yOffset >= maxYOffset`; `PastBottom` is `yOffset > maxYOffset` [viewport/viewport.go#L183-L197](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L183-L197).
- CMP-VP-022 MUST: `ScrollDown(n)`/`ScrollUp(n)` are no-ops at the bottom/top, for `n == 0`, or with no lines; otherwise set the clamped offset and recompute the nearest highlight index [viewport/viewport.go#L518-L538](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L518-L538).
- CMP-VP-023 MUST: `PageDown/PageUp` scroll by `Height()` (outer height, inferred to include frame) and `HalfPageDown/HalfPageUp` by `Height()/2`, each a no-op at the corresponding edge [viewport/viewport.go#L486-L515](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L486-L515).
- CMP-VP-024 MUST: `GotoTop()` returns nothing if already at top, else sets 0, updates nearest highlight, returns visible lines; `GotoBottom()` always sets `maxYOffset` and returns visible lines [viewport/viewport.go#L581-L595](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L581-L595).
- CMP-VP-025 MUST: horizontal: `SetXOffset(n)` is ignored under soft wrap, else clamps to `[0, maxXOffset]`; `ScrollLeft/Right(n)` adjust by n; `SetHorizontalStep(n)` stores `max(0, n)` [viewport/viewport.go#L543-L567](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L543-L567) [viewport/viewport_test.go#L92-L202](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L92-L202) [viewport/viewport_test.go#L389-L409](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L389-L409).
- CMP-VP-026 MUST: `ScrollPercent()` is 1.0 when `height >= total`, else `clamp(yOffset / (total - height), 0, 1)`; `HorizontalScrollPercent()` is 1.0 when `xOffset >= longestLineWidth - width`, else `clamp(xOffset / (longest - width), 0, 1)` [viewport/viewport.go#L200-L223](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L200-L223).
- CMP-VP-027 MUST: `EnsureVisible(line, colstart, colend)` sets `xOffset=0` if `colend <= maxWidth` else `colstart - horizontalStep`; sets `yOffset=line` if the line is outside `[yOffset, yOffset+maxHeight)` [viewport/viewport.go#L472-L483](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L472-L483).

Update and View:

- CMP-VP-028 MUST: key handling order PageDown, PageUp, HalfPageDown, HalfPageUp, Down (1), Up (1), Left (step), Right (step) [viewport/viewport.go#L669-L694](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L669-L694); `Update` never returns a command [viewport/viewport.go#L656-L659](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L656-L659).
- CMP-VP-029 MUST: mouse wheel (only when enabled): down scrolls `MouseWheelDelta` (shift+down scrolls right by step), up scrolls up (shift+up scrolls left), wheel-left/right scroll horizontally by step [viewport/viewport.go#L696-L722](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L696-L722).
- CMP-VP-030 MUST: `View()`: effective `w,h` are the model size reduced to `Style.Width/Height` when those are non-zero; returns "" if either is 0; else renders visible lines joined by `\n` inside a `Width(w - hframe).Height(h - vframe)` style (padding to size) and wraps that with `Style.UnsetWidth().UnsetHeight()` [viewport/viewport.go#L728-L750](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L728-L750).
- CMP-VP-031 MUST: the output of `View()` with a rounded border is exactly `width x height` cells for the `TestSizing` cases and matches the goldens in `viewport/testdata/TestSizing/` (40x100%, 50x15 soft wrap at top/+1/+2/bottom, same with a 2-space gutter, 42x3 soft wrap, 50x15 content lines) [viewport/viewport_test.go#L588-L715](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L588-L715).

Highlights:

- CMP-VP-032 MUST: `SetHighlights(matches)` takes byte ranges `[start, end)` into `GetContent()` (as from a regex find-all); ignored when matches or lines are empty; converts to per-line cell column ranges, sets the current index to the first match whose start line is at or below `yOffset`, and scrolls it into view [viewport/viewport.go#L605-L612](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L605-L612) [viewport/viewport.go#L620-L626](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L620-L626) [viewport/viewport.go#L646-L653](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L646-L653).
- CMP-VP-033 MUST: the byte-to-column conversion walks graphemes of the ANSI-stripped content, counting `max(1, graphemeWidth)` cells per grapheme and starting a new line after each `\n`; a match spanning lines records a range on each line (the newline itself counts as one cell on the line it ends); empty ranges are dropped [viewport/highlight.go#L20-L102](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/highlight.go#L20-L102).
- CMP-VP-034 MUST: pass all `TestMatchesToHighlights` cases (single, multiple, spanning lines, trailing newline, empty lines, wide characters) [viewport/viewport_test.go#L411-L586](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport_test.go#L411-L586).
- CMP-VP-035 MUST: rendering applies `HighlightStyle` to every highlight range on a visible line via `lipgloss.StyleRanges`, then `SelectedHighlightStyle` to the current match [viewport/viewport.go#L380-L404](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L380-L404) [viewport/highlight.go#L124-L141](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/highlight.go#L124-L141).
- CMP-VP-036 MUST: `HighlightNext/HighlightPrevious` cycle modulo the count (no-op with no highlights) and ensure the match is visible; `ClearHighlights` empties and sets index -1 [viewport/viewport.go#L615-L644](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/viewport/viewport.go#L615-L644).
- CMP-VP-037 SHOULD: document that highlight byte offsets index the raw content while widths come from stripped content, so content containing ANSI escapes gets wrong columns (inferred upstream limitation; keep behavior, see Q11).

### 4.12 textinput (CMP-TI)

State [textinput/textinput.go#L90-L154](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L90-L154): `Err`, `Prompt`, `Placeholder`, `EchoMode`, `EchoCharacter`, `CharLimit`, `KeyMap`, `Validate`, `ShowSuggestions`; private `useVirtualCursor`, `virtualCursor`, `styles`, `width`, `value []rune`, `focus`, `pos`, `offset`, `offsetRight`, `rsan`, `suggestions`, `matchedSuggestions`, `currentSuggestionIndex`. Styles [textinput/styles.go#L50-L96](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/styles.go#L50-L96): `Focused`/`Blurred` `StyleState{Text, Placeholder, Suggestion, Prompt}`, `Cursor CursorStyle{Color, Shape, Blink, BlinkSpeed}`.

Construction:

- CMP-TI-001 MUST: `New()` defaults: `Prompt="> "`, `EchoCharacter='*'`, `CharLimit=0` (unlimited), dark styles, suggestions off, virtual cursor on, `cursor.New()`, default keymap, empty value, unfocused, pos 0; then applies the cursor style (CMP-TI-040) [textinput/textinput.go#L157-L174](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L157-L174).
- CMP-TI-002 MUST: default styles: placeholder and suggestion fg `240`, prompt fg `7`, focused text unstyled, blurred text fg `LightDark(245, 7)`; cursor color `7`, shape block, blink true [textinput/styles.go#L13-L35](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/styles.go#L13-L35).
- CMP-TI-003 MUST: default keys [textinput/textinput.go#L68-L87](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L68-L87): CharacterForward `right`,`ctrl+f`; CharacterBackward `left`,`ctrl+b`; WordForward `alt+right`,`ctrl+right`,`alt+f`; WordBackward `alt+left`,`ctrl+left`,`alt+b`; DeleteWordBackward `alt+backspace`,`ctrl+w`,`ctrl+backspace`; DeleteWordForward `alt+delete`,`alt+d`,`ctrl+delete`; DeleteAfterCursor `ctrl+k`; DeleteBeforeCursor `ctrl+u`; DeleteCharacterBackward `backspace`,`ctrl+h`; DeleteCharacterForward `delete`,`ctrl+d`; LineStart `home`,`ctrl+a`; LineEnd `end`,`ctrl+e`; Paste `ctrl+v`; AcceptSuggestion `tab`; NextSuggestion `down`,`ctrl+n`; PrevSuggestion `up`,`ctrl+p`. No help text.

Value, cursor, focus:

- CMP-TI-004 MUST: `SetValue(s)` sanitizes with tabs and newlines replaced by a single space (lazy sanitizer) [textinput/textinput.go#L210-L216](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L210-L216) [textinput/textinput.go#L297-L305](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L297-L305), runs `Validate`, stores the error in `Err`, and stores the value even when invalid [textinput/textinput.go#L218-L232](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L218-L232).
- CMP-TI-005 MUST: stored values are truncated to `CharLimit` runes when `CharLimit > 0` [textinput/textinput.go#L223-L227](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L223-L227).
- CMP-TI-006 MUST: after setting a value the cursor moves to the end if it was at 0 on a previously empty value, or if it is past the new end; then overflow is recomputed [textinput/textinput.go#L228-L231](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L228-L231).
- CMP-TI-007 MUST: `Value()`, `Position()`, `SetCursor(pos)` (clamped to `[0, len]`, then overflow), `CursorStart()`, `CursorEnd()` [textinput/textinput.go#L235-L259](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L235-L259).
- CMP-TI-008 MUST: `Focus()` sets focus and returns the virtual cursor's `Focus()` command; `Blur()` clears focus and blurs the cursor; `Focused()` [textinput/textinput.go#L262-L278](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L262-L278).
- CMP-TI-009 MUST: `Reset()` empties the value and sets the cursor to 0 [textinput/textinput.go#L281-L284](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L281-L284).
- CMP-TI-010 MUST: `Width()/SetWidth(w)`: 0 means unlimited; width is the visible text area excluding the prompt [textinput/textinput.go#L200-L207](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L200-L207).

Insertion:

- CMP-TI-011 MUST: user input (typed text, bracketed paste, clipboard paste) is sanitized (CMP-TI-004), truncated to the remaining `CharLimit` space (insert nothing when no space), inserted at `pos` with `pos` advancing per rune, validated into `Err`, and stored through the same path as `SetValue` [textinput/textinput.go#L307-L351](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L307-L351).

Overflow (horizontal scrolling):

- CMP-TI-012 MUST: if width is 0 or the whole value's grapheme width fits, `offset=0` and `offsetRight=len` [textinput/textinput.go#L355-L359](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L355-L359).
- CMP-TI-013 MUST: otherwise port the two-branch window algorithm exactly: when `pos < offset` set `offset=pos` and extend right while cumulative rune width stays within `width+1`; when `pos >= offsetRight` set `offsetRight=pos` and extend left while width `< width` [textinput/textinput.go#L363-L396](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L363-L396). Widths here are `go-runewidth` per-rune widths.

Editing operations:

- CMP-TI-014 MUST: DeleteCharacterBackward clears `Err`, removes the rune before `pos` (or at 0 when pos is 0, inferred: `value[:max(0,pos-1)] + value[pos:]` removes nothing at pos 0), revalidates, moves pos back by one if > 0 [textinput/textinput.go#L603-L611](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L603-L611).
- CMP-TI-015 MUST: DeleteCharacterForward removes the rune at `pos` when one exists and revalidates [textinput/textinput.go#L626-L630](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L626-L630).
- CMP-TI-016 MUST: DeleteBeforeCursor keeps `value[pos:]`, revalidates, sets offset 0 and pos 0; DeleteAfterCursor keeps `value[:pos]`, revalidates, moves to end [textinput/textinput.go#L399-L413](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L399-L413).
- CMP-TI-017 MUST: DeleteWordBackward: no-op at pos 0 or empty; in non-normal echo mode deletes everything before the cursor; otherwise skips whitespace left of the cursor then the word, and deletes from there to the old position [textinput/textinput.go#L416-L458](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L416-L458).
- CMP-TI-018 MUST: DeleteWordForward: no-op at end or empty; non-normal echo deletes everything after the cursor; otherwise skips whitespace then word to the right, deletes `[oldPos, pos)`, and restores the cursor to `oldPos` [textinput/textinput.go#L463-L500](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L463-L500).
- CMP-TI-019 MUST: WordBackward/WordForward move over whitespace then non-whitespace (`unicode.IsSpace`); non-normal echo jumps to start/end [textinput/textinput.go#L504-L564](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L504-L564).

Update:

- CMP-TI-020 MUST: `Update` returns immediately with no command when unfocused [textinput/textinput.go#L580-L583](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L580-L583).
- CMP-TI-021 MUST: before normal key dispatch, if the key matches AcceptSuggestion and a suggestion is available, append the current suggestion's runes beyond `len(value)` and move to end [textinput/textinput.go#L586-L592](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L586-L592).
- CMP-TI-022 MUST: key dispatch order (first match wins): DeleteWordBackward, DeleteCharacterBackward, WordBackward, CharacterBackward, WordForward, CharacterForward, LineStart, DeleteCharacterForward, LineEnd, DeleteAfterCursor, DeleteBeforeCursor, Paste, DeleteWordForward, NextSuggestion, PrevSuggestion, default insert `msg.Text` [textinput/textinput.go#L598-L648](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L598-L648).
- CMP-TI-023 MUST: the Paste key returns the clipboard-read command immediately, skipping suggestion and cursor updates for that message [textinput/textinput.go#L637-L638](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L637-L638).
- CMP-TI-024 MUST: after any key press, suggestions are recomputed (CMP-TI-031) [textinput/textinput.go#L652](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L652).
- CMP-TI-025 MUST: `PasteMsg` (bracketed paste) and the internal clipboard-text message insert their content; the clipboard-error message sets `Err` [textinput/textinput.go#L654-L662](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L654-L662).
- CMP-TI-026 MUST: with the virtual cursor on, the message is forwarded to the cursor; if `pos` changed and the cursor is in blink mode, the cursor is shown (`IsBlinked=false`) and a new blink is scheduled; finally overflow is recomputed and all commands are batched [textinput/textinput.go#L664-L681](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L664-L681).
- CMP-TI-027 MUST: a key with empty text (e.g. `tab` with no suggestion) inserts nothing (follows from `[]rune("")`) [textinput/textinput.go#L645-L648](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L645-L648).

Echo and validation:

- CMP-TI-028 MUST: `EchoNormal` shows text; `EchoPassword` shows `EchoCharacter` repeated by the grapheme width of the text (a wide rune yields two mask chars); `EchoNone` shows nothing [textinput/textinput.go#L28-L41](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L28-L41) [textinput/textinput.go#L566-L577](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L566-L577).
- CMP-TI-029 MUST: `Validate` (optional) is called with the full candidate value after every mutation; its error goes to `Err` but never blocks the edit [textinput/textinput.go#L896-L901](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L896-L901).

Suggestions:

- CMP-TI-030 MUST: `SetSuggestions(list)` stores them and recomputes matches [textinput/textinput.go#L287-L294](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L287-L294); `AvailableSuggestions`, `MatchedSuggestions`, `CurrentSuggestionIndex`, `CurrentSuggestion` ("" when the index is out of range) [textinput/textinput.go#L825-L846](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L825-L846).
- CMP-TI-031 MUST: recomputation is skipped unless `ShowSuggestions`; empty value or no suggestions clears matches; otherwise matches are suggestions whose lowercase form has the lowercase value as prefix, in original order; the index resets to 0 when the match list changed [textinput/textinput.go#L855-L878](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L855-L878).
- CMP-TI-032 MUST: Next/Prev suggestion wrap around [textinput/textinput.go#L881-L894](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L881-L894); `Test_CurrentSuggestion` passes, including that a blurred input does not render the completion [textinput/textinput_test.go#L12-L42](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput_test.go#L12-L42).

View:

- CMP-TI-033 MUST: with an empty value and a non-empty placeholder, render the placeholder view [textinput/textinput.go#L686-L688](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L686-L688).
- CMP-TI-034 MUST: otherwise render `Prompt` (active prompt style) + visible window `value[offset:offsetRight]`: text before the cursor, the cursor over the rune at the cursor (echo-transformed) followed by the rest and the completion tail; or, at end of text, the cursor over the next suggestion rune (styled with the suggestion style) plus the remaining completion when focused with a suggestion, else the cursor over a space [textinput/textinput.go#L690-L720](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L690-L720) [textinput/textinput.go#L803-L814](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L803-L814).
- CMP-TI-035 MUST: when `width > 0` and the visible value fits, pad with spaces to `width` (one extra space when the cursor is inside the text) styled with the text style [textinput/textinput.go#L724-L731](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L724-L731).
- CMP-TI-036 MUST: placeholder view: cursor over the first placeholder rune (placeholder style); with `width > 0` render placeholder runes `[1:minWidth]` where `minWidth` starts as the placeholder's cell width and is reduced when it exceeds `width+1`, then `availWidth` spaces; with width 0 render the rest of the placeholder; prefixed by the prompt [textinput/textinput.go#L741-L780](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L741-L780).
- CMP-TI-037 MUST: the placeholder view never indexes past its buffer: `Test_SlicingOutsideCap` (CJK placeholder, width 32) must not crash [textinput/textinput_test.go#L44-L49](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput_test.go#L44-L49).
- CMP-TI-038 SHOULD: upstream's placeholder output for CJK and truncation is known-wrong (tests skipped: expected `"> 输入消息...       "` and `"> A very …"`) [textinput/textinput_test.go#L51-L75](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput_test.go#L51-L75); the Mojo port MUST match upstream Go output for golden parity in v0 and record the skipped expectations as a future fix (see Q12).
- CMP-TI-039 MUST: `Cursor()` returns none when the virtual cursor is on or unfocused; otherwise a real cursor at `x = Position() + width(promptView)` (clamped to `width + promptWidth` when width > 0), `y = 0`, with blink/color/shape from styles [textinput/textinput.go#L916-L936](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L916-L936). Note `x` uses the rune position, not cell width (inferred bug; see Q13).
- CMP-TI-040 MUST: cursor style sync: virtual cursor off -> cursor mode Hide; on -> cursor `Style` fg = `Cursor.Color`, and mode Blink (with `BlinkSpeed` if > 0) or Static [textinput/textinput.go#L940-L959](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L940-L959); applied by `New`, `SetStyles`, `SetVirtualCursor` [textinput/textinput.go#L183-L197](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L183-L197).
- CMP-TI-041 MUST: active styles are `Focused` when focused else `Blurred` [textinput/textinput.go#L963-L968](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L963-L968).
- CMP-TI-042 MUST: package-level `Blink()` returns the cursor's initial-blink message; `Paste()` reads the clipboard into the internal text message or error message [textinput/textinput.go#L783-L794](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textinput/textinput.go#L783-L794).

### 4.13 textarea (CMP-TA)

Constants [textarea/textarea.go#L28-L38](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L28-L38): `minHeight=1`, `defaultHeight=6`, `defaultWidth=40`, `defaultCharLimit=0`, `defaultMaxHeight=99`, `defaultMaxWidth=500`, `maxLines=10000`.

State [textarea/textarea.go#L275-L396](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L275-L396): public `Err`, `Prompt`, `Placeholder`, `ShowLineNumbers`, `EndOfBufferCharacter`, `KeyMap`, `CharLimit`, `MaxHeight`, `MaxWidth`, `DynamicHeight`, `MinHeight`, `MaxContentHeight`; private `cache`, `virtualCursor`, `styles`, `useVirtualCursor`, `promptFunc`, `promptWidth`, `width`, `height`, `value [][]rune`, `focus`, `col`, `row`, `lastCharOffset`, `viewport *viewport.Model`, `rsan`, selection (`selAnchor`, `selHead`, `hasSelection`, `selecting`). Public helper types `LineInfo` [textarea/textarea.go#L131-L158](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L131-L158), `PromptInfo` [textarea/textarea.go#L162-L165](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L162-L165), `Position{Row, Col}` [textarea/selection.go#L13-L16](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L13-L16).

Construction and styles:

- CMP-TA-001 MUST: `New()` defaults: `CharLimit=0`, `MaxHeight=99`, `MaxWidth=500`, `Prompt = ThickBorder().Left + " "` (`"┃ "`), dark styles, memo cache capacity 10000, `EndOfBufferCharacter=' '`, line numbers on, virtual cursor on, default keymap, one empty line, unfocused, row/col 0, an internal viewport with an empty keymap; then `SetHeight(6)` and `SetWidth(40)` [textarea/textarea.go#L399-L431](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L399-L431).
- CMP-TA-002 MUST: default keys [textarea/textarea.go#L89-L127](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L89-L127): CharacterForward `right`,`ctrl+f`; CharacterBackward `left`,`ctrl+b`; WordForward `alt+right`,`ctrl+right`,`alt+f`; WordBackward `alt+left`,`ctrl+left`,`alt+b`; LineNext `down`,`ctrl+n`; LinePrevious `up`,`ctrl+p`; DeleteWordBackward `alt+backspace`,`ctrl+w`,`ctrl+backspace`; DeleteWordForward `alt+delete`,`alt+d`,`ctrl+delete`; DeleteAfterCursor `ctrl+k`; DeleteBeforeCursor `ctrl+u`; InsertNewline `enter`,`ctrl+m`; DeleteCharacterBackward `backspace`,`ctrl+h`; DeleteCharacterForward `delete`,`ctrl+d`; LineStart `home`,`ctrl+a`; LineEnd `end`,`ctrl+e`; PageUp `pgup`; PageDown `pgdown`; Paste `ctrl+v`; InputBegin `alt+<`,`ctrl+home`; InputEnd `alt+>`,`ctrl+end`; CapitalizeWordForward `alt+c`; LowercaseWordForward `alt+l`; UppercaseWordForward `alt+u`; TransposeCharacterBackward `ctrl+t`; SelectCharacterForward `shift+right`; SelectCharacterBackward `shift+left`; SelectWordForward `ctrl+shift+right`,`alt+shift+right`,`alt+shift+f`; SelectWordBackward `ctrl+shift+left`,`alt+shift+left`,`alt+shift+b`; SelectLineUp `shift+up`; SelectLineDown `shift+down`; SelectAll `ctrl+g`; CopySelection `ctrl+shift+c`. Each has help text as in source.
- CMP-TA-003 MUST: `StyleState{Base, Text, LineNumber, CursorLineNumber, CursorLine, EndOfBuffer, Placeholder, Prompt, Selection}` [textarea/textarea.go#L211-L224](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L211-L224) with computed styles that inherit `Base` (and `CursorLine` for cursor line number, `Text` for selection) and are inline [textarea/textarea.go#L226-L259](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L226-L259).
- CMP-TA-004 MUST: default style colors [textarea/textarea.go#L435-L467](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L435-L467): focused cursor line bg `LightDark(255, 0)`, cursor line number fg `240`, end of buffer fg `LightDark(254, 0)`, line number fg `LightDark(249, 7)`, placeholder `240`, prompt `7`, selection bg `LightDark(253, 8)`; blurred cursor line fg `LightDark(245, 7)`, blurred text fg `LightDark(245, 7)`; cursor color `7`, block, blink.
- CMP-TA-005 MUST: virtual cursor style sync identical to textinput (CMP-TI-040) [textarea/textarea.go#L503-L521](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L503-L521); `SetStyles`, `SetVirtualCursor`, `Styles`, `VirtualCursor` [textarea/textarea.go#L480-L499](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L480-L499).

Sizing:

- CMP-TA-006 MUST: `SetWidth(w)`: if no prompt func, `promptWidth = StringWidth(Prompt)`; `reservedOuter = Base.HorizontalFrameSize`; `reservedInner = promptWidth + (ShowLineNumbers ? digits(MaxHeight) + 2 : 0)`; `inputWidth = max(w, reservedInner + reservedOuter + 1)`, then `min(inputWidth, MaxWidth)` if `MaxWidth > 0`; viewport width = `inputWidth - reservedOuter`; text width = `inputWidth - reservedOuter - reservedInner`; then recalculate dynamic height [textarea/textarea.go#L1176-L1219](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1176-L1219).
- CMP-TA-007 MUST: `SetHeight(h)` clamps to `[1, MaxHeight]` when `MaxHeight > 0`, else `max(h, 1)`, sets the viewport height to the same, and repositions the view [textarea/textarea.go#L1238-L1248](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1238-L1248).
- CMP-TA-008 MUST: the `TestView` "set width ..." cases (max length, max width +/-1, min width with/without line numbers and prompt, with a bordered Base style) produce the expected stripped views [textarea/textarea_test.go#L683-L1279](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L683-L1279).
- CMP-TA-009 MUST: `SetPromptFunc(promptWidth, fn)` sets a per-display-line prompt; prompts narrower than `promptWidth` are left-padded with spaces [textarea/textarea.go#L1227-L1230](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1227-L1230) [textarea/textarea.go#L1602-L1616](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1602-L1616); it takes effect on the next `SetWidth` (inferred: width not recomputed by `SetPromptFunc`).

Value and insertion:

- CMP-TA-010 MUST: `SetValue(s)` = `Reset()` + `InsertString(s)` + recalc height [textarea/textarea.go#L524-L528](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L524-L528); `InsertString`, `InsertRune` insert at the cursor [textarea/textarea.go#L531-L540](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L531-L540); `TestSetValue`, `TestInsertString`, `TestCanHandleEmoji` pass [textarea/textarea_test.go#L124-L202](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L124-L202).
- CMP-TA-011 MUST: input is sanitized with the default sanitizer (newlines kept, tabs -> 4 spaces, controls dropped) [textarea/textarea.go#L858-L865](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L858-L865).
- CMP-TA-012 MUST: with `CharLimit > 0`, available space is `CharLimit - Length()`; insert nothing if <= 0, else truncate the runes [textarea/textarea.go#L549-L560](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L549-L560). `Length()` is the sum of grapheme widths of all lines plus `lines - 1` (not a rune count) [textarea/textarea.go#L659-L666](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L659-L666).
- CMP-TA-013 MUST: inserted text is split on `\n`; the total line count is capped at `maxLines` (10000) by dropping excess lines [textarea/textarea.go#L563-L585](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L563-L585).
- CMP-TA-014 MUST: with `MaxContentHeight > 0`, drop trailing inserted lines while the insertion would exceed the remaining visual-line budget; if a single line still exceeds it, insert nothing [textarea/textarea.go#L588-L597](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L588-L597) [textarea/textarea.go#L1923-L1949](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1923-L1949) [textarea/textarea_test.go#L2362-L2377](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L2362-L2377).
- CMP-TA-015 MUST: insertion places the first fragment at `col`, inserts new rows for the rest, re-attaches the original tail after the last fragment, and leaves the cursor after the inserted text [textarea/textarea.go#L604-L641](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L604-L641).
- CMP-TA-016 MUST: `Value()` joins lines with `\n` [textarea/textarea.go#L644-L656](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L644-L656); `LineCount()`, `Line()`, `Column()`, `Width()`, `Height()`, `Focused()` getters [textarea/textarea.go#L669-L681](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L669-L681).
- CMP-TA-017 MUST: `Reset()` restores one empty line, row/col 0, viewport top, recalculates height, clears selection [textarea/textarea.go#L812-L820](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L812-L820).

Wrapping and line info:

- CMP-TA-018 MUST: port `wrap(runes, width)` exactly: words (non-space runs) and following spaces are appended to the current row unless `width(row) + width(word) + spaces > width`; a single word whose width plus its last rune's width exceeds `width` is hard-broken; the final word gets one extra trailing space; a new row is started when the final row would reach `width` [textarea/textarea.go#L2020-L2083](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L2020-L2083). Every wrapped row therefore may carry trailing spaces, which the view trims (CMP-TA-047).
- CMP-TA-019 MUST: wrapped results are memoized by `(runes, width)` in the LRU cache; on each `Update`, if `MaxHeight > 0` and differs from the cache capacity, the cache is recreated with capacity `MaxHeight` [textarea/textarea.go#L1266-L1268](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1266-L1268) [textarea/textarea.go#L1858-L1866](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1858-L1866).
- CMP-TA-020 MUST: `LineInfo()` for the cursor's logical line returns `Width` (runes in the wrapped row), `CharWidth` (cells), `Height` (wrapped rows), `StartColumn`, `ColumnOffset`, `RowOffset`, `CharOffset` (cells before the cursor in the row); a cursor exactly at a row boundary belongs to the next row [textarea/textarea.go#L1073-L1110](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1073-L1110).
- CMP-TA-021 MUST: `cursorLineNumber()` = wrapped rows of all lines above + `RowOffset`; `totalVisualLines()` = wrapped rows of all lines [textarea/textarea.go#L1870-L1889](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1870-L1889).
- CMP-TA-022 MUST: `TestVerticalScrolling`, `TestWordWrapOverflowing`, `TestValueSoftWrap` pass [textarea/textarea_test.go#L16-L122](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L16-L122).

Cursor movement:

- CMP-TA-023 MUST: `CursorDown/CursorUp` move by visual rows keeping the remembered cell offset `lastCharOffset = max(lastCharOffset, CharOffset)` and stepping columns by rune width until the offset is reached or the row ends [textarea/textarea.go#L697-L762](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L697-L762).
- CMP-TA-024 MUST: horizontal moves and edits that call `SetCursorColumn` reset `lastCharOffset` to 0 [textarea/textarea.go#L766-L771](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L766-L771); pinned by `TestVerticalNavigationKeepsCursorHorizontalPosition` and `TestVerticalNavigationShouldRememberPositionWhileTraversing` [textarea/textarea_test.go#L204-L330](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L204-L330).
- CMP-TA-025 MUST: `characterRight` moves to the next line start at line end; `characterLeft(insideLine)` moves to the previous line end at column 0 (and one more step left only when `insideLine`) [textarea/textarea.go#L970-L995](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L970-L995).
- CMP-TA-026 MUST: `wordLeft` steps left until on a non-space rune (terminating at buffer start), then to the start of that word; `TestWordLeftStopsAtStart` cases must terminate with the listed positions [textarea/textarea.go#L1000-L1018](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1000-L1018) [textarea/textarea_test.go#L1922-L1982](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L1922-L1982).
- CMP-TA-027 MUST: `wordRight` skips spaces and line ends (stopping at buffer end), then moves past the word [textarea/textarea.go#L1023-L1046](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1023-L1046).
- CMP-TA-028 MUST: `MoveToBegin`/`MoveToEnd` go to buffer start/end and reposition [textarea/textarea.go#L1130-L1141](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1130-L1141); `CursorStart`/`CursorEnd` go to line start/end [textarea/textarea.go#L774-L781](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L774-L781).
- CMP-TA-029 MUST: `PageUp`: if the cursor is below the top visible row, move up to the top visible row; else move up by `height` rows. `PageDown`: if above the last visible row, move to it; else move down by `height` rows [textarea/textarea.go#L1145-L1167](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1145-L1167); the six "page up/down" `TestView` cases pin results [textarea/textarea_test.go#L1715-L1890](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L1715-L1890).
- CMP-TA-030 MUST: `repositionView()` scrolls the internal viewport minimally so the cursor's visual row is visible [textarea/textarea.go#L1114-L1122](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1114-L1122); `ScrollYOffset()` and `ScrollPercent()` expose the viewport [textarea/textarea.go#L685-L693](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L685-L693).

Editing:

- CMP-TA-031 MUST: DeleteAfterCursor: delete selection if any; at line end merge the next line; else truncate the line at `col` [textarea/textarea.go#L1276-L1286](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1276-L1286) [textarea/textarea.go#L877-L880](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L877-L880).
- CMP-TA-032 MUST: DeleteBeforeCursor: delete selection if any; at column 0 merge into the previous line; else keep `line[col:]` and go to column 0 [textarea/textarea.go#L1287-L1297](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1287-L1297) [textarea/textarea.go#L869-L872](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L869-L872).
- CMP-TA-033 MUST: DeleteCharacterBackward: delete selection if any; at column 0 merge with previous line (cursor at the join point); else delete the rune before the cursor [textarea/textarea.go#L1298-L1313](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1298-L1313) [textarea/textarea.go#L1972-L1992](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1972-L1992).
- CMP-TA-034 MUST: DeleteCharacterForward: delete selection if any; delete the rune at the cursor; if now at line end, merge the next line [textarea/textarea.go#L1314-L1325](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1314-L1325) [textarea/textarea.go#L1952-L1969](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1952-L1969).
- CMP-TA-035 MUST: DeleteWordBackward/Forward: delete selection if any; at line start/end merge lines; else delete the word left/right with whitespace rules mirroring textinput [textarea/textarea.go#L1326-L1346](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1326-L1346) [textarea/textarea.go#L901-L967](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L901-L967).
- CMP-TA-036 MUST: InsertNewline: delete selection; if at the content limit do nothing and return no command; else split the line at the cursor [textarea/textarea.go#L1347-L1353](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1347-L1353) [textarea/textarea.go#L1994-L2009](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1994-L2009).
- CMP-TA-037 MUST: content limit: with `MaxContentHeight > 0`, `totalVisualLines >= MaxContentHeight`; otherwise `MaxHeight > 0 && LineCount >= MaxHeight` (so by default at most 99 logical lines via Enter) [textarea/textarea.go#L1913-L1918](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1913-L1918) [textarea/textarea_test.go#L2278-L2341](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L2278-L2341).
- CMP-TA-038 MUST: Uppercase/Lowercase/CapitalizeWordForward transform the next word (capitalize uses title case on its first rune only) and move past it [textarea/textarea.go#L1049-L1069](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1049-L1069); TransposeCharacterBackward swaps the runes around the cursor (stepping back first at line end) and advances [textarea/textarea.go#L886-L897](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L886-L897). These do not clear the selection (inferred).
- CMP-TA-039 MUST: `Word()` returns the whitespace-delimited word containing the rune before the cursor, or "" [textarea/textarea.go#L824-L855](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L824-L855); `TestWord` passes [textarea/textarea_test.go#L1984-L2040](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L1984-L2040).

Update:

- CMP-TA-040 MUST: unfocused `Update` blurs the virtual cursor and returns no command [textarea/textarea.go#L1251-L1255](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1251-L1255).
- CMP-TA-041 MUST: key dispatch order (first match wins) is the source order DeleteAfterCursor ... CopySelection, then default insert of non-empty `msg.Text` (after deleting the selection) [textarea/textarea.go#L1274-L1439](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1274-L1439).
- CMP-TA-042 MUST: movement keys (LineEnd, LineStart, CharacterForward/Backward, LineNext/Previous, WordForward/Backward, InputBegin/End, PageUp/Down) clear the selection first [textarea/textarea.go#L1354-L1392](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1354-L1392).
- CMP-TA-043 MUST: `PasteMsg` and the internal clipboard-text message delete the selection then insert; the Paste key deletes the selection and returns the clipboard-read command immediately; clipboard read/write errors set `Err` [textarea/textarea.go#L1271-L1273](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1271-L1273) [textarea/textarea.go#L1369-L1371](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1369-L1371) [textarea/textarea.go#L1441-L1450](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1441-L1450).
- CMP-TA-044 MUST: after dispatch: recalc dynamic height, rebuild the viewport content from `view()`, forward the message to the viewport (empty keymap, so only mouse wheel scrolls it), update the virtual cursor (restarting blink when the cursor row/col changed in blink mode), reposition, batch commands [textarea/textarea.go#L1452-L1477](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1452-L1477).

View:

- CMP-TA-045 MUST: placeholder view when the value is empty, cursor at (0,0), and the placeholder is non-empty [textarea/textarea.go#L1480-L1482](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1480-L1482): word-wrap then hard-wrap the placeholder to `width`, trim, render `height` rows where row 0 shows the cursor over the first grapheme plus the rest, later rows show remaining placeholder lines, and rows beyond show the end-of-buffer character; line numbers only on rows with placeholder text (first row numbered 1, continuation rows blank) [textarea/textarea.go#L1652-L1731](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1652-L1731). All "placeholder ..." `TestView` cases pass [textarea/textarea_test.go#L347-L358](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L347-L358) [textarea/textarea_test.go#L1281-L1713](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L1281-L1713).
- CMP-TA-046 MUST: normal view: for each logical line and each wrapped row, write prompt (styled with the row style), line number (`" %*v "` with `digits(MaxHeight)` width: the line number on the first wrapped row, blank on continuation rows, cursor-line styles on the cursor's line), then the row content [textarea/textarea.go#L1494-L1524](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1494-L1524) [textarea/textarea.go#L1625-L1649](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1625-L1649).
- CMP-TA-047 MUST: a wrapped row wider than `width` has one trailing space trimmed (padding adjusted); rows are padded with spaces to `width` [textarea/textarea.go#L1531-L1543](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1531-L1543) [textarea/textarea.go#L1566](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1566).
- CMP-TA-048 MUST: selection rendering splits a row into before/selected/after with the computed selection style, taking precedence over cursor rendering on that row [textarea/textarea.go#L1548-L1551](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1548-L1551) [textarea/selection.go#L226-L248](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L226-L248).
- CMP-TA-049 MUST: cursor rendering: on the cursor's wrapped row render text before `ColumnOffset`, then the virtual cursor over the rune at the cursor (or over a space when at line end with `CharOffset >= width`), then the rest [textarea/textarea.go#L1552-L1561](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1552-L1561).
- CMP-TA-050 MUST: after the content, append `height` end-of-buffer rows (prompt + EOB char + gap) so the viewport always has enough rows [textarea/textarea.go#L1574-L1584](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1574-L1584); `View()` sets the viewport content, renders it, wraps with `Base` [textarea/textarea.go#L1590-L1599](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1590-L1599).
- CMP-TA-051 MUST: `TestView` non-placeholder cases (single/multiple lines, with/without line numbers, custom EOB char, custom prompt, typing, softwrap, character limits) pass with the listed cursor row/col [textarea/textarea_test.go#L360-L681](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L360-L681).
- CMP-TA-052 MUST: `Cursor()` returns none when the virtual cursor is on or unfocused; otherwise `x = CharOffset + width(prompt) + width(lineNumberView) + Base margin/padding/border left`, `y = cursorLineNumber - viewport.YOffset + Base margin/padding/border top` [textarea/textarea.go#L1751-L1778](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1751-L1778).

Dynamic height:

- CMP-TA-053 MUST: when `DynamicHeight`, height = `clamp(totalVisualLines, max(MinHeight, 1), MaxHeight if > 0)`, and the viewport offset is reduced so it never exceeds `total - height` [textarea/textarea.go#L1893-L1907](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1893-L1907); recalculated after insert, set value, set width, and every update.
- CMP-TA-054 MUST: all `TestDynamicHeight_*` and `TestMaxContentHeight_*` tests pass (grow on newline/soft wrap/paste, shrink on deletion, min/max, cursor stays visible, shrink to yOffset 0) [textarea/textarea_test.go#L2053-L2494](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L2053-L2494).

Selection:

- CMP-TA-055 MUST: `HasSelection()` is true only when a selection is active and anchor != head [textarea/selection.go#L157-L159](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L157-L159); `Selection()` returns ordered `(start, end)` [textarea/selection.go#L163-L172](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L163-L172).
- CMP-TA-056 MUST: keyboard selection: the first select key sets the anchor at the cursor; each select key moves the cursor with the matching motion and sets head to the cursor [textarea/textarea.go#L1402-L1425](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1402-L1425) [textarea/textarea.go#L1844-L1856](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1844-L1856).
- CMP-TA-057 MUST: `SelectAll()` selects `(0,0)` to end of last line (no selection on an empty buffer, since anchor == head) [textarea/selection.go#L136-L146](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L136-L146); `ClearSelection()` resets all selection state [textarea/selection.go#L149-L154](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L149-L154).
- CMP-TA-058 MUST: `SelectedText()` returns the ordered range, joining rows with `\n` [textarea/selection.go#L176-L203](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L176-L203).
- CMP-TA-059 MUST: deleting a selection (single- or multi-line) removes the range, merges head and tail lines, puts the cursor at the start, clears selection [textarea/textarea.go#L1783-L1825](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1783-L1825); typed text, Enter, paste replace the selection; Backspace/Delete delete it [textarea/textarea_test.go#L2705-L2862](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea_test.go#L2705-L2862).
- CMP-TA-060 MUST: `CopySelection()` returns none without a selection, else a clipboard-write command producing a copy result or copy error [textarea/textarea.go#L1829-L1840](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L1829-L1840).
- CMP-TA-061 MUST: mouse selection is an API, not handled in `Update`: `PositionAt(x, y)` maps view-relative cells (minus `gutterWidth = promptWidth + (line numbers ? digits(MaxHeight)+2 : 0)`, plus viewport offset) to a buffer position, clamping above/below/right of content; `BeginSelection`, `ExtendSelection` (no-op unless begun), `EndSelection` (click without drag clears) [textarea/selection.go#L29-L133](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection.go#L29-L133); all `selection_test.go` cases pass [textarea/selection_test.go#L1-L283](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/selection_test.go#L1-L283).
- CMP-TA-062 SHOULD: document that `PositionAt` ignores the `Base` style frame (inferred), so apps with a bordered textarea must subtract it.

Aliasing quirk:

- CMP-TA-063 SHOULD (Deviation): upstream stores the viewport and memo cache behind pointers, so copies of a textarea `Model` share scroll state and cache [textarea/textarea.go#L279](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L279) [textarea/textarea.go#L379](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/textarea/textarea.go#L379). The Mojo port gives each textarea its own viewport and cache (value semantics). No upstream test depends on sharing (inferred).

### 4.14 table (CMP-TBL)

State [table/table.go#L16-L38](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L16-L38): `KeyMap`, `Help help.Model`; private `cols []Column{Title, Width}`, `rows []Row` (`Row = []string`), `cursor`, `focus`, `styles Styles{Header, Cell, Selected}`, `viewport`, `start`, `end`.

- CMP-TBL-001 MUST: `New(opts...)` defaults: cursor 0, viewport height 20 width 0, default keymap, `help.New()`, default styles; applies options; renders rows into the viewport [table/table.go#L133-L150](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L133-L150) [table/table_test.go#L21-L208](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L21-L208).
- CMP-TBL-002 MUST: default keys [table/table.go#L67-L102](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L67-L102): LineUp `up`,`k`; LineDown `down`,`j`; PageUp `b`,`pgup`; PageDown `f`,`pgdown`,`space`; HalfPageUp `u`,`ctrl+u`; HalfPageDown `d`,`ctrl+d`; GotoTop `home`,`g`; GotoBottom `end`,`G`; with the help texts in source.
- CMP-TBL-003 MUST: `KeyMap.ShortHelp()` = [LineUp, LineDown]; `FullHelp()` = [[LineUp, LineDown, GotoTop, GotoBottom], [PageUp, PageDown, HalfPageUp, HalfPageDown]] [table/table.go#L54-L64](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L54-L64); `HelpView()` = `Help.View(KeyMap)` [table/table.go#L258-L260](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L258-L260).
- CMP-TBL-004 MUST: default styles: Selected bold fg `212`; Header bold padding (0,1); Cell padding (0,1) [table/table.go#L113-L119](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L113-L119).
- CMP-TBL-005 MUST: options `WithColumns`, `WithRows`, `WithWidth` (viewport width), `WithFocused`, `WithStyles`, `WithKeyMap` [table/table.go#L153-L199](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L153-L199).
- CMP-TBL-006 MUST: `WithHeight(h)` and `SetHeight(h)` set viewport height to `h - Height(headersView())`, where an empty header view has height 1 (so `WithHeight(10)` with no columns gives 9) and the header height is computed from the columns set so far [table/table.go#L167-L171](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L167-L171) [table/table.go#L329-L332](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L329-L332) [table/table_test.go#L97-L114](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L97-L114).
- CMP-TBL-007 MUST: `Update` does nothing unless focused; keys move the cursor by 1, viewport height, or half height, or to top/bottom; never returns a command [table/table.go#L202-L230](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L202-L230).
- CMP-TBL-008 MUST: `Focus()/Blur()` toggle focus and re-render; movement methods work while blurred [table/table.go#L233-L248](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L233-L248) [table/table_test.go#L465-L478](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L465-L478).
- CMP-TBL-009 MUST: `View()` = `headersView() + "\n" + viewport.View()` [table/table.go#L251-L253](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L251-L253); with viewport width 0 the body renders empty (inferred from CMP-VP-030).
- CMP-TBL-010 MUST: `UpdateViewport()` renders only rows `[clamp(cursor - h, 0, cursor), clamp(cursor + h, cursor, len))` (h = viewport height) joined vertically and sets them as viewport content [table/table.go#L264-L283](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L264-L283).
- CMP-TBL-011 MUST: `SelectedRow()` returns nil/empty when the cursor is out of range [table/table.go#L287-L293](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L287-L293); `Rows`, `Columns`, `SetRows` (clamps cursor to `len-1`, may become -1 for empty rows), `SetColumns`, `SetWidth`, `Height`, `Width`, `Cursor`, `SetCursor` (clamp to `[0, len-1]` using the non-swapping clamp, so an empty table yields -1) [table/table.go#L296-L353](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L296-L353) [table/table.go#L451-L453](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L451-L453).
- CMP-TBL-012 MUST: `MoveUp(n)`/`MoveDown(n)` clamp the cursor and adjust the viewport offset using the exact case analysis in source (port verbatim) [table/table.go#L357-L390](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L357-L390); `GotoTop()` = `MoveUp(cursor)`, `GotoBottom()` = `MoveDown(len(rows))` [table/table.go#L393-L400](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L393-L400); `TestCursorNavigation` passes [table/table_test.go#L363-L490](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L363-L490).
- CMP-TBL-013 MUST: `FromValues(value, sep)` splits lines on `\n` and fields on `sep`, then `SetRows` [table/table.go#L405-L416](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L405-L416) [table/table_test.go#L210-L245](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L210-L245).
- CMP-TBL-014 MUST: headers: skip columns with `Width <= 0`; each title is truncated to the column width with `"…"` (ANSI-aware), rendered in an inline style of exact `Width`/`MaxWidth`, then wrapped in `styles.Header`; joined horizontally [table/table.go#L418-L429](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L418-L429).
- CMP-TBL-015 MUST: rows: same per-cell treatment with `styles.Cell`; the selected row's joined string is wrapped in `styles.Selected` [table/table.go#L431-L449](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L431-L449); `TestModel_RenderRow` and `TestModel_RenderRow_AnsiWidth` pass (e.g. `"Foooooooo…Baaaaaaaa…Quuuuuuuu…"`) [table/table_test.go#L247-L304](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L247-L304).
- CMP-TBL-016 SHOULD (Deviation): a row with more values than columns ignores the extra values (upstream indexes `cols[i]` and would panic) [table/table.go#L433-L436](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L433-L436).
- CMP-TBL-017 MUST: `TestModel_View` goldens (empty, single, multiple, extra padding, no padding, bordered headers/cells, height/width greater/less, modified viewport height), `TestTableAlignment` goldens, and `TestModel_View_CenteredInABox` match [table/table_test.go#L306-L361](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L306-L361) [table/table_test.go#L530-L808](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table_test.go#L530-L808); goldens in `table/testdata/`.
- CMP-TBL-018 MUST: `SetStyles` re-renders the viewport [table/table.go#L122-L125](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/table/table.go#L122-L125).

### 4.15 list (CMP-LST)

Types: `Item` interface `FilterValue() string` [list/list.go#L34-L38](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L34-L38); `ItemDelegate` interface `Render(w, m, index, item)`, `Height()`, `Spacing()`, `Update(msg, *Model) Cmd` [list/list.go#L46-L61](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L46-L61); `filteredItem{index, item, matches []int}` [list/list.go#L63-L67](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L63-L67); `FilterMatchesMsg []filteredItem` [list/list.go#L81](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L81); `FilterFunc func(string, []string) []Rank`, `Rank{Index, MatchedIndexes}` [list/list.go#L86-L94](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L86-L94); `FilterState` [list/list.go#L128-L144](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L128-L144).

State [list/list.go#L147-L204](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L147-L204): show flags (`showTitle`, `showFilter`, `showStatusBar`, `showPagination`, `showHelp`, `filteringEnabled`), item names, `Title`, `Styles`, `InfiniteScrolling`, `KeyMap`, `Filter`, `disableQuitKeybindings`, `AdditionalShortHelpKeys`, `AdditionalFullHelpKeys`, `spinner`, `showSpinner`, `width`, `height`, `Paginator`, `cursor` (index within page), `Help`, `FilterInput`, `filterState`, `StatusMessageLifetime`, `statusMessage`, `statusMessageTimer`, `items`, `filteredItems`, `delegate`.

Construction, keys, styles:

- CMP-LST-001 MUST: `New(items, delegate, width, height)`: dark styles; spinner `Line` with `Styles.Spinner`; filter input with prompt `"Filter: "`, `CharLimit 64`, focused; paginator in Dots mode with dots from `ActivePaginationDot`/`InactivePaginationDot` strings; all show flags true; filtering enabled; names `item`/`items`; title `"List"`; `DefaultFilter`; status lifetime 1s; then `updatePagination` and `updateKeybindings` [list/list.go#L207-L254](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L207-L254).
- CMP-LST-002 MUST: default keys [list/keys.go#L34-L97](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/keys.go#L34-L97): CursorUp `up`,`k`; CursorDown `down`,`j`; PrevPage `left`,`h`,`pgup`,`b`,`u`; NextPage `right`,`l`,`pgdown`,`f`,`d`; GoToStart `home`,`g`; GoToEnd `end`,`G`; Filter `/`; ClearFilter `esc`; CancelWhileFiltering `esc`; AcceptWhileFiltering `enter`,`tab`,`shift+tab`,`ctrl+k`,`up`,`ctrl+j`,`down`; ShowFullHelp `?` ("more"); CloseFullHelp `?` ("close help"); Quit `v` (help "select"); ForceQuit `ctrl+c` (no help).
- CMP-LST-003 MUST: default `Styles` [list/style.go#L44-L102](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/style.go#L44-L102): TitleBar padding (0,0,1,2); Title bg `62` fg `230` padding (0,1); Spinner fg `LightDark(#8E8E8E, #747373)`; Filter = textinput default styles with cursor color `#EE6FF8` and both prompts fg `LightDark(#04B575, #ECFD65)`; DefaultFilterCharacterMatch underline; StatusBar fg `LightDark(#A49FA5, #777777)` padding (0,0,1,2); StatusEmpty fg subdued `LightDark(#9B9B9B, #5C5C5C)`; StatusBarActiveFilter fg `LightDark(#1a1a1a, #dddddd)`; StatusBarFilterCount fg very subdued `LightDark(#DDDADA, #3C3C3C)`; NoItems fg `LightDark(#909090, #626262)`; ArabicPagination fg subdued; PaginationStyle padding-left 2; HelpStyle padding (1,0,0,2); ActivePaginationDot fg `LightDark(#847A85, #979797)` string `•`; InactivePaginationDot very subdued `•`; DividerDot very subdued `" • "`.

Keybinding enablement (`updateKeybindings`):

- CMP-LST-004 MUST: while `Filtering`, only CancelWhileFiltering is enabled, plus AcceptWhileFiltering when the filter text is non-empty; all navigation, Filter, ClearFilter, Quit, and help toggles are disabled [list/list.go#L729-L745](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L729-L745).
- CMP-LST-005 MUST: otherwise: CursorUp/Down and GoToStart/End enabled iff there are items; Next/PrevPage iff `TotalPages > 1`; Filter iff filtering enabled and items exist; ClearFilter iff `FilterApplied`; Cancel/Accept disabled; Quit iff quit keys not disabled; ShowFullHelp/CloseFullHelp enabled when help is showing all, else iff more than one binding in `FullHelp()` is enabled [list/list.go#L746-L773](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L746-L773).
- CMP-LST-006 MUST: `DisableQuitKeybindings()` disables Quit and ForceQuit permanently [list/list.go#L661-L665](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L661-L665).

Pagination and selection:

- CMP-LST-007 MUST: `updatePagination()` computes available height = `height` minus the heights of the title view (if `showTitle || (showFilter && filteringEnabled)`), status view, pagination view, help view (each if shown); `PerPage = max(1, avail / (delegate.Height + delegate.Spacing))`; `TotalPages` from visible item count (minimum 1); re-derives page/cursor from the previous global index, clamping the page to the last page [list/list.go#L776-L809](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L776-L809).
- CMP-LST-008 MUST: `Index()` = `Page*PerPage + cursor`; `Cursor()` = within-page cursor; `GlobalIndex()` maps a filtered index back to the unfiltered item index [list/list.go#L493-L512](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L493-L512).
- CMP-LST-009 MUST: `CursorUp()`: decrement; above the first item on the first page clamps to 0 or, with `InfiniteScrolling`, goes to end; above the page top moves to the previous page's last row [list/list.go#L516-L538](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L516-L538).
- CMP-LST-010 MUST: `CursorDown()`: increment; past the page bottom moves to the next page row 0, or on the last page clamps to the last row, or with `InfiniteScrolling` goes to start [list/list.go#L542-L565](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L542-L565).
- CMP-LST-011 MUST: `GoToStart`, `GoToEnd`, `PrevPage`, `NextPage` (both clamp the cursor to the new page's rows), `Select(index)` (page = index / PerPage, cursor = index % PerPage, no bounds check), `ResetSelected` [list/list.go#L395-L403](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L395-L403) [list/list.go#L568-L593](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L568-L593).
- CMP-LST-012 MUST: `SelectedItem()` returns none for an out-of-range index or no visible items [list/list.go#L467-L476](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L467-L476); `VisibleItems()` returns filtered items unless `Unfiltered` [list/list.go#L459-L464](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L459-L464).

Items:

- CMP-LST-013 MUST: `SetItems` replaces items and, when not `Unfiltered`, clears filtered items and returns the filter command; updates pagination and keys [list/list.go#L380-L392](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L380-L392).
- CMP-LST-014 MUST: `SetItem(i, item)` replaces in place (refilter cmd if filtered) [list/list.go#L411-L421](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L411-L421); `InsertItem(i, item)` inserts (append when `i >= len`, clamp negative to 0) [list/list.go#L425-L436](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L425-L436) [list/list.go#L1277-L1291](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1277-L1291); `RemoveItem(i)` is a no-op past the end, also removes the filtered entry at the same index when filtered and resets filtering when none remain [list/list.go#L441-L450](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L441-L450) [list/list.go#L1294-L1310](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1294-L1310).
- CMP-LST-015 SHOULD: document that `RemoveItem` while filtered removes from both slices by the same index, which mismatches unless the filter is identity (inferred upstream bug; keep for parity, see Q14).
- CMP-LST-016 MUST: `Items()`, `SetDelegate(d)` (updates pagination), `MatchesForItem(index)` (none when unfiltered/out of range) [list/list.go#L375-L377](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L375-L377) [list/list.go#L453-L456](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L453-L456) [list/list.go#L482-L487](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L482-L487).

Filtering:

- CMP-LST-017 MUST: `DefaultFilter(term, targets)` = `fuzzy.Find` results stably sorted by score, mapped to `Rank{Index, MatchedIndexes}`; `UnsortedFilter` = `fuzzy.FindNoSort` [list/list.go#L98-L123](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L98-L123). The fuzzy matcher (sahilm/fuzzy v0.1.3 scoring, case handling, matched rune indexes) MUST be ported faithfully; see Q15. Confirmed W0.5 against pinned fuzzy v0.1.3 `fuzzy.go`: matching is case-insensitive via Unicode simple folding (ASCII fast path); bonuses are first-char-of-string 10, camelCase (lower followed by upper) 20, following a separator (`/-_ .\\`) 20, and adjacent-match 5 doubling per consecutive run (0, 5, 15, 35, ...); penalties are -5 per unmatched leading character capped at -15 and -1 for every other unmatched character; matching stops at the first NUL rune; only strings matching the whole pattern are returned; `Find` stably sorts descending by score (`sort.Stable`), `FindNoSort` preserves input order; `MatchedIndexes` are byte offsets of the best-scoring candidate positions (chosen exhaustively, not first-match).
- CMP-LST-018 MUST: the filter command, when the filter text is empty or state is `Unfiltered`, yields all items unfiltered; else runs `Filter(value, [item.FilterValue()...])` and yields matched items with their source index and matched rune indexes [list/list.go#L1251-L1275](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1251-L1275). The command captures the item list and filter text at creation (Go closure over a model copy).
- CMP-LST-019 MUST: `Update(FilterMatchesMsg)` replaces filtered items and returns immediately (no staleness check) [list/list.go#L828-L830](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L828-L830).
- CMP-LST-020 MUST: `SetFilterText(s)` runs filtering synchronously, ends in `FilterApplied`, goes to start, moves the input cursor to the end, updates pagination and keys [list/list.go#L280-L292](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L280-L292); `SetFilterState(state)` goes to start, sets state, focuses the input with cursor at end, updates keys [list/list.go#L295-L301](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L295-L301); `TestSetFilterText` and `TestSetFilterState` pass [list/list_test.go#L83-L137](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list_test.go#L83-L137).
- CMP-LST-021 MUST: `resetFiltering()` (no-op if `Unfiltered`) sets `Unfiltered`, resets the input, clears filtered items, updates pagination and keys [list/list.go#L706-L716](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L706-L716); `ResetFilter()` calls it [list/list.go#L406-L408](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L406-L408); `SetFilteringEnabled(false)` resets filtering [list/list.go#L258-L264](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L258-L264).
- CMP-LST-022 MUST: `FilterState()`, `FilterValue()`, `SettingFilter()` (`== Filtering`), `IsFiltered()` (`== FilterApplied`), `FilteringEnabled()` [list/list.go#L596-L622](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L596-L622) [list/list.go#L267-L269](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L267-L269); `FilterState.String()` = `unfiltered`, `filtering`, `filter applied` [list/list.go#L138-L144](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L138-L144).

Update:

- CMP-LST-023 MUST: `Update` first handles ForceQuit (return quit immediately), `FilterMatchesMsg`, spinner ticks (forwarded; the spinner's next-tick command is kept only while the spinner is shown), and status timeouts (hide message); then dispatches to filtering or browsing handling [list/list.go#L819-L850](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L819-L850).
- CMP-LST-024 MUST: browsing keys: ClearFilter resets filtering; Quit returns quit; CursorUp/Down; PrevPage/NextPage call the paginator directly; GoToStart/End; Filter hides the status message, seeds filtered items with all items when the filter text is empty, goes to start, enters `Filtering`, focuses the input (cursor at end), updates keys, and returns the input blink command; ShowFullHelp/CloseFullHelp toggle `Help.ShowAll` and update pagination [list/list.go#L853-L902](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L853-L902).
- CMP-LST-025 MUST: in browsing mode every message (not only keys) is passed to `delegate.Update`, then the cursor is clamped to the page's rows [list/list.go#L904-L907](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L904-L907).
- CMP-LST-026 MUST: filtering mode: CancelWhileFiltering resets filtering and re-enables Filter/disables ClearFilter; AcceptWhileFiltering hides the status message, does nothing with no items, resets filtering when nothing matches, else blurs the input, enters `FilterApplied`, updates keys, and resets filtering if the text is empty [list/list.go#L911-L945](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L911-L945).
- CMP-LST-027 MUST: in filtering mode the message is always forwarded to `FilterInput` afterwards; if the text changed, a filter command is added and Accept enablement updated; pagination updated [list/list.go#L948-L962](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L948-L962).

Status, spinner, size:

- CMP-LST-028 MUST: `NewStatusMessage(s)` sets the message and returns a command that emits a status-timeout after `StatusMessageLifetime`; a newer message supersedes older timers [list/list.go#L669-L682](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L669-L682). Mojo: implement with a tick carrying a status tag so stale timeouts do not hide newer messages (Deviation: upstream stops the old `time.Timer`, whose goroutine then blocks forever; the visible effect is the same).
- CMP-LST-029 MUST: `SetSpinner`, `ToggleSpinner`, `StartSpinner` (returns the spinner tick), `StopSpinner` [list/list.go#L635-L657](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L635-L657).
- CMP-LST-030 MUST: `SetSize(w, h)` stores size, sets help width, sets filter input width to `w - width(Title.Render(prompt)) - width(spinnerView)`, updates pagination and keys; `SetWidth`/`SetHeight` delegate to it [list/list.go#L685-L704](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L685-L704).
- CMP-LST-031 MUST: show-flag setters (`SetShowTitle`, `SetShowFilter`, `SetShowStatusBar`, `SetShowPagination`, `SetShowHelp`) update pagination; getters exist; `SetStatusBarItemName`/`StatusBarItemName` [list/list.go#L272-L372](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L272-L372).

Help:

- CMP-LST-032 MUST: `ShortHelp()` = CursorUp, CursorDown, delegate short help (unless filtering), Filter, ClearFilter, AcceptWhileFiltering, CancelWhileFiltering, additional short keys (unless filtering), Quit, ShowFullHelp [list/list.go#L967-L998](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L967-L998).
- CMP-LST-033 MUST: `FullHelp()` = [[CursorUp, CursorDown, NextPage, PrevPage, GoToStart, GoToEnd], delegate full help groups (unless filtering)..., [Filter, ClearFilter, Accept, Cancel, additional full keys (unless filtering)], [Quit, CloseFullHelp]] [list/list.go#L1002-L1039](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1002-L1039).

View:

- CMP-LST-034 MUST: `View()` stacks title (when `showTitle || (showFilter && filteringEnabled)`), status bar, item area rendered with `Height(availHeight)`, pagination, help, joined vertically left-aligned; `availHeight` subtracts each shown section's height [list/list.go#L1042-L1084](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1042-L1084).
- CMP-LST-035 MUST: title view: while filtering with `showFilter`, the filter input view; else (if `showTitle`) optional left spinner (when the title bar's left padding fits spinner + 1 space, the padding is reduced accordingly), `Title` styled, and when not filtering `"  " + statusMessage`, truncated with `…` to `width - spinnerWidth`; a right-aligned spinner otherwise when space allows; wrapped in TitleBar style only if non-empty [list/list.go#L1086-L1132](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1086-L1132).
- CMP-LST-036 MUST: status view text: while filtering, `"Nothing matched"` (StatusEmpty) or `"N items"`; with no items `"No <plural>"` (StatusEmpty); else optional `“<filter trimmed, truncated to 10 cells with …>” ` prefix when `FilterApplied`, then `"N <singular|plural>"` (singular iff exactly 1 visible); then, if some items are filtered out, DividerDot + `"N filtered"` (StatusBarFilterCount); wrapped in StatusBar [list/list.go#L1134-L1179](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1134-L1179) [list/list_test.go#L28-L81](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list_test.go#L28-L81).
- CMP-LST-037 MUST: pagination view is "" with fewer than 2 pages; uses the paginator view, falling back to Arabic (ArabicPagination style) when the dots exceed the width; adds top margin 1 when the delegate spacing is 0 and the style has no top margin [list/list.go#L1181-L1201](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1181-L1201).
- CMP-LST-038 MUST: item area: with no visible items, "" while filtering, else NoItems style `"No <plural>."`; else render the page slice through the delegate with `Spacing + 1` newlines between items, then pad with `(PerPage - itemsOnPage) * (Height + Spacing)` newlines [list/list.go#L1203-L1241](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1203-L1241).
- CMP-LST-039 MUST: help view = `HelpStyle.Render(Help.View(list))` [list/list.go#L1243-L1245](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L1243-L1245).

Default delegate:

- CMP-LST-040 MUST: `NewDefaultDelegate()` = ShowDescription true, dark item styles, height 2, spacing 1; `Height()` is 1 when descriptions are hidden; `SetHeight`, `SetSpacing`, `Spacing` [list/defaultitem.go#L97-L133](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/defaultitem.go#L97-L133).
- CMP-LST-041 MUST: default item styles [list/defaultitem.go#L35-L64](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/defaultitem.go#L35-L64): NormalTitle fg `LightDark(#1a1a1a, #dddddd)` padding-left 2; NormalDesc same with fg `LightDark(#A49FA5, #777777)`; SelectedTitle left normal border fg `LightDark(#F793FF, #AD58B4)`, fg `#EE6FF8`, padding-left 1; SelectedDesc same with fg `LightDark(#F793FF, #AD58B4)`; DimmedTitle fg `LightDark(#A49FA5, #777777)` padding-left 2; DimmedDesc fg `LightDark(#C2B8C2, #4D4D4D)`; FilterMatch underline.
- CMP-LST-042 MUST: `Render` renders nothing for items without Title/Description or when the list width <= 0; truncates the title to `width - NormalTitle padding` with `…`, keeps at most `height - 1` description lines each truncated [list/defaultitem.go#L144-L175](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/defaultitem.go#L144-L175).
- CMP-LST-043 MUST: render state: empty filter while filtering -> dimmed; selected and not filtering -> selected styles with matched runes styled by `SelectedTitle.Inline + FilterMatch` via `StyleRunes`; otherwise normal styles with the same matched-rune treatment; output `title + "\n" + desc` or just title [list/defaultitem.go#L178-L217](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/defaultitem.go#L178-L217).
- CMP-LST-044 MUST: delegate `Update` calls `UpdateFunc` if set; `ShortHelp/FullHelp` call the help funcs if set [list/defaultitem.go#L136-L141](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/defaultitem.go#L136-L141) [list/defaultitem.go#L220-L233](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/defaultitem.go#L220-L233).
- CMP-LST-045 MUST (design): the Mojo `ItemDelegate[I]` trait is `render(self, list: ListView[I], index, item) -> String`, `height`, `spacing`, `update(mut self, msg, list: ListView[I]) -> DelegateResult[A]`, `short_help`, `full_help`; `ListView` is a read-only snapshot (index, filter state, filter value, matches, width, styles) and `DelegateResult` carries a command plus optional mutations (`status_message`, `remove_index`, `insert(index, item)`, `set_item(index, item)`, `select(index)`) that the list applies after the call, preserving upstream's ability for delegates to mutate the list [list/list.go#L46-L61](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/list/list.go#L46-L61).

### 4.16 filepicker (CMP-FP)

State [filepicker/filepicker.go#L127-L162](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L127-L162): `Path` (last selected), `CurrentDirectory`, `AllowedTypes`, `KeyMap`, `ShowPermissions`, `ShowSize`, `ShowHidden`, `DirAllowed`, `FileAllowed`, `FileSelected` (unused), `AutoHeight`, `Cursor` string, `Styles`; private `id`, `files`, `selected`, `selectedStack`, `minIdx`, `maxIdx`, `minStack`, `maxStack`, `height`. Messages `readDirMsg{id, entries}`, `errorMsg{err}` [filepicker/filepicker.go#L51-L58](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L51-L58).

- CMP-FP-001 MUST: `New()` defaults: fresh id, `CurrentDirectory="."`, `Cursor=">"`, no allowed types, `ShowPermissions=true`, `ShowSize=true`, `ShowHidden=false`, `DirAllowed=false`, `FileAllowed=true`, `AutoHeight=true`, height 0 [filepicker/filepicker.go#L27-L49](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L27-L49).
- CMP-FP-002 MUST: constants `marginBottom=5`, `fileSizeWidth=7`, `paddingLeft=2` [filepicker/filepicker.go#L60-L64](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L60-L64).
- CMP-FP-003 MUST: default keys: GoToTop `g`; GoToLast `G`; Down `j`,`down`,`ctrl+n`; Up `k`,`up`,`ctrl+p`; PageUp `K`,`pgup`; PageDown `J`,`pgdown`; Back `h`,`backspace`,`left`,`esc`; Open `l`,`right`,`enter`; Select `enter` [filepicker/filepicker.go#L80-L92](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L80-L92).
- CMP-FP-004 MUST: default styles: DisabledCursor fg `247`; Cursor fg `212`; Symlink fg `36`; Directory fg `99`; File none; DisabledFile fg `243`; DisabledSelected fg `247`; Permission fg `244`; Selected fg `212` bold; FileSize fg `240` width 7 right-aligned; EmptyDirectory fg `240` padding-left 2 with string `"Bummer. No Files Found."` [filepicker/filepicker.go#L110-L124](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L110-L124).
- CMP-FP-005 MUST: `Init()` returns a read-directory effect for `CurrentDirectory` [filepicker/filepicker.go#L251-L253](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L251-L253); reading sorts directories first, then by name (byte order), and drops hidden entries unless `ShowHidden`; errors become `errorMsg` [filepicker/filepicker.go#L197-L225](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L197-L225).
- CMP-FP-006 MUST: hidden test is "name starts with `.`" on Unix [filepicker/hidden_unix.go#L9-L11](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/hidden_unix.go#L9-L11); on Windows the hidden file attribute [filepicker/hidden_windows.go#L11-L21](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/hidden_windows.go#L11-L21) (Windows MAY be deferred).
- CMP-FP-007 MUST: `Update(readDirMsg)` with a matching id stores entries and sets `maxIdx = max(maxIdx, bottomIdx(minIdx))` [filepicker/filepicker.go#L258-L263](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L258-L263); `bottomIdx(top)` is `top` when height < 1 else `top + height - 1` [filepicker/filepicker.go#L238-L243](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L238-L243).
- CMP-FP-008 MUST: `Update(WindowSizeMsg)` sets height to `msg.Height - 5` when `AutoHeight`, then `maxIdx = bottomIdx(minIdx)` [filepicker/filepicker.go#L264-L268](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L264-L268); `SetHeight(h)` re-derives `maxIdx` when it exceeds `h - 1` [filepicker/filepicker.go#L228-L233](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L228-L233).
- CMP-FP-009 MUST: navigation keys implement the window arithmetic in source exactly (GoToTop, GoToLast, Down, Up, PageDown, PageUp) [filepicker/filepicker.go#L271-L320](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L271-L320).
- CMP-FP-010 MUST: Back sets `CurrentDirectory = Dir(CurrentDirectory)` (Go `filepath.Dir`: `"."` stays `"."`, `"/"` stays `"/"`), restores the pushed (selected, min, max) if any else resets to top, and re-reads the directory [filepicker/filepicker.go#L321-L330](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L321-L330).
- CMP-FP-011 MUST: Open on an entry (no-op on an empty listing or stat error): resolves symlinks to decide directory-ness; when the selection is allowed (`!isDir && FileAllowed || isDir && DirAllowed`) and the key also matches Select, sets `Path = Join(CurrentDirectory, name)`; if the entry is a directory, pushes the view state, descends, resets to top, and re-reads [filepicker/filepicker.go#L331-L372](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L331-L372).
- CMP-FP-012 MUST: `View()` with no files renders the EmptyDirectory style with `Height`/`MaxHeight` = model height [filepicker/filepicker.go#L379-L381](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L379-L381).
- CMP-FP-013 MUST: rows within `[minIdx, maxIdx]`: the selected row is `Cursor` (Cursor or DisabledCursor style) + Selected/DisabledSelected of `" " + mode + sprintf("%7s", size) + " " + name [+ " → " + resolved target]`; other rows are `Cursor.Render(" ")` + `" " + Permission(mode)` + `FileSize(size)` + `" " + styled name [+ " → " + target]`, styled Directory, Symlink, DisabledFile, or File in that precedence; each row ends with `\n`; then newlines pad until the line count exceeds the height [filepicker/filepicker.go#L384-L453](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L384-L453).
- CMP-FP-014 MUST: `mode` is Go `os.FileMode.String()` (e.g. `drwxr-xr-x`, `-rw-r--r--`, `Lrwxrwxrwx`) and `size` is `go-humanize.Bytes` (SI, base 1000, e.g. `4.1kB`, `12B`) with its single space removed [filepicker/filepicker.go#L394-L395](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L394-L395).
- CMP-FP-015 MUST: a file is disabled when `AllowedTypes` is non-empty, no suffix matches its name, and it is not a directory [filepicker/filepicker.go#L402](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L402) [filepicker/filepicker.go#L520-L531](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L520-L531).
- CMP-FP-016 MUST: `DidSelectFile(msg)` is true (returning `Path`) only for a Select key press on a non-empty listing whose highlighted entry is selectable by kind, when `Path` is non-empty and `Path` passes the type filter; `DidSelectDisabledFile` is the same with the type filter failing [filepicker/filepicker.go#L457-L518](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L457-L518) [filepicker/filepicker_test.go#L59-L86](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker_test.go#L59-L86).
- CMP-FP-017 MUST: navigation into a directory without ever receiving a `WindowSizeMsg` still renders entries (`maxIdx >= minIdx`) [filepicker/filepicker_test.go#L37-L57](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker_test.go#L37-L57).
- CMP-FP-018 MUST: `HighlightedPath()` returns `Join(CurrentDirectory, highlighted name)` or "" when out of range [filepicker/filepicker.go#L534-L539](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L534-L539); `Height()` getter [filepicker/filepicker.go#L246-L248](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/filepicker/filepicker.go#L246-L248).
- CMP-FP-019 SHOULD: document that `Path` is sticky: after one selection, `DidSelectFile` reports the old `Path` on later Select presses over entries for which `Open` did not reassign it (inferred).
- CMP-FP-020 SHOULD: `errorMsg` is currently dropped by `Update` (inferred: no case handles it); the Mojo port MAY surface it via an `err` field (Deviation, additive).

### 4.17 tree (CMP-TREE)

The tree component wraps the Lip Gloss `tree` renderer [tree/node.go#L10-L30](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L10-L30) (Lip Gloss spec owns enumerators/indenters). `Node` fields: `tree *ltree.Tree`, `yOffset` (pre-order index among visible nodes), `lineOffset` (first rendered line), `isRoot` (created via `NewNode`/`Root`), `initialClosed`, `open`, `value any`, `opts{openCharacter, closedCharacter, treeYOffset, styles}`.

Nodes:

- CMP-TREE-001 MUST: `Root(v)` creates an open root-kind node with value `v` and dark styles; `NewNode()` the same with an empty lipgloss tree [tree/node.go#L385-L400](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L385-L400).
- CMP-TREE-002 MUST: `Child(children...)` appends `*Node` children as-is and wraps any other value in a closed leaf node (not root-kind) with dark styles; if the parent was created closed, it re-closes so new children stay hidden [tree/node.go#L356-L382](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L356-L382).
- CMP-TREE-003 MUST: `Close()` hides all children by setting the lipgloss offset to `(len(children), 0)` and marks `initialClosed`; `Open()` restores offset `(0,0)` [tree/node.go#L74-L94](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L74-L94). Hidden children are invisible to `Children()` and therefore to traversal, size, and rendering (lipgloss `Children()` honors the offset, lipgloss/tree/tree.go L372-L378).
- CMP-TREE-004 MUST: `Indicator()` is `openCharacter` or `closedCharacter` plus a trailing space (empty when the character is empty), styled `OpenIndicatorStyle` [tree/node.go#L33-L45](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L33-L45); `Value()` renders the node label in its computed style and, for root-kind nodes, prefixes the indicator [tree/node.go#L144-L154](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L144-L154).
- CMP-TREE-005 MUST: node style precedence: selected (`yOffset == treeYOffset`) > root (`yOffset == 0`) > parent (root-kind) > node [tree/node.go#L108-L121](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L108-L121); enumerator style: selected-enumerator if selected else enumerator [tree/node.go#L123-L132](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L123-L132); indenter style [tree/node.go#L134-L141](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L134-L141).
- CMP-TREE-006 MUST: `Size()` = count of visible nodes in the subtree including itself; `Height()` = rendered line count; `AllNodes()` pre-order; `ChildNodes()`; `Children()`; `GivenValue/SetValue`; `Hidden/SetHidden`; `IsOpen`; `IsSelected`; `YOffset`; `LineOffset` [tree/node.go#L48-L216](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L48-L216).
- CMP-TREE-007 MUST: pass-through styling builders `ItemStyle`, `ItemStyleFunc`, `Enumerator`, `Indenter`, `EnumeratorStyle(Func)`, `IndenterStyle(Func)`, `RootStyle`, where `StyleFunc` receives the children as `Nodes` and an index [tree/node.go#L218-L343](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/node.go#L218-L343) [tree/styles.go#L6](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/styles.go#L6).

Model:

- CMP-TREE-008 MUST: `New(root, width, height)` defaults: default keymap, open `▼`, closed `▶`, cursor `→`, `help.New()`, scroll-off 5, help shown, internal viewport with an empty keymap; a nil root becomes `NewNode()`; applies dark styles and size; computes offsets, styles, and initial viewport content [tree/tree.go#L137-L165](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L137-L165).
- CMP-TREE-009 MUST: default keys [tree/tree.go#L43-L101](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L43-L101): Down `down`,`j`,`ctrl+n`; Up `up`,`k`,`ctrl+p`; PageDown `pgdown`,`" "`,`f`; PageUp `pgup`,`b`; HalfPageDown `d`,`ctrl+d`; HalfPageUp `u`,`ctrl+u`; GoToTop `g`,`home`; GoToBottom `G`,`shift+g`,`end`; Toggle `enter` (help `⏎`); Open `l`,`right`; Close `h`,`left`; ShowFullHelp/CloseFullHelp `?`. Note PageDown's literal `" "` key never matches a space press (space's string form is `space`, CMP-CORE-007) (inferred upstream bug; keep, see Q16).
- CMP-TREE-010 MUST: default styles [tree/styles.go#L49-L98](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/styles.go#L49-L98): TreeStyle none; HelpStyle padding-top 1; NodeStyle fg `LightDark(#9B9B9B, #B0B0B0)`; SelectedNodeStyle = NodeStyle with fg `LightDark(249, 212)` bold; RootNodeStyle fg `#EE6FF8`; ParentNodeStyle fg `LightDark(90, 99)`; CursorStyle padding-right 1 fg `LightDark(249, 212)` bold; EnumeratorStyle and IndenterStyle fg very subdued; SelectedEnumeratorStyle = EnumeratorStyle; OpenIndicatorStyle fg subdued.
- CMP-TREE-011 MUST: `SetStyles(s)` resolves each `*StyleFunc` override or falls back to a function returning the static style, installs per-child style funcs on the root, re-sizes and re-renders [tree/tree.go#L400-L474](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L400-L474); the root label is rendered from `fmt.Stringer`, else a string with ANSI stripped, else `%v`, styled with the root style (inheriting the selected style when the root is selected) and prefixed with the indicator [tree/tree.go#L676-L723](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L676-L723).
- CMP-TREE-012 MUST: offsets: children get `yOffset = parent.yOffset + nodesAbove + i + 1` and `lineOffset = parent.lineOffset + extraLinesAbove + i + 1`, accounting for the size and height of earlier siblings [tree/tree.go#L601-L622](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L601-L622).
- CMP-TREE-013 MUST: movement (`Down`, `Up`, `PageDown/Up` by viewport height, `HalfPageDown/Up`, `GoToTop`, `GoToBottom`, `SetYOffset`) clamps the selected index to `[0, root.Size()-1]` and re-renders [tree/tree.go#L278-L315](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L278-L315) [tree/tree.go#L356-L362](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L356-L362) [tree/tree.go#L641-L644](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L641-L644).
- CMP-TREE-014 MUST: after any non-trivial move, keep the selected node's line within `scrollOff` lines (capped at half the visible height) of the viewport edges by adjusting the viewport offset [tree/tree.go#L374-L396](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L374-L396).
- CMP-TREE-015 MUST: `ToggleCurrentNode`, `OpenCurrentNode`, `CloseCurrentNode` act on the selected node (any node kind) by setting open state and the lipgloss offset, then recompute offsets and re-render [tree/tree.go#L318-L354](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L318-L354).
- CMP-TREE-016 MUST: `Update` handles only key presses in order Down, Up, PageDown, PageUp, HalfPageDown, HalfPageUp, GoToTop, GoToBottom, Toggle, Open, Close, Show/CloseFullHelp (toggle `Help.ShowAll`); returns no command [tree/tree.go#L168-L206](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L168-L206).
- CMP-TREE-017 MUST: content = `JoinHorizontal(Top, cursorColumn, TreeStyle.Width(w).MaxWidth(w).Render(root.String()))`, where the cursor column has one row per rendered line, blank except the cursor character at the selected node's `lineOffset`, styled `CursorStyle`; empty when the cursor character is "" [tree/tree.go#L364-L371](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L364-L371) [tree/tree.go#L572-L581](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L572-L581); multi-line nodes keep the cursor on the node's first line [tree/tree_test.go#L41-L81](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree_test.go#L41-L81).
- CMP-TREE-018 MUST: `View()` = viewport view, plus `HelpStyle.Render(Help.View(model))` when help is shown, joined vertically [tree/tree.go#L209-L219](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L209-L219) [tree/tree.go#L583-L585](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L583-L585).
- CMP-TREE-019 MUST: `SetSize(w, h)` sets lipgloss tree width to `w - width(cursorView) - TreeStyle.HorizontalFrameSize`, viewport width `w`, viewport height `h - helpHeight` (when shown), help width `w` [tree/tree.go#L503-L518](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L503-L518); `SetWidth`, `SetHeight`, `SetShowHelp`, `Width`, `Height` [tree/tree.go#L477-L500](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L477-L500).
- CMP-TREE-020 MUST: `ShortHelp()` = Down, Up, Toggle, additional short keys, ShowFullHelp; `FullHelp()` = [[Down, Up, Open, Close, Toggle], [PageDown, PageUp, HalfPageDown, HalfPageUp], [GoToTop, GoToBottom], additional full keys group (if any), [CloseFullHelp]] [tree/tree.go#L522-L570](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L522-L570).
- CMP-TREE-021 MUST: setters `SetScrollOff`, `SetOpenCharacter`, `SetClosedCharacter`, `SetCursorCharacter`, `SetNodes` (re-applies the model's enumerator/indenter), `SetAdditionalShortHelpKeys`, `SetAdditionalFullHelpKeys`, `Enumerator`, `Indenter`; getters `Root`, `AllNodes`, `Node(y)`, `NodeAtCurrentOffset`, `YOffset`, `ViewportYOffset`, `SetViewportYOffset` [tree/tree.go#L222-L275](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L222-L275) [tree/tree.go#L589-L672](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree.go#L589-L672). Character setters take effect on the next re-render (inferred).
- CMP-TREE-022 MUST: `TestTree` and `TestTreeAdditionalHelp` stripped goldens match (70x13) [tree/tree_test.go#L11-L40](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree_test.go#L11-L40) [tree/tree_test.go#L83-L117](https://github.com/charmbracelet/bubbles/blob/1deada954e6eead9c054837f1cd3d669e912cd4d/tree/tree_test.go#L83-L117); goldens in `tree/testdata/`.
- CMP-TREE-023 MUST (design): Mojo nodes live in an arena owned by the tree (`List[TreeNodeData[T]]`, children as index lists) with `NodeRef` handles instead of `*Node`; builder calls (`root(v).child(...)`) produce an arena-backed value that `TreeModel.__init__` takes ownership of.

## 5. Test plan

### 5.1 Golden files

Upstream goldens are checked in and can be copied verbatim (they are MIT-licensed test data):

| Upstream golden directory | Producing test | Port as |
|---|---|---|
| `help/testdata/TestFullHelp/` (3 files) | `TestFullHelp` | `test_help.mojo::test_full_help_{20,30,40}` (ANSI-stripped) |
| `progress/testdata/TestBlend/` (6 files) | `TestBlend` | `test_progress.mojo::test_blend_*` (raw SGR, byte-exact) |
| `viewport/testdata/TestSizing/` (15 files) | `TestSizing` | `test_viewport.mojo::test_sizing_*` (raw, includes border) |
| `table/testdata/TestModel_View/` (12), `TestTableAlignment/` (2), `TestModel_View_CenteredInABox.golden` | `TestModel_View`, `TestTableAlignment`, `TestModel_View_CenteredInABox` | `test_table.mojo` |
| `tree/testdata/TestTree/`, `TestTreeAdditionalHelp/` | `TestTree`, `TestTreeAdditionalHelp` | `test_tree.mojo` (ANSI-stripped) |

New goldens (we cannot run Go here; record as a process for a machine with Go 1.26):

1. Check out `charmbracelet/bubbles@1deada9` and run `go test ./...` once to confirm the tree is green.
2. Add a throwaway `_golden_export_test.go` per package that builds the scenario, calls
   `View()`, and writes the bytes with `golden.RequireEqual` (`-update` flag) under
   `testdata/mojo/<Test>/<case>.golden`. Force the color profile to TrueColor and set
   `lipgloss` dark background where a test depends on `LightDark` (Lip Gloss v2 renders full
   colors; profile downsampling happens in the writer, so `View()` output is profile-free).
3. Copy the generated files into the Mojo repo under `tests/golden/bubbles/` with a
   `SOURCE.md` recording the upstream SHA and Go version.
4. Never hand-edit goldens; regenerate.

Scenarios to export (all currently unpinned by upstream goldens):

- textinput: plain, placeholder (width 0, 10, 20; ASCII and CJK), password echo with a wide rune, overflow window while moving left/right through a 3x-width value, suggestion completion focused/blurred, `CharLimit`.
- textarea: every `TestView` case as raw (unstripped) output, dynamic height states, selection rendering with styles, bordered Base style.
- list: default delegate with 0, 1, 25 items at 40x20; filtering states (empty filter, matches, nothing matched, applied with filter-count); spinner left/right; status message; help short/full; infinite scrolling.
- paginator: dots and arabic.
- spinner: one frame per built-in spinner with a styled `Style`.
- timer/stopwatch: `View()` for representative durations (exercises Go `Duration.String()`: `0s`, `1ns`, `1.5µs`, `999ms`, `1s`, `1m0s`, `1h2m3s`, `-500ms`).
- filepicker: a fixed temp directory (dirs, files, hidden file, symlink to dir, symlink to file, disallowed extension) with sizes chosen to exercise humanize (`0B`, `999B`, `1.0kB`, `12kB`, `1.2MB`); fix permissions and use a deterministic sort.
- progress: solid default at 0, 0.333, 1.0; `WithColorFunc` + half block; width smaller than the percent text.
- viewport: highlights with `HighlightStyle`/`SelectedHighlightStyle`, `StyleLineFunc`, horizontal scroll with wide chars, `FillHeight`.

### 5.2 Unit tests to port (upstream case list)

| Package | Upstream tests |
|---|---|
| key | `TestBinding_Enabled` |
| runeutil | `TestSanitize` (14 rows) |
| memoization | `TestCache` (7 scenarios); `FuzzCache` as a property test (random set/get sequences vs. a reference LRU) |
| cursor | `TestBlinkCmdDataRace` (as deterministic stale-tag test, CMP-CUR-011) |
| spinner | `TestSpinnerNew` (default, WithSpinner, 9 named spinners) |
| paginator | `TestNew`, `TestSetTotalPages`, `TestPrevPage`, `TestNextPage`, `TestOnLastPage`, `TestOnFirstPage`, `TestItemsOnPage` |
| help | `TestFullHelp` |
| progress | `TestBlend` |
| viewport | `TestNew`, `TestSetInitialValues`, `TestSetHorizontalStep`, `TestMoveLeft`, `TestMoveRight`, `TestResetIndent`, `TestVisibleLines` (6 subcases), `TestRightOverscroll`, `TestMatchesToHighlights` (8), `TestSizing` (8) |
| textinput | `Test_CurrentSuggestion`, `Test_SlicingOutsideCap`; `TestChinesePlaceholder` and `TestPlaceholderTruncate` ported as skipped/xfail with the upstream expectation |
| textarea | `TestVerticalScrolling`, `TestWordWrapOverflowing`, `TestValueSoftWrap`, `TestSetValue`, `TestInsertString`, `TestCanHandleEmoji`, `TestVerticalNavigationKeepsCursorHorizontalPosition`, `TestVerticalNavigationShouldRememberPositionWhileTraversing`, `TestView` (60+ cases), `TestWordLeftStopsAtStart`, `TestWord`, 14 `TestDynamicHeight_*`, 6 `TestMaxContentHeight_*`, 16 selection tests in `textarea_test.go`, 14 in `selection_test.go` |
| table | `TestNew` (7), `TestModel_FromValues`, `TestModel_FromValues_WithTabSeparator`, `TestModel_RenderRow` (3), `TestModel_RenderRow_AnsiWidth`, `TestTableAlignment` (2), `TestCursorNavigation` (9), `TestModel_SetRows`, `TestModel_SetColumns`, `TestModel_View` (12), `TestModel_View_CenteredInABox` |
| list | `TestStatusBarItemName`, `TestStatusBarWithoutItems`, `TestCustomStatusBarItemName`, `TestSetFilterText`, `TestSetFilterState` |
| filepicker | `TestNavigateWithoutWindowSize`, `TestDidSelectFileRequiresPath` (use a temp dir) |
| tree | `TestTree`, `TestTreeMultiLineNodes`, `TestTreeAdditionalHelp` |

Upstream tests reach into private fields (`m.lines`, `textarea.row`, `vt.highlights`). Mojo
tests live in the same package and may do the same, or the implementation exposes
`_test_*` accessors; either is acceptable.

### 5.3 New unit tests (gaps upstream does not cover)

- Every `DefaultKeyMap()` table: assert the exact key strings per binding (one table-driven test per component), since key defaults are user-visible API.
- Message routing: two spinners/timers/stopwatches/progress bars in one parent; ticks for one are ignored by the other; zero-id ticks (spinner, timer) are accepted by all.
- Stale tags: re-calling `SetPercent`, `Blink`, list `NewStatusMessage` invalidates earlier scheduled messages.
- Zero sizes: `view()` on every component at width 0 and height 0 does not crash (CMP-CORE-011); textarea `SetWidth(0)` clamps to its minimum width.
- Unicode: textinput/textarea editing across combining marks, ZWJ emoji, and CJK; password echo widths; table truncation with wide chars.
- `Duration.String()` port: table test against Go's documented examples.
- humanize/FileMode ports: table tests.
- fuzzy port: table tests from sahilm/fuzzy's own test suite (fuzzy v0.1.3 is pinned W0.5 under `upstream/fuzzy`; import its `fuzzy_test.go` cases; Q15 resolved).

### 5.4 Headless / pty tests

Components do not touch the terminal; all their tests are headless. Two integration checks
run through the Bubble Tea headless backend (defined in the Bubble Tea spec):

- A demo app embedding spinner + textinput + list runs for N simulated ticks with scripted key events; the final frame matches a golden. Exercises the command interpreter for `tick`, `batch`, `sequence`, and effects.
- Clipboard and directory effects run with fake effect handlers (inject results) so tests stay hermetic.

A pty test is only needed for the real-cursor path (`Cursor()` with the virtual cursor disabled), to verify the runtime positions the terminal cursor at the reported coordinates.

## 6. Non-goals, deferred work, open questions

### 6.1 Non-goals / deferred

- Windows hidden-file detection (CMP-FP-006 Windows branch): deferred until there is a Windows target.
- Thread safety of components and the memo cache: components run on the UI thread only.
- A Python-facing API.
- Upstream examples (they live in a separate repo); porting a handful as demos is useful but not specified here.
- Fixing upstream quirks flagged as SHOULD-document (CMP-TMR-006, CMP-LST-015, CMP-FP-019, CMP-TREE-009): v0 matches upstream; fixes are a later, explicitly versioned change.

### 6.2 Open questions

- Q1. Closed `BubblesMsg` union vs. an open/registered message mechanism. Closed is simplest and type-safe but every new component edits one shared type, and third-party components cannot add messages without going through the app's `A`. Prototype both in the message-type spike (PLAN.md design question 1).
- Q2. Does the Bubble Tea spec's `Cmd` support data-only commands (`tick(duration, msg)`, `effect(request)`) as proposed in 3.2, or only closures? Components need captured-at-creation values; data commands give that directly.
- Q3. Clipboard backend: upstream uses `atotto/clipboard` (shells out to `pbcopy`, `xclip`, `xsel`, `wl-copy`, or Win32). Options: same external commands, OSC 52 write via the terminal (read is rarely supported), or app-provided handler. Recommendation: effect handler interface with an external-command default and an OSC 52 option for copy.
- Q4. List delegate mutation model: `DelegateResult` (proposed) vs. passing `mut ListModel` into a generic delegate (recursive generic types may not compile in Mojo today). Needs a compile spike.
- Q5. Tree node values: upstream accepts `any` and formats via `Stringer`/`string`/`%v`. A Mojo `TreeModel[T: Stringable]` forces one value type per tree; mixed-type trees would need a user `Variant`. Acceptable?
- Q6. `AdditionalShortHelpKeys` as values instead of thunks loses lazily computed help. Is that acceptable, or should a non-capturing `fn() -> List[Binding]` be kept?
- Q7. Key binding nil vs. empty (CMP-KEY-004): keep Go's distinction or treat empty as unbound?
- Q8. Stopwatch default interval: code says 0, docs say 1s (CMP-SW-002). Spec chooses 1s; confirm, or file upstream.
- Q9. Harmonica spring: ~~the source is not in the pinned clones~~ resolved W0.5: harmonica v0.2.0 is pinned under `upstream/harmonica`; the exact coefficient formulas are read and confirmed in CMP-PRG-009 (Ryan Juckett's damped harmonic oscillator; port from the pinned source).
- Q10. How much of Go `fmt` to support in `ArabicFormat` and `PercentFormat`: minimal (`%d`, `%f` with width/precision, `%%`) or a general printf? Spec requires the minimal set.
- Q11. Viewport highlight offsets with ANSI content (CMP-VP-037): keep the upstream limitation or compute offsets on stripped content?
- Q12. textinput placeholder: match upstream's known-wrong CJK/truncation output (skipped tests) or implement the intended output from those tests? Spec says match upstream for v0.
- Q13. textinput real cursor x uses rune position not cell width (CMP-TI-039); fix in Mojo or keep parity?
- Q14. list `RemoveItem` while filtered (CMP-LST-015): parity or fix?
- Q15. sahilm/fuzzy scoring must be ported exactly for filter order parity. Resolved W0.5: fuzzy v0.1.3 is pinned under `upstream/fuzzy` and its scoring is confirmed in CMP-LST-017; port it exactly (the alternative matcher option is dropped).
- Q16. tree PageDown `" "` key never matches (CMP-TREE-009): keep or change to `"space"`?
- Q17. Go `time.Duration` vs Mojo time type: components need nanosecond durations with Go's `String()`; which spec owns the `Duration` type (Bubble Tea or a shared util)?
