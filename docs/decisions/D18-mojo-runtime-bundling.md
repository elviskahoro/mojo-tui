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
  and `tui-charmtone` (self-contained binary, no runtime libs).
- The extension module is a build-validated spike, not published. Revisit when
  the licence is confirmed or Mojo ships a redistributable runtime.
- Follow-up: confirm the licence with Modular; test aarch64 and macOS builds.
