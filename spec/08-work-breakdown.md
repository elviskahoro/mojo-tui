# 08 - Work breakdown for Gas City

Tasks small enough for one agent session each, ordered by dependency. Each task lists
the spec sections it covers (`00 §4.1` means 00-terminal.md, section 4.1). It is done
when every MUST requirement in those sections has a passing test, every SHOULD is
implemented or has a tracked issue, and CI is green.

Rules for every task:
- Write new code; read upstream only for behaviour (PLAN.md, Licensing).
- Each requirement ID appears in the name or docstring of a test that checks it, so
  `grep -r TERM-042 tests/` finds its test.
- Golden-file tests compare bytes exactly against the committed goldens (README.md, Golden
  files). Missing goldens are listed in the task's PR, not faked.
- Deviations from upstream (README.md D6) are tested against the fixed expectation only; the
  task replaces the upstream golden with the fixed one and says so in its PR.
- Owner decisions in README.md (D1-D16) override spec prose where they conflict.
- Pty tests run under `script -qc` or a pty driver (PLAN.md, Testing).

## Wave 0: scaffold and decisions

| ID | Task | Depends on | Covers | Done when |
|---|---|---|---|---|
| W0.1 | Repo scaffold: `pixi.toml` + lock, repo `elviskahoro/tui`, package `tui` with modules `term style tone tea bubbles huh log pflag cobra fang` (D14), latest stable Mojo pinned, RWX config from `.rwx/tui-landscape.yml`, README crediting Charm (MIT), cobra (Apache-2.0) and pflag (BSD-3-Clause) | none | PLAN.md | `pixi run test` runs an empty suite on RWX |
| W0.2 | Spike: commands, callbacks and threads (D1 decided; D2, D4). Counter and countdown on the closed message union; check that Mojo can store escaping closures; prove a thread-safe message queue with input, ticker and command threads | W0.1 | README D1, D2, D4; 02 §3; 03 §3; 09 §3 | Decision doc merged; API sketches in 02/03/09 updated |
| W0.3 | Spike: width tables (D5). Generate Mojo tables from the Unicode data and compare with x/ansi output on a corpus | W0.1 | 00 §4.11; 01 §4.15 | Decision doc; corpus checked in |
| W0.4 | Copy the goldens committed in this spec repo (README.md, Golden files) into the new repo and extend the generator for any scenario a task finds missing | W0.1 | every §5 | Goldens present in `tui`; generator runs on RWX |
| W0.5 | Clone and pin the uncloned dependencies (README, Dependencies not cloned) and add notes to the affected specs | none | README | Specs updated; *(inferred)* tags removed where confirmed |

## Wave 1: terminal layer (00)

| ID | Task | Depends on | Covers |
|---|---|---|---|
| W1.1 | Console: raw mode via libc FFI, TTY detection, size, restore on every exit path | W0.1 | 00 §4.1, §4.2 |
| W1.2 | Cancelable reader (poll-based, so the input thread can be stopped; D4) | W1.1 | 00 §4.3 |
| W1.3 | Input decoder: control chars, CSI/SS3, xterm keys | W1.2 | 00 §4.4, §4.5 |
| W1.4 | Kitty keyboard protocol | W1.3 | 00 §4.6 |
| W1.5 | Mouse, paste, focus, colour-scheme events | W1.3 | 00 §4.7, §4.8 |
| W1.6 | Terminal replies (OSC/DCS/CSI/APC) | W1.3 | 00 §4.9 |
| W1.7 | Mode encoders | W0.1 | 00 §4.10 |
| W1.8 | Cell, line and buffer model; ANSI string to cells | W0.3 | 00 §4.11-§4.13 |
| W1.9 | Renderer: core diff and cursor movement | W1.8 | 00 §4.14, §4.15 |
| W1.10 | Renderer: inline vs fullscreen, resize, drift; then scroll optimisation | W1.9 | 00 §4.16, §4.17 |
| W1.11 | Screen: alt screen, cursor, synchronized output, flush, tab stops | W1.9, W1.7 | 00 §4.18, §4.19 |

Windows support (00 §4.20) is deferred.

## Wave 2: colour and style (07, 01)

| ID | Task | Depends on | Covers |
|---|---|---|---|
| W2.1 | Tone palette, lookups, groups, and the tone CLI (D9) | W0.1 | 07 all |
| W2.2 | Colour values, parsing, utilities, blending | W0.1 | 01 §4.1-§4.3 |
| W2.3 | Background detection, profiles, downsampling | W2.2, W0.5 | 01 §4.4, §4.5 |
| W2.4 | Style value semantics, getters, inherit | W2.2 | 01 §4.6-§4.8 |
| W2.5 | Render pipeline and SGR emission | W2.4, W0.3 | 01 §4.9, §4.10 |
| W2.6 | Borders, padding, margin, alignment, height | W2.5 | 01 §4.11-§4.13 |
| W2.7 | Join, place, width, truncation, wrapping | W2.5 | 01 §4.14, §4.15 |
| W2.8 | Canvas, layers, compositing | W2.7, W1.8 | 01 §4.16 |
| W2.9 | Table, list and tree subpackages; port the upstream goldens | W2.6, W2.7 | 01 §4.17-§4.19 |
| W2.10 | Wire tone keys into `style.Color`; add the `monokai_spectrum` palette as the default (README D8) | W2.1, W2.2 |07 Integration with styles, TONE-063 |

## Wave 3: runtime (02)

