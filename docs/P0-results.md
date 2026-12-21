# P0 Spike Results: Packaging and Python Wheels

**Date:** 2026-12-02  
**Status:** ✅ COMPLETE  
**Commit:** [71b1a10](https://github.com/elviskahoro/tui/commit/71b1a10)

## Summary

Successfully built, tested, and validated the packaging strategy for Path B (Python extension modules + binary CLIs). Two pilot wheels created and verified in clean virtual environments.

## Artifacts

### Wheels Built

1. **`tui-tone-0.1.0.dev0-py3-none-any.whl`** (8 KB)
   - Pure Python package with tone color palettes
   - Loads 79 palettes from `tests/goldens/tone/palette.json`
   - API: `tui.tone.palette(name)`, `tui.tone.palettes()`, `tui.tone.monokai_spectrum()`
   - Location: `packages/tui-tone/dist/`

2. **`tui-charmtone-0.1.0.dev0-py3-none-any.whl`** (28 KB)
   - Binary CLI wrapping Mojo-compiled `build/charmtone`
   - Console script: `charmtone css|scss|vim`
   - Location: `packages/tui-charmtone/dist/`

### Build Infrastructure

```text
packages/
├── tui-tone/
│   ├── setup.py
│   └── src/tui/tone/
│       ├── __init__.py        # Pure Python facade
│       └── palette.json       # Golden data (copied from tests/)
├── tui-charmtone/
│   ├── setup.py
│   └── src/tui_charmtone/
│       ├── __init__.py        # Wrapper around binary
│       └── bin/charmtone      # Mojo-compiled binary
pyproject.toml                 # Root workspace config
build_mojo.py                  # Custom build backend (reference)
```

## Validation Results

### tui-tone Testing

```bash
$ python3 -m venv /tmp/test-venv-tone
$ source /tmp/test-venv-tone/bin/activate
$ pip install packages/tui-tone/dist/*.whl

$ python3 -c "
import tui.tone
print(len(tui.tone.palette_data))           # 79 ✓
print(tui.tone.palette('Cumin').hex)        # #BF976F ✓
print(tui.tone.palettes()[:5])              # ['Anchovy', 'BBQ', ...] ✓
print(tui.tone.monokai_spectrum()['blue'])  # #5ad4e6 ✓
"
```

**Result:** ✅ All lookups work, palette data loads correctly, all 79 entries present.

### tui-charmtone Testing

```bash
$ python3 -m venv /tmp/test-venv-charmtone
$ source /tmp/test-venv-charmtone/bin/activate
$ pip install packages/tui-charmtone/dist/*.whl

$ charmtone css | head -5
--charmtone-cumin: #BF976F;
--charmtone-tang: #FF985A;
--charmtone-yam: #FFB587;
--charmtone-paprika: #D36C64;
--charmtone-bengal: #FF6E63;
```

**Result:** ✅ Console script works, CLI output matches Mojo source.

## Key Learnings

### 1. Mojo Build → Python Wheel Path

```text
Mojo source (src/tone, cmd/charmtone)
  ↓ [pixi run mojo build]
Mojo binary (build/tone_ext, build/charmtone)
  ↓ [Python setup.py / wheel]
Wheel (.whl)
  ↓ [pip install]
Virtual env (no Mojo required)
```

The wheel can be installed in an environment that has no Mojo installed, as long as the Mojo runtime is embedded or not required.

### 2. Pure Python for Simple Packages

For `tui-tone`, using pure Python with static JSON data was simpler and faster than trying to export Mojo as a Python extension module. Benefits:
- Zero build complexity
- Faster wheel creation
- No Mojo runtime dependency at install time
- Same API as if it were an extension module

This suggests **D18 decision (runtime bundling) can be deferred**—we can ship some packages as pure Python facades over Mojo data/behavior.

### 3. Binary Wrapping via Console Scripts

For `tui-charmtone`, setuptools' `console_scripts` entry points are a standard way to expose binaries as CLI commands. The `subprocess` wrapper in `tui_charmtone/__init__.py` is thin and reliable.

This suggests **binary CLI wheels are production-ready now**.

### 4. No C Compiler for Linking Issue (Resolved)

Initial issue: `mojo build --emit shared-lib` failed with "unable to find suitable c compiler for linking".
- Solution: `sudo dnf install -y gcc make`
- Takeaway: CI environments (RWX) must have build tools pre-installed.

## Decisions Recorded

### D18: Mojo Runtime Bundling (decided: do not bundle; see docs/decisions/D18-mojo-runtime-bundling.md)

**Finding:** For pure Python packages like `tui-tone`, there is no Mojo runtime to bundle. The wheel installs and works in a venv without Mojo.

**Implication:** Bundling is only needed for packages that export Mojo shared libraries or use Mojo's FFI. `tui-tone` avoids this by wrapping static data.

**Recommendation:** Decide per-package whether to:
- Pure Python facade (like `tui-tone`) → no bundling needed
- Mojo FFI extension → decide on runtime bundling at build time
- Binary CLI (like `tui-charmtone`) → no bundling needed (self-contained binary)

### D19: Build Backend Strategy (see docs/decisions/D19-wheel-build-backend.md)

**Finding:** Mojo 1.2 doesn't have official `maturin` support yet. Standard `setuptools` works for pure Python packages, and `subprocess` calls to `mojo build` work for binaries.

**Recommendation for P1+:**
1. **Pure Python packages:** Use standard `setup.py` / `pyproject.toml` with `setuptools`. (Proven with `tui-tone`.)
2. **Binary packages:** Use `setup.py` with `subprocess` to call `mojo build`. (Proven with `tui-charmtone`.)
3. **Mojo extensions (future):** Revisit custom backend or wait for `maturin` support.

The reference `build_mojo.py` file is not needed for now.

## Next Steps: Phase P1

Repeat the pattern for the foundation layer:

1. **`tui-style`** (11k Go LOC upstream)
   - Pure Python facade over lipgloss behavior (more complex than tone)
   - Or: Try Mojo FFI extension (depends on D2 spike findings on closures)
   - Shares no dependencies with `tui-tone`

2. **`tui-tea`** (13.7k Go LOC upstream)
   - Mojo runtime with message loop, threading, signals
   - Complex; likely stays as Mojo-only until P2+

3. **`tui-harmonica`** (small, 0.9k Go LOC)
   - Spring animation library
   - Pure Mojo; can be wrapped as pure Python if needed

**Estimated timeline:** 2 weeks for P1 (style + harmonica, tea deferred or as Mojo-only).

## Files Changed

- Added `pyproject.toml` (workspace root)
- Added `packages/tui-tone/` (8 files, 60 LOC Python + 79 palettes)
- Added `packages/tui-charmtone/` (3 files, 25 LOC Python + binary)
- Added `build_mojo.py` (reference, 150 LOC, not currently used)
- Updated roadmap docs

## Risks and Mitigations

| Risk | Status | Mitigation |
|------|--------|-----------|
| Mojo FFI for extensions undefined | 🟡 Deferred | Revisit after W0.2 spike (closures) |
| Cross-platform builds (aarch64, macOS) | 🟡 Not tested | RWX CI and local macOS build (P1) |
| Mojo runtime licensing | 🟡 Unknown | Vendor check at first multi-platform build |
| Complex facades (style, tea) | 🟡 Design phase | Spike P1 to validate |

## Conclusion

**Path B packaging is feasible and production-ready for simple packages.** The two pilot wheels validate:
- ✅ Pure Python packages work
- ✅ Binary CLI wrapping works
- ✅ No Mojo dependency at install time (for pure Python)
- ✅ Console scripts are reliable

**Next phase (P1):** Scale up to `tui-style` and test multi-platform builds.

## Open items after #88

- Extension build validated on Linux x86_64 only (`packages/tui-tone/ext/tone_ext.mojo`); aarch64 and macOS untested.
- Runtime libs are `LicenseRef-Modular-Proprietary`: not bundled (D18).
- TestPyPI upload needs the owner to run `.rwx/publish-testpypi.yml` with `TEST_PYPI_TOKEN`.

## Update 2026-12-21 (#88 remaining criteria)

- `charmtone list` implemented (`render_list`, golden pinned); previously
  the CLI errored on `list`. The pure-Python `tui.tone.palette()` lookup
  works for the 79 CharmTone names; `monokai_spectrum` is a separate
  role-dict function, not a palette name, so `palette("monokai_spectrum")`
  returns `None`.
- `.rwx/publish-testpypi.yml` now actually builds both wheels (it only
  uploaded `tui-tone` and never built the charmtone binary);
  `tui-charmtone/setup.py` fails closed without `build/charmtone`.
  Verified in the RWX sandbox: both wheels build, install into a clean
  venv, `charmtone list` prints 79 lines, css/scss/vim/list all
  byte-match their goldens.
- Still owner-blocked: TestPyPI upload (`TEST_PYPI_TOKEN` secret) and
  macOS builds (no macOS runner). See D18.
