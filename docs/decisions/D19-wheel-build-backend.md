# D19 — Wheel build backend

**Status:** decided (P0 spike, #88). **Decision:** setuptools per package, with
`mojo build` invoked from the package's `setup.py`/CI step when a binary is
needed. No custom PEP 517 backend and no maturin (it targets Rust/Cargo).

- Proven by `packages/tui-tone` and `packages/tui-charmtone` (#89).
- `build_mojo.py` stays as an unused reference; it is the starting point if an
  extension wheel is ever shipped (needs platform tags, see D18).
- Publishing: `.rwx/publish-testpypi.yml` (manual dispatch, needs the
  `TEST_PYPI_TOKEN` vault secret).
