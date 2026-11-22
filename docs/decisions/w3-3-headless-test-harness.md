# W3.3 decision doc — headless test harness (02-runtime §4.15)

*Task W3.3 of the tui work breakdown (SanhedrinTech/bristol-ventures#19;
tracked in elviskahoro/tui#35). Pinned spec: 02-runtime.md §4.15 at
commit `309e712a129401063d1f7bf742498f2386f1c5d6`, decisions D1-D16.
Toolchain: Mojo 1.2.0 pinned by `pixi.toml`/`pixi.lock`.*

Status: **decided**. The harness is `src/tea/teatest.mojo` (plus two
small accessor additions to the W0.2 modules), tested by
`tests/test_w33_headless_harness.mojo` with a committed regression
golden in `tests/w33_golden_data.mojo`.

## 1. What landed

- **RT-160** (MUST): `run_headless(model, script, opts, update, view)`
  runs a whole program end-to-end on in-memory input/output: the
  session delivers one `WindowSizeMsg` built from
  `HeadlessOptions(width, height)` (the `WithWindowSize` equivalent —
  the only size source; no terminal query can happen because the
  harness never opens a tty, never calls termios, never enters raw
  mode — there is no terminal), then the scripted messages, stepping
  until the input drains or a quit command executes, rendering every
  frame into the `TestWriter` (the `WithOutput` equivalent). The test
  additionally asserts the captured output contains no ESC byte, i.e.
  no raw-mode/alt-screen/mouse/query sequence is ever emitted.
- **RT-161** (MUST): `write_frame(out, view, width, height)` is a pure
  function of (view, width, height): at most `height` lines, each line
  clipped to `width` display columns by `tui.term.width.string_width`
  (grapheme clusters, wide chars count 2), every line CRLF-terminated.
  Fixed env is pinned by `HeadlessOptions.term` (default
  `xterm-256color`, the golden scenario's TERM). Byte-determinism is
  proven three ways: three independent runs of the same scenario
  compare byte-equal (including the writer's write-call count); the
  frame encoder is unit-pinned on clipping/wrapping cases; and the
  golden scenario byte-matches the committed golden
  (`tests/w33_golden_data.mojo`).
- **RT-162** (SHOULD): the teatest-equivalent `HeadlessSession[A, M]`
  with `send`, `type_text`, `quit`, `final_model`, `final_output`,
  `width`/`height` (initial term size), driven by `step` (one message:
  update → execute the returned data command → render) and
  `wait_for(pred, timeout)`.

## 2. Design decisions and adaptations

1. **Single-threaded by construction.** In-memory input needs no
   producer threads, so the harness spawns none. Every W0.2 foreign-
   pthread bug (struct field misreads, pop-path crashes, generic thread
   entries) is sidestepped; the real threaded runtime is W3.1. This is
   the main reason the harness could land before W3.1's event loop.
2. **Cross-module generic loop, POD payloads only.** The loop is
   generic and lives in `teatest.mojo`, instantiated from test modules —
   the shape W0.2 found unsafe for non-POD payloads. The harness keeps
   W0.2 finding #2's rule: message payloads and models must be POD
   (verified: the panel/countdown/batch test apps are all POD and run
   correctly cross-module). Non-POD support waits on the upstream
   compiler fix, tracked by W0.2 follow-up #2.
3. **Model behaviour as callable parameters** (W0.2 finding #4):
   `update`/`view` bind per call site; no cross-module trait dispatch.
4. **Virtual clock.** No wall time anywhere: a clock starts at 0 ns,
   `Cmd.tick(delay)` schedules a `TickMsg` at now + delay, and
   processing a `TickMsg` advances the clock to its scheduled fire
   time. Timed programs (countdowns) run in microseconds and
   deterministically. `HeadlessOptions.max_steps` (default 10 000) is
   the runaway valve — raised as an `Error`, never a wall-clock
   deadline.
5. **Batch/sequence execute serially in order.** With the virtual
   clock, upstream's batch-vs-sequence timing difference is moot, so
   both execute their D2 leaves identically here (emit → re-enter the
   queue; tick → schedule; quit → stop). Documented adaptation.
6. **Quit drops queued input.** A quit command stops stepping; messages
   queued after it are not processed — matching the upstream loop-exit
   behaviour. The quit step itself still renders the final frame.
7. **`wait_for` adaptation.** teatest polls a live program with a
   wall-clock timeout. The harness is single-threaded, so once the
   pending input drains (or the program quit) the output is final:
   `wait_for(pred, timeout)` returns False immediately then, instead of
   sleeping out the timeout; the timeout still bounds the wall clock
   while input remains. A passing wait never depends on timing.
8. **`type_text` mapping.** Each rune becomes one `KeyMsg` carrying its
   code point (the W0.2 spike's POD key encoding). The real decoded-key
   input driver (bracketed paste, escape sequences, Kitty protocol) is
   W3.1 and will feed the same `KeyMsg` shape.
9. **Frame format is ours, documented.** Golden tests need a fixed
   byte encoding; the W3.3 contract is "≤ height lines, clipped to
   width columns, CRLF per line". The upstream bubbletea
   `program/*` goldens (which also pin RT-160/RT-161) additionally
   contain the DECRQM startup queries, renderer diffing and close
   sequences — byte-matching those needs the W3.1 Program/renderer
   wiring, so they are deliberately **not** claimed here. The committed
   golden is the harness's own regression golden, generated from the
   pinned scenario; it is compared byte for byte in the test.

## 3. Small W0.2-module additions

- `Cmd.take_quit()` (cmd.mojo): the consuming quit accessor pairing
  `take_emit`/`take_tick`; the harness executes quit commands inline
  and needs the exit code.
- `Msg.take_window()` / `Msg.take_quit()` (messages.mojo): consuming
  accessors pairing `take_key`/`take_tick`; headless programs read the
  configured size and answer the harness `quit` helper through them.

## 4. Evidence

`pixi run mojo run -I build -I . tests/test_w33_headless_harness.mojo`
— 11 tests, 11 passed (RT-160 ×4, RT-161 ×3, RT-162 ×4; every
requirement ID appears in the test names). Full suite:
`pixi run test` — green (the new file plus every earlier wave's file).
(Reported TestSuite durations for harness tests are inflated per the
W0.2 note; wall clock is ~0.5 s for the file.)

## 5. Follow-ups

1. W3.1 wires the real renderer/program stack; at that point the
   upstream `tests/goldens/bubbletea/program/*` goldens (RT-002/003/
   009/023/106/125/129/130/140/142/160/161) become byte-comparable
   through this harness's writer, and the harness frame encoder either
   wraps the real renderer or is replaced by it for those tests.
2. Upstream compiler fixes (W0.2 follow-ups) would lift the POD-only
   constraint on models and payloads tested through the harness.
3. `teatest` upstream also has `WaitFinished`, `WaitForRun`, `WaitFor`
   with a timeout on *model* predicates (via a teatest model hook);
   adding model predicates needs a storable observer callable — same
   W0.2 closure limitation as everywhere else; revisit with W3.1.
