# Spec: a Charm-style TUI stack in Mojo

Implementable spec for a from-scratch Mojo port of the Charm TUI libraries, written to
be handed to Gas City as work. It expands the kickoff plan in [`../PLAN.md`](../PLAN.md).
Each file lists numbered requirements (MUST/SHOULD/MAY). Every requirement links to the
upstream Go source or test that pins the behaviour, at the commits below.

> **Vendored snapshot (task W0.5, 2026-11-18).** This file, `00-terminal.md`, `01-style.md`
> and `03-components.md` are vendored into the port repo (`elviskahoro/tui`, `spec/`) from
> `SanhedrinTech/bristol-ventures@309e712a129401063d1f7bf742498f2386f1c5d6`
> (`projects/tui-landscape/spec/`) with the W0.5 dependency pins and source confirmations
> applied. bristol-ventures remains the source of truth (D14). The other spec files are not
> vendored because W0.5 did not change them.

## Upstream sources

Read 2026-11-17 (cobra and pflag 2026-11-18) from shallow clones of each default branch. Only source and tests were
read; no upstream code was run.

| Repo | Commit | Spec | Prefix | Reqs |
|---|---|---|---|---|
| [ultraviolet](https://github.com/charmbracelet/ultraviolet) | `a45b7c86333f9dfedb95f81064e80259b02937f0` | [00-terminal.md](00-terminal.md) | `TERM-` | 193 |
| [lipgloss](https://github.com/charmbracelet/lipgloss) | `a79c946156da0e2998027c6c208d0828e9661f8e` | [01-style.md](01-style.md) | `STY-`, `STY-TBL-`, `STY-LST-`, `STY-TREE-` | 187 |
| [bubbletea](https://github.com/charmbracelet/bubbletea) | `6b30ecf3280d88d949dcc916bb91fc5e9d56f667` | [02-runtime.md](02-runtime.md) | `RT-` | 162 |
| [bubbles](https://github.com/charmbracelet/bubbles) | `1deada954e6eead9c054837f1cd3d669e912cd4d` | [03-components.md](03-components.md) | `CMP-<NAME>-` | 354 |
| [huh](https://github.com/charmbracelet/huh) | `ffb6a97195b4a031925a31cc70c62fc1d309e69d` | [04-forms.md](04-forms.md) | `FORM-` | 240 |
| [log](https://github.com/charmbracelet/log) | `394fd9b15aba02cf7dd118b345248855174a90a4` | [05-log.md](05-log.md) | `LOG-` | 153 |
| [fang](https://github.com/charmbracelet/fang) | `e4b230db8d1536e25c644d19431e777d1e209b69` | [06-cli.md](06-cli.md) | `CLI-` | 114 |
| [tone](https://github.com/charmbracelet/tone) | `cebf5ba72409dd71f8507d5808a92047e591e099` | [07-tone.md](07-tone.md) | `TONE-` | 36 |
| [cobra](https://github.com/spf13/cobra) (not Charm; fang's command layer) | `adbc8813901bba65827259daa8e22ff94ec1f30e` | [09-cobra.md](09-cobra.md) | `COB-` | 217 |
| [pflag](https://github.com/spf13/pflag) (not Charm; cobra's flag parser) | `d77ebfaebd65f3d860d1351b6b4b01827e54e8e5` | [10-pflag.md](10-pflag.md) | `FLG-` | 192 |

Work breakdown for Gas City: [08-work-breakdown.md](08-work-breakdown.md).

Each spec has the same sections: scope, concepts (Go → Mojo), Mojo API sketch,
requirements, test plan, and non-goals with open questions. Text marked *(inferred)*
was not read directly from the source.

## Layering

```mermaid
flowchart BT
  tone["tone<br/>palette"]
  term["00 terminal<br/>(ultraviolet)"]
  style["01 style<br/>(lipgloss)"]
  rt["02 runtime<br/>(bubbletea)"]
  cmp["03 components<br/>(bubbles)"]
  forms["04 forms<br/>(huh)"]
  log["05 log"]
  cli["06 cli<br/>(fang)"]
  tone --> style
  term --> rt
  style --> rt
  rt --> cmp
  style --> cmp
  cmp --> forms
  style --> log
  pflag["10 pflag"]
  cobra["09 cobra"]
  pflag --> cobra
  cobra --> cli
  style --> cli
  tone --> cli
```

`tone` has no dependency on Lip Gloss; `style` converts a tone key into its own `Color`
(07-tone.md §3), so there is no cycle.

## Cross-cutting decisions

Owner decisions (2026-11-18) unless marked *default*. **Where any spec file disagrees with this
table, this table wins**; the affected spec sections are annotated but not all prose was
rewritten.

| # | Decision | Choice | Affects |
|---|---|---|---|
| D1 | Message type without `any` | One closed `Variant`: terminal events + all component messages + one app-defined type. Third-party components wrap their messages inside the app type. | RT, CMP, FORM, LOG |
| D2 | Commands and callbacks | *Default:* commands are data (`tick`, `emit`, `batch`, `sequence`, `effect`). Closures only where Mojo can store them; otherwise non-capturing `fn` pointers with explicit state (09-cobra.md §3). Spike W0.2 confirms. | RT, CMP, STY, FORM, COB |
| D3 | View output | *Default:* a string view composed by `style`, diffed into the cell buffer by the renderer (the upstream design). | TERM, RT, STY |
| D4 | Concurrency | Threads, mirroring Go's goroutines: one thread runs the message loop (the only one that touches the model); separate threads for the input reader, signal handling, the renderer ticker, and each running command, all posting into a thread-safe message queue. Shared terminal state (`TerminalScreen`, logger writers) is mutex-guarded. Pending commands at exit are abandoned. Replaces the poll-reactor design in 00 and 02. | TERM, RT, LOG, FORM |
| D5 | Unicode width | One width function backed by Mojo tables generated from Unicode data, pinned to one Unicode version. No C library. | TERM, STY, CMP |
| D6 | Upstream bugs | Fix them. Tests assert only the fixed behaviour; no `.upstream.golden` files are kept. Each fix is marked "Deviation" in its spec. | all |
| D7 | Panics and cleanup | *Default:* restore the terminal on every normal and error exit path, plus a best-effort abort hook. Mojo cannot catch `abort()`. | TERM, RT |
| D8 | Default colours | Dark-first. Default themes (forms, CLI help, log levels, component styles) use the Monokai Pro Filter Spectrum palette below. Light/dark resolved eagerly (`light_dark`). Charmtone stays available via `tone`. | STY, CMP, FORM, LOG, CLI |
| D9 | Scope of v0 | Everything specified here: terminal, style, tone (including its CLI), runtime, components, forms, log, cobra (including custom help/usage templates, doc generators and per-command man pages), pflag and fang. Nothing in 09-cobra.md is "phase 2" any more. | all |
| D10 | Platforms | Linux and macOS. Windows (00 §4.20, cobra's mousetrap) is deferred. | TERM, COB |
| D11 | Python-facing API | Not in v0 (tracked as a GitHub issue). | all |
| D12 | Short flags with a no-value default | Follow current pflag: `-v file.txt` passes `file.txt` as the flag's value. The cobra command finder MUST agree (fix its old assumption, D6). | FLG, COB |
| D13 | Man pages | One shared roff writer; fang's single page and cobra's per-command pages both use it. Take whichever upstream behaviour is simpler in Mojo where they differ. | CLI, COB |
| D14 | Toolchain and home | New repo `elviskahoro/tui`, package `tui` (`tui.term`, `tui.style`, `tui.tone`, `tui.tea`, `tui.bubbles`, `tui.huh`, `tui.log`, `tui.pflag`, `tui.cobra`, `tui.fang`). Mojo pinned to the latest stable release at repo creation via `pixi.lock`. This spec stays here as the source of truth. | all |
| D15 | Bindings (`StringVar(&x)`, huh `Value(&x)`) | *Default:* one shared `Binding[T]` cell type used by forms and pflag (04 §4.5, 10 §3). | FORM, FLG |
| D16 | Golden files | Generated now from the pinned Go sources on RWX and committed under `goldens/` (see Golden files). | all |

## Default palette (D8)

Monokai Pro, Filter Spectrum. Values accepted as-is by the owner (2026-11-18).

| Role | Hex | Typical use |
|---|---|---|
| background | `#222222` | full-screen background, if set |
| foreground | `#f7f1ff` | body text |
| red | `#fc618d` | errors, `ERROR` level, invalid input |
| orange | `#fd9353` | warnings, `WARN` level |
| yellow | `#fce566` | highlights, selected values |
| green | `#7bd88f` | success, `INFO` level, confirm "yes" |
| blue | `#5ad4e6` | titles, links, focused borders, `DEBUG` level |
| purple | `#948ae3` | accents, cursor, active field |
| dimmed | `#8b888f` | help text, placeholders, descriptions |
| gray | `#69676c` | blurred borders, disabled items |

These replace upstream's charmtone defaults in the default themes. Task W2.10
adds them as a `tone` palette named `monokai_spectrum`, and W5.7/W5.9/W5.1 use it as the
default theme.

## Golden files

Go can't run in the environment where this spec was written. Upstream already ships
golden files for lipgloss table/list/tree, bubbles help/progress/viewport/table/tree,
bubbletea and fang; copy them with credit (MIT). New goldens are generated by a small Go
program run at the pinned commits on another machine (each spec's §5 says how). Store
generated files under `testdata/golden/<pkg>/` with the generator commit recorded.

## Dependency pins (W0.5)

Formerly "Dependencies not cloned". All five packages were cloned and pinned on
2026-11-18 (task W0.5); the pinned checkouts live in this repository as git submodules
under `upstream/`. Each pin is the exact version the pinned upstream consumers require
in their `go.mod` files, so the port reproduces the behaviour the specs cite.

| Repo | Pinned commit | Version | Required by | Affects |
|---|---|---|---|---|
| [charmbracelet/x](https://github.com/charmbracelet/x) | `faa4adf95555331dfb439b716cc83767ecdadeb4` | `ansi/v0.11.9` | ultraviolet, bubbles (`x/ansi` v0.11.9); lipgloss (`x/ansi` v0.11.8); all three (`x/term` v0.2.2, `x/termios` v0.1.1) | 00 §1, §4.1-§4.3, §4.11; 01 §1, §4.4, §4.5, §4.15 |
| [clipperhouse/displaywidth](https://github.com/clipperhouse/displaywidth) | `b6da6e784d7796398607efa9883b4d9f6e7be509` | v0.11.0 | lipgloss, bubbles (indirect), ultraviolet (indirect) | 01 §4.11 (STY-146), §4.15 (STY-176); D5 |
| [charmbracelet/colorprofile](https://github.com/charmbracelet/colorprofile) | `d085584efb48f2ad470e96cd0f3dcb8cc68a034b` | v0.4.3 | lipgloss, ultraviolet; bubbles (indirect) | 01 §4.4 (STY-038), §4.5 (STY-050, STY-051) |
| [charmbracelet/harmonica](https://github.com/charmbracelet/harmonica) | `5ae57d3f7a21232590cc173f92e2f27eeab6ec43` | v0.2.0 | bubbles | 03 §4.9 (CMP-PRG-009) |
| [sahilm/fuzzy](https://github.com/sahilm/fuzzy) | `8aadc77d46cf09f5dc529d41358a94a24516c0b6` | v0.1.3 | bubbles | 03 §4.15 (CMP-LST-017) |

Notes from reading the pinned sources (details in the affected spec files):

- `x/ansi` lives in the `charmbracelet/x` monorepo together with `x/term`, `x/termios`
  and the other `x/*` packages; there is no standalone `charmbracelet/x/ansi` repository.
  The pin above is the `ansi/v0.11.9` tag commit; lipgloss requires v0.11.8, whose delta
  is reachable in the same clone.
- The cancelable reader behind ultraviolet/lipgloss terminal queries is
  `github.com/muesli/cancelreader` v0.2.2 (wrapped by `uv.NewCancelReader`), not
  `x/cancelreader`; ultraviolet's own input thread reads through its `pollReader`
  abstraction (epoll on Linux, kqueue with select fallback on macOS/BSD, select
  elsewhere). 00-terminal.md §1 is corrected accordingly. `muesli/cancelreader` is not
  pinned here (query-only dependency; no spec section ports its internals).
- rivo/uniseg (v0.4.7, Unicode 15) remains a lipgloss dependency, but x/ansi's default
  grapheme width path delegates cluster width to displaywidth v0.11.0 (uax29 v2.7.0
  segmentation; its test suite exercises Unicode 16.0 properties). For D5 the Mojo
  tables should target one Unicode version; see 01-style.md Q1/Q8.

## Open questions

Owner decisions are in the Cross-cutting decisions table (D1-D16). Also decided 2026-11-18:
log time formats use Go reference-time layouts (05-log.md Q1); cobra and pflag are ported in
full and fang sits on them; cobra's completion scripts are adapted under Apache-2.0
(09-cobra.md, 10-pflag.md, 06-cli.md Q1-Q2).

The remaining questions in each spec's §6 are technical and are settled by the spikes in
08-work-breakdown.md (W0) or by the implementing task, guided by the decisions above.
Rows marked *default* can be overturned by a spike result.
