# W1.2 — Cancelable reader findings and decisions

Task W1.2 (Cancelable reader, poll-based, so the input thread can be
stopped; decision D4; spec 00 §4.3). Companion to
`docs/decisions/w1-1-console-lifecycle.md` — this file records what the
W1.2 work added to that toolchain knowledge. Everything below was
verified empirically on Mojo 1.2.2-class toolchain (macOS) during W1.2.

## 1. The FallbackReader cannot own heap memory (TERM-029)

The first draft modeled poll_fallback.go's channel-guarded queue as a
pthread mutex + condvar over an in-memory `List[UInt8]` queue. That
design cannot work here: `Cancel` must be callable while a read blocks
(upstream's own test shape — the W1.2 concurrency test drives it from a
helper pthread), and calling a method on a heap-owning struct from a
foreign pthread copies the receiver (a `List` field), touching tcmalloc
outside the Mojo runtime's threads — verified twice: the blocked wait
never woke (helper deadlocked in the runtime), and after the mutex
storage was fixed, the process aborted outright (crash report: runtime
thread `main2` calling `raise()`).

The finished fallback reader is therefore **pipe-backed, kernel-mediated
end to end** (the W1.1 rule): `push` is a write(2) into a data pipe,
`poll`/`read` block in poll(2) over [data pipe, cancel pipe], `Cancel`
is one non-allocating write(2) to the cancel pipe — safe from any thread
by construction because no shared memory exists at all. Consequences vs
upstream's unbounded channel (documented on the struct): the queue is
bounded by the pipe buffer, pushes are atomic up to `PIPE_BUF` (512, the
same bound the Terminal's data pipe uses), and after a cancel the cancel
pipe stays readable, so every later poll/read raises `ErrCanceled`
without any flag read that could race. `available()` is exact via
`FIONREAD`.

## 2. One declaration shape per C symbol — again, and wider

Aligning poll.mojo's FFI with the merged W1.1 terminal.mojo surfaced the
rule at full width: a single `external_call` symbol with two argument
shapes in one compilation fails LLVM legalization with "existing
function with conflicting signature" (hit with `pthread_mutex_init`:
`c_int` return vs the terminal's `Int`). W1.2's additions follow the
process-wide shapes: `pthread_*` (Int return, `OptPtr(None)` attrs),
`write(2)` (buffer passed as an I64 pointer), `ioctl(2)` (U16-pointer
buffer — the FIONREAD count is reassembled from two 16-bit words to
keep the winsize calls' shape). The old `_c_ptr` List-element pointer
spelling for `open(2)` had already been replaced in W1.1; W1.2 removed
the last List-based pointer call sites in poll.mojo.

## 3. `Cancel`'s return contract (TERM-027)

`poll.go` documents Cancel as "true if an operation was canceled, false
otherwise"; upstream's Linux epoll implementation actually keeps
returning true on repeats (its pipe write always succeeds). The port
follows the interface doc — first call True, repeats False — using a
main-thread flag plus the sticky kernel byte (the flag only shapes the
return value; the wake itself never depends on it). This is the recorded
deviation call: interface contract over implementation quirk.

## 4. Non-Copyable structs: pointer-qualified calls are call-shape lottery

`PollReader` owns `Allocation` fields, so it is not implicitly
copyable, and `ptr[].method()` on it compiles or fails depending on the
method's shape: leaf `mut self` methods (`cancel`, `wait_outcome`)
compile through a pointer; methods that call other mut-self methods, and
*raising* methods, demand an implicit copy and fail ("value cannot be
implicitly copied"). Placement into raw heap storage (`ptr[] =
PollReader(...)`) fails for the same reason. Consequences applied:

- `close()`/`reset()` are flattened (no nested mut-self calls).
- The Terminal keeps the reader as an **inline field** (main-thread
  object, borrowed through the field chain like `self.scr`), and the
  input thread does **not** touch the reader object at all: its arg POD
  carries the cancel pipe's fd as a plain value, and the thread's wait
  loop is the W1.1-proven stack-pollfds + kernel-barrier shape over
  [in_fd, cancel_r]. The reader owns the cancel pipe's lifecycle
  (create/cancel/reset), exactly the ownership split poll.go's
  newPollReader implies.

## 5. `wait_outcome` is the thread-side API

`PollReader.wait_outcome(timeout)` is the public, non-raising,
allocation-free wait (the `_wait_raw` outcomes: 1 data / 0 timeout /
2 canceled / -1 error) so any thread — including the Terminal's input
thread in a future refactor — can wait without raising or allocating.
The W1.2 suite exercises it cross-thread (the concurrent-cancel test's
helper cancels while the main thread blocks).

## 6. TERM-026 remains deferred

`TerminalReader.StreamEvents` (SHOULD) yields decoded *events* with a
50 ms escape timeout, so it needs the W1.3 input decoder; the reader
primitives it will drive are exactly this task's deliverable. The W1.1
test module already documents the handoff.
