# W3.2 decision doc — commands: batch, sequence, tick, every (02-runtime §4.3)

*Task W3.2 of the tui work breakdown (SanhedrinTech/bristol-ventures#19,
tracked as elviskahoro/tui#34). Pinned spec: 02-runtime.md §4.3
(RT-034..RT-046 for this task; see the scope boundary below) at commit
`309e712a129401063d1f7bf742498f2386f1c5d6`; decisions D1-D16 override
spec prose. Upstream read for behaviour only: bubbletea `6b30ecf`
(`commands.go`, `tea.go` `handleCommands`/`execBatchMsg`/`execSequenceMsg`,
`commands_test.go`). Toolchain: Mojo 1.2.0 (pixi-pinned).*

Status: **decided**. The W0.2 command layer is extended to the full §4.3
command semantics as data (D2), with compaction parity to upstream, a
group-marker encoding for nesting, construction-time timer deadlines, and
a canonical sequential executor whose threading is proven separately.
Evidence: `pixi run test` green including
`tests/test_w3_2_commands.mojo` (13 tests, RT-034..RT-046 each named in a
test function) and the unchanged W0.2 suite.

## 1. Scope boundary inside §4.3

The work-breakdown row for W3.2 is "Commands: batch, sequence, tick,
every". This task owns RT-034..RT-046 — the nil-skip rule, the
batch/sequence combinators and their compaction, execution semantics
(off-loop, concurrent, ordered, nested, never-delivered-to-update), and
the tick/every timers. The remaining §4.3 IDs are command constructors
whose behaviour is inseparable from runtime pieces owned by other rows:

- RT-047 `request_window_size` — W3.4 (signals, resize, window size);
  golden `query/request_window_size_non_tty` needs the running Program.
- RT-048..RT-050 `println`/`printf` and after-exit printing — W3.7
  (insert-above `Println`); goldens `print/*` need the inline renderer.
- RT-051 `raw`, RT-052 `clear_screen` — W3.7 (view → terminal); goldens
  `query/raw`, `query/clear_screen` need the output buffer and renderer.

No §4.3 requirement ID appears in SanhedrinTech/bristol-ventures issue
#20 §2 (golden/spec contradictions), so `docs/spec-corrections.md` gets
no W3.2 entry; nothing here deviates from a golden.

## 2. Compaction: exact parity with upstream (RT-034/036/037)

Upstream `compactCmds` drops nil commands and returns nil for 0 valid,
the command itself for 1, and a BatchMsg/sequenceMsg-producing command
otherwise. `Cmd.batch`/`Cmd.sequence` mirror this on the data
representation: `none()` / the command itself / `BatchCmd`/`SequenceCmd`.
The committed golden `unit/batch_sequence_compaction.json` (RT-034,
RT-036, RT-037) is consumed via the generated module
`tests/w3_2_compaction_data.mojo` (D16;
`tools/goldens/gen_w3_2_data.py`): per case, the port's `Cmd.shape()`
string and the messages delivered by executing the compacted command
must match the golden's recorded tree. Go type names
(`main.namedMsg`, `tea.BatchMsg`) are representation, not behaviour, and
are translated to shape tags (`emit`, `batch[...]`) and POD markers;
the golden's inputs are reconstructed from the case names exactly as the
golden generator built them (documented in the generator).

## 3. Nested groups as marker pairs (RT-040/RT-041)

Upstream preserves nesting: `Batch(a, Sequence(b, c))` produces a
BatchMsg whose second child is a sequenceMsg-producing command; the
event loop executes nested groups recursively (`execBatchMsg` /
`execSequenceMsg`), a batch child of a sequence completing inline before
the next sequence child (RT-040), and none of the group messages ever
reach `update` (RT-041/RT-042).

The port cannot store `List[Cmd[A]]` inside a Cmd variant member (the
W0.2 finding: mutual recursion defeats `Deinitable`). Wave-3 option
"heap boxing" is therefore *not* taken; instead nesting is encoded as a
flat token list with `GroupCmd(is_batch)`/`EndCmd` marker pairs:

- `batch`/`sequence` constructors encode each child: leaves become leaf
  tokens; a nested batch/sequence becomes `GroupCmd` + its already
  encoded tokens + `EndCmd`. Nesting is preserved as a group — never
  flattened into siblings — because a sequence inside a batch must keep
  its ordering guarantee and a batch inside a sequence must complete as
  a unit.
- `Cmd.shape()` renders the token list (`batch[emit,seq[tick,quit]]`),
  which is what the compaction golden pins.
- `run_cmd`/`_run_items` execute token lists with a depth-matched scan:
  a `GroupCmd` runs its inner slice recursively before the parent
  continues (RT-040), leaves run in order (RT-039), and no group
  structure is ever pushed to the message queue (RT-041/RT-042 — in this
  port the stronger structural property holds: batch/sequence are Cmds,
  not Msgs, so they *cannot* reach `update`).

Semantics equivalence: batch-in-batch and sequence-in-sequence could be
spliced at construction without observable change (all leaves concurrent
/ all leaves ordered), but the marker encoding keeps every case uniform
and inspectable, and matches the golden's recorded trees structurally.

## 4. Timers (RT-043..RT-046)

- `Cmd.tick(delay_s)` captures `deadline_ns = now_ns() + delay` at
  **construction** (RT-043): the executor waits until that deadline, so
  executing the command late shortens the wait instead of restarting the
  timer. Proof in tests: the delivered `TickMsg.at_ns` equals the
  construction deadline exactly, which a restart-at-execution
  implementation would not do.
- `Cmd.every(interval_s)` captures the next wall-clock multiple of the
  interval at construction (RT-044), on a new `wall_ns()` epoch clock
  (`gettimeofday` through the same 32-bit `tv_usec` view as
  `RawCond.wait_timeout`) — the monotonic `now_ns()` has no epoch and
  cannot express the alignment. Alignment note: Go's
  `n.Truncate(d).Add(d)` truncates against Go's zero time (year 1),
  whose offset from the Unix epoch is a whole number of days
  (62135596800 s = 719162 days exactly), so epoch-based alignment
  matches upstream for every interval that divides a day evenly (ms, s,
  minute, hour, 12h, 24h — the documented use cases); only intervals
  that do not divide a day (e.g. 90 min, 7 s... any non-divisor of
  86400 s) can select a different multiple than upstream. Recorded here
  as the one known W3.2 divergence from Go behaviour; revisit only if an
  app uses such an interval (would need the year-1 offset folded in).
- Both fire **once** (RT-045): one command, one deadline, one message;
  the executor consumes the command. Repetition is the app returning a
  new tick/every command from `update` (proven by re-arming in the
  tests, matching the counter/countdown examples).
- `every` rejects non-positive intervals (`raises`); upstream behaviour
  for `Every(0)` is degenerate (immediate fire, alignment undefined).
- RT-046: upstream's `TestTick`/`TestEvery` assert the *callback's*
  message type (`fn(t)` builds the app message). A stored callback is
  not expressible in Mojo 1.2 (closures capture by reference only and
  cannot cross threads; callable types are not storable fields — W0.2),
  so the port's fixed behaviour delivers the system `TickMsg` carrying
  the scheduled fire time, and the app maps it in `update`. This is the
  D2 representation of the requirement, not a D6 deviation (nothing is
  broken upstream); the golden record `RT-046_tick_every`
  (`{"tick": "tick", "every": "every ms"}`) pins the callback strings,
  which the port tests as: exactly one `is_tick()` message per executed
  timer command, `at_ns` == the construction deadline.

## 5. Execution: canonical sequential executor + proven threading (RT-035/RT-038)

`run_cmd(cmd, msg_queue)` is the canonical executor: none is a no-op,
emit/quit deliver through the message queue (upstream `p.Send` — the
delivery leg of RT-035), timers wait then deliver, and batch/sequence
run their token lists (§3). It is deliberately **sequential**:
"batch children run concurrently" is realised by the runtime *around*
the executor, because thread spawn sites must live in the application
module on this toolchain (`pthread_create` with an entry through a
generic parameter SIGBUS — W0.2 finding), so `src/tea` cannot ship a
threaded worker pool. The W3.1 runtime wraps `run_cmd` per child in
app-local workers exactly like the W3.2 tests do.

The threaded proofs in `tests/test_w3_2_commands.mojo` (app-local
workers, per the W0.2 pattern):

- RT-035: a timer worker executes a tick command off the event-loop
  thread; the loop demonstrably stays responsive (an unrelated key is
  handled while the timer is pending) and the timer's message arrives
  via the queue at its construction deadline (never before it).
- RT-038: two batch children each mark themselves running and wait
  (bounded) for the sibling — both reporting the plain marker proves the
  children's executions *overlapped*, which a sequential executor cannot
  do; both messages are delivered exactly once (the golden's
  `RT-038_batch_100_all_delivered` all-delivered property; the
  100-children delivery check itself is the pure-executor test, matching
  the golden's `delivered: 100`). Upstream's spec test plan asks for a
  1000-cmd stress run; 1000 pthreads is not proportionate on this
  toolchain, and the rendezvous plus the 100-delivery test cover both
  observable properties (concurrency, all delivered).

## 6. New toolchain findings (probes, then tests)

- **`std.time.sleep` on a foreign pthread can overshoot by seconds under
  load** (load average ~35 on 10 cores: a 30-50 ms sleep took ~15 s, and
  the first probe run showed a near-constant large offset). Sleeps never
  *under*-shoot, so wait-until-deadline stays sound, but any test that
  asserts tight upper bounds or completion-order-by-deadline across
  threads would flake. The W3.2 tests therefore assert exact scheduled
  fire times, order-insensitive delivery, and direct overlap
  (rendezvous) instead. (`TestSuite` also misreports durations ~x1000
  for tests that sleep or join threads — already noted in W0.2; wall
  clock is what matters.)
- **Foreign-thread struct reads are layout-sensitive:** a job struct
  read through a `VoidPtr` bitcast works when the struct lives in a
  `stack_allocation` slot (all fields, including pointers — consistent
  with `MsgQueue.push` running on foreign threads), but the same struct
  as a plain local `var` had one Int field read back as garbage
  (2^61-scale) while the neighbouring fields read correctly. Worker jobs
  in the tests therefore always live in `stack_allocation` arrays with a
  sacrificial first `pad` field. If W3.1 builds a shared job layout,
  this is the constraint to respect (or work around with C-ABI shims as
  W0.2 follow-up #1 suggests).
- **Consuming accessors on non-POD Cmd members do not compile in generic
  context** ("field destroyed out of the middle of a value": a
  `take_emit`/`take_batch` that unwraps a heap-owning member is fine at
  concrete instantiations but rejected when instantiated generically).
  The generic executor paths use borrowing `unsafe_get` + explicit
  `.copy()` instead — the same pattern `examples/counter.mojo` already
  used for emit delivery. `mut` (not `inout`) is the working parameter
  convention for appending to a passed-in `List`.
- `SIMD` vector lengths must be powers of two (a 5-element literal is
  rejected); `List` is the fallback for runtime-indexed small tables.

## 7. What W3.1 must assemble (not duplicated here)

- The event loop's interception of batch/sequence (RT-042's "arriving in
  the loop" leg) is structural here: batch/sequence are Cmds and never
  become Msgs, so there is nothing for the loop to intercept — it just
  never sees them.
- The worker pool / per-command thread spawn around `run_cmd` (RT-035,
  RT-038), following the proven shapes above.
- `QuitMsg` handling on the loop side (the executor delivers `QuitMsg`
  via send, matching upstream's `Quit` cmd; the loop quits on it — the
  W0.2 examples close the queue directly, which W3.1 will replace).
- The headless harness (W3.3) to run the full lifecycle goldens
  (`lifecycle/lifecycle.json` rows RT-038..RT-041, RT-046 were ported
  here at the command-layer level; the end-to-end records need the
  Program).

## RT-116 raw/query Cmds and RT-101 on_mouse (issue #369)

- `RawCmd(seq)` is a Cmd leaf (`Cmd.raw`, `read_clipboard`, `set_clipboard`,
  `request_*`). `Program._execute_cmd` queues it like `queue_raw` (flushed
  before the next frame); the standalone `run_cmd` has no terminal and
  ignores it.
- `View.on_mouse` stays a string tag (no function-typed fields).
  `Program.set_on_mouse(tag, cmd)` stamps the tag on every drawn view; on a
  mouse message whose last flushed view carries the tag, the Cmd is executed
  and the mouse message still reaches update (RT-101/RT-102).
