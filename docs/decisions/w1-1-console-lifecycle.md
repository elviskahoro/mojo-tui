# W1.1 — Console lifecycle findings and decisions

Task W1.1 (Console: raw mode via libc FFI, TTY detection, size, restore on
every exit path). This file records the toolchain findings that shaped
`tui.term.console` / `tui.term.terminal` and the test infrastructure, so
later tasks (W1.2 reader, W1.3 decoder) inherit the constraints instead of
rediscovering them. Findings were verified empirically on Mojo 1.2.0
(macOS, x86_64/arm64) during W1.1.

## 1. `external_call` has no memory-clobber semantics

LLVM is free to hoist loop-invariant loads and eliminate stores across
`poll(2)`, `ioctl(2)` and even `pthread_mutex_lock`, so any state shared
between the main thread and the terminal's worker threads through plain
loads/stores goes stale nondeterministically — the exact code shape
decides whether it works. Verified failure modes:

- `Pointer(to=<element expression>)` at a call site can take the address
  of a *temporary copy* of the element. A `pollfd` array built in a
  `List` and passed as `Pointer(to=items[0]).unsafe_origin_cast[...]`
  produced nondeterministically garbage `poll(2)` arguments (instant
  spurious readability, POLLNVAL-shaped returns, wrong timeouts). The
  same idiom for a `sigset_t` could make `pthread_sigmask` block a
  random signal set.
- Whole-struct copies made by `ptr[]` expressions go stale in loops;
  free-function `mut` parameters can receive a copy on foreign pthreads
  while *method* receivers alias.

Decisions:

- Cross-thread communication is **entirely kernel-mediated** (pipes):
  the threads write through `write(2)` and the main side reads through
  `read(2)`; the compiler cannot see through the kernel. All transfers
  are far below `PIPE_BUF`, so each pipe write is atomic.
- Thread argument and loop state live in plain-old-data storage
  (scalars and raw pointers) reached through `stack_allocation` /
  `alloc` pointers; buffer pointers passed to FFI come from
  `stack_allocation` (or the `_c_ptr`/`_u8p` module canonical helpers),
  never from `Pointer(to=<List element>)` at a call site.
- Anything a worker thread must publish (pollfd revents, winsize quads)
  is round-tripped through a dedicated "barrier" pipe (`_kxfer`).
- `open_dev_tty` copies its path bytes into stack storage before the
  `open(2)` call (same idiom, same reason): in the W1.1 pty-child
  compilation the old `_c_ptr(path)` spelling opened even `/dev/null`
  with ENOENT — the identical shape worked in a smaller program, proving
  the miscompilation is compilation-context-dependent, not deterministic
  per call site.

## 2. One declaration shape per C symbol, process-wide

The same symbol must keep one `external_call` declaration shape
(argument types) process-wide or LLVM legalization miscompiles calls.
`pthread_join` is the proven example: passing a real out-pointer for the
status (a heap slot) corrupts the tcmalloc heap — the next large
deallocation on the main thread SIGSEGVs inside `tc_free`. Both
`tui.term.ffi.join_thread` and `tui.term.console.suspend` spell the
status argument NULL. New FFI wrappers must reuse the existing shape for
a symbol (see the `_c_ptr` comment in `tui.term.ffi`).

## 3. Foreign pthreads must not allocate

The Mojo runtime's memory management is not foreign-thread-safe: a heap
allocation or an owning-struct copy on a raw `pthread_create` thread
crashes tcmalloc. Worker thread bodies therefore touch only
plain-old-data and the kernel; mutexes/condvars/rings are raw byte
storage reached through pointers.

## 4. Suspend: the kernel stop *is* the wait (TERM-008)

Upstream (Go) blocks with an explicit SIGCONT wait (`signal.Notify` +
channel) because the Go runtime catches every signal. That wait is not
portable here:

- `sigwait` only sees signals blocked in *all* threads; the Mojo
  runtime's pre-existing threads (spawned before user code) keep default
  masks, so a process-directed SIGCONT is consumed by them before it can
  pend for a waiter. Verified: a sigwait waiter never wakes.
- Mojo cannot install stateful C signal handlers (W0.2 finding).

The port resets SIGTSTP to SIG_DFL (`signal(2)`; an inherited `SIG_IGN`
would silently swallow the stop) and calls `kill(0, SIGTSTP)`: the
kernel stops every thread, and execution resumes at the statement after
the kill exactly when SIGCONT continues the group — the same observable
behaviour upstream produces. Caveat documented for callers: an
*orphaned* process group (own session, no controlling tty) discards stop
signals by POSIX rule, so suspend must run in a non-orphaned group.

## 5. Pty driver mechanics (scripts/test-pty.py)

- The driver spawns the mojo binary from `.pixi/envs/default/bin`
  directly, with the `pixi run` environment (`MODULAR_HOME`,
  `CONDA_PREFIX`, `PATH`): it must be the driver's own child (a
  `pixi run mojo` chain leaves a pixi parent in between) so `waitpid`
  can observe the *program*'s job-control stop.
- The child gets its **own process group inside the driver's session**
  (setpgid in child and parent): its `kill(0, SIGTSTP)` then reaches
  only itself, the group is not orphaned (the driver is a session
  member and the child's parent), and the test harness's own shell is
  never stopped. A whole new session (start_new_session) was tried
  first and cannot work: it is an orphaned group, so POSIX discards the
  SIGTSTP.
- The driver ignores SIGTSTP for defense in depth; the child inherits
  the ignore and `suspend()` resets it — exercising exactly the
  inherited-ignore case the library handles.
- The resize scenario must drain the initial size events `start()`
  emits (TERM-015) before waiting for the *changed* WindowSize the size
  watcher publishes (TERM-016).

## 6. A Mojo program never has a controlling terminal (TERM-005)

The mojo launcher `setsid()`s itself before running user code (verified
for both `mojo run` and native `mojo build` binaries, through pixi and
spawned directly): the program always ends up in a session with no
controlling terminal, so `open("/dev/tty")` fails with ENOENT even in
a fully attached interactive shell. `tui.term.ffi.acquire_controlling_tty`
(setsid + TIOCSCTTY) is the test-scenario way back: the pty child
re-acquires the driver's pty as its controlling terminal, after which
`open_tty_console` opens `/dev/tty` end to end. The driver spawns that
scenario's child WITHOUT its own process group (a group leader can never
`setsid`), while the suspend scenario's child keeps its own group.

Related driver detail: `read_until` starts a fresh buffer per marker,
so a child that prints two markers back to back lets the first read
swallow both and the second read fail. Every child scenario sleeps
between its markers to keep them in separate pty chunks.

## 7. Mojo destroys values at their last use

A value's `__deinit__` runs right after its LAST USE, not at scope end:
the W1.1 pty child's error-exit branch never touched its `Terminal`
after `start()`, so the terminal was torn down (stopped, console
restored) immediately after `start()` — before the scenario's ready
marker printed. Any branch that needs the terminal later must use it
(the error path can name it in the `raise Error(...)` arguments, which
the child now does); `tui.term.terminal` documents the rule at the
Terminal pinning note.

## 8. TestSuite timing output is unreliable

`std.testing`'s per-test durations are not wall time (a 50 ms sleep can
report as seconds; the summary can exceed real runtime by orders of
magnitude while the process finishes in seconds). Never use the bracket
numbers as evidence about latency; measure with `now_ms()` or an outer
`time` when timing matters (the escape-timeout tests do).
