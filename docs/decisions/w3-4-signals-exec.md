# W3.4 — Signals, resize, window size; exec, suspend, resume

Task W3.4 (02-runtime §4.4/§4.5, RT-053..RT-075; upstream
bubbletea@6b30ecf `exec.go`, `tty.go`, `tea.go`, `signals_unix.go`,
`screen.go`). This note records the decisions that are not already
captured in the spec or the W0.2 spike findings.

## No C callbacks: a machine-code signal trampoline

Go maps signals onto channels with `os/signal.Notify`. Mojo 1.2 has no
`@cfunc` (no way to compile a C-callable callback), and the
`sigwait`-in-one-thread alternative is unusable here: the Mojo runtime
keeps helper threads whose signal masks we do not control, so
process-directed signals are consumed (ignored) by those threads before
any single thread can `sigwait` them — verified empirically; a self-
`kill(pid, SIGWINCH)` followed by `sigwait` hangs forever.

The design (`src/tea/signals.mojo`):

- One machine-code trampoline is written into an anonymous mapping and
  installed as the handler for every watched signal via `signal(2)`. It
  increments a per-signal counter and a total epoch counter in a
  separate read-write page, and touches nothing else — async-signal-safe
  by construction. The encodings are assembler-generated (clang;
  `ARM_TRAMPOLINE` for arm64, `X86_TRAMPOLINE` for x86-64), each
  patching in the counter page address at runtime.
- The code page is mapped `MAP_JIT` on macOS (arm64 W^X forbids plain
  RWX mappings and requires `pthread_jit_write_protect_np` to be
  toggled around the writes); on Linux a plain RWX anonymous mapping is
  used. The counter page is ordinary RW memory so the handler can write
  it from whichever thread the kernel picks.
- A Mojo-side `SignalBroker` polls the counter page (bounded waits,
  yield-then-sleep slices) and carries the upstream semantics:
  one-shot SIGINT/SIGTERM (after the message the default disposition is
  restored, like Go's `signal.Stop` — a second real `kill` terminates),
  ignore-signals drops deliveries while set, SIGWINCH repeats, SIGCONT is
  internal to suspend.

The handler runs on *some* thread of the process; delivery to a parked
runtime thread can be delayed, which is why every wait is deadline-
bounded rather than unblocking.

## Orphaned process groups and the SIGSTOP fallback (RT-061)

Upstream suspends with `kill(0, SIGTSTP)` and blocks for SIGCONT. In an
**orphaned process group** — which is what every headless environment
is (no parent session owns a controlling terminal; verified on this
sandbox and true for RWX CI) — the kernel *discards* job-control stop
signals (SIGTSTP/SIGTTIN/SIGTTOU), so the process never stops.
Upstream Go has exactly the same failure mode there.

`suspend_process` therefore sends SIGTSTP (the spec's letter, and the
only stop signal in interactive terminals), then checks after a grace
window whether execution continued (a real stop would have paused us
inside the window; a resume during the window is already visible in the
counter) and, only then, sends SIGSTOP — which is *not* subject to the
orphan rule — to make the stop real. In an interactive terminal the
fallback never fires; the residual race (the TSTP handler thread not
yet scheduled at the check) would cost a second resume in the worst
case, which we accept.

The suspend harness (`cmd/w34suspend`) runs `setsid()` first so the
group stop can never reach the test runner's group, and
`tests/test_w34_suspend.mojo` observes the stop with
`waitpid(WUNTRACED)`, resumes with SIGCONT, and asserts the restored
state through the child's outcome file.

## POSIX-only scope (RT-062)

RT-062 ("SuspendMsg is ignored on platforms without suspend (Windows)")
is vacuous in this port: there is no Windows target (the D-series
decisions keep the port POSIX; `SUSPEND_SUPPORTED` is the compile-time
record).

## exec details

- `posix_spawn` (never `fork` from the multithreaded runtime) wires the
  child's stdin/stdout to the session fds (a disabled stdin opens
  `/dev/null`, like upstream's nil `cmd.Stdin`); stderr is inherited.
  argv/envp arrays are built in mmap'd pages — Mojo pointers cannot be
  offset, so the string arena and the pointer array are separate pages
  and each page's base address doubles as the corresponding C argument.
  envp is built explicitly from the caller's list: passing envp=NULL
  gives the child an *empty* environment (verified), unlike the
  `execve` idiom; upstream inherits `os.Environ()` through the program
  environ, which is wave 3.1's `p.environ`.
- `ExecResult` replaces upstream's `ExecCallback`: the app loop wraps
  the result in its own message (D2 closures stay app-local).
- FFI pitfalls found here: `ioctl`/`open` are variadic and need
  `num_fixed_args=2` (without it the JIT mis-marshals the pointer and
  the kernel returns EFAULT); a stack buffer returned from a helper
  function dangles (its frame dies before the FFI call runs) — buffers
  live in the caller's frame (`_fill_cstr`).

## What is deliberately not here yet

- RT-063's full re-emission of view modes (alt screen, mouse, title,
  progress spacers, keyboard flags) and the byte-exact exec/resize
  goldens (`exec/exec_inline.golden`, `program/resize_inline.golden`,
  `program/resize_implausible_dropped.golden`, …) are blocked on wave
  3.1 (the program loop) and wave 3.7 (the cursed renderer). They are
  listed as missing goldens in the task summary. W3.4 asserts the
  program-state half (raw mode re-entered, termios equal to the
  program's raw state) and the renderer resize/stale-frame latch
  (RT-074/RT-075) against the W1.10 renderer.
- The generic event loop lives in the application module (W0.2 spike
  finding: generic value flow across modules corrupts values), so the
  signal events and `ExecResult` are mapped to `Msg[A]` by the app;
  `tui.tea.messages` gained `interrupt()`/`suspend()`/`resume()`
  factories for that mapping.
