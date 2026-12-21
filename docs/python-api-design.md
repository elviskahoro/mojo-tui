# Python-facing API for tui (design, #84; packaging spike #88)

Status: built. `python/ext/tui_ext.mojo` is the `tui_ext` extension;
`examples/python/counter.py` is the Python counter (the other "done when"
item of #84), verified against `examples/counter.mojo`'s script and
expectations (final count 1, resets 1, ticks 6, quit) in the RWX sandbox.
Blockers #42, #52, #53, #54, #70, #75 are all closed.

Run it:

    bash python/build.sh   # -> python/out/tui_ext.so
    PYTHONPATH=python/out:examples/python python3 examples/python/counter.py
    PYTHONPATH=python/out:examples/python python3 examples/python/test_counter.py

`scripts/test.sh` (extras) builds the extension and runs both.

## Direction

An in-process Python extension module (`PythonModuleBuilder`, `mojo build -O3
--emit shared-lib`). Modular documents this path as early-stage; the API may
change between toolchain releases (Mojo is pinned exactly, so we absorb that).
`PyInit_*` must be `def PyInit_x() abi("C") -> PythonObject`.

Rejected: a per-call subprocess (milliseconds per call) and a helper process
behind a pipe protocol (tens of microseconds, extra serialization). Measured
boundary cost of the extension is 0.02 us per call, so neither is needed.

## Performance rules (the point of using Mojo)

1. Coarse calls. Pass a whole table/string/model and get a whole result back;
   never call Mojo per cell or per character.
2. Opaque handles. `Style`, `Program`, `Form`, `Logger` stay in Mojo memory;
   Python holds a handle.
3. Python `update`/`view` callbacks run at Python speed under the GIL; the
   speedup lives in rendering, width, layout, diffing and formatting.
4. Build with `-O3`.

Measured (benchmarks/, Linux x86_64, RWX sandbox): `Table.render` was 8 ms per
row because every styled `Style.render` rebuilt the Unicode width tables
(514 us -> 3.8 us per render after caching them once per process in
`tui.term.width`). 80 rows: 670 ms -> 4 ms. A `rich` baseline is not measured
yet (no pip in the sandbox image).

## Surface crossing the boundary

Built in `tui_ext` (all coarse, string/value in, string/value out):

| Type | Crossing | Status |
|---|---|---|
| `Color` | spec string -> `[r,g,b,a]` 16-bit (`color_rgba16`) | built |
| `Style` | text + fg spec + bold -> styled string (`style_render`) | built |
| `Table` | `list[list[str]]` -> rendered string (`render_table`) | built |
| text utils | `strip_ansi`, `text_width` | built |
| `Program`/`Model` | `run_app(model, messages)` (below) | built (scripted loop) |
| `Logger` | — | deferred: log-to-string is pure, so it can cross coarse later |
| `Form` | — | deferred: needs the declarative-description shape first |
| `Command`/`FlagSet` (cobra/pflag) | — | deferred: process-style goldens already cover CLI use |

### Program/Model contract (built)

Messages and commands cross as plain values, per D1/D2:

    msg = {"kind": "key", "key": "up"|"down"|"r"|"q"|..., "code": int}
        | {"kind": "tick", "at_ns": int}
        | {"kind": "window", "width": int, "height": int}
        | {"kind": "quit", "code": int}
        | {"kind": "app", "name": str}
    cmd = "" | "quit" | "emit:<name>"

`run_app` calls `model.update(msg)`, appends `model.view()` to the frames,
then executes the returned cmd: `""` is none, `"quit"` stops the loop,
`"emit:<name>"` enqueues an app message next (the counter's `r` reset,
exactly the W0.2 spike's D2 round-trip). Any other cmd raises — unsupported
commands fail loudly, never silently drop. It returns
`{"frames": [...], "quit": bool}`; exhausting the message list without a
quit cmd reports `quit=False`.

Scope limit, stated plainly: `run_app` is the scripted-message loop (the
W3.9 counter shape), not the interactive tty `Program`. Driving a real
terminal from a Python model is a follow-up; the contract above is what
that loop will keep.

### Reference ports (bubblepy, pygloss)

Neither port is vendored in this repo and the `PLAN.md` the issue pointed
at does not exist here, so this comparison is against their public shape
only: an Elm-style model with `update`/`view`. That shape is kept. The one
deliberate deviation is commands: where a Python port can return closures,
Mojo lambdas capture by reference and cannot escape into another thread
(W0.2 finding), so cmds cross as data strings (`""`/`"quit"`/`"emit:<name>"`)
and the Mojo loop executes them. Batch/tick/every cmds will need string
encodings of the same kind when the tty loop lands.

## Threading and GIL

- Mojo owns the terminal and the message loop (D1, D2, D4 unchanged).
- A Python model's `update`/`view` is called only from the single
  message-loop thread, which acquires the GIL around each call. Other Mojo
  threads (D4 command threads) never touch Python objects: a Python
  command is run on the loop thread or posts a message back.
- Messages crossing the boundary are plain values (str, int, tuple), not
  arbitrary Python objects, matching the closed message union (D1).

## Packaging

- No bundling of Modular SDK libraries (owner decision, D18). Modular's
  published guidance: depend on Mojo/`mojo-compiler` externally and cite the
  Modular Community License; bundling needs contacting licensing@modular.com,
  which we are not doing.
- Every option therefore needs Mojo installed on the target machine. A plain
  `pip install` with no Mojo is not reachable. This includes the existing
  `tui-charmtone` binary, which links `libKGENCompilerRTShared.so`.
- Mojo users: a conda package via `pixi-build-mojo` (no cross-compiling;
  build per platform). Python users: extension `.so` built per platform.
- Backend stays setuptools + subprocess (D19).

## Open

- Interactive tty `Program` driven by a Python model (see scope limit above).
- `Logger` / `Form` / `FlagSet` crossings (deferred rows in the table).
- aarch64 and macOS builds of `tui_ext`; TestPyPI publish (needs token and
  macOS runner). The tone extension already builds on aarch64 (#88).
