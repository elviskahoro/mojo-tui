# Python-facing API for tui (design, #84; packaging spike #88)

Status: design. The Python counter app (the other "done when" item of #84) is
not built yet.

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

Style/Color, Table/List/Tree rendering (string in, string out), Logger,
Form (declarative description in, results out), Command/FlagSet, and
Program/Model. Program/Model is the hard one (below); the rest are pure
functions or handles.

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

- Python counter app on the extension (W3.9 example).
- aarch64 and macOS builds; TestPyPI publish (needs token and macOS runner).
- Reference ports (bubblepy, pygloss) comparison.
