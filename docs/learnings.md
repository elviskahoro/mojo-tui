# Learnings

Non-obvious things we hit while porting Charm to Mojo (toolchain pinned at
Mojo 1.2.0) and running the suite on RWX. Add to this file when something
cost real time and the code alone does not explain it.

## Mojo 1.2

### A list element passed straight into a variadic call crashes the JIT

`style.render(frames[i])` (a `List[String]` element handed directly to a
variadic `*strs: String` parameter) crashes under `mojo run` with a stack
trace inside `libKGENCompilerRTShared.so`. Copy the element into a local
first:

```mojo
var f = self.spinner.frames[self._frame]
return self.style.render(f)
```

Found porting the spinner (`src/bubbles/spinner.mojo`).

### `Optional[Styles]` crashes the JIT; struct default args OOM the compiler

An `Optional[Styles]` (large struct payload) crashes under `mojo run` at
runtime, and a struct-valued default argument (`p: Painter = Painter()`) makes
the compiler run out of memory. Pass the struct explicitly (a bool + value
pair, or an overload) instead of an Optional or a default instance.

### Values are destroyed right after their last use

If you hand a raw pointer to a value (a `Program` control block, a
`CancelToken`) to another thread, or store it in something that outlives the
statement, the owner is destroyed after its last *named* use, freeing the
memory the pointer points at. Symptoms: a thread blocks forever in
`pthread_mutex_lock` on freed memory, a waiter never sees state change, or a
segfault. Keep the owner alive past the last use of its raw pointer:

```mojo
join(tid)
_ = p.is_killed()   # keepalive: the killer thread locks p's control block
```

This was the whole story behind the "RT-014 deadlock" in
`tests/test_w31_program.mojo` (issue #93): five tests were missing the
keepalive that RT-028 already had.

### No global variables

`var counter = ...` at file scope is an error. For process-wide state (the
component id counter) we map one anonymous page at a fixed hint address with
`MAP_FIXED_NOREPLACE`; see `src/bubbles/ids.mojo`. It is not atomic across
threads, which is fine for state only touched on the message-loop thread.

### Process-wide state: `std.ffi._Global`

For a lazily created global holding a real value (strings, handles) use the
stdlib's named global instead of the mmap page trick:

```mojo
from std.ffi import _Global

def _init() -> Logger: ...
comptime _DEFAULT = _Global["unique_name", _init]
var p = _DEFAULT.get_or_create_ptr()   # raises; Pointer[mut=True, T, MutUntrackedOrigin]
p[] = new_value
```

`init_pointee_move` does not exist on this toolchain's pointer types, so a
malloc-and-move approach does not work. `global` is a keyword, so a module
cannot be called `global` (`tui.log.defaultlog`). Used by
`src/log/defaultlog.mojo`; the mmap page in `tui.bubbles.ids` is only needed
for plain integers.

### Syntax and library changes that bit us

- `fn` is removed: use `def`.
- Expressions are not allowed at file scope (no `__all__ = [...]`).
- Math lives under `std.math` (`from std.math import exp, sqrt`), not `math`.
- `len(String)` is rejected: use `s.byte_length()`.
- Helper methods cannot take `out self`; do the work inline in `__init__`.
- Discard unused results explicitly (`_ = list.pop()`).

### Function types cannot be stored in `Optional` or struct fields

`Optional[def(GoTime) -> GoTime]` is rejected ("`Optional` parameter `T` has
`AnyType` type"), and passing a plain `def` to a `def(...) raises -> String`
parameter fails with "cannot be converted ... thin". `tui.log` therefore models
`TimeFunction`/`CallerFormatter` as data (`Options.time_fixed`, `time_utc`,
`caller_fixed`) and the log tests dispatch cases by name instead of by
function value.

### `String(s[byte=a:b])` assigned back to `s` is an aliasing error

`s = String(s[byte=0:end])` fails with "aliasing values passed immutably ...".
Bind the slice to a temporary first (`var t = String(s[byte=0:end]); s = t`).

### `mojo run` can segfault at exit when a thread is leaked on purpose

RT-032 deliberately leaks an unresponsive input reader. Under `mojo run` the
JIT is torn down while that thread is alive and the process segfaults *after*
the suite has printed its Summary (the `mojo build` binary exits cleanly).
`tests/test_w31_program.mojo` flushes and calls `_exit(0)` after a passing
run. A failing suite raises first, so failures are still reported.

## Linux vs macOS

### A pty master returns EIO, not EOF, once the slave side is closed

Reading the master of a pty whose slave fds are all closed fails with `EIO`
on Linux and returns 0 (EOF) on macOS. Code developed on macOS then fails in
CI with "could not read from input: read failed". `drain_fd`
(`src/term/tty.mojo`) treats a read error as end of stream.

## Test runner and CI (RWX)

### xargs and background jobs replace stdin with /dev/null

`scripts/test.sh` runs test files concurrently with `xargs -P`. Tests that
read stdin then see `/dev/null`. The runner duplicates the caller's stdin to
fd 3 and gives it back to each test (`<&3`).

### Give every test file a timeout

A single hung file used to eat the whole 15-minute task limit and hide that
the rest of the suite was fast. `TUI_TEST_FILE_TIMEOUT` (default 300 s) fails
the one file with `TIMEOUT: <file>` instead.

### Shard by file size, not by name

Files are sorted by size and dealt round-robin across `RWX_PARALLEL_TOTAL`
shards so the slow, large files spread out. 4 shards x 4 jobs took the suite
from "over 15 minutes" to about 3.5 minutes.

### RWX details

- `filter:` on a task limits both its cache key *and* which workspace files
  exist on disk. The task still needs `use: code`; the filter then keeps only
  the listed files. We use it to make `pixi install --locked` a cache hit
  unless `pixi.toml` or `pixi.lock` change.
- A task that fetches a private repo needs `github-token: ${{ github.token }}`
  on `git/clone`. Without it the failure shows up in
  `code.get-latest-sha-for-ref` as "Invalid username or token" (this is what
  made `pullfrog-approval` fail).
- A green run is not proof the step worked: read the task logs. The
  `pullfrog-approval` log shows `===== Pullfrog verdict: APPROVE =====` when
  the review really ran.
- Check CI before merging. Statuses on `main` showed `RWX: test` red for a
  long time before anyone noticed.

## RWX sandbox (fast iteration without pushing)

`.rwx/sandbox.yml` is a persistent cloud sandbox with the same toolchain as
CI (cached `pixi install --locked`, 4 CPUs). Local edits sync up before every
command and results sync back; no commit or push needed.

```bash
rwx sandbox exec -- pixi run mojo run -I build -I . tests/test_cmp_spn.mojo
rwx sandbox exec -- bash -c 'TUI_TEST_PART=mojo RWX_PARALLEL_INDEX=0 RWX_PARALLEL_TOTAL=8 pixi run bash scripts/test.sh'
rwx sandbox push      # sync only
rwx sandbox stop      # tear down
```

Measured: first start ~56 s, then a single test file in ~4 s. Use it to
reproduce CI-only failures (Linux, no controlling tty) from a laptop. Wrap
commands in `pixi run` so `mojo` is on PATH, and create the `build/tui`
symlink first if you call `mojo` directly (`scripts/test.sh` does it for you).
Sandboxes are keyed by git branch plus the config path, so worktrees get
separate sandboxes.

## Goldens beat the submodule

The `charm/*` submodules are shallow clones of each fork's *current* HEAD,
which can be newer than the commit the spec and the committed goldens were
generated from (bubbles: spec/goldens pin `1deada9`, submodule HEAD is
`e209d47`). They can differ in behaviour: the stopwatch at the pin adds
`Interval` per tick (golden: 1s, 2s, 3s), while HEAD measures wall-clock.
Port to the goldens and spec (D16), use the submodule only to understand
structure, and check `tests/goldens/<lib>/MANIFEST.tsv` before assuming a
behaviour from the Go source. Drive tests from the goldens
(`tools/bubbles/gen_golden_data.py` embeds them as `tests/bubbles_golden_data.mojo`)
rather than from hand-written expectations: ports that "passed" my own tests
had never been compared with upstream output.

## Go text and logfmt quirks pinned by the log goldens

- Text separators follow the record *position*: a skipped first element (an
  empty level badge) still leaves a leading space before the message
  (`level_style_empty_string`). Skipped elements later in the record do not.
- logfmt strips bad characters from keys (`a b` -> `ab`) and only omits the pair
  when nothing is left; it does not drop the pair for a bad key.
- Reserved keys `caller` and `prefix` with non-string values are dropped in Text
  and JSON but kept by logfmt (`caller=7`).
- Go's no-colour writer discards stray invalid UTF-8 bytes (`a\xffb` prints as
  `ab`), so `tui.log` drops them on the NoTTY path only.

## Read the pinned upstream source

`charm/*` submodules are empty until initialised, but the pinned commit is
available: `git submodule update --init --depth 1 charm/bubbles`, then
`git -C charm/bubbles fetch --depth 1 origin <pin> && git -C charm/bubbles
checkout <pin>` (pins are in `tests/goldens/README.md`). Do not commit the
submodule pointer change. Spec prose is sometimes wrong where the source is
clear: help's `shouldAddItem` only stops when the ellipsis fits (the spec said
it always stops), which explained five "non-monotone" help goldens.

