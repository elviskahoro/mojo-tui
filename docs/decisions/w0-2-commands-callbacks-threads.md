# W0.2 decision doc — commands, callbacks and threads (D1, D2, D4)

*Task W0.2 of the tui work breakdown (SanhedrinTech/bristol-ventures#19),
spike for the Mojo port of the Charm stack. Pinned spec: README.md (D1–D16),
02-runtime.md §3, 03-components.md §3, 09-cobra.md §3 at commit
`309e712a129401063d1f7bf742498f2386f1c5d6`. Toolchain: Mojo 1.2.0 pinned by
W0.1's `pixi.toml`/`pixi.lock`.*

Status: **decided**. The D2 default (commands as data) is confirmed; the D4
thread architecture is confirmed with one reduction (the main loop is the
only queue consumer on this toolchain); the D1 closed union is confirmed.
Mojo 1.2.0 shows several codegen bugs that the wave-3 runtime must design
around; they are catalogued below with workarounds and tracked as
follow-ups.

Evidence: `pixi run test` (26 tests across 6 files, green; the counter and
countdown run end to end with real pthreads), plus the probing notes in this
document. Updated API sketches for 02-runtime §3 and 09-cobra §3 live in
`spec/02-runtime.md` and `spec/09-cobra.md` in this repo; the
03-components §3 update is embedded in this document because W0.5 has
`spec/03-components.md` in flight on its branch and duplicating it here
would force an add/add conflict at integration time.

## 1. D1 — the closed message union: works

`std.utils.Variant` (not `std.collections`) provides the closed union.
`Msg[A]` as sketched — `Variant[SystemMsg, A]` with the app type `A`
nested inside — compiles and behaves:

- `isa[T]()` borrows, `unwrap[T]()` consumes, `unsafe_get[T]()` borrows.
  `Variant` is `Copyable` but **not** `ImplicitlyCopyable`, which is exactly
  the owned-message style the Elm loop wants: each popped message is moved
  into `update` with `^`.
- `match` does **not** support Variant alternation (`case KeyMsg(k):` is
  rejected; bare type-name cases exist but do not test the variant), so
  dispatch is `is_*` checks plus consuming `take_*` accessors. The sketch's
  `match` blocks must be rewritten accordingly (see spec/02-runtime.md §3
  update). A future language extension for variant matching should be
  filed upstream; until then the `isa`/`unwrap` pattern is the cost of D1.
- Component unions nest inside the app type exactly as 03 §3.1 describes
  (`AppMsg = Variant[BubblesMsg, MyMsg]`, no type erasure) — proven by
  `test_w02_d1_03s1_component_union_nests_inside_app_message`.
- Spike payload rule: **keep message payloads POD.** A message whose
  fields own heap data (e.g. `String`) is silently corrupted when it moves
  through a *generic* function instantiated in a different module from the
  type's other instantiation: the length survives, the data pointer is
  garbage, and any read of the data (equality, `codepoints()`, …) SIGBUSes
  — even after the value is handed back to a non-generic caller. Key
  presses are therefore `Int` key codes (`KEY_UP`, …, in
  `src/tea/messages.mojo`) during the spike; the wave-1 key type is an
  enum anyway (POD). Wave 3 must either keep the union POD, instantiate
  all message-path code per application, or require an upstream fix
  before allowing heap-owning payloads (clipboard text, paste buffers).

## 2. D2 — commands, callbacks and closures: commands as data, confirmed

The language findings:

- Lambdas exist with mandatory typed, parenthesised arguments:
  `lambda (x: Int) -> Int: x + 1`.
- **Captures are by reference only.** No capture lists, no by-value or
  owned captures. A stored closure reads the captured variable's *current*
  value at each call (`test_w02_d2_readme_d2_captures_are_by_reference`),
  so a closure cannot soundly escape the lifetime of the locals it
  captures — and it cannot cross a thread boundary at all.
- Capturing closures **can** be stored in generic struct fields
  (`struct Box[F: (def(Int) -> Int) & ImplicitlyCopyable]`) and called
  later, within the captured values' lifetime — but closure types are
  anonymous, so a factory cannot spell its return type; generic parameters
  carry them instead.
- Callable trait types (`def(A) -> R`) are **generic constraints, not
  storable first-class types**: struct fields cannot hold them, and a
  concrete function's type does not implicitly convert to the trait type.
  Conventions are expressible in the constraint (`def(mut M, var Msg[A])
  raises -> Cmd[A]`), and both capturing lambdas and non-capturing ("thin")
  named defs bind to generic callable parameters.
- `fn` is gone from the language (everything is `def`); 09-cobra's "every
  callback slot is a non-captuting `fn` pointer" therefore cannot exist as
  sketched. Cobra callback slots become **generic parameters** on
  `Command`/`CommandTree`/`Invocation` (each instantiation binds a
  concrete callback type), or stay data. See the spec/09-cobra.md §3
  update in this repo.

Decision: **commands are data** (the D2 default). `Cmd[A]` is a closed
`Variant` of `NoCmd / EmitCmd[A] / TickCmd / QuitCmd / BatchCmd[A] /
SequenceCmd[A]` with `@staticmethod` constructors (`Cmd[A].none()`,
`.emit(msg)`, `.tick(delay)`, `.quit()`, `.batch(items)`) and
inspect-without-running accessors (`is_emit()`, `kind()`, `take_*`) —
preserving the property the upstream cursor race test depends on (the
captured value is the value at creation, and unit tests can assert command
shape without executing it). Two limits found:

- `comptime` declarations cannot take parameters (no generic type
  aliases), so leaf-command unions are spelled out inline.
- A `Cmd` variant member holding `List[Cmd[A]]` is mutually recursive and
  the compiler cannot prove `Deinitable` for the field ("field has
  non-Deinitable type"). `batch`/`sequence` therefore hold
  `List` of **leaf** commands (no nested batches); deeper trees need heap
  boxing in wave 3.

## 3. D4 — threads and the message queue: confirmed, with one reduction

The stdlib ships **no** Thread/Mutex/CondVar; the D4 design is provable on
raw pthreads via `std.ffi.external_call`:

- `pthread_create`/`pthread_join` work; a named top-level Mojo `def` with
  `Pointer`-typed argument and return is a valid C thread entry.
- `pthread_mutex_t`/`pthread_cond_t` held as inline opaque bytes
  (`src/tea/ffi.mojo`) work cross-thread. `pthread_cond_timedwait`
  deadlines must be computed with `gettimeofday` (Darwin `clockid_t` is
  64-bit; passing a 32-bit `0` fails and leaves the timespec zeroed) and
  `struct timeval.tv_usec` is 32-bit on Darwin, so the deadline must be
  written through a 32-bit view — both are handled in
  `RawCond.wait_timeout`.
- The message queue (`src/tea/queue.mojo`) is a **bounded ring buffer**
  with preallocated slot storage: no allocation or deallocation on push or
  pop. This is required, not just desirable: `Deque.popleft` **crashes
  (SIGBUS) when called from a foreign pthread**, so worker threads must
  stay off the Mojo allocator entirely. Close semantics: `close()` wakes
  all blocked consumers; pending messages still drain; pushes to a full
  queue return `False` and are counted.

**Reduction forced by the toolchain:** a foreign thread can reliably
**push** into a queue but cannot reliably **pop** (the pop path aborts
under contention: `Optional.take()` on an empty slot, i.e. corrupted
queue state seen from the thread), and foreign threads **misread struct
fields** (a struct's first field reads back garbage in the thread — a
padded probe struct reads pointer fields correctly, but the corruption
resurfaces in other layouts). The sound shapes are:

1. producer threads (input reader, ticker) receive the message-queue
   pointer **directly as their pthread argument** and only push;
2. the **main thread is the only consumer** and the only thread that
   touches the model — which is the D4 design's intent anyway;
3. command execution therefore runs **in the main loop** during the spike
   (emit re-enters through the message queue, quit closes it). A separate
   command-worker *consumer* thread, and any thread needing two queues,
   must wait for an upstream fix (tracked below); the single-queue
   command-consumer shape is proven in
   `test_w02_d4_02s3_command_thread_executes_quit`.

The counter and the countdown (the two required programs) run end to end
on this architecture, deterministically, with real threads:
`examples/counter.mojo` (up/up/down/reset/up/quit with tick pairs and an
emit round-trip; final count 1, one reset applied, six ticks) and
`examples/countdown.mojo` (ticks to zero, liftoff emitted through a data
command, quit). `pixi run test` re-proves both under
`tests/test_w02_d4_counter_countdown.mojo`.

Other findings feeding wave 3:

- `pthread_create` must receive the entry as a **directly named** function
  in the spawning module; an entry passed through a *generic parameter*
  spawns a thread that SIGBUSes at start (also true for nested defs and
  lambdas, cross-module or same-module). Thread spawn call sites are
  therefore per-application code during the spike.
- Cross-module trait dispatch through a generic function crashes at
  runtime; generic callable parameters work fine cross-module for ordinary
  calls. The spike passes model behaviour (`update`/`view`/`should_quit`)
  as callable parameters; the `Model` trait in `src/tea/program.mojo`
  documents the associated-type contract (`comptime Message`) for when the
  compiler is fixed — note traits cannot take parameters in Mojo 1.2 and
  trait methods require default bodies.
- `Optional.take()` (mut self) is the owned extraction idiom;
  `maybe.value().copy()` also works. Moving a field out of an owned local
  with `^` is rejected ("field destroyed out of the middle of a value") —
  use consuming accessor methods (`deinit self`) instead.
- A method call that returns a `String`, evaluated inside `print(...)`
  arguments, can crash; assign to a local first (cosmetic, but it cost the
  spike an hour).
- `TestSuite` misreports durations (~×1000) for tests that sleep or join
  threads; wall-clock time is correct (`pixi run test` finishes in ~4 s).
  CI gates on pass/fail, not the reported times, so this is cosmetic —
  noted here so nobody panics reading RWX logs.

## 4. Follow-ups (tracked issues)

1. **Foreign-thread struct field reads and queue pops** (upstream Mojo
   1.2.0 bug): blocks the separate command-worker thread and any
   two-queue worker. Wave 3 needs either an upstream fix or C-ABI shim
   layers (plain C functions owning the mutex/condvar calls).
2. **Cross-module generic instantiation corruption** (non-POD payloads):
   blocks a shared generic runtime loop and `String` key payloads. Wave 3
   must keep the union POD or instantiate per app until fixed.
3. **`pthread_create` entry through generic parameters SIGBUS**: spawn
   sites stay app-local during the spike.
4. **Cross-module trait dispatch crash**: model behaviour passes as
   callables until fixed.
5. **`String.__eq__` / data reads crash in generic-dispatched contexts**
   (metadata reads like `byte_length()` are fine): key matching stays on
   integer codes during the spike.
6. File upstream issues for: Variant `match` alternation; generic type
   aliases (`comptime` with parameters); recursive `List[Cmd[A]]` fields
   (`Deinitable` not provable).

## 5. Updated sketch — 03-components §3 (delta)

`spec/03-components.md` is in flight on W0.5's branch, so the §3 update is
recorded here to avoid an add/add conflict; fold it into the spec copy at
integration.

§3.1/§3.2 deltas versus the pinned sketch (all confirmed by
`tests/test_w02_d1_closed_union.mojo` and
`tests/test_w02_d2_closures_commands.mojo`):

```mojo
# Provided by the runtime (src/tea/messages.mojo). POD payloads only (see
# §1); `alias` becomes `comptime`; dispatch is isa/take, not match.
comptime SystemMsg = Variant[KeyMsg, WindowSizeMsg, TickMsg, QuitMsg]

@fieldwise_init
struct Msg[A: Copyable & Deinitable](Copyable, Movable):
    var _v: Variant[SystemMsg, Self.A]
    def __init__(out self, var m: SystemMsg): ...
    def __init__(out self, var a: Self.A): ...
    @staticmethod
    def key(key_code: Int) -> Msg[Self.A]: ...          # + window/tick/quit/app
    def is_key(self) -> Bool: ...                        # borrowing checks
    def take_key(deinit self) raises -> KeyMsg: ...      # consuming accessors

# The component contract: messages are received as Msg[A]; every component
# message is a BubblesMsg nested inside the app's A (no change in intent).
# Commands are data (confirmed); batch/sequence hold LEAF commands only:
struct Cmd[A: Copyable & Deinitable](Copyable, Movable):
    var _v: Variant[
        NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd,
        BatchCmd[Self.A], SequenceCmd[Self.A],
    ]
    @staticmethod
    def none() -> Cmd[Self.A]: ...          # @staticmethod works on generics
    @staticmethod
    def emit(var msg: Msg[Self.A]) -> Cmd[Self.A]: ...
    @staticmethod
    def batch(
        var items: List[Variant[NoCmd, EmitCmd[Self.A], TickCmd, QuitCmd]]
    ) -> Cmd[Self.A]: ...                    # one level; no nested batches
    def is_emit(self) -> Bool: ...           # inspect without running
    def take_emit(deinit self) raises -> EmitCmd[Self.A]: ...
```

The `Component` trait shape changes like `Model`: traits cannot take
parameters and methods need default bodies, so `update` is generic over
`A` at the call site or passed as a callable parameter, exactly as the
runtime spike does.
