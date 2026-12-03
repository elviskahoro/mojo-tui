---
name: tui-mojo-testing
description: Build, test and debug the Mojo code in this repo (elviskahoro/tui) using the RWX sandbox and the sharded CI. Use when running or writing Mojo tests, when `pixi run test` or the RWX `test` check is red or slow, when a test hangs or crashes, or before merging Mojo changes.
---

# Testing the tui Mojo port

## Default workflow

1. Export the RWX token (`AGENTS.md`, "RWX CLI").
2. Iterate in the sandbox (Linux, cached toolchain, syncs uncommitted edits):
   `rwx sandbox exec -- pixi run mojo run -I build -I . tests/test_<name>.mojo`
   (`rwx sandbox exec -- pixi run test` for everything; `rwx sandbox stop` when done).
3. Confirm with `rwx run .rwx/tui-landscape.yml --wait` (4 shards, ~4 min).
   Read the shard logs (`rwx results <run>`, `rwx logs <task-id>`); a green
   status is not proof a test actually ran.
4. Merge only when CI is green. Record anything surprising in
   `docs/learnings.md`.

## Writing tests

- File `tests/test_<area>.mojo`, `TestSuite.discover_tests[__functions_in_module()]().run()`.
- Every requirement ID (CMP-, TERM-, STY-, ...) appears in a test name or
  docstring so `grep -r CMP-SPN-003 tests/` finds it.
- Foreign threads get raw pointers only, and the owner must be kept alive
  past the last use: `_ = owner.some_method()` after the final `join`
  (Mojo destroys a value right after its last use; see learnings).
- Do not pass a list element straight into a variadic call
  (`style.render(frames[i])` crashes the JIT); copy to a local first.
- Linux is the target: pty masters return `EIO` (not EOF) when the slave
  closes; there is no controlling tty in CI.

## Debugging a hang or crash

- Hung test file: the runner kills it after `TUI_TEST_FILE_TIMEOUT` seconds
  and prints `TIMEOUT: <file>`. Bisect by generating a copy of the file whose
  `main` calls each test in turn after `print("RUN <name>", file=stderr)`.
- Get thread stacks: `mojo build -g ... -o build/x`, run it, then
  `sudo gdb -p <pid> -batch -ex "thread apply all bt 12"` (install gdb with
  `sudo dnf install -y gdb` locally; apt in the sandbox). A thread stuck in
  `pthread_mutex_lock` on garbage memory means a use-after-free.
- `mojo run` may segfault *after* the Summary when a thread was leaked on
  purpose; see how `tests/test_w31_program.mojo` ends with `_exit(0)`.

## Runner knobs (`scripts/test.sh`)

`TUI_TEST_PART=mojo|extras|all`, `TUI_TEST_JOBS` (parallel files per
process), `TUI_TEST_FILE_TIMEOUT` (default 300), `RWX_PARALLEL_INDEX` /
`RWX_PARALLEL_TOTAL` (shard by file size, round-robin).