| ID | Task | Depends on | Covers |
|---|---|---|---|
| W3.1 | Model lifecycle, event loop, send/quit/kill/wait | W0.2, W1.2 | 02 §4.1, §4.2 |
| W3.2 | Commands: batch, sequence, tick, every | W3.1 | 02 §4.3 |
| W3.3 | Headless test harness (in-memory input/output); comes before the rest of this wave | W3.1 | 02 §4.15 |
| W3.4 | Signals, resize, window size; exec, suspend, resume | W3.1, W1.1 | 02 §4.4, §4.5 |
| W3.5 | Panic handling and cleanup (D7); program options; filters | W3.1 | 02 §4.6-§4.8 |
| W3.6 | Input translation; clipboard, colour and terminal queries | W3.1, W1.3-W1.6 | 02 §4.9, §4.10 |
| W3.7 | View to terminal; insert-above (`Println`); frame rate and idle parking | W3.1, W1.11 | 02 §4.11-§4.13 |
| W3.8 | Logging and tracing hooks | W3.1 | 02 §4.14 |
| W3.9 | Examples: counter, countdown, fullscreen, inline | W3.7 | PLAN.md build order step 3 |

## Wave 4: components (03)

All tasks depend on W3.2, W3.3 and W2.7, plus the extra dependencies listed.

| ID | Task | Depends on | Covers |
|---|---|---|---|
| W4.1 | Shared contract and the component message union | W0.2 | 03 §4.0 |
| W4.2 | key, help, runeutil, memoization | W4.1 | 03 §4.1-§4.4 |
| W4.3 | cursor, spinner, timer, stopwatch | W4.1 | 03 §4.5-§4.8 |
| W4.4 | progress (needs harmonica, W0.5), paginator | W4.1 | 03 §4.9, §4.10 |
| W4.5 | viewport | W4.2 | 03 §4.11 |
| W4.6 | textinput | W4.2, W4.3 | 03 §4.12 |
| W4.7 | textarea | W4.6, W4.5 | 03 §4.13 |
| W4.8 | table | W4.5 | 03 §4.14 |
| W4.9 | list (needs fuzzy, W0.5); spike on the delegate result first | W4.4, W4.6 | 03 §4.15 |
| W4.10 | filepicker, tree | W4.5 | 03 §4.16, §4.17 |

## Wave 5: forms, log, CLI (04, 05, 06, 09, 10)

| ID | Task | Depends on | Covers |
|---|---|---|---|
| W5.1 | Log: levels, options, record assembly, the three formatters | W2.5 | 05 §4.1-§4.6 |
| W5.2 | Log: fields, sub-loggers, concurrency, caller, timestamp, global logger, adapters | W5.1 | 05 §4.7-§4.12 |
| W5.3 | Forms: Form, Group, lifecycle, navigation, rendering | W4.2 | 04 §4.1-§4.4 |
| W5.4 | Forms: dynamic evaluation and the `Binding[T]` design | W5.3 | 04 §4.5 |
| W5.5 | Forms: Input, Text, Confirm, Note fields | W5.3, W4.6, W4.7 | 04 §4.6, §4.7, §4.10, §4.11 |
| W5.6 | Forms: Select, MultiSelect, FilePicker fields | W5.3, W4.10 | 04 §4.8, §4.9, §4.12 |
| W5.7 | Forms: validation, keymap, themes, layouts, accessible mode, standalone vs embedded, spinner | W5.5, W5.6 | 04 §4.13-§4.21 |
| W5.8 | pflag: FlagSet, defining, lookup, normalization, ordering, merging; shared `Binding[T]` (D15) | W0.1 | 10 §4.1-§4.5, §4.24 |
| W5.9 | pflag: parser (long, shorthand clusters incl. D12, unknown-flag policies, errors, parse_all) | W5.8 | 10 §4.6-§4.12 |
| W5.10 | pflag: Value trait and every built-in value kind; typed getters | W5.8 | 10 §4.13-§4.20, §4.23 |
| W5.11 | pflag: usage formatting; process-global set | W5.10 | 10 §4.21, §4.22 |
| W5.12 | cobra: command fields, tree, execute, finder (fixed for D12), run chain, persistent flags | W5.9 | 09 §4.1-§4.6, §4.20 |
| W5.13 | cobra: positional validators, required flags, flag groups, suggestions, context, writers | W5.12 | 09 §4.7, §4.8, §4.10-§4.12 |
| W5.14 | cobra: default help/usage/version rendering, the `help` command, template subset (D9) | W5.12, W5.11 | 09 §4.9, §4.13 |
| W5.15 | cobra: completion command, `__complete` engine, active help, flag annotations | W5.13 | 09 §4.14-§4.16, §4.18 |
| W5.16 | cobra: bash v1/v2, zsh, fish, powershell scripts (adapted, Apache-2.0 headers kept) | W5.15 | 09 §4.17 |
| W5.17 | Shared roff writer (D13); cobra man and markdown/rest/yaml doc generators | W5.12 | 09 §4.19 |
| W5.18 | fang: execute wiring, version, help layout, errors, colour schemes | W5.14, W2.6, W2.10 | 06 §4.1, §4.2, §4.6-§4.9 |
| W5.19 | fang: single man page via the shared roff writer, completions wiring, signals | W5.18, W5.16, W5.17 | 06 §4.3-§4.5 |

06 §4.10 is now the subset of 09/10 that fang's goldens exercise; it is satisfied by W5.8-W5.15.

## Parallelism

After W0, waves 1 and 2 run in parallel (they only meet at W2.8). W5.1 and the pflag/cobra
chain (W5.8-W5.17) can start as soon as their dependencies land, without waiting for waves 3
or 4. The longest chain is
W0.2 → W3.1 → W3.2 → W4.1 → W4.2 → W4.6 → W4.7 → W5.5 → W5.7 (nine tasks).
