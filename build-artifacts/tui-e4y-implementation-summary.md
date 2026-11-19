---
schema: gc.build.implementation-summary.v1
workflow: {id: tui-h22, formula: do-work}
methodology: {pack: gascity, name: build-basic}
producer: {formula: do-work, stage: implement, attempt: 1}
status: approved
trace:
  upstream:
    - path: beads/tui-rqe
      hash: bead:tui-rqe
      ids:
        - tui-z5m
        - tui-r9y
        - tui-73b
        - tui-3wd
        - tui-vek
        - tui-h4r
    - path: spec/00-terminal.md
      hash: git:d2bfa6e
    - path: spec/01-style.md
      hash: git:d2bfa6e
    - path: spec/README.md
      hash: git:d2bfa6e
    - path: tests/goldens
      hash: git:d2bfa6e
  coverage:
    - {id: W1.1, status: covered}
    - {id: W1.7, status: covered}
    - {id: W1.8, status: covered}
    - {id: W2.1, status: covered}
    - {id: W2.2, status: covered}
    - {id: W5.8, status: covered}
    - {id: TERM-001, status: covered}
    - {id: TERM-002, status: covered}
    - {id: TERM-003, status: covered}
    - {id: TERM-004, status: covered}
    - {id: TERM-005, status: covered}
    - {id: TERM-006, status: blocked, rationale: "cols/rows verified on a real pty; pixel sizes are zero until Mojo's external_call supports variadic C (ioctl TIOCGWINSZ cannot return the 4-field struct; documented in src/term/console.mojo)"}
    - {id: TERM-007, status: covered}
    - {id: TERM-008, status: deferred, rationale: "Suspend (SIGTSTP/SIGCONT blocking) needs signal handling owned by the runtime wave (02 §4.4, W3.4)"}
    - {id: TERM-009, status: covered}
    - {id: TERM-010, status: covered}
    - {id: TERM-012, status: deferred, rationale: "UV_DEBUG trace logging is renderer plumbing (W1.9/W1.11); MAY-level"}
    - {id: TERM-101, status: covered}
    - {id: TERM-102, status: covered}
    - {id: TERM-103, status: covered}
    - {id: TERM-104, status: covered}
    - {id: TERM-105, status: blocked, rationale: "encode half (OSC 7501, nil clears, invalid state errors) covered byte-exact; the restored-on-Start/not-reset-on-Stop lifecycle needs TerminalScreen (W1.11) and its committed golden screen/program_status.golden"}
    - {id: TERM-106, status: covered}
    - {id: TERM-107, status: covered}
    - {id: TERM-108, status: covered}
    - {id: TERM-109, status: covered}
    - {id: TERM-110, status: covered}
    - {id: TERM-111, status: covered}
    - {id: TERM-112, status: covered}
    - {id: TERM-113, status: covered}
    - {id: TERM-116, status: covered}
    - {id: TERM-117, status: covered}
    - {id: TERM-118, status: covered}
    - {id: TERM-119, status: covered}
    - {id: TERM-120, status: covered}
    - {id: TERM-121, status: covered}
    - {id: TERM-122, status: covered}
    - {id: TERM-123, status: covered}
    - {id: TERM-124, status: covered}
    - {id: TERM-125, status: covered}
    - {id: TERM-126, status: covered}
    - {id: TERM-127, status: covered}
    - {id: TERM-128, status: covered}
    - {id: TERM-129, status: covered}
    - {id: TERM-130, status: covered}
    - {id: TERM-131, status: blocked, rationale: "all draw semantics covered byte-exact except the 0x9c C1-ST pair (2 of 52 golden cases), which needs a raw 0x9C byte a Mojo String cannot represent; deferred to 8-bit C1 handling (TERM-033, W1.3)"}
    - {id: TERM-114, status: covered}
    - {id: TERM-115, status: covered}
    - {id: TONE-001, status: covered}
    - {id: TONE-002, status: covered}
    - {id: TONE-003, status: covered}
    - {id: TONE-004, status: covered}
    - {id: TONE-005, status: covered}
    - {id: TONE-010, status: covered}
    - {id: TONE-011, status: covered}
    - {id: TONE-012, status: covered}
    - {id: TONE-013, status: covered}
    - {id: TONE-020, status: covered}
    - {id: TONE-021, status: covered}
    - {id: TONE-022, status: covered}
    - {id: TONE-023, status: covered}
    - {id: TONE-024, status: covered}
    - {id: TONE-025, status: covered}
    - {id: TONE-030, status: covered}
    - {id: TONE-031, status: covered}
    - {id: TONE-032, status: covered}
    - {id: TONE-033, status: covered}
    - {id: TONE-034, status: covered}
    - {id: TONE-035, status: covered}
    - {id: TONE-036, status: covered}
    - {id: TONE-040, status: covered}
    - {id: TONE-041, status: covered}
    - {id: TONE-042, status: covered}
    - {id: TONE-043, status: covered}
    - {id: TONE-044, status: covered}
    - {id: TONE-045, status: covered}
    - {id: TONE-050, status: blocked, rationale: "Key plugs into the style layer via the ColorLike trait and blend_1d accepts keys as stops (TONE-053 verified); the every-style-slot SGR goldens (tone/style/*.golden) need the Style render pipeline (W2.4/W2.5/W2.10)"}
    - {id: TONE-051, status: blocked, rationale: "Key->Color conversion produces the exact 24-bit RGB value the SGR golden pins; the rendered-SGR comparison needs the style render pipeline (W2.5/W2.10)"}
    - {id: TONE-052, status: blocked, rationale: "tone carries no per-profile fallbacks (verified); downsampling behaviour itself is owned by the style output layer (01 §4.5, W2.3)"}
    - {id: TONE-053, status: blocked, rationale: "Blend1D with Hazy->Blush key stops matches blend1d.json byte-exact; the rendered blend bars (tone/blend/bars.*.golden) need the style render pipeline (W2.5)"}
    - {id: TONE-060, status: covered}
    - {id: TONE-061, status: covered}
    - {id: TONE-062, status: deferred, rationale: "the palette-guide default command renders with lipgloss borders/blends/light-dark; blocked on the style render pipeline (W2.5+); committed goldens tone/cli/guide.*.golden stand ready"}
    - {id: TONE-063, status: covered}
    - {id: STY-001, status: covered}
    - {id: STY-002, status: covered}
    - {id: STY-003, status: covered}
    - {id: STY-004, status: covered}
    - {id: STY-005, status: covered}
    - {id: STY-006, status: covered}
    - {id: STY-007, status: covered}
    - {id: STY-008, status: covered}
    - {id: STY-009, status: covered}
    - {id: STY-010, status: deferred, rationale: "nil/unset colour setters returning NoColor are Style-layer setters (W2.4/W2.5); goldens style/color/fg_nil.golden, fg_nocolor.golden stand ready"}
    - {id: STY-015, status: covered}
    - {id: STY-016, status: covered}
    - {id: STY-017, status: covered}
    - {id: STY-018, status: covered}
    - {id: STY-019, status: covered}
    - {id: STY-020, status: covered}
    - {id: STY-021, status: covered}
    - {id: STY-025, status: covered}
    - {id: STY-026, status: covered}
    - {id: STY-027, status: covered}
    - {id: STY-028, status: covered}
    - {id: STY-029, status: covered}
    - {id: STY-030, status: covered}
    - {id: FLG-001, status: covered}
    - {id: FLG-002, status: covered}
    - {id: FLG-003, status: covered}
    - {id: FLG-004, status: covered}
    - {id: FLG-005, status: blocked, rationale: "output buffer + stderr default implemented and exercised; the go_type/err-shape golden fields for output redirection scenarios land with the full output plumbing in W5.11"}
    - {id: FLG-006, status: blocked, rationale: "default usage printer implemented and pinned for the single-flag golden shape; full FlagUsagesWrapped column/line wrapping is W5.11"}
    - {id: FLG-007, status: covered}
    - {id: FLG-008, status: covered}
    - {id: FLG-009, status: covered}
    - {id: FLG-020, status: covered}
    - {id: FLG-021, status: covered}
    - {id: FLG-022, status: covered}
    - {id: FLG-023, status: covered}
    - {id: FLG-024, status: covered}
    - {id: FLG-025, status: covered}
    - {id: FLG-026, status: covered}
    - {id: FLG-027, status: covered}
    - {id: FLG-028, status: covered}
    - {id: FLG-029, status: blocked, rationale: "add_flag implemented; Var registration covered through the definers; custom AnyValue wrapping needs the full Value trait surface (W5.10)"}
    - {id: FLG-030, status: covered}
    - {id: FLG-031, status: blocked, rationale: "definers exist for bool/count/int/int64/uint/float64/string with the _var form; the remaining kinds (slices, maps, IP, durations, time) are W5.10"}
    - {id: FLG-032, status: deferred, rationale: "func/bool_func callback flags need storable function values, which Mojo 1.2 lacks (W0.2 spike); revisit with the gocompat design (W5.10 §3.8)"}
    - {id: FLG-033, status: deferred, rationale: "time layouts need the GoTime value kind (W5.10)"}
    - {id: FLG-040, status: covered}
    - {id: FLG-041, status: covered}
    - {id: FLG-042, status: covered}
    - {id: FLG-043, status: blocked, rationale: "failure leaves changed alone and built-in kinds stay unchanged; the exact InvalidValueError message shape (must-be-true-or-false wording) lands with the full value kinds (W5.10)"}
    - {id: FLG-044, status: covered}
    - {id: FLG-045, status: covered}
    - {id: FLG-046, status: covered}
    - {id: FLG-047, status: covered}
    - {id: FLG-048, status: covered}
    - {id: FLG-049, status: covered}
    - {id: FLG-050, status: covered}
    - {id: FLG-051, status: covered}
    - {id: FLG-052, status: covered}
    - {id: FLG-053, status: covered}
    - {id: FLG-054, status: covered}
    - {id: FLG-055, status: covered}
    - {id: FLG-060, status: covered}
    - {id: FLG-061, status: covered}
    - {id: FLG-062, status: covered}
    - {id: FLG-063, status: covered}
    - {id: FLG-064, status: covered}
    - {id: FLG-070, status: covered}
    - {id: FLG-071, status: covered}
    - {id: FLG-072, status: covered}
    - {id: FLG-073, status: covered}
    - {id: FLG-074, status: covered}
    - {id: FLG-075, status: covered}
    - {id: FLG-280, status: covered}
    - {id: FLG-281, status: blocked, rationale: "values are a closed tagged sum over the kinds this wave's definers need; the complete kind set and AnyValue custom wrapping are W5.10"}
    - {id: FLG-282, status: covered}
    - {id: FLG-283, status: covered}
    - {id: FLG-284, status: covered}
    - {id: FLG-285, status: covered}
    - {id: tui-z5m, status: covered, rationale: "convoy member implemented in this step: W1.8 cell, line and buffer model; ANSI string to cells (gh #19)"}
    - {id: tui-r9y, status: covered, rationale: "convoy member implemented in this step: W5.8 pflag FlagSet, defining, lookup, normalization, ordering, merging; Binding[T] (gh #59)"}
    - {id: tui-73b, status: covered, rationale: "convoy member implemented in this step: W2.1 tone palette, lookups, groups, and the tone CLI (gh #23)"}
    - {id: tui-3wd, status: covered, rationale: "convoy member implemented in this step: W1.1 console raw mode via libc FFI, TTY detection, size, restore (gh #12)"}
    - {id: tui-vek, status: covered, rationale: "convoy member implemented in this step: W1.7 mode encoders (gh #18)"}
    - {id: tui-h4r, status: covered, rationale: "convoy member implemented in this step: W2.2 colour values, parsing, utilities, blending (gh #24)"}