### Big structs of Style fields: `@no_inline` `__init__` only (Mojo 1.4 nightly)

A struct with many `Style` fields (`FieldStyles`, `TextAreaStyles`,
`help.Styles`) gets a synthesized `__init__`/`__copyinit__`/`__moveinit__` that
is inlined into every use site and can cost minutes per test file (#375).
Mark `__init__` `@no_inline` to keep compile time down.

Do **not** hand-write `__moveinit__`/`__copyinit__` that moves fields with
`take.field^` or copies with `existing.field.copy()` inside those methods: on
current Mojo 1.4 nightly the compiler reports `'None' has no attributes`, and
`mojo precompile` on the whole `tui` package fails until those methods are
removed (synthesized copy/move is fine). `RoffWriter.take` should swap out
`self._buf` and reinitialize it to `String()` after moving the buffer out.

## Extern declarations must match the stdlib's (found building cmd/gum)

A libc extern declared with `external_call["name", ...]` in one module and
used with a different signature elsewhere (including inside the stdlib's own
`print`, `exit`, `free`, `open`) fails at LLVM lowering with `existing
function with conflicting signature`, but only in binaries that link both.

- `tui.log` used `std.sys.exit` and an `Int`-returning `free`; both clashed
  with `tui.pflag`'s `exit` extern and the stdlib's `free` once `cmd/gum`
  linked `tui.log` next to `tui.cobra`. `tui.log` now calls
  `external_call["exit", Int]` like pflag does, and no longer frees its 64-byte
  mutex (a deliberate leak; see `src/log/logger.mojo`).
- The stdlib's builtin `open` clashes with `tui.term.ffi`'s `open`, so
  programs that import `tui.term` should read files through shell helpers
  (`cat`) instead of `with open(...)`. `cmd/gum` does this in `spin`.
- A program that imports `tui.pflag`/`tui.cobra` must not use `std.sys.exit`
  itself; define `exit()` as `external_call["exit", Int](code)`.
