# 04 - Forms (Huh)

> **Owner decisions (README.md D1-D16) override this file where they conflict.** In particular:
> threads mirror Go's goroutines (D4), upstream bugs are fixed with no `.upstream.golden` files
> kept (D6), and everything here is in v0 except Windows (D9, D10).

Upstream: `charm.land/huh/v2` at commit `ffb6a97195b4a031925a31cc70c62fc1d309e69d`
(https://github.com/charmbracelet/huh/tree/ffb6a97195b4a031925a31cc70c62fc1d309e69d).
Requirement prefix: `FORM-`. Citations use the form `file#Lnn`, linked to the pinned commit.

## 1. Scope & upstream summary

Huh builds terminal forms and prompts. A **Form** holds an ordered list of **Groups** ("pages").
A Group holds an ordered list of **Fields** (Input, Text, Select, MultiSelect, Confirm, Note,
FilePicker). One group is shown at a time (by default). The user moves between fields with
Tab/Enter/Shift+Tab. A group can only be left once all its fields validate. The form completes
after the last visible group, or aborts on Ctrl+C.

What it does, in one list:

- A form runs in one of two ways. **Standalone**: `Form.Run()` builds and runs its own Bubble Tea
  program ([form.go#L700-L757](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L700-L757)). **Embedded**: the caller drives `Init`/`Update`/`View` like any
  other Bubble Tea model and reads `Form.State` ([README.md#L402-L466](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/README.md#L402-L466)).
- Each field also runs alone: `field.Run()` wraps it in a one-field group and form with help hidden
  ([run.go#L4-L8](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/run.go#L4-L8)).
- **Accessible mode** skips the TUI and prompts line by line on plain reader/writer streams
  ([form.go#L759-L778](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L759-L778), [accessibility.go#L131-L165](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/accessibility/accessibility.go#L131-L165)).
  It turns on automatically when `TERM=dumb` ([form.go#L129-L132](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L129-L132)).
- **Dynamic properties**: `TitleFunc`, `DescriptionFunc`, `OptionsFunc`, `PlaceholderFunc`,
  `SuggestionsFunc`. Each one is recomputed when the hash of a "bindings" value changes. Results are
  cached per hash, and stale async results are dropped ([eval.go#L14-L84](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L14-L84)).
- **Themes**: a function `isDark -> Styles`. Five themes are built in: Base, Charm, Dracula,
  Base16 and Catppuccin ([theme.go#L9-L345](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L9-L345)).
- **Layouts**: Default (one group), Stack (all groups), Columns(n) and Grid(r, c)
  ([layout.go#L10-L169](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L10-L169)).
- **Keymap**: one key map per field type, with bindings switched on and off by the field's
  position and state ([keymap.go#L6-L186](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L6-L186)).
- **`spinner` subpackage**: a standalone spinner that runs an action, with its own theme and an
  accessible (static) mode ([spinner.go#L1-L301](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L1-L301)).

Layering (from `go.mod`):

| Huh uses | For | Mojo spec dependency |
|---|---|---|
| bubbletea v2 | Program, Msg/Cmd, `KeyPressMsg`, `PasteMsg`, `WindowSizeMsg`, `BackgroundColorMsg`, `ExecProcess`, `Sequence`/`Batch`, `Interrupt`, `WithContext` | 03 (program loop) |
| bubbles v2 | `textinput`, `textarea`, `viewport`, `spinner`, `filepicker`, `help`, `key` | Bubbles spec |
| lipgloss v2 | Styles, borders, `Wrap`, `Height`/`Width`, `JoinHorizontal`, `LightDark`, `HasDarkBackground` | Lip Gloss spec |
| x/ansi, x/term | strip ANSI (tests), hide/show cursor, `ReadPassword` | terminal layer |
| hashstructure/v2 | Hashing the dynamic-binding values | **must be redesigned** (no reflection in Mojo) |
| catppuccin/go | Catppuccin palette | Inline the palette constants |

Huh's own fields use a "v1-style" model interface, where `View() string`. A small adapter
(`compat.ViewModel`) turns that into a bubbletea-v2 model (`View() tea.View`). It also applies a
`ViewHook` ([model.go#L6-L39](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/compat/model.go#L6-L39)).

## 2. Concepts & key types

| Go original | Role | Proposed Mojo shape |
|---|---|---|
| `Form` ([form.go#L67-L102](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L67-L102)) | Holds groups, results map, state, options, accessible IO | `struct Form` that owns `List[Group]`, a `FormState`, `Dict[String, FieldValue]` results and `FormOptions` |
| `FormState` ([form.go#L41-L52](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L41-L52)) | `StateNormal`, `StateCompleted`, `StateAborted` | `@value struct FormState` with alias constants |
| `Group` ([group.go#L19-L45](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L19-L45)) | Holds fields, title/description, a viewport, help, hide func | `struct Group` that owns `List[AnyField]` |
| `Field` interface ([form.go#L143-L190](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L143-L190)) | Shared field API | `trait Field` plus a closed `Variant` (`AnyField`) for storage |
| `FieldPosition` ([form.go#L193-L211](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L193-L211)) | First/last field and group indices | `@value struct FieldPosition` |
| `selector.Selector[T]` ([selector.go#L5-L102](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/selector/selector.go#L5-L102)) | Indexed list with a cursor | `struct Selector[T: CollectionElement]` |
| `Accessor[T]`, `EmbeddedAccessor`, `PointerAccessor` ([accessor.go#L4-L44](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/accessor.go#L4-L44)) | Where the value is read and written | See §3.3. Default is internal storage, plus an optional typed `Binding` slot handle |
| `Eval[T]` ([eval.go#L14-L24](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L14-L24)) | Static value, or func + bindings + hash + per-hash cache + loading flag | `struct Eval[T]` with `fn: Optional[Producer[T]]`, `bindings_hash: UInt64`, `cache: Dict[UInt64, T]` |
| `Option[T]` ([option.go#L6-L38](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/option.go#L6-L38)) | Key (label), Value, selected flag | `@value struct SelectOption[T]` |
| `Theme` / `ThemeFunc` / `Styles` / `FieldStyles` ([theme.go#L10-L90](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L10-L90)) | Theme, its style tables, and the focused/blurred variants | `trait Theme` with `fn styles(is_dark: Bool) -> Styles`, plus built-in `fn theme_charm(is_dark) -> Styles` |
| `KeyMap` and the per-field keymaps ([keymap.go#L6-L104](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L6-L104)) | Key bindings | Plain structs of `key.Binding` (Bubbles spec) |
| `Layout` ([layout.go#L10-L13](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L10-L13)) | `View(form)`, `GroupWidth(form, group, w)` | `trait Layout`. Built-ins are a `Variant` of four structs |
| internal msgs `nextFieldMsg`, `prevFieldMsg`, `nextGroupMsg`, `prevGroupMsg`, `updateFieldMsg`, `update*Msg`, `updateValueMsg` | Navigation and dynamic updates | Variant arms of a `FormMsg` that the host app message type wraps |
| `spinner.Spinner` ([spinner.go#L29-L42](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L29-L42)) | Runs an action while it animates | `struct Spinner` with `run()` |

### 2.1 Navigation model (read carefully; it is the heart of the package)

1. A field decides on its own when to emit `NextField`/`PrevField`, usually on the Next/Prev/Submit
   bindings, and only after validation passes ([field_select.go#L470-L492](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L470-L492)).
2. On `nextFieldMsg`, the Form first saves `results[field.key] = field.value` for the focused
   field ([form.go#L602-L607](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L602-L607)). Then it hands the message to the Group. The Group blurs the
   current field and moves forward, skipping any field whose `Skip()` is true. At the end of the
   group it emits `nextGroup` ([group.go#L226-L243](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L226-L243)).
3. On `nextGroupMsg`, the Form does nothing if the group has errors ([form.go#L610-L612](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L610-L612)).
   Otherwise it moves to the next group that is not hidden. If there is none, it submits:
   `State=Completed`, and `SubmitCmd` is returned ([form.go#L614-L636](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L614-L636)).
4. The Form sends every non-key message (window size, ticks, dynamic results) to **all** fields in
   the active group. Key and paste messages go **only to the focused field**. After any message,
   every field also gets an `updateFieldMsg`, so dynamic functions are re-checked on each update
   ([group.go#L266-L302](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L266-L302)).
5. After each key press, `UpdateFieldPositions` runs again, because hide functions may have
   changed ([form.go#L657-L662](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L657-L662)).

## 3. Mojo API sketch

### 3.1 Values and fields

Go uses generics (`Select[T comparable]`) together with `any` (`GetValue() any`,
`results map[string]any`). Mojo has no `any`. The proposal is a closed value Variant for the
results map, while each field keeps its value strongly typed:

```mojo
alias FieldValue = Variant[NoneType, String, Int, Bool, Float64, List[String], List[Int]]

trait Field(Movable):
    fn init(mut self) -> Cmd
    fn update(mut self, msg: FormMsg) -> Cmd
    fn view(mut self) -> String          # mut: views update viewport content (upstream does too)
    fn focus(mut self) -> Cmd
    fn blur(mut self) -> Cmd
    fn error(self) -> Optional[String]   # upstream returns `error`; we carry the message
    fn run_accessible(mut self, mut w: Writer, mut r: LineReader) raises
    fn skip(self) -> Bool
    fn zoom(self) -> Bool
    fn key_binds(mut self) -> List[Binding]
    fn with_theme(mut self, theme: ThemeRef)
    fn with_keymap(mut self, km: KeyMap)
    fn with_width(mut self, w: Int)
    fn with_height(mut self, h: Int)
    fn with_position(mut self, p: FieldPosition)
    fn get_key(self) -> String
    fn get_value(self) -> FieldValue

alias AnyField = Variant[Input, Text, Select[String], Select[Int], MultiSelect[String],
                         MultiSelect[Int], Confirm, Note, FilePicker, CustomField]
```

`Select[T]` and `MultiSelect[T]` are parameterised on
`T: EqualityComparable & CollectionElement & ToFieldValue`. The closed `AnyField` lists the value
types we support. Users who need other `T` values select by index (`Select[Int]` over option
indices) and map back themselves. `CustomField` holds a boxed user trait object, if and when Mojo
supports existential traits (open question Q3). Until then it is a deferred stub.

### 3.2 Builders instead of functional options / fluent pointer receivers

Go chains setters on pointer receivers (`NewInput().Title("x").Value(&s)`). In Mojo, use
owned-self builders: `fn title(owned self, t: String) -> Self`. These compile to moves, and chaining
still reads the same way:

```mojo
var form = Form(
    Group(
        Select[String]().title("Shell?").options(new_options("Soft", "Hard"))
            .validate(no_hard_shell).key("shell"),
        Input().title("Name").placeholder("Margaret").key("name"),
    ),
).with_width(60).with_theme(theme_charm)
```

### 3.3 Accessor / Value(&ptr)

Go `Value(&x)` stores a raw pointer, and every keystroke writes through it
([accessor.go#L25-L44](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/accessor.go#L25-L44), [field_input.go#L363](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L363)). Mojo cannot safely keep a mutable reference to
a caller variable inside a long-lived struct. Proposal:

- Default: the value lives inside the field (`EmbeddedAccessor`). It is read back through
  `form.get[T](key)` / `field.value()`.
- `Binding[T]`: a shared `ArcPointer[T]`-backed cell. The user creates it and passes a clone to
  the field (`.value(cell)`). The user reads `cell[]` after the run. This keeps the "dynamic form
  reads another field's live value" pattern (country/state) working, because `OptionsFunc`
  closures capture the same cell.
- The `Accessor[T]` trait (`get`/`set`) stays public for custom storage.

Some behaviour depends on which accessor is in use. Accessible Select shows a default only when the
accessor is a `PointerAccessor` ([field_select.go#L770-L776](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L770-L776)). The Mojo port MUST make this an
explicit `has_default` flag, not a type switch (FORM-128).

### 3.4 Dynamic `*Func` + bindings

Go hashes an arbitrary `bindings any` value by reflection (hashstructure FormatV2). Typical
bindings are pointers (`&country`), and pointers are hashed **by the pointee's value**
([eval.go#L28-L31](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L28-L31)). Mojo has no reflection. Proposal:

```mojo
trait BindingSource:
    fn binding_hash(self) -> UInt64   # recomputed on every updateFieldMsg

struct Eval[T: CollectionElement]:
    var val: T
    var fn: Optional[fn() escaping -> T]
    var bindings: Optional[OwnedBindingSource]   # e.g. Binding[String] implements BindingSource via hash(cell[])
    var bindings_hash: UInt64
    var cache: Dict[UInt64, T]
    var loading: Bool
    var loading_start_ns: UInt
```

`Binding[T: Hashable]` implements `BindingSource` by hashing the current cell contents. Tuples of
bindings combine their hashes in order. A `fn` with no bindings has the hash of "none", which is a
constant, so it is evaluated exactly once (FORM-061).

Async evaluation: in Go the func runs inside a `tea.Cmd`, on a goroutine. The Mojo port reuses the
program-loop spec's Cmd executor (thread or reactor). The result message carries `(field_id, hash)`,
so a stale result can be dropped (FORM-064).

### 3.5 Messages

The form's internal messages form one Variant. Programs that embed a form wrap it in their own
message type:

```mojo
alias FormMsg = Variant[KeyPress, Paste, WindowSize, BackgroundColor, SpinnerTick,
    NextField, PrevField, NextGroup, PrevGroup, UpdateFields,
    UpdateTitle, UpdateDescription, UpdatePlaceholder, UpdateSuggestions,
    UpdateOptions, UpdateValue, FilePickerMsg, OtherMsg]
```

`UpdateOptions` is generic in Go (`updateOptionsMsg[T]`, [eval.go#L80-L84](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L80-L84)). In Mojo, carry the
options as `List[SelectOption[FieldValue]]`, or carry an index into a side table owned by the field.
Either works, because the receiver filters on `id`.

### 3.6 Form API

```mojo
struct Form:
    var state: FormState
    var submit_cmd: Optional[Cmd]
    var cancel_cmd: Optional[Cmd]
    fn __init__(out self, owned *groups: Group)
    fn with_accessible(owned self, v: Bool) -> Self
    fn with_show_help(owned self, v: Bool) -> Self
    fn with_show_errors(owned self, v: Bool) -> Self
    fn with_theme(owned self, t: ThemeRef) -> Self
    fn with_keymap(owned self, k: KeyMap) -> Self
    fn with_width(owned self, w: Int) -> Self
    fn with_height(owned self, h: Int) -> Self
    fn with_output(owned self, w: OutputHandle) -> Self
    fn with_input(owned self, r: InputHandle) -> Self
    fn with_timeout(owned self, ns: UInt) -> Self
    fn with_program_options(owned self, opts: ProgramOptions) -> Self
    fn with_view_hook(owned self, h: fn(View) -> View) -> Self
    fn with_layout(owned self, l: AnyLayout) -> Self
    fn update_field_positions(mut self)
    fn errors(self) -> List[String]
    fn help(self) -> HelpModel
    fn key_binds(self) -> List[Binding]
    fn get(self, key: String) -> FieldValue
    fn get_string(self, key: String) -> String
    fn get_int(self, key: String) -> Int
    fn get_bool(self, key: String) -> Bool
    fn next_group(mut self) -> Cmd
    fn prev_group(mut self) -> Cmd
    fn next_field(mut self) -> Cmd
    fn prev_field(mut self) -> Cmd
    fn focused_field(mut self) -> Optional[Pointer[AnyField]]
    fn init(mut self) -> Cmd
    fn update(mut self, msg: FormMsg) -> Cmd
    fn view(mut self) -> String
    fn run(mut self) raises        # raises FormError.UserAborted / Timeout / TimeoutUnsupported / Program(e)
    fn run_with_context(mut self, ctx: Context) raises
```

Go errors become a `FormError` enum raised from `run`. Callers MUST be able to tell `UserAborted`,
`Timeout` and `TimeoutUnsupported` apart (FORM-020..023).

### 3.7 Spinner subpackage

```mojo
struct Spinner:
    fn __init__(out self)                         # Dots, "Loading...", ThemeDefault
    fn type(owned self, t: SpinnerType) -> Self
    fn title(owned self, s: String) -> Self
    fn action(owned self, f: fn() escaping -> None) -> Self
    fn action_with_err(owned self, f: fn(Context) escaping raises -> None) -> Self
    fn context(owned self, ctx: Context) -> Self
    fn with_accessible(owned self, v: Bool) -> Self
    fn with_output(owned self, w: OutputHandle) -> Self
    fn with_input(owned self, r: InputHandle) -> Self
    fn with_theme(owned self, t: SpinnerThemeRef) -> Self
    fn with_view_hook(owned self, h: fn(View) -> View) -> Self
    fn run(mut self) raises
```

Go runs the action in a goroutine and `select`s on `ctx.Done()`. The Mojo port needs a worker
thread plus a cancellation token that can be polled ([spinner.go#L282-L296](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L282-L296)). Cancellation
cannot interrupt the action itself; it only stops the wait (inferred from the Go semantics: the
goroutine leaks).

## 4. Requirements

Legend: each line is one testable requirement. "View" means ANSI-stripped output unless noted.

### 4.1 Form construction and options

- FORM-001 MUST: `Form(groups...)` uses the default keymap and `LayoutDefault`, starts with an empty results map, and sends program output to stderr by default. [form.go#L109-L120](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L109-L120)
- FORM-002 MUST: Construction pushes the keymap to every group and field, and computes field positions. [form.go#L124-L127](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L124-L127)
- FORM-003 MUST: If env `TERM == "dumb"`, the form is built with width 80 and accessible mode on. [form.go#L129-L132](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L129-L132)
- FORM-004 MUST: `with_theme(nil)` changes nothing. A non-nil theme is stored and passed to every group, which passes it to every field. [form.go#L269-L279](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L269-L279)
- FORM-005 MUST: Fields keep the **first** theme they receive. Later `with_theme` calls on the field do nothing, so a theme set per field beats a theme set on the form, as long as the field's theme was set first. [field_select.go#L795-L799](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L795-L799) [field_input.go#L472-L478](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L472-L478)
- FORM-006 MUST: `with_keymap(nil)` changes nothing. Otherwise the keymap goes to all groups and fields, then field positions are recomputed. [form.go#L284-L295](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L284-L295)
- FORM-007 MUST: `with_width(w<=0)` and `with_height(h<=0)` change nothing. Otherwise the width goes to each group as `layout.group_width(form, group, w)`, and the height goes to each group unchanged. [form.go#L302-L326](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L302-L326)
- FORM-008 MUST: `with_show_help` and `with_show_errors` are passed to every group. [form.go#L244-L262](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L244-L262)
- FORM-009 MUST: `with_output` and `with_input` set the IO used in accessible mode, and also add the matching program options. [form.go#L330-L342](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L330-L342)
- FORM-010 MUST: `with_program_options` **replaces** all program options added so far, including the default stderr output and any options from `with_output`/`with_input`. [form.go#L351-L354](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L351-L354)
- FORM-011 MUST: `with_layout` replaces the layout but does not re-split the widths given earlier. Widths are only recomputed on a later `with_width` or `WindowSize`. [form.go#L365-L368](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L365-L368)
- FORM-012 MUST: `get(key)` returns the stored result or none. `get_string`/`get_int`/`get_bool` return `""`/`0`/`false` when the key is missing or holds a different type. [form.go#L462-L491](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L462-L491)
- FORM-013 MUST: A field's result is stored under its key only when `nextFieldMsg` is handled for that focused field. Moving backwards does not store anything. [form.go#L602-L607](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L602-L607)
- FORM-014 MUST: Fields with an empty key are still stored, under `""`. Later fields overwrite earlier ones. [form.go#L606](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L606)
- FORM-015 MUST: `errors()` returns the current group's field errors, or an empty list when the form has no groups. `help()` returns a fresh help model when there are no groups. [form.go#L432-L445](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L432-L445)
- FORM-016 MUST: `key_binds()` and `focused_field()` return none or empty when the form has no groups, or when the current group has no fields. [form.go#L450-L459](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L450-L459) [form.go#L520-L529](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L520-L529) (test `TestEmptyForm`, `TestEmptyGroup`)
- FORM-017 MUST: `next_group()`, `prev_group()`, `next_field()` and `prev_field()` act as if the matching message were sent to `update`, and return the resulting Cmd. [form.go#L494-L515](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L494-L515) (test `TestGetFocusedField`)

### 4.2 Form lifecycle, state, run

- FORM-018 MUST: `init()` on a form with zero groups sets `quitting`, sets `State=Completed`, and returns `submit_cmd`. [form.go#L534-L538](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L534-L538)
- FORM-019 MUST: Otherwise `init()` marks group 0 active, calls `init()` on every group, appends `nextGroup` if the selected group is hidden, appends a window-size request, and returns them as a **sequence** (in order, not a batch). [form.go#L540-L554](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L540-L554)
- FORM-020 MUST: `run()` sets `submit_cmd=Quit` and `cancel_cmd=Interrupt`. A form with no groups returns success at once with `State=Completed`. [form.go#L706-L713](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L706-L713) (test `TestEmptyForm`)
- FORM-021 MUST: In accessible mode, `run()` writes to the configured output (or stdout) and reads from the configured input (or stdin). [form.go#L715-L720](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L715-L720)
- FORM-022 MUST: A timeout > 0 in accessible mode returns `TimeoutUnsupported` before any prompt. [form.go#L761-L764](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L761-L764)
- FORM-023 MUST: Non-accessible `run` applies the timeout as a deadline on the context, and runs the program with the view hook. The hook always sets `ReportFocus=true` first, then calls the user's hook. [form.go#L726-L746](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L726-L746)
- FORM-024 MUST: The run result is `UserAborted` if the form was aborted or the program was interrupted. It is `Timeout` if the program was killed (context ended). Any other error is wrapped with the prefix `huh: `. [form.go#L747-L756](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L747-L756) (tests `TestTimeout`, `TestAbort`)
- FORM-025 MUST: A Quit key press (default `ctrl+c`) sets `aborted`, `quitting` and `State=Aborted`, and returns `cancel_cmd`. [form.go#L593-L600](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L593-L600)
- FORM-026 MUST: Abort is checked before the context. If the form was already aborted when it is run with an already-cancelled context, the error is `UserAborted`, not `Timeout`. [form.go#L747](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L747) (test `TestAbort`)
- FORM-027 MUST: Once `State != Normal`, or when there are no groups, `update` ignores every message and returns no Cmd. [form.go#L561-L563](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L561-L563)
- FORM-028 MUST: `view()` returns `""` when quitting or when there are no groups. Otherwise it returns `Form.Base.render(layout.view(form))`. [form.go#L692-L698](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L692-L698)
- FORM-029 MUST: `BackgroundColorMsg` sets the form's dark-background flag, and the message is still passed on to the group and fields. [form.go#L568-L569](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L568-L569) [group.go#L291-L292](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L291-L292)
- FORM-030 MUST: On `WindowSize`, if no explicit form width was set, each group gets `layout.group_width(msg.width)`. If no explicit height was set, every group gets height `min(max raw height over all groups, msg.height)`. [form.go#L570-L591](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L570-L591)
- FORM-031 MUST: Raw group height = height of the content + height of the header + height of the footer. [group.go#L377-L379](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L377-L379) [group.go#L365-L374](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L365-L374)
- FORM-032 SHOULD: The form-level ID counter used for fields is process-global and monotonic, and is safe to use from many threads. [form.go#L24-L35](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L24-L35)

### 4.3 Group navigation, hiding, empties

- FORM-033 MUST: `nextGroupMsg` does nothing while the current group has any field error. The same holds for `prevGroupMsg`. [form.go#L609-L612](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L609-L612) [form.go#L638-L641](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L638-L641)
- FORM-034 MUST: `nextGroupMsg` on the last group submits: `quitting`, `State=Completed`, returns `submit_cmd`. [form.go#L614-L621](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L614-L621)
- FORM-035 MUST: `nextGroupMsg` moves to the next group that is not hidden. If every later group is hidden, it submits. [form.go#L624-L634](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L624-L634) (test `TestHideGroup`)
- FORM-036 MUST: After moving forward, the new group is marked active and its `init()` is returned, which focuses its selected field. [form.go#L635-L636](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L635-L636) [group.go#L217-L220](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L217-L220)
- FORM-037 MUST: `prevGroupMsg` moves to the closest earlier group that is not hidden. If there is none, it stays on the current group (and still re-inits it). [form.go#L643-L651](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L643-L651) (tests `TestHideGroup`, `TestHideGroupLastAndFirstGroupsNotHidden`, `TestPrevGroup`)
- FORM-038 MUST: A group is hidden if it has no fields, or if its hide func returns true. `with_hide(b)` installs a constant func. The last call to `with_hide`/`with_hide_func` wins. [form.go#L667-L678](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L667-L678) [group.go#L146-L155](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L146-L155) (test `TestHideGroup` group "Qux")
- FORM-039 MUST: Hide funcs are evaluated lazily, every time navigation happens, so they can depend on live field values. [form.go#L625](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L625)
- FORM-040 MUST: A form whose groups are all empty completes on the first `nextGroupMsg`. An empty group renders nothing. [group.go#L204-L206](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L204-L206) [group.go#L319-L321](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L319-L321) (test `TestEmptyGroup`, `TestEmptyGroupIsSkipped`)
- FORM-041 MUST: `Group.init()` always emits `updateFieldMsg`. If the selected field is skippable, it moves off it: backward if it is on the last field, forward if it is on the first field. It focuses the selected field only when the group is active. [group.go#L199-L223](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L199-L223)
- FORM-042 MUST: Group `nextField` blurs the current field. On the last field it emits `nextGroup`. Otherwise it moves forward past skippable fields, emits `nextGroup` if it reaches the end while skipping, and focuses the new field. `prevField` is the mirror image. [group.go#L226-L263](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L226-L263) (test `TestSkip`)
- FORM-043 MUST: Blur Cmds and Focus Cmds are both returned, in the order blur then focus. [group.go#L241-L242](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L241-L242)
- FORM-044 MUST: `Group.update` sends non-key/non-paste messages to every field. It sends key/paste messages only to the focused field, **exactly once** (no duplicated paste). Then it sends `updateFieldMsg` to every field. [group.go#L270-L288](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L270-L288) (test `TestPasteNotDuplicated`)
- FORM-045 MUST: `UpdateFieldPositions` gives each field `{Group, Field, FirstField, LastField, FirstGroup, LastGroup}`. First and last fields are the first and last non-skippable fields, except that a group with one field uses that field. First and last groups are the first and last groups that are not hidden. [form.go#L371-L429](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L371-L429)
- FORM-046 MUST: `IsFirst` ⇔ `Field==FirstField && Group==FirstGroup`, and `IsLast` ⇔ `Field==LastField && Group==LastGroup`. [form.go#L204-L211](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L204-L211)
- FORM-047 MUST: Every field's `with_position` enables Prev iff not first, Next iff not last, and Submit iff last. So help shows "submit" only on the very last field of the form. [field_input.go#L502-L507](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L502-L507) (test `TestDynamicHelp`)
- FORM-048 MUST: Select and MultiSelect ignore `with_position` while filtering, so their filter keybinding state survives. [field_select.go#L836-L844](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L836-L844) [field_multiselect.go#L824-L832](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L824-L832)
- FORM-049 MUST: Field positions are recomputed after each key press, because hide funcs may have changed. [form.go#L659-L662](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L659-L662)

### 4.4 Group rendering

- FORM-050 MUST: A new group has `show_help=true`, `show_errors=true`, width 80, and a viewport sized to its raw height. [group.go#L48-L68](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L48-L68)
- FORM-051 MUST: The header is the wrapped title (`Group.Title` style) and the wrapped description (`Group.Description` style), joined by `\n`. Empty parts are left out. [group.go#L352-L362](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L352-L362)
- FORM-052 MUST: The footer shows short help for the focused field's bindings only when `show_help` is on and the group has no errors. Then, if `show_errors` is on, it shows each error rendered with `Focused.ErrorMessage` and wrapped to the width. The result is rendered with `Group.Base`. [group.go#L409-L425](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L409-L425)
- FORM-053 MUST: The content joins each field's view with the theme's `FieldSeparator` (default `"\n\n"`). If the focused field is zoomed, only that field is rendered, at the group's full height. [group.go#L313-L343](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L313-L343) [theme.go#L104](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L104)
- FORM-054 MUST: The viewport's Y offset is set to the line where the focused field starts, so the focused field is scrolled into view. [group.go#L332-L334](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L332-L334) [group.go#L345-L349](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L345-L349)
- FORM-055 MUST: `Group.view` = header, viewport, then a blank line plus the footer when the footer is not empty. Only trailing **spaces** on the last part are trimmed (to avoid terminal scroll at the bottom-right cell). [group.go#L382-L400](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L382-L400)
- FORM-056 MUST: `Group.with_height(h)` sets the viewport to `h - header/footer height`. Only fields whose current view is taller than that get `with_height`. [group.go#L131-L143](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L131-L143)
- FORM-057 MUST: `Group.with_theme` sets the help styles from `theme(is_dark).Help`, passes the theme to the fields, and recomputes the height if it is not set. [group.go#L95-L106](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L95-L106)
- FORM-058 MUST: Text is wrapped with Lip Gloss `wrap(s, limit, breakpoints=",.-; ")`. [wrap.go#L5-L7](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/wrap.go#L5-L7)

### 4.5 Dynamic evaluation (Eval / *Func / bindings)

- FORM-059 MUST: Every field that supports dynamic properties checks each `Eval` on every `updateFieldMsg`. A property with no `fn` never updates. [eval.go#L33-L39](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L33-L39)
- FORM-060 MUST: An update is needed iff `hash(bindings) != stored bindings_hash`. When it is needed, the stored hash is set to the new hash **before** the value is computed. [eval.go#L33-L39](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L33-L39) [field_select.go#L342-L343](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L342-L343)
- FORM-061 MUST: The initial `bindings_hash` is 0. A new hash that is not 0 (including the hash of "no bindings") causes exactly one evaluation. The port MUST make sure the "none" binding hash is not 0, or keep a separate "evaluated once" flag (inferred: Go relies on hashstructure(nil) ≠ 0).
- FORM-062 MUST: On a cache hit for the new hash, the cached value is used at once, with no Cmd and `loading=false`. [eval.go#L41-L48](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L41-L48)
- FORM-063 MUST: On a cache miss, the property is marked loading and a Cmd is returned that calls `fn()` and yields `Update*Msg{id, hash, value}`. [field_select.go#L344-L349](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L344-L349)
- FORM-064 MUST: An `Update*Msg` is applied only when `msg.id == field.id && msg.hash == current bindings_hash`. Results that arrive late for an old hash, or that are meant for another field, are dropped. [field_select.go#L383-L401](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L383-L401)
- FORM-065 MUST: Applying a result stores it in `val` and in `cache[hash]`, and clears `loading`. [eval.go#L50-L54](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L50-L54)
- FORM-066 SHOULD: Confirm's title/description results set `val` but **do not** fill the cache (upstream quirk). The port SHOULD cache them consistently and note this as a deliberate difference. [field_confirm.go#L191-L200](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L191-L200)
- FORM-067 MUST: `Title(s)` clears any title `fn` on Input, Text, Select, MultiSelect, Confirm and Note. `Description(s)` clears the description fn on Input, Text, Confirm and Note, but **not** on Select or MultiSelect (upstream asymmetry; preserve it, or document a fix as a difference). [field_select.go#L117-L121](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L117-L121) [field_select.go#L146-L149](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L146-L149) [field_input.go#L101-L105](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L101-L105)
- FORM-068 MUST: Fields render the title/description row when the static value is non-empty **or** a fn is set, so the space is reserved while loading. [field_select.go#L719-L724](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L719-L724)
- FORM-069 MUST: `Select.OptionsFunc` / `MultiSelect.OptionsFunc` with no explicit height set the height to 10 (`defaultHeight`). MultiSelect also sets the width to 20 if no width is set, and clears `filtered_options`. [field_select.go#L229-L239](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L229-L239) [field_multiselect.go#L160-L174](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L160-L174)
- FORM-070 MUST: When an option recompute is triggered, Select first clears its filter. On a cache hit it resets the filtered options to all options and clamps the cursor to `[0, n-1]`. [field_select.go#L360-L365](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L360-L365)
- FORM-071 MUST: When an option result is applied, the field re-runs option preselection (accessor value or `selected` flag), clamps the cursor, resets the filtered options, and writes the hovered value to the accessor. [field_select.go#L391-L401](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L391-L401) [field_multiselect.go#L362-L370](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L362-L370)
- FORM-072 MUST: While options are loading, the field shows `<spinner> Loading...` only after 25 ms have passed since loading started. The spinner uses the `Line` frames and the `MultiSelectSelector` style with its string unset. [field_select.go#L604-L608](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L604-L608) [eval.go#L26](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L26)
- FORM-073 MUST: An option miss also emits a spinner tick. Spinner ticks are handled only while options are loading; otherwise they are ignored. [field_select.go#L369-L381](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L369-L381)
- FORM-074 MUST: Input supports `PlaceholderFunc` and `SuggestionsFunc`. A placeholder or suggestions result is pushed into the inner textinput, and `ShowSuggestions` becomes `len(suggestions) > 0`. [field_input.go#L301-L343](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L301-L343)
- FORM-075 MUST: `SuggestionsFunc(f, b)` sets loading, enables the AcceptSuggestion binding and `ShowSuggestions` iff `f` is set. `Suggestions(list)` clears the fn and enables both iff the list is non-empty. [field_input.go#L149-L174](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L149-L174)
- FORM-076 MUST: Text supports `PlaceholderFunc`, `TitleFunc` and `DescriptionFunc`, with the same rules. [field_text.go#L278-L321](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L278-L321)
- FORM-077 MUST: Note supports `TitleFunc` and `DescriptionFunc`. FilePicker has no dynamic properties. [field_note.go#L168-L196](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L168-L196) [field_filepicker.go#L30-L31](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L30-L31)
- FORM-078 MUST: Example behaviour: when the binding target changes and the form receives any message, every dynamic title, description and option list is recomputed, and the Select value follows the new first option. [huh_test.go#L539-L618](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L539-L618) (test `TestSelectDynamic`)
- FORM-079 SHOULD: Bindings are hashed from their **content** (deep hashing of a pointer's target, slices, and structs), not their identity. [eval.go#L28-L31](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/eval.go#L28-L31)

### 4.6 Input

- FORM-080 MUST: Defaults: an empty embedded value, a validator that always passes, the textinput default prompt (`"> "`, inferred from Bubbles; see `TestInput`, which expects `>`). [field_input.go#L54-L69](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L54-L69) [huh_test.go#L280-L309](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L280-L309)
- FORM-081 MUST: `value(binding)`/`accessor(a)` copies the current accessor value into the textinput. [field_input.go#L72-L81](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L72-L81)
- FORM-082 MUST: After every update, the accessor is set to the textinput value. A typed character shows up in `get_value()` at once. [field_input.go#L360-L363](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L360-L363)
- FORM-083 MUST: Any key press clears the error. Prev emits PrevField **without validating**. Next/Submit run the validator on the current text: on error, the field returns early without passing the key to the textinput; on success it emits NextField. [field_input.go#L344-L357](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L344-L357)
- FORM-084 MUST: Blur stores the value and runs the validator into `err`. [field_input.go#L252-L258](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L252-L258)
- FORM-085 MUST: `echo_mode(Normal|Password|None)` and `password(bool)` map onto the textinput echo modes. [field_input.go#L177-L209](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L177-L209)
- FORM-086 MUST: `char_limit(n>0)` makes the textinput width `max(min(n, current width, max width), 0)` at render time. [field_input.go#L395-L397](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L395-L397)
- FORM-087 MUST: Inline mode puts the title, description and input on one line (no newlines between them). `with_width` also subtracts the title and description widths from the input width. [field_input.go#L400-L412](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L400-L412) [field_input.go#L481-L493](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L481-L493) (test `TestInlineInput`: `┃ Input Description: Huh`)
- FORM-088 MUST: `with_width(w)` sets the textinput width to `w - frame - promptWidth - 1`. [field_input.go#L488](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L488)
- FORM-089 MUST: Key binds are `[AcceptSuggestion?] Prev Submit Next`. AcceptSuggestion is included only when suggestions are shown. [field_input.go#L261-L266](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L261-L266)
- FORM-090 MUST: `with_keymap` also copies AcceptSuggestion into the textinput's keymap. [field_input.go#L465-L469](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L465-L469)
- FORM-091 MUST: The field re-applies the theme's TextInput styles (cursor color, prompt, text, placeholder) on every render. [field_input.go#L387-L392](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L387-L392)
- FORM-092 MUST: Static `placeholder(s)` writes the textinput placeholder directly. It does **not** clear a PlaceholderFunc. [field_input.go#L212-L215](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L212-L215)

### 4.7 Text

- FORM-093 MUST: Defaults: textarea with no line numbers, empty prompt, no cursor-line style, external editor on, editor taken from `$EDITOR` (split on whitespace; the first word is the command) or else `nano`, extension `md`. [field_text.go#L56-L81](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L56-L81) [field_text.go#L196-L205](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L196-L205)
- FORM-094 MUST: `editor(cmd, args...)` replaces the command if given and the args if given. `editor_extension` strips a leading `.` at use time. [field_text.go#L211-L225](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L211-L225) [field_text.go#L327](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L327)
- FORM-095 MUST: The Editor key writes the current value to a temp file `*.ext`, runs the editor as a foreground process (the program releases the terminal), then reads the file back, deletes it, and replaces the value. [field_text.go#L326-L340](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L326-L340) [field_text.go#L273-L277](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L273-L277)
- FORM-096 MUST: Both Next and Prev validate the value. On error, the field returns without moving (unlike Input's Prev). [field_text.go#L341-L355](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L341-L355)
- FORM-097 MUST: The NewLine keys (`alt+enter`, `ctrl+j`) are copied into the textarea's InsertNewline binding. [field_text.go#L454-L458](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L454-L458) [keymap.go#L136](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L136)
- FORM-098 MUST: Key binds are `NewLine Editor Prev Submit Next`. Editor is enabled iff the external editor is on. Help reads `alt+enter / ctrl+j new line • ctrl+e open editor • enter submit` on a lone field. [field_text.go#L252-L255](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L252-L255) (tests `TestText`, `TestTextExternalEditorHidden`)
- FORM-099 MUST: `lines(n)` sets the textarea height. `with_height(h)` sets the textarea height to `h - verticalFrame - (1 if title) - (1 if description)`. A bare Text renders 6 rows. [field_text.go#L146-L149](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L146-L149) [field_text.go#L468-L478](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L468-L478) (test `TestNoTitleOrDescription` Text=6)
- FORM-100 MUST: The ErrorIndicator is appended to the title row when there is an error. Blur stores the value and validates it. [field_text.go#L397-L403](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L397-L403) [field_text.go#L243-L249](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L243-L249)
- FORM-101 MUST: The cursor color comes from the **background** of `TextInput.Cursor` (Input uses the foreground; upstream inconsistency, preserve it). [field_text.go#L392](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L392) [field_input.go#L388](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L388)

### 4.8 Select

- FORM-102 MUST: Defaults: filter textinput with prompt `/`, spinner `Line`, embedded value, validator that always passes, filtering off. [field_select.go#L66-L83](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L66-L83)
- FORM-103 MUST: `options()` with no arguments changes nothing. Otherwise it sets the options and filtered options, preselects (first option equal to the accessor value, or first option marked `selected`, whichever comes first in order), resizes, and writes the value. [field_select.go#L176-L204](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L176-L204)
- FORM-104 MUST: Because `updateValue` runs right after the options are set, a Select with options always holds a value (the hovered option) before the user does anything. [field_select.go#L186](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L186) [field_select.go#L528-L532](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L528-L532)
- FORM-105 MUST: Up/Left moves the cursor -1 and wraps to the last option, scrolling to the bottom. Down/Right moves +1 and wraps to 0, scrolling to the top. Each move writes the value. [field_select.go#L416-L469](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L416-L469)
- FORM-106 MUST: While filtering, the plain letters `k`/`h` (up/left) and `j`/`l` (down/right) are typed into the filter instead of moving the cursor. [field_select.go#L423-L425](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L423-L425) [field_select.go#L459-L461](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L459-L461)
- FORM-107 MUST: GotoTop (`home`, `g`) and GotoBottom (`end`, `G`) do nothing while filtering. GotoTop writes the value. GotoBottom moves the cursor but upstream does **not** write the value (the value is synced on the next move or submit). [field_select.go#L434-L446](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L434-L446)
- FORM-108 MUST: HalfPageUp/Down move by `viewport.height / 2`, clamped to `[0, n-1]`, and never wrap. [field_select.go#L447-L454](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L447-L454) (test `TestSelectPageNavigation`: ctrl+d from the top lands on `Baz`, item 5, with height 10)
- FORM-109 MUST: Next/Submit with a valid cursor turn filtering off, write the value, and validate. On error the field stays (and the title gets the ErrorIndicator). Otherwise it emits NextField. Prev validates too and emits PrevField. Both do nothing when the cursor is out of range (empty filter result). [field_select.go#L470-L492](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L470-L492) (test `TestForm`: `* we're out of hard shells, sorry`)
- FORM-110 MUST: Filter (`/`) turns filtering on and focuses the filter input. SetFilter (`esc` while filtering) leaves filtering. If there are no matches it also clears the filter text and restores all options. ClearFilter (`esc` when not filtering and the filter is non-empty) clears it. [field_select.go#L405-L415](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L405-L415) [field_select.go#L738-L746](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L738-L746)
- FORM-111 MUST: Matching is a case-insensitive substring test on option keys (no diacritic folding). [field_select.go#L749-L752](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L749-L752)
- FORM-112 MUST: When the filter text changes, the cursor resets to 0 and the viewport scrolls to the top, so matches above the old cursor are visible. Otherwise the cursor is clamped to the matches. [field_select.go#L505-L526](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L505-L526) (test `TestSelectFilteringShowsMatchesAboveTheCursor`)
- FORM-113 MUST: The title row shows the filter input while filtering, `"/"+filter` (Description style) when a filter is set but not active and the field is not inline, and the wrapped title otherwise. The ErrorIndicator is appended when there is an error. [field_select.go#L571-L588](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L571-L588)
- FORM-114 MUST: Each option row is the cursor (`SelectSelector`, default `"> "`) or spaces of the same width, followed by the key (wrapped to the width minus frame minus cursor) in Selected/Unselected style. Multi-line keys are supported. [field_select.go#L688-L710](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L688-L710) (test `TestSelect` uses `"Foo\nLine 2"`)
- FORM-115 MUST: The options view pads with blank lines up to `len(all options) - 1`, so the field height stays stable while filtering. [field_select.go#L639-L646](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L639-L646)
- FORM-116 MUST: The viewport scrolls the **minimum** needed to keep the cursor's line range visible. A cursor height of 0 means no scroll. [field_select.go#L670-L686](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L670-L686)
- FORM-117 MUST: Viewport sizing: if height > 0, the viewport height is `max(1, height - title rows - description rows)`. Otherwise it is the height of the options view. The width is the field width if > 0, otherwise the options view width. [field_select.go#L536-L558](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L536-L558)
- FORM-118 MUST: `with_width` updates the viewport width immediately, including on later resizes. [zz_resize_width_test.go#L5-L22](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/zz_resize_width_test.go#L5-L22)
- FORM-119 MUST: Inline mode sets the height to 1, enables Left/Right, disables Up/Down, and renders `PrevIndicator option NextIndicator`. The prev and next indicators are faint at the start and end. `No matches` (placeholder style) is shown when there are no matches. [field_select.go#L242-L252](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L242-L252) [field_select.go#L610-L624](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L610-L624)
- FORM-120 MUST: Inline blur clears the filter and re-selects the stored value. Every blur validates the stored value into `err`. [field_select.go#L284-L293](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L284-L293)
- FORM-121 MUST: `with_keymap` copies the Select keymap and re-applies the inline enabling of Left/Right/Up/Down. [field_select.go#L814-L821](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L814-L821)
- FORM-122 MUST: Key binds are `Up Down Left Right Filter SetFilter ClearFilter Prev Next Submit`, filtered to the enabled ones by the help view. Single-field help reads `↑ up • ↓ down • / filter • enter submit`. [field_select.go#L307-L320](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L307-L320) (test `TestSelect`)
- FORM-123 MUST: `hovered()` returns `(value, true)` for the option under the cursor, or `(zero, false)` when nothing is visible. [field_select.go#L298-L304](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L298-L304)
- FORM-124 MUST: `filtering(true)` (builder) starts in filter mode and focuses the filter. `get_filtering()` reports the current state. [field_select.go#L137-L141](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L137-L141) [field_select.go#L855-L857](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L855-L857)
- FORM-125 MUST: The field width is `Base.Width(width).Height(height)`, applied around title + description + viewport. [field_select.go#L713-L728](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L713-L728)
- FORM-126 MUST: The default theme applies the theme's TextInput styles to the filter input once, when the theme is set. [field_select.go#L802-L807](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L802-L807)
- FORM-127 MUST: Choosing a Select value by equality picks the **first** option equal to the value. [field_select.go#L98-L105](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L98-L105)
- FORM-128 MUST: Accessible Select prints the title (or `Select:`), then the numbered options `N. key`, then prompts `Enter a number between 1 and N: `, or `There is only one option available; enter the number 1:` when there is one option. An empty line takes the default only when one exists (value bound). Validation errors are printed and the prompt repeats. [field_select.go#L760-L792](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L760-L792) (tests `select`, `select default value`, `select no input`, `select single option`)

### 4.9 MultiSelect

- FORM-129 MUST: Defaults: filterable=true, limit=0 (no limit), filter prompt `/`, spinner Line. [field_multiselect.go#L56-L74](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L56-L74)
- FORM-130 MUST: Preselection is the union of the `Option.selected(true)` flags and the options whose value is in the accessor's list. The cursor starts on the first selected option. [field_multiselect.go#L139-L157](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L139-L157) (test `TestForm`: Lettuce and Tomatoes preselected, cursor on Lettuce)
- FORM-131 MUST: Up/Down clamp at the ends (no wrap, unlike Select). While filtering, the plain letters `k`/`j` are typed into the filter. [field_multiselect.go#L387-L404](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L387-L404)
- FORM-132 MUST: Toggle (`space`, `x`) flips the option under the cursor when not filtering. Turning an option on is refused when `limit > 0` and `selected count >= limit`. [field_multiselect.go#L423-L435](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L423-L435)
- FORM-133 MUST: The limit check uses the selected state of the option under the cursor in the **filtered** list. Upstream indexes `options.val[cursor]` (an index bug when a filter is active); the port MUST check the option being toggled (difference to be documented). [field_multiselect.go#L426](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L426)
- FORM-134 MUST: Options are matched to filtered rows by `Key`, not `Value`. Duplicate keys toggle together. [field_multiselect.go#L424-L432](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L424-L432)
- FORM-135 MUST: SelectAll / SelectNone (both `ctrl+a`) work only when `limit <= 0`. If any filtered option is unselected, all filtered options are selected; otherwise all are deselected. Help shows "select all" or "select none" to match. [field_multiselect.go#L436-L456](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L436-L456) [field_multiselect.go#L719-L731](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L719-L731)
- FORM-136 MUST: The value is the selected option values in **option order** (not click order). Each update re-runs the validator into `err`. [field_multiselect.go#L540-L549](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L540-L549)
- FORM-137 MUST: Next/Submit/Prev write the value and validate. On error they stay; otherwise they emit NextField/PrevField. [field_multiselect.go#L457-L470](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L457-L470)
- FORM-138 MUST: Entering filter mode disables Next, Submit and Prev, so Enter while filtering does not advance. SetFilter keys are `enter` and `esc`. [field_multiselect.go#L702-L710](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L702-L710) [keymap.go#L163](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L163)
- FORM-139 MUST: `filterable(false)` disables Filter/SetFilter/ClearFilter when the keymap is applied. `/` is then an ordinary key, and "filter" is left out of the help. [field_multiselect.go#L799-L807](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L799-L807) (test `TestMultiSelectFiltering`)
- FORM-140 MUST: The row is `cursor-or-spaces + (SelectedPrefix|UnselectedPrefix) + key`. Charm theme prefixes: `✓ ` and `• `. Base theme prefixes: `[•] ` and `[ ] `. [field_multiselect.go#L593-L609](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L593-L609) [theme.go#L119-L120](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L119-L120) [theme.go#L166-L167](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L166-L167)
- FORM-141 MUST: When the title is empty, the title view is `""`, so the filter input is **not visible** while filtering an untitled MultiSelect (upstream quirk; keep it, or fix and document). [field_multiselect.go#L562-L565](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L562-L565)
- FORM-142 MUST: When a filter is set but not active, the title view shows the title followed by `"/"+filter`. [field_multiselect.go#L573-L576](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L573-L576)
- FORM-143 MUST: The viewport height is `max(1, height or options view height) - title rows - description rows`. [field_multiselect.go#L495-L515](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L495-L515)
- FORM-144 MUST: Help on a lone field reads `x toggle • ↑ up • ↓ down • / filter • enter submit`. [field_multiselect.go#L261-L285](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L261-L285) (test `TestMultiSelect`)
- FORM-145 MUST: Focus and blur both write the value (and so validate). [field_multiselect.go#L236-L247](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L236-L247)
- FORM-146 MUST: Accessible MultiSelect prints the title (or `Select:`) and `Select up to K options.` (K = limit, or the option count when there is no limit). It then loops: prints `N. ✓ key` for selected options and `N.   key` for others, then `0.   Confirm selection`, and prompts `Enter a number between 0 and N: `. A number toggles that option (refused past the limit with `You can't select more than K options.`). `0` or an empty line confirms, if the value validates. [field_multiselect.go#L686-L777](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_multiselect.go#L686-L777) (tests `multiselect`, `multiselect default value`)

### 4.10 Confirm

- FORM-147 MUST: Defaults: value false, affirmative `Yes`, negative `No`, button alignment centre. [field_confirm.go#L44-L55](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L44-L55)
- FORM-148 MUST: Toggle (`h`, `l`, `left`, `right`) flips the value, unless the negative label is empty. [field_confirm.go#L204-L208](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L204-L208) (test `TestConfirm`)
- FORM-149 MUST: Accept (`y`, `Y`) sets true and emits NextField. Reject (`n`, `N`) sets false and emits NextField. Next/Submit emit NextField and Prev emits PrevField. None of these validate at key time; validation runs on Blur. [field_confirm.go#L201-L222](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L201-L222) [field_confirm.go#L148-L152](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L148-L152)
- FORM-150 MUST: Buttons: the button for the current value uses `FocusedButton` and the other uses `BlurredButton`. With an empty negative label, only the affirmative button renders (focused), and Reject is disabled. [field_confirm.go#L266-L280](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L266-L280)
- FORM-151 MUST: View updates the help for Accept and Reject to show the button labels (`y Yes`, `n No`). [field_confirm.go#L276-L282](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L276-L282)
- FORM-152 MUST: Layout: title + ErrorIndicator, then a newline + description, then (when not inline and a header exists) two newlines. The buttons row is aligned within `max(buttonsWidth, promptWidth)`. [field_confirm.go#L241-L293](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L241-L293)
- FORM-153 MUST: `String()` returns the affirmative or negative label for the current value. [field_confirm.go#L318-L323](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L318-L323)
- FORM-154 MUST: Accessible Confirm prompts `<title or "Choose"> [y/N]`, or `[Y/n]` when the default is true. It accepts `y/yes/n/no` (case-insensitive). An empty line keeps the default. Other input re-prompts with `invalid input. please try again`. [field_confirm.go#L304-L316](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_confirm.go#L304-L316) [accessibility.go#L63-L104](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/accessibility/accessibility.go#L63-L104) (tests `confirm*`)
- FORM-155 MUST: Single-field help reads `←/→ toggle • enter submit`. [huh_test.go#L433](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L433)

### 4.11 Note

- FORM-156 MUST: A Note is skippable by default. It becomes non-skippable when it is the only non-skippable candidate in its group (`Field==FirstField==LastField`). [field_note.go#L41-L50](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L41-L50) [field_note.go#L289-L299](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L289-L299)
- FORM-157 MUST: Prev emits PrevField. Next/Submit emit NextField. **Any other key also emits NextField.** [field_note.go#L197-L205](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L197-L205)
- FORM-158 MUST: The Note has no value (`get_value` → none, `get_key` → `""`) and no error. [field_note.go#L143](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L143) [field_note.go#L302-L305](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L302-L305)
- FORM-159 MUST: View: the `NoteTitle`-styled title, then (if a description exists) `\n` + the wrapped markdown-lite description + `\n`, then (if `next(true)`) `\n` + `Next` button with the `nextLabel` text (default "Next"). All of it is rendered inside the `Card` style at the field width and height. [field_note.go#L221-L242](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L221-L242) (test `TestNote`: stripped view height 7 including help)
- FORM-160 MUST: The description markup supports `_italic_` (SGR 3/23), `*bold*` (SGR 1/22), `` `code` `` (SGR `0;37;40` plus padding spaces, then reset and restore bold/italic), and `\` escapes. The output always ends with SGR 0. [field_note.go#L307-L363](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L307-L363)
- FORM-161 MUST: Inside a code span, upstream copies every rune literally, **including the closing backtick**, so the code span never closes (bug: `escape || codeblock` is checked before the switch). The port MUST fix this so a closing backtick ends the span, and MUST list it as a deliberate difference. [field_note.go#L313-L317](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L313-L317)
- FORM-162 MUST: Accessible Note prints the styled title (if any) and the raw description (if any), and reads no input. [field_note.go#L250-L259](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_note.go#L250-L259)

### 4.12 FilePicker

- FORM-163 MUST: Defaults: Bubbles filepicker with ShowSize off, initialised once (reads the working directory) at construction. [field_filepicker.go#L46-L59](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L46-L59)
- FORM-164 MUST: `current_directory(d)` re-initialises the picker for the new directory. Options are passed straight through: cursor, show_hidden, show_size, show_permissions, file_allowed, dir_allowed, allowed_types. [field_filepicker.go#L62-L147](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L62-L147)
- FORM-165 MUST: When not picking, the field shows the selected path (`SelectedOption` style) or `No file selected.` (placeholder style). [field_filepicker.go#L283-L292](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L283-L292) (test `TestFile`)
- FORM-166 MUST: Open (`l`, `right`, `enter`) when not picking enters picking mode. Picking mode enables the picker navigation keys and makes `zoom()` true, so the group gives the picker its full height. [field_filepicker.go#L210-L215](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L210-L215) [field_filepicker.go#L173-L175](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L173-L175) [field_filepicker.go#L294-L310](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L294-L310)
- FORM-167 MUST: Close (`esc` while picking) and Next (`tab`) leave picking and emit NextField. Prev leaves picking and emits PrevField. [field_filepicker.go#L216-L225](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L216-L225)
- FORM-168 MUST: When the picker selects an allowed file, the value is set, picking ends, and NextField is emitted. Selecting a disallowed file sets the error `"<a, b, and c> files only"` (English list join with Oxford comma). [field_filepicker.go#L229-L240](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L229-L240)
- FORM-169 MUST: Each update starts by clearing the error. [field_filepicker.go#L203](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L203)
- FORM-170 MUST: `with_height(0)` changes nothing. Otherwise the picker height is `h - title rows - description rows - 1` (picker help row). [field_filepicker.go#L413-L427](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L413-L427)
- FORM-171 MUST: `with_theme(nil)` changes nothing. Otherwise the picker styles are mapped from the Focused field styles (Directory, File, Selected, placeholder-based disabled/permission/size, and `No files found.`). [field_filepicker.go#L363-L386](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L363-L386)
- FORM-172 MUST: Accessible FilePicker prompts `<title or "Choose a file:">`. The answer must be a path that can be opened, and must end in one of the allowed types if any are set (otherwise `cannot select: <path>`). The user validator runs last. An empty line keeps the default. [field_filepicker.go#L318-L354](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_filepicker.go#L318-L354) (tests `filepicker*`)

### 4.13 Validation helpers

- FORM-173 MUST: `validate_not_empty()` fails with `input cannot be empty` when the input has fewer than 1 rune. [validate.go#L9-L17](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/validate.go#L9-L17)
- FORM-174 MUST: `validate_min_length(n)` / `validate_max_length(n)` count **runes** (code points, not bytes or cells) and fail with `input must be at least|most N characters long`. [validate.go#L19-L37](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/validate.go#L19-L37)
- FORM-175 MUST: `validate_length(min, max)` applies min, then max. [validate.go#L39-L47](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/validate.go#L39-L47)
- FORM-176 MUST: `validate_one_of(opts...)` fails with `invalid option: <v>` when the value is not in the set. [validate.go#L49-L61](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/validate.go#L49-L61)
- FORM-177 MUST: Accessible Input/Text CharLimit checks count **bytes** (`len(input)`), with the message `Input cannot exceed N characters`. Input checks the limit before the user validator; Text checks it after. (Upstream inconsistency: the port SHOULD count runes and document it.) [field_input.go#L433-L438](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L433-L438) [field_text.go#L429-L438](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L429-L438) (tests `input with charlimit`, `text with limit`)
- FORM-178 MUST: A field's validator runs on its typed value (`String`, `Bool`, `T`, `List[T]`) and returns an optional error message. The form shows only the message string. [form.go#L152](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L152) [group.go#L418](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/group.go#L418)

### 4.14 Keymap

- FORM-179 MUST: The default keymap matches upstream exactly: keys, help text, and which bindings start disabled. [keymap.go#L107-L186](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L107-L186)
- FORM-180 MUST: Input: AcceptSuggestion `ctrl+e`, Prev `shift+tab`, Next `enter`/`tab` (help "enter next"), Submit `enter`. [keymap.go#L110-L115](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L110-L115)
- FORM-181 MUST: Text: Next `tab`/`enter`, NewLine `alt+enter`/`ctrl+j`, Editor `ctrl+e`. [keymap.go#L132-L138](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L132-L138)
- FORM-182 MUST: Select: Up `up,k,ctrl+k,ctrl+p`, Down `down,j,ctrl+j,ctrl+n`, Left/Right `h,left`/`l,right` (disabled), Filter `/`, SetFilter/ClearFilter `esc` (disabled), HalfPage `ctrl+u`/`ctrl+d`, GotoTop `home,g`, GotoBottom `end,G`, Next help "enter select". [keymap.go#L139-L154](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L139-L154)
- FORM-183 MUST: MultiSelect: Toggle `space,x` (help "x toggle"), Up `up,k,ctrl+p`, Down `down,j,ctrl+n` (no ctrl+k/j), SelectAll `ctrl+a`, SelectNone `ctrl+a` (disabled), Next help "enter confirm". [keymap.go#L155-L171](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L155-L171)
- FORM-184 MUST: FilePicker: Open `l,right,enter`, Next `tab` only, Close `esc` (disabled); navigation bindings start disabled. [keymap.go#L116-L131](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L116-L131)
- FORM-185 MUST: Confirm: Toggle `h,l,right,left` (help "←/→ toggle"), Accept `y,Y`, Reject `n,N`. Quit (form-level) is `ctrl+c`. [keymap.go#L109](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L109) [keymap.go#L177-L184](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/keymap.go#L177-L184)
- FORM-186 MUST: Each field keeps its own **copy** of its keymap section, so enabling or disabling a binding in one field does not affect other fields. [field_select.go#L815](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L815) (inferred from Go value semantics of `SelectKeyMap`)
- FORM-187 MUST: Key matching uses the Bubbles `key.Matches` rules, and disabled bindings never match (Bubbles spec).

### 4.15 Themes

- FORM-188 MUST: A theme is a pure function `is_dark -> Styles`. Fields resolve their styles at render time from `theme(has_dark_bg)`, choosing Focused or Blurred by focus state. With no theme, they use Charm. [theme.go#L10-L20](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L10-L20) [field_select.go#L560-L569](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L560-L569)
- FORM-189 MUST: `ThemeBase`: FieldSeparator `"\n\n"`; Focused.Base = left thick border + 1 left padding; Blurred.Base = the same with a hidden border (so focused and blurred fields have the same width); ErrorIndicator and ErrorMessage `" *"`; SelectSelector and MultiSelectSelector `"> "`, with Blurred MultiSelectSelector `"  "`; Next/Prev indicators `→`/`←` with 1 margin, empty when blurred; buttons padded 0×2 with 1 right margin. [theme.go#L99-L136](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L99-L136)
- FORM-190 MUST: `ThemeCharm`, `ThemeDracula`, `ThemeBase16` and `ThemeCatppuccin` use exactly the upstream colors, including the light/dark pairs from `LightDark(is_dark)`. Catppuccin uses Latte on light backgrounds and Mocha on dark ones. [theme.go#L139-L345](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L139-L345)
- FORM-191 MUST: In every built-in theme, Group Title and Description reuse the Focused Title and Description. [theme.go#L183-L184](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L183-L184)
- FORM-192 SHOULD: `ThemeBase16` drops its TextInput cursor/placeholder/prompt foregrounds (the results are discarded, an upstream bug). The port SHOULD reproduce this for golden parity and add a flag for the fixed version. [theme.go#L262-L264](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L262-L264)
- FORM-193 MUST: The focused field is marked by the visible left border `┃`. Tests look for strings such as `┃ Shell?`. [huh_test.go#L132](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L132)
- FORM-194 MUST: Fields, groups and the form track `BackgroundColorMsg.is_dark` on their own and re-resolve the theme on the next render. [field_select.go#L338-L339](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L338-L339)
- FORM-195 SHOULD: The Mojo theme API offers built-in themes as plain functions, and lets users wrap a closure as a theme (`ThemeFunc`). [theme.go#L15-L20](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/theme.go#L15-L20)

### 4.16 Layouts

- FORM-196 MUST: `LayoutDefault` renders the selected group's view, and group width = form width. [layout.go#L31-L39](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L31-L39)
- FORM-197 MUST: `LayoutStack` renders every group's **content** followed by a blank line, then the selected group's footer if it is not empty. Group width = form width. Headers are not rendered. [layout.go#L92-L109](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L92-L109)
- FORM-198 MUST: `LayoutColumns(n)` shows the page of n groups that holds the selected group (`page = index / n`). Their contents are joined horizontally (top-aligned), with the selected group's header above and its footer below. Group width = `w / n` (integer division). [layout.go#L41-L90](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L41-L90)
- FORM-199 MUST: `LayoutGrid(r, c)` pages by `r*c`, fills rows left to right, puts a blank line after each row, and puts the selected group's footer at the end. Group width = `w / c`. [layout.go#L111-L169](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L111-L169)
- FORM-200 MUST: Columns and Grid with an empty visible set render `""`. [layout.go#L69-L71](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L69-L71) [layout.go#L150-L152](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L150-L152)
- FORM-201 SHOULD: Reject `columns <= 0` or `rows <= 0` when the layout is built (upstream would divide by zero; inferred). [layout.go#L46](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/layout.go#L46)

### 4.17 Accessible mode (form-level)

- FORM-202 MUST: The accessible run goes through **every** field of **every** group in order. For each field it calls `init`, `focus` and `run_accessible(w, r)`, then prints an empty line. [form.go#L766-L775](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L766-L775)
- FORM-203 MUST: Upstream ignores errors from `run_accessible`, and hide funcs and skip are not consulted (hidden groups are still asked). The port MUST keep the field-error-ignoring behaviour behind an explicit flag. It SHOULD honour hidden groups; open question Q5. [form.go#L770](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L770)
- FORM-204 MUST: Accessible results are written through the accessor only. The results map is **not** filled, so `form.get(key)` is empty after an accessible run (inferred from code: no `results[...]` writes on that path). [form.go#L759-L778](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L759-L778)
- FORM-205 MUST: `PromptString` prints the prompt, reads one line, runs the validator on the **raw** line (printing the error and re-prompting on failure), and returns `trim(line)` or the default when the trimmed line is empty. [accessibility.go#L131-L165](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/accessibility/accessibility.go#L131-L165)
- FORM-206 MUST: On EOF, `PromptString` prints a newline and returns the default (or `""`) without validating. [accessibility.go#L147-L153](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/accessibility/accessibility.go#L147-L153)
- FORM-207 MUST: `PromptInt` accepts an integer in `[low, high]`, and accepts an empty line when a default exists. The error is `Invalid: must be N` when low == high, otherwise `Invalid: must be a number between L and H`. [accessibility.go#L29-L61](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/accessibility/accessibility.go#L29-L61)
- FORM-208 MUST: Password/None echo mode reads with echo off from a TTY file descriptor (`Password:` prompt). If the input is not a TTY, it returns the error `password asking needs a tty`. [field_input.go#L448-L461](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L448-L461) (test `TestInputPasswordAccessible`)
- FORM-209 MUST: Accessible prompts render the title with the Title style plus 1 right padding. When there is no title, the defaults are `Input:`, `Password:`, `Select:`, `Choose`, `Choose a file:`. [field_input.go#L442-L451](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_input.go#L442-L451)
- FORM-210 SHOULD: Accessible output contains no cursor-movement or redraw sequences, only SGR styling from titles (inferred from the design intent: [form.go#L229-L234](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L229-L234)).

### 4.18 Standalone run vs embedding

- FORM-211 MUST: `field.run()` = `Form(Group(field)).with_show_help(false).run()`. [run.go#L4-L8](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/run.go#L4-L8)
- FORM-212 MUST: An embedded form is driven by the host: call `form.init()` once, forward every message to `form.update`, keep the returned model, and render `form.view()`. The host sees completion through `form.state == Completed` or `Aborted`. [README.md#L414-L462](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/README.md#L414-L462)
- FORM-213 MUST: When embedded, `submit_cmd` and `cancel_cmd` are none by default, so completing or aborting does **not** quit the host program. Hosts MAY set them. [form.go#L74-L75](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L74-L75) [form.go#L707-L708](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L707-L708)
- FORM-214 MUST: The Quit binding on the form aborts the form even when embedded. Hosts that want Ctrl+C for themselves must handle it before forwarding the message (examples do). [form.go#L593-L600](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L593-L600)
- FORM-215 MUST: Hosts can use `help()`, `key_binds()` and `errors()` to draw their own footer when `with_show_help(false)`/`with_show_errors(false)` are set. [form.go#L432-L459](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L432-L459)
- FORM-216 MUST: The embeddable form API is synchronous and single-threaded. Async work happens only through returned Cmds.
- FORM-217 SHOULD: Give the form-level message type a stable public name, so hosts can put it in their own message Variant (Mojo-specific, inferred need).

### 4.19 Rendering edge cases

- FORM-218 MUST: Untitled, undescribed fields render with these heights: Input 1, Confirm 1, FilePicker 1, Note 1, Select 1, MultiSelect 1, Text 6, Group(Input) 1. [huh_test.go#L1189-L1257](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L1189-L1257) (test `TestNoTitleOrDescription`)
- FORM-219 MUST: Every field renders a non-empty title or description when one is set on its own. [huh_test.go#L1259-L1281](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L1259-L1281)
- FORM-220 MUST: Wrapping, width and height measurements are ANSI-aware and wide-character aware (Lip Gloss `Width`/`Height`). Multi-line option keys add to the cursor offset by their real line count. [field_select.go#L631-L636](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L631-L636)
- FORM-221 MUST: Widths below the frame size must not crash. Negative computed widths are clamped to 0 before they reach Bubbles components (inferred hardening: upstream passes `width - frame` without clamping at [field_text.go#L463](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_text.go#L463)).
- FORM-222 MUST: Resizing (`WindowSize`) re-flows all groups when no explicit width or height was set. Explicit sizes are never overridden by resize. [form.go#L570-L591](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/form.go#L570-L591)

### 4.20 Spinner subpackage

- FORM-223 MUST: `Spinner()` defaults: type `Dots`, title `Loading...`, theme `ThemeDefault`. [spinner.go#L159-L167](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L159-L167) (test `TestNewSpinner`)
- FORM-224 MUST: The spinner types are Line, Dots, MiniDot, Jump, Points, Pulse, Globe, Moon, Monkey, Meter, Hamburger and Ellipsis, with frames identical to the Bubbles spinner. [spinner.go#L79-L92](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L79-L92) (tests `TestSpinnerType`, `TestSpinnerDifferentTypes`)
- FORM-225 MUST: `ThemeDefault`: spinner fg `#F780E2`; title fg `#00020A` on light, `#FFFDF5` on dark. [spinner.go#L63-L73](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L63-L73)
- FORM-226 MUST: `with_theme(nil)` changes nothing. On every render, the view sets the spinner style from the theme. [spinner.go#L170-L177](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L170-L177) [spinner.go#L215-L223](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L215-L223) (test `TestSpinnerStyleMethods`)
- FORM-227 MUST: The view is `spinner frame + styled title`. The title is left out when empty, and there is no separator (the title carries its own spacing). [spinner.go#L215-L223](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L215-L223) (test `TestSpinnerView`)
- FORM-228 MUST: `init` requests the background color, starts ticking, and runs the action as a Cmd that yields `done{err}`. Without an action, that Cmd yields nothing. [spinner.go#L180-L192](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L180-L192) (test `TestSpinnerInit`)
- FORM-229 MUST: `done` stores the error and quits. `ctrl+c` interrupts. Every other message goes to the inner spinner (a tick yields the next tick Cmd). [spinner.go#L195-L212](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L195-L212) (test `TestSpinnerUpdate`)
- FORM-230 MUST: `run()` with neither a context nor an action returns success at once. Without a context it uses a background context. An already-cancelled context returns its error before anything is drawn. [spinner.go#L226-L235](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L226-L235) (test `TestSpinnerContextCancellation`)
- FORM-231 MUST: `run()` returns the action's error if there was one, otherwise the program error. Cancelling while running returns `Canceled` (accessible) or `ProgramKilled` (TUI); both are acceptable to callers. [spinner.go#L250-L258](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L250-L258) [spinner_test.go#L176-L184](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner_test.go#L176-L184)
- FORM-232 MUST: `action(f)` wraps a function that returns nothing as one that never fails. `action_with_err` passes the context through. [spinner.go#L129-L144](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L129-L144) (tests `TestSpinnerSimple`, `TestSpinnerWithActionError`)
- FORM-233 MUST: In accessible mode, the spinner checks the dark background only when both streams are terminal files (dark is assumed otherwise). It writes hide-cursor, then `title minus a trailing "..."` + a styled `...`, and runs the action concurrently. It returns on action completion or context cancellation, and **always** writes show-cursor on exit. [spinner.go#L262-L297](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L262-L297)
- FORM-234 MUST: An accessible spinner with a context but no action blocks until the context is cancelled. [spinner.go#L282-L296](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L282-L296) (test `TestSpinnerContextCancellationWhileRunning`)
- FORM-235 MUST: `with_output`/`with_input` set the streams for both modes. Accessible mode defaults to stdout/stdin. [spinner.go#L108-L120](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L108-L120) [spinner.go#L237-L241](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L237-L241)
- FORM-236 SHOULD: The spinner `with_view_hook` is applied to the program view the same way as the Form's (without forcing ReportFocus). [spinner.go#L250-L253](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner.go#L250-L253)

### 4.21 Misc

- FORM-237 MUST: `new_options(values...)` uses `str(value)` as each key. `new_option(key, value)` sets both. `.selected(b)` returns a copy with the flag set. `str(option) == key`. [option.go#L13-L38](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/option.go#L13-L38)
- FORM-238 MUST: `Selector.next`/`prev` saturate at the ends. `set_index` ignores out-of-range indices. `range`/`reverse_range` stop when the callback returns false. [selector.go#L23-L102](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/internal/selector/selector.go#L23-L102)
- FORM-239 MAY: Expose a `CustomField` path so users can implement the `Field` trait (upstream allows any `Field` implementation). Deferred until trait objects are settled.
- FORM-240 MAY: Offer a pluggable filter function (upstream has an `XXX` note asking for one). [field_select.go#L750](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/field_select.go#L750)

## 5. Test plan

### 5.1 Golden files from upstream Go (process; not run here)

Go is not run in this environment, and nothing in the upstream clones may be executed. Golden files
are produced by a separate, controlled step:

1. In a clean checkout of huh at `ffb6a97`, add a `golden_test.go`. It builds each scenario below,
   sends the same message sequence as the matching upstream test (`batchUpdate`/`doAllUpdates`
   helpers from [huh_test.go#L1309-L1343](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L1309-L1343)), and writes `form.View()` raw (ANSI kept) and stripped
   into `testdata/<name>.golden` and `<name>.stripped.golden`.
2. Pin the environment: `TERM=xterm-256color`, no `NO_COLOR`, fixed `hasDarkBg=false` and `true`
   variants, a fixed working directory for FilePicker, and the Lip Gloss color profile forced to
   TrueColor.
3. Commit the golden files into the Mojo repo under `tests/golden/forms/`, with a README that
   records the huh SHA and the Go version.
4. Mojo tests compare byte for byte (raw) and line for line (stripped). Each known upstream bug
   that the port fixes (FORM-133, FORM-161, FORM-066, FORM-192) gets a (README D6: no `.upstream.golden`; only the fixed expectation) and a
   `.fixed.golden`.

Scenarios: every `titleAndDescTests` entry × {empty, title, description}; `TestForm` checkpoints
(5 views); Select/MultiSelect at heights 5 and 10, after `G`, `g`, `ctrl+d`, `ctrl+u`; inline
Select; inline Input at width 40; Confirm with/without negative and every button alignment; Note
with markup; every built-in theme × dark/light for a reference form; every layout (Stack,
Columns(2), Grid(2, 2)) on a 4-group form; dynamic loading spinner frame (clock stubbed > 25 ms).

### 5.2 Unit tests (headless, model-level)

Drive `init`/`update`/`view` directly with synthetic messages; no terminal. Port these upstream
tests one to one:

| Upstream test | Covers |
|---|---|
| `TestForm` [huh_test.go#L28-L278](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/huh_test.go#L28-L278) | Validation blocks progress, group transition, preselection, toggle, typed input, values via accessor |
| `TestInput`, `TestPasteNotDuplicated`, `TestInlineInput` | FORM-080..088, FORM-044 |
| `TestText`, `TestTextExternalEditorHidden` | FORM-098 |
| `TestConfirm` | FORM-148, FORM-155 |
| `TestSelect`, `TestSelectDynamic`, `TestSelectFilteringShowsMatchesAboveTheCursor`, `TestSelectPageNavigation` | FORM-105..117, FORM-059..078 |
| `TestMultiSelect`, `TestMultiSelectFiltering` | FORM-130..144 |
| `TestFile` | FORM-165 |
| `TestHideGroup`, `TestHideGroupLastAndFirstGroupsNotHidden`, `TestEmptyGroup`, `TestEmptyForm`, `TestEmptyGroupIsSkipped`, `TestPrevGroup` | FORM-033..040 |
| `TestNote`, `TestDynamicHelp`, `TestSkip`, `TestGetFocusedField` | FORM-156..159, FORM-047, FORM-042 |
| `TestNoTitleOrDescription`, `TestTitleRowRender`, `TestDescriptionRowRender` | FORM-218, FORM-219 |
| `TestAccessibleForm`, `TestAccessibleFields` (19 cases) | FORM-128, 146, 154, 162, 172, 177, 202, 205..209 |
| `TestSelectWithWidthUpdatesViewportWidth`, `TestMultiSelectWithWidthUpdatesViewportWidth` | FORM-118 |
| spinner: `TestNewSpinner`, `TestSpinnerType`, `TestSpinnerDifferentTypes`, `TestSpinnerView`, `TestSpinnerStyleMethods`, `TestSpinnerInit`, `TestSpinnerUpdate` | FORM-223..229 |

New tests not covered upstream (write them in Mojo first):

- Eval: a stale `UpdateOptions` (old hash) is dropped; a cache hit produces no Cmd; a no-binding fn
  evaluates once (FORM-061..065).
- MultiSelect limit while filtering (FORM-133), SelectAll/None switching (FORM-135), value order
  (FORM-136).
- Select GotoBottom value-sync quirk (FORM-107), wrap-around (FORM-105).
- Note markup: bold/italic/escape/code including the fixed closing backtick (FORM-160/161).
- Layout paging math for Columns/Grid on group index changes (FORM-198/199), and zero/negative
  arguments (FORM-201).
- Unicode: CJK and emoji option keys, titles wrapped at width, combining marks in Input (width via
  Lip Gloss spec); `validate_min_length` counts runes (FORM-174).
- Zero and tiny sizes: form width 1..5, height 1; resize from 120→20 columns (FORM-221/222).
- Keymap isolation between two Selects (FORM-186).
- Results map: stored on next and not on prev; empty after an accessible run (FORM-013, FORM-204).
- Accessible PromptString on EOF (FORM-206); PromptInt bounds messages (FORM-207).

### 5.3 PTY tests

Run these with the shared pty driver from the terminal-layer spec:

- `TestTimeout` (100 ms → `Timeout`) and `TestAbort` (ctrl+c before a cancelled context →
  `UserAborted`) through a real Program, with input set to none and output discarded.
- `TestInputPasswordAccessible`: a non-tty input errors; a pty slave reads `a password\n` with
  echo off, and the output contains `Password:` but not the password.
- Spinner `exercise` matrix (accessible × regular) for `TestSpinnerSimple`,
  `TestSpinnerWithContextAndAction`, `TestSpinnerWithActionError`,
  `TestSpinnerContextCancellation`, `TestSpinnerContextCancellationWhileRunning`
  ([spinner_test.go#L119-L186](https://github.com/charmbracelet/huh/blob/ffb6a97195b4a031925a31cc70c62fc1d309e69d/spinner/spinner_test.go#L119-L186)). Check that hide-cursor and show-cursor appear as a
  pair in accessible output.
- Text external editor: set `EDITOR` to a test script that appends a line; check that the value
  updates and the temp file is removed (FORM-095).
- Standalone `field.run()` end to end for each field type, with scripted keys.
- `TERM=dumb` forces accessible mode (FORM-003).

## 6. Non-goals / deferred, and open questions

### Non-goals / deferred

- Bubbletea-v1 compatibility shims (`compat.Model`): the Mojo program-loop spec decides the view
  type, and the form adapts to it directly.
- `WithProgramOptions` raw passthrough beyond what the Mojo Program supports.
- Windows console specifics, including password reading on Windows.
- SSH serving (`examples/ssh-form`); see the Wish non-goal in PLAN.md.
- Arbitrary `T` for Select/MultiSelect beyond the closed `FieldValue` set (FORM-239).
- Diacritic-insensitive or fuzzy filtering (FORM-240).
- Catppuccin as a dependency: inline the 11 palette colors used per flavour instead.

### Open questions

- Q1 **Binding hashing without reflection.** Is a `BindingSource` trait (content hash of `Binding[T]` cells, with tuples combined) enough for real dynamic forms? Or should dynamic funcs be re-run on every `updateFieldMsg` with output-equality caching? Upstream deep-hashes arbitrary values (FORM-079), and that cannot be reproduced exactly.
- Q2 **Value accessors.** Go writes through `*T` on every keystroke, and dynamic funcs read those live variables. Is a shared `Binding[T]` cell (ArcPointer) acceptable ergonomics, or should dynamic funcs instead receive a read-only `FormValues` view keyed by field key (that would break parity with upstream's "value updated before Next" behaviour)?
- Q3 **Heterogeneous fields.** A closed `Variant` of field types blocks user-defined fields and generic `Select[T]`. Can we rely on Mojo trait objects / existentials at the pinned Mojo version, or do we ship a closed set plus `CustomField` later?
- Q4 **Fix vs reproduce upstream bugs.** These upstream bugs were found: MultiSelect limit index (FORM-133), Note code span never closing (FORM-161), Base16 theme discarding styles (FORM-192), Confirm cache skip (FORM-066), Select GotoBottom not writing the value (FORM-107), byte-based CharLimit in accessible mode (FORM-177), Description not clearing fn on Select/MultiSelect (FORM-067), hidden filter on an untitled MultiSelect (FORM-141). Do we default to "fixed" with `.upstream.golden` kept for reference? **Decided: fix, no upstream goldens (README D6).**
- Q5 **Accessible mode and hidden groups.** Upstream asks every field, including hidden groups and skippable Notes, and never fills the results map (FORM-203/204). Should the port honour hide funcs and fill results?
- Q6 **Async Cmd execution for `*Func`.** Do dynamic funcs run on a worker thread (they may block, like the README's `time.Sleep`/API call), and is `25 ms` measured with a monotonic clock that tests can inject?
- Q7 **Spinner action cancellation.** Go leaks the action goroutine on cancel. Should Mojo join the worker before returning (safer, but it may hang), or detach it?