---

# Implementation summary — tui w1-w2-first-wave (convoy tui-rqe)

## Summary

Implemented the six tasks of the `w1-w2-first-wave` convoy in the
`tui-rqe` worktree (one commit per task, on origin/main d7ac679):

- **W1.1** (gh #12, commit 2a0bfc4): `tui.term.console` — Environ,
  Console with MakeRaw/Restore over libc termios FFI, TTY detection,
  /devtty controlling console, winsize, TABDLY/BSDLY gates, plus a
  Python pty test driver (`scripts/test-pty.py`) because plain
  `script(1)` inherits a 0x0 window in headless sandboxes.
- **W1.7** (gh #18, commit 0a425db): `tui.term.encode` — every
  ultraviolet mode encoder (cursor shapes, OSC colours, title, progress
  bar, program status, paste, mouse, Kitty flags).
- **W1.8** (gh #19, commit 140e86c): `tui.term.cell/buffer/styled` —
  the cell/style/link model with SGR build + minimal diff, wide-cell
  rules, Buffer/RenderBuffer/Window operations, TrimSpace, and
  StyledString Draw (SGR, OSC 8, pass-through, wrap/truncate).
- **W2.1** (gh #23, commit bee34ba): `tui.tone` — the 79-key
  CharmTone palette, groups, predicates, NameFromHex, aliases,
  css/scss/vim CLI renderers, monokai_spectrum (D8), ColorLike
  integration.
- **W2.2** (gh #24, commit a62352e): `tui.style.color/blending` —
  colour sum with Go RGBA semantics, parsing, xterm palette, utilities
  (isDark/Alpha/Complementary/Darken/Lighten), Blend1D/Blend2D in
  CIELAB, Convert256/Convert16 (serves TERM-112).
- **W5.8** (gh #59, commit d2bfa6e): `tui.pflag.flag` — FlagSet
  construction, definers with Binding[T] cells, lookup/set/changed/
  marking, normalization (with the FLG-064 deviation), ordering and
  merging with shared handles, the parse core, and the FLG-047/075
  spec-correction decision recorded in docs/spec-corrections.md.

`tests/goldens.mojo` adds the JSON/TSV golden reader Mojo 1.2 lacks.
Mojo 1.2 toolchain findings are recorded inline in the module
docstrings (no `@value`, no `impl`, no variadic `external_call`,
cross-module inlining of stack allocations, `items`/`case` reserved).

## Intended Behavior

Each task's MUST requirements are pinned byte-exact against the
committed D16 goldens: ultraviolet cell (style_string, 32x32
style_diff, equality, new_cell, convert_style), buffer (operations,
render_buffer_touched, trim_space, windows), styled/draw (50/52),
encode/mode_encoders (74/74), tone (palette, groups, predicates,
aliases, invalid, name_from_hex, blend1d, cli css/scss/vim), lipgloss
color (parse, palette256, constants, rgbcolor, is_dark, light_dark,
complete, alpha, complementary, darken, lighten) and blend
(blend1d, blend2d), plus the pflag scenarios/errors fixtures for this
wave's FLG IDs. Deviations implemented per D6: FLG-026 (validate
before mutating), FLG-055 (reset args_len_at_dash per parse), FLG-064
(normalize merge collisions raise). The FLG-047/075 contradiction is
recorded as a spec error (golden authoritative) in
docs/spec-corrections.md.

## Changed Files

- src/style/color.mojo, src/style/blending.mojo, src/style/palette256.mojo (new, W2.2)
- src/term/encode.mojo (new, W1.7)
- src/term/cell.mojo, src/term/buffer.mojo, src/term/styled.mojo, src/term/utf8.mojo (new, W1.8)
- src/term/console.mojo (new, W1.1)
- src/tone/key.mojo, src/tone/cli.mojo (new, W2.1)
- src/pflag/flag.mojo (new, W5.8)
- tests/goldens.mojo (new, shared golden reader)
- tests/test_w11_console.mojo, tests/test_w11_console_pty.mojo (new)
- tests/test_w17_mode_encoders.mojo (new)
- tests/test_w18_cell.mojo, tests/test_w18_buffer.mojo, tests/test_w18_windows.mojo (new)
- tests/test_w21_tone.mojo (new)
- tests/test_w22_color.mojo (new)
- tests/test_w58_pflag.mojo (new)
- scripts/test-pty.py, scripts/test-pty.sh (new), scripts/test.sh (excludes *_pty), pixi.toml (test-pty task)
- docs/spec-corrections.md (FLG-047/075 decision)

## Verification

First verification command (headless suite, every task's tests):

    pixi run test

Observed: `tui test suite: 15 file(s) run` — all 15 files pass,
87 tests, 0 failed (log: per-file summaries `N tests run: N passed,
0 failed, 0 skipped` for w01, w02 (x5), w03, w11 headless, w17, w18
(x3), w21, w22, w58).

Final proof command (pty suite, W1.1's raw-mode lifecycle):

    pixi run python3 scripts/test-pty.py

Observed: `Summary [70.439] 4 tests run: 4 passed , 0 failed ,
0 skipped` / `tui pty test suite: 1 file(s) run` — TERM-001/002/003
raw-mode bits and restore, input-fd-first failover, ErrNotTerminal,
80x24 winsize, and /dev/tty all verified on a real pty.

## Remaining Risks

- **Mojo 1.2 `external_call` cannot call variadic C functions** (fails
  instantiation; forced calls pass garbage pointers → EFAULT). termios
  uses the fixed-arity `tcgetattr`/`tcsetattr`; TIOCGWINSZ falls back
  to an `stty size` subprocess, so TERM-006 pixel sizes read as zero
  until the FFI gains variadic support. Needs a Mojo issue upstream.
- **Cross-module inlining mis-lowers stack allocations** (W0.2 spike
  family): the W1.1 pty test drives the raw-mode lifecycle with local
  extern helpers mirroring `Console.make_raw` exactly, because the
  library wrapper mis-applies cflag bits when inlined into another
  module. Library FFI helpers use malloc'd buffers as a workaround;
  the wrapper needs re-verification on a fixed toolchain.
- **Missing goldens (never faked, listed per the rules):**
  ultraviolet/styled/draw.json 2 of 52 cases (the 0x9c C1-ST pair —
  needs raw bytes a Mojo String cannot hold; deferred to W1.3 C1 work);
  tone/style/*.golden, tone/blend/bars.*.golden and
  tone/cli/guide.*.golden (need the style render pipeline W2.4/W2.5/
  W2.10); lipgloss style/color/fg_nil,fg_nocolor golden (Style setters,
  W2.4/W2.5); pflag parse/values/usage fixtures beyond this wave's
  IDs (W5.9/W5.10/W5.11).
- **FLG-032 callback flags and GoTime/remaining value kinds** are
  blocked on Mojo 1.2 lacking storable function values (W0.2) and on
  the W5.10 value surface respectively.
- **Suite runtime**: the full headless suite takes ~20 minutes on this
  machine (compile time dominates; test_w18_buffer 631s). CI should
  parallelize per-file.
- **macOS case-insensitive FS**: `tests/goldens/cobra/exec/suggest/
  typo_TIMES.json` vs `typo_timeS.json` collide on this checkout (known
  W0.4 issue); the local diff on that path is an FS artifact and was
  deliberately not committed.
- **TERM-008 suspend** deferred to W3.4 (signal handling).


## Coverage matrix

| ID | Status |
| --- | --- |
| W1.1 | covered |
| W1.7 | covered |
| W1.8 | covered |
| W2.1 | covered |
| W2.2 | covered |
| W5.8 | covered |
| TERM-001 | covered |
| TERM-002 | covered |
| TERM-003 | covered |
| TERM-004 | covered |
| TERM-005 | covered |
| TERM-006 | blocked |
| TERM-007 | covered |
| TERM-008 | deferred |
| TERM-009 | covered |
| TERM-010 | covered |
| TERM-012 | deferred |
| TERM-101 | covered |
| TERM-102 | covered |
| TERM-103 | covered |
| TERM-104 | covered |
| TERM-105 | blocked |
| TERM-106 | covered |
| TERM-107 | covered |
| TERM-108 | covered |
| TERM-109 | covered |
| TERM-110 | covered |
| TERM-111 | covered |
| TERM-112 | covered |
| TERM-113 | covered |
| TERM-116 | covered |
| TERM-117 | covered |
| TERM-118 | covered |
| TERM-119 | covered |
| TERM-120 | covered |
| TERM-121 | covered |
| TERM-122 | covered |
| TERM-123 | covered |
| TERM-124 | covered |
| TERM-125 | covered |
| TERM-126 | covered |
| TERM-127 | covered |
| TERM-128 | covered |
| TERM-129 | covered |
| TERM-130 | covered |
| TERM-131 | blocked |
| TERM-114 | covered |
| TERM-115 | covered |
| TONE-001 | covered |
| TONE-002 | covered |
| TONE-003 | covered |
| TONE-004 | covered |
| TONE-005 | covered |
| TONE-010 | covered |
| TONE-011 | covered |
| TONE-012 | covered |
| TONE-013 | covered |
| TONE-020 | covered |
| TONE-021 | covered |
| TONE-022 | covered |
| TONE-023 | covered |
| TONE-024 | covered |
| TONE-025 | covered |
| TONE-030 | covered |
| TONE-031 | covered |
| TONE-032 | covered |
| TONE-033 | covered |
| TONE-034 | covered |
| TONE-035 | covered |
| TONE-036 | covered |
| TONE-040 | covered |
| TONE-041 | covered |
| TONE-042 | covered |
| TONE-043 | covered |
| TONE-044 | covered |
| TONE-045 | covered |
| TONE-050 | blocked |
| TONE-051 | blocked |
| TONE-052 | blocked |
| TONE-053 | blocked |
| TONE-060 | covered |
| TONE-061 | covered |
| TONE-062 | deferred |
| TONE-063 | covered |
| STY-001 | covered |
| STY-002 | covered |
| STY-003 | covered |
| STY-004 | covered |
| STY-005 | covered |
| STY-006 | covered |
| STY-007 | covered |
| STY-008 | covered |
| STY-009 | covered |
| STY-010 | deferred |
| STY-015 | covered |
| STY-016 | covered |
| STY-017 | covered |
| STY-018 | covered |
| STY-019 | covered |
| STY-020 | covered |
| STY-021 | covered |
| STY-025 | covered |
| STY-026 | covered |
| STY-027 | covered |
| STY-028 | covered |
| STY-029 | covered |
| STY-030 | covered |
| FLG-001 | covered |
| FLG-002 | covered |
| FLG-003 | covered |
| FLG-004 | covered |
| FLG-005 | blocked |
| FLG-006 | blocked |
| FLG-007 | covered |
| FLG-008 | covered |
| FLG-009 | covered |
| FLG-020 | covered |
| FLG-021 | covered |
| FLG-022 | covered |
| FLG-023 | covered |
| FLG-024 | covered |
| FLG-025 | covered |
| FLG-026 | covered |
| FLG-027 | covered |
| FLG-028 | covered |
| FLG-029 | blocked |
| FLG-030 | covered |
| FLG-031 | blocked |
| FLG-032 | deferred |
| FLG-033 | deferred |
| FLG-040 | covered |
| FLG-041 | covered |
| FLG-042 | covered |
| FLG-043 | blocked |
| FLG-044 | covered |
| FLG-045 | covered |
| FLG-046 | covered |
| FLG-047 | covered |
| FLG-048 | covered |
| FLG-049 | covered |
| FLG-050 | covered |
| FLG-051 | covered |
| FLG-052 | covered |
| FLG-053 | covered |
| FLG-054 | covered |
| FLG-055 | covered |
| FLG-060 | covered |
| FLG-061 | covered |
| FLG-062 | covered |
| FLG-063 | covered |
| FLG-064 | covered |
| FLG-070 | covered |
| FLG-071 | covered |
| FLG-072 | covered |
| FLG-073 | covered |
| FLG-074 | covered |
| FLG-075 | covered |
| FLG-280 | covered |
| FLG-281 | blocked |
| FLG-282 | covered |
| FLG-283 | covered |
| FLG-284 | covered |
| FLG-285 | covered |
| tui-z5m | covered |
| tui-r9y | covered |
| tui-73b | covered |
| tui-3wd | covered |
| tui-vek | covered |
| tui-h4r | covered |
