# W3.3 decision doc — headless test harness (02 §4.15, RT-160..RT-162)

*Task W3.3 of the tui work breakdown (SanhedrinTech/bristol-ventures#19):
headless test harness, in-memory input/output; comes before the rest of
wave 3. Port target repo: elviskahoro/tui, task bead tui-2co (gh-35).
Spec: `spec/02-runtime.md` §4.15 at the repo's pinned copy.*

Status: **decided**. The harness is `src/tea/harness.mojo`
(`tui.tea.harness`), proven by `tests/test_w33_headless_harness.mojo`
(RT-160, RT-161, RT-162 all in test names) and the golden
`tests/goldens/tea/harness/counter_frames.golden` (RT-161).

## What was built

- `HeadlessOptions` — initial term size (the `WithWindowSize` hook) plus
  the fixed TERM (`xterm-256color`, the env RT-161 pins); exposed to apps
  through `TestProgram.getenv`.
- `MemoryInput` / `MemoryOutput` — the `WithInput`/`WithOutput` hooks:
  scripted input consumed one key per step, and an append-only byte
  capture that golden tests compare exactly. Neither is ever a tty
  (`tty_input`/`tty_output`/`is_tty` all False), which is why the
  raw-mode hook can never be taken (RT-160).
- `TestProgram[M, A]` — the teatest-equivalent surface (RT-162):
  `send`, `send_key`, `type_text`, `quit`, `wait_for(predicate,
  timeout)`, `final_output`, `final_model`, `window_size`.
- `step` / `run` / `wait_for` — the cooperative loop, plus
  `text_key_codes` (the documented `type_text` → key-code mapping) and
  `output_contains` (byte substring test for predicates).

## Design decisions (all forced by measured W0.2 toolchain limits)

1. **Cooperative single-threaded stepping, not threads.** Foreign
   pthreads cannot reliably pop the message queue (W0.2), so the app
   loop runs on the test's main thread and the harness interleaves work
   deterministically: queued messages first (FIFO), then the next
   scripted key. `wait_for`'s `timeout_s` is a wall-clock safety valve
   only; stepping itself can never race, which is what RT-161 needs.
   This is a deliberate divergence from upstream teatest (real threads,
   real time); the pty tests in the spec's test plan own real-time
   behaviour.
2. **POD-only across module boundaries.** Non-POD payloads are corrupted
   when generic instantiations cross modules (W0.2), so the harness only
   moves `Msg[A]`/`Cmd[A]` with POD payloads and requires a POD model
   (`final_model` copies it). Apps with heap-owning models keep the
   per-app loop pattern (`examples/counter.mojo`) and use the memory
   I/O pieces directly. The constraint lifts when the upstream bug is
   fixed.
3. **Frame encoding = view + `\n`.** One frame is the view bytes then a
   newline. This pins the harness's byte stream now; W3.7's
   view-to-terminal renderer replaces it, and the upstream bubbletea
   program goldens apply from that task on.
4. **Timers fire in submission order.** A `TickCmd` fires as the next
   queued message (deterministic stand-in). Real `tick`/`every` timing is
   W3.2.
5. **Startup messages, spike subset.** Initial view once before any
   message (RT-003), then `WindowSizeMsg` from the options (RT-160).
   `ColorProfileMsg`/`EnvMsg` do not exist in the closed union yet —
   W3.1/W3.6 add them and deliver them at startup. `QuitMsg` is consumed
   without reaching `update` (RT-006) with one final render (RT-009) —
   both already baked in because the golden depends on them.

## Coverage

- RT-160 covered: `test_w33_rt_160_headless_program_runs_end_to_end_non_tty`.
- RT-161 covered: `test_w33_rt_161_output_is_byte_deterministic`
  (two fresh runs byte-equal, match the committed golden, size
  participates in the bytes).
- RT-162 covered: `test_w33_rt_162_teatest_equivalent_harness_surface`
  plus the failure path
  `test_w33_rt_162_wait_for_raises_when_predicate_cannot_hold`.

## Deferred (owned by later tasks, not this one)

- Upstream renderer goldens for RT-160/RT-161
  (`tests/goldens/bubbletea/program/*`, `upstream/testdata/…`) — need
  W3.7's renderer; listed here so the gap is explicit, not hidden.
- `ColorProfileMsg`/`EnvMsg` startup delivery, full Program options,
  filters, kill/wait semantics — W3.1/W3.6.
- `every()`, real timer wheels — W3.2.
- Full input translation (escape sequences, kitty protocol) — W3.6;
  `type_text` stays on the documented ASCII/codepoint mapping until then.
