# W0.3: replacing stored callbacks (issue #118)

Mojo 1.2 cannot store a function value in a struct field or `Optional`
(`docs/learnings.md`). Upstream Charm APIs lean on callbacks.

## Decision: closed enums plus data

A callback option is a small `Copyable, Movable` struct
`{kind: UInt8, payload...}` with comptime kind constants and a method that
evaluates it (`TreeStyleFn.style_for`, `Validator.check`, `Options.time_fixed`).
A new behaviour is a new kind; goldens and upstream tests decide which kinds
exist. Reference port: `Validator` in `src/bubbles/textinput.mojo` (CMP-TI-029).

## Rejected

- **Trait objects / generics:** cross-module instantiations corrupt values on
  this toolchain (`w0-2-commands-callbacks-threads.md`).
- **Message-based hooks:** changes API shape. Remains the documented fallback
  for tea apps needing arbitrary logic (model emits a request, app answers).
- **Wait for a toolchain upgrade:** revisit when stored callables land; the
  data types can then gain a `custom` kind.

## Follow-ups

textarea prompt/line styles (CMP-TA-009), viewport gutter/style (CMP-VP-016,
020), progress colours (CMP-PRG-014), tree enumerators/indenters (CMP-TREE-007,
011), list delegate/filter (CMP-LST-040..045), log time/caller/handler,
pflag/cobra usage callbacks.

## tea callback options (#126)

Audit result: the only user-callback program option is `WithFilter`, held as
`MsgFilter` (`tui.tea.filters`) and stored in `ProgramOptions.filter` via
`with_filter`. Every other `With*` option is plain data; `WithContext` stays
app-owned (thread spawning, W0.2). Arbitrary filter logic remains the
concrete-loop callable or a future `custom` kind.
