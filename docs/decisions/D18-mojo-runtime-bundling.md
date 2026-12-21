# D18 — Mojo runtime bundling

**Status:** decided (P0 spike, #88). **Decision:** do not bundle the Mojo runtime.

## Evidence (RWX sandbox, Linux x86_64, Mojo 1.2.0)

- `mojo build --emit shared-lib src/tone/__init__.mojo` yields a static 14 KB
  `.so` with no `PyInit_*` symbol: it is not importable from Python.
- `packages/tui-tone/ext/tone_ext.mojo` (a `PythonModuleBuilder` facade) builds to
  an importable extension (`hex_of("Charple") == "#6B50FF"`, 79 palettes) but
  `ldd` shows it needs `libKGENCompilerRTShared.so`, `libMSupportGlobals.so`
  and `libAsyncRTRuntimeGlobals.so` from the pixi/conda env.
- The conda metadata for those packages says `LicenseRef-Modular-Proprietary`.
  Redistribution rights are not established, so bundling them in a public wheel
  is not allowed until Modular's terms are confirmed in writing.

## Consequences

- Shipping wheels stay: `tui-tone` (pure Python data facade, `py3-none-any`)
  and `tui-charmtone`. Correction: the charmtone binary is NOT self-contained;
  `ldd` shows it needs `libKGENCompilerRTShared.so`, so it only runs where the
  Mojo runtime is installed (see "Owner decision" below).
- The extension module is a build-validated spike, not published. Revisit when
  the licence is confirmed or Mojo ships a redistributable runtime.
- Follow-up: confirm the licence with Modular; test aarch64 and macOS builds.

## Owner decision (2026-12-15)

- Do not contact Modular and do not bundle SDK components.
- Modular's published guidance (forum, May 2026): listing Mojo/`mojo-compiler`
  as an external dependency is fine (reference the Modular Community License
  in LICENSE/README); bundling SDK redistributables falls under licence
  Section 3 and requires contacting licensing@modular.com.
- `PyInit_*` must be `abi("C")`; an `@export` without `abi` only warns today.
- Direction: wheels that carry only our own code and document Mojo as an
  external dependency, or a persistent helper-process boundary for Python
  (see the #84 design doc). `tui-charmtone` must document the runtime
  dependency instead of claiming it is self-contained.

## Python 3.14 revalidation (2026-12-21, issue #88)

- Target moved to Python 3.14 (`python_requires = ">=3.14"` in
  `packages/tui-tone` and `packages/tui-charmtone`; root `pyproject.toml`
  `requires-python = ">=3.14"`).
- `tui-tone` wheel (`py3-none-any`, pure-Python facade) builds and
  installs into a clean CPython 3.14.4 venv; `tui.tone.palettes()` = 79.
- The `tone_ext` Mojo extension still builds (`mojo build --emit
  shared-lib`) and imports under CPython 3.14 (`hex_of("Charple") ==
  "#6B50FF"`), with `LD_LIBRARY_PATH` pointing at the pixi lib dir for
  `libKGENCompilerRTShared.so`. It stays unpublished per the decision
  above.
- `tui-charmtone` wheel (`py3-none-linux_x86_64`) builds; the embedded
  binary's RUNPATH is the build machine's absolute pixi lib path, so it
  only runs where that exact Mojo runtime install exists. The runtime
  dependency must be documented wherever the wheel is published; the
  binary is not self-contained and must not be described as such.
- Not yet done: TestPyPI publication (manual-dispatch workflow, needs
  the `TEST_PYPI_TOKEN` secret) and aarch64/macOS builds.

## `charmtone list` + publish pipeline fixes (2026-12-21, issue #88)

- The `charmtone list` success criterion had no implementation: the CLI
  only knew `css|scss|vim`. Added `render_list()` (`Name HEX` per key,
  Keys() order) behind `charmtone list`, with a byte-exact golden
  (`tests/goldens/tone/cli/list.golden`) compared in `scripts/test.sh`
  alongside css/scss/vim.
- `.rwx/publish-testpypi.yml` claimed to publish both wheels but only
  built and uploaded `tui-tone`, and never built the charmtone binary —
  so a charmtone wheel built there would have been platform-tagged with
  no binary inside. It now builds the binary with Mojo, builds both
  wheels, runs `twine check`, smoke-tests both in a clean venv
  (`tui.tone.palettes()` = 79, `charmtone list` = 79 lines), then
  uploads both. Same binary-build step added to
  `.rwx/p1-wheel-builds.yml` and a `charmtone list` check to
  `.rwx/aarch64-extension.yml`.
- `packages/tui-charmtone/setup.py` now fails closed when
  `build/charmtone` is missing instead of silently shipping a
  binary-less platform wheel.
- Still blocked on the owner: the actual TestPyPI upload needs the
  `TEST_PYPI_TOKEN` vault secret, and macOS arm64/x86_64 builds need a
  macOS runner. Linux aarch64 was verified earlier (RWX run linked on
  issue #88).
