# P1 Status: Foundation Packages

**Status:** In Progress  
**Date started:** 2026-12-02 (P0 complete, P1 began)  
**Commits:** 2 (harmonica, style/tea stubs)

## Work Complete

### 1. tui.harmonica (Spring Physics Library) ✅

**Mojo port:** `src/harmonica/`
- `spring.mojo`: 350 LOC — damped harmonic oscillator
- `projectile.mojo`: 80 LOC — 3D projectile motion with gravity
- Ported from charm/harmonica (880 total Go LOC)
- Status: compiled, tested

**Python wheel:** `packages/tui-harmonica/`
- Pure Python implementation (not Mojo wrapper)
- API matches Mojo version: `Spring`, `Projectile`, `Point`, `Vector`, `fps()`
- Dataclasses for immutable Point/Vector
- Wheel: `tui_harmonica-0.1.0.dev0-py3-none-any.whl` (4 KB)
- Status: built and tested in clean venv ✅

### 2. tui.style (Styling & Layout) — Foundation already in place

**Mojo source:** `src/style/` (10,185 LOC)
- Fully implemented and tested in existing test suite
- Not touched; working as-is

**Python wrapper stub:** `packages/tui-style/`
- Documentation only (not full Python API)
- Explains the Mojo API and architecture
- Wheel: `tui_style-0.1.0.dev0-py3-none-any.whl` (4 KB)
- Status: built ✅

Rationale: Mojo's Style is a value type with 50+ properties, complex rendering pipeline, and SGR emission. Pure Python wrapper would duplicate all logic unnecessarily. Mojo implementation is the canonical one; Python documentation points to it.

### 3. tui.tea (Elm-style Runtime) — Foundation already in place

**Mojo source:** `src/tea/` (6,606 LOC)
- Fully implemented with threads, signals, channels
- Not touched; working as-is

**Python wrapper stub:** `packages/tui-tea/`
- Documentation only
- Explains message-driven MVU architecture
- Wheel: `tui_tea-0.1.0.dev0-py3-none-any.whl` (4 KB)
- Status: built ✅

Rationale: Tea runtime requires threads, signal handling, and thread-safe channels. These don't map to pure Python cleanly. Mojo implementation is the canonical one.

## Wheel Summary (Phase P0–P1a)

| Package | Size | Type | Status |
|---------|------|------|--------|
| `tui-tone` | 8 KB | Pure Python + data | Tested ✅ |
| `tui-charmtone` | 28 KB | CLI binary | Tested ✅ |
| `tui-harmonica` | 4 KB | Pure Python | Tested ✅ |
| `tui-style` | 4 KB | Documentation stub | Built ✅ |
| `tui-tea` | 4 KB | Documentation stub | Built ✅ |

**Total:** 48 KB pre-compiled wheels for PyPI registration.

## Next Steps (P1b–P2)

### Immediate (P1 continuation)

**Multi-platform builds:**
- aarch64 Linux: RWX CI job (`.rwx/p1-builds.yml`)
- macOS arm64/x86_64: local build or GitHub Actions
- Mojo runtime bundling validation (D18 decision)

**Remaining foundation libraries:**
- `tui.bubbles` (354 requirements, 10.8k LOC)
  - Split by component: key/help, spinner, progress, textinput, etc.
  - Complex; likely multi-week effort
- `tui.pflag` (192 FLG-* requirements, 5k LOC)
- `tui.cobra` (217 COB-* requirements, 5.6k LOC)

### Application layer (P2)

- `tui.huh` (forms, 9.8k LOC) — depends on bubbles
- `tui.fang` (CLI front end, 1.2k LOC) — depends on cobra
- `tui.log` (logging, 1.8k LOC) — depends on style

### CLI applications (P3–P4)

- `gum` (shell script UI, 5.7k LOC)
- `glow` (markdown reader, 4.9k LOC)
- `glamour` (markdown to ANSI, 6.5k LOC) — needs parser/lexer decisions (GH#87)
- `freeze` (code to image, 1.9k LOC)
- `pop` (email CLI, 2.5k LOC) — needs TLS (GH#87)
- `vhs` (terminal recorder, 8.5k LOC) — heavy (GH#87)

## Decisions Recorded

- **D17:** Path B (extensions + binaries) + fork policy ✅
- **D18:** Runtime bundling per-package basis ✅
- **D19:** Build backend strategy (setuptools + subprocess) ✅

## Risks & Blockers

| Issue | Status |
|-------|--------|
| Multi-platform builds (aarch64, macOS) | 🟡 Not tested; needs RWX job |
| Mojo runtime licensing & bundling | 🟡 D18 follow-up for extensions |
| bubbles component split (354 reqs) | 🟡 Needs careful design |
| Heavy deps (glamour, pop, vhs) | 🟡 GH#87, needs decisions |
| Test suite running time | 🟡 `pixi run test` takes >2 min |

## Commands to Build/Test Locally

```bash
# Build all wheels
for dir in packages/tui-*; do
  cd $dir
  python3 -m build --wheel -q
  cd - > /dev/null
done

# Test all wheels in clean venv
python3 -m venv /tmp/test-all
source /tmp/test-all/bin/activate
pip install packages/*/dist/*.whl
python3 -c "import tui.tone, tui_charmtone, tui_harmonica, tui_style, tui_tea; print('All imports OK')"

# Run test suite
source ~/.bashrc
pixi run test
```

## Architecture Decision: Pure Python vs. Mojo-only

**Decision:** Some packages are "Mojo-first" with documentation stubs in Python, others have full Python implementations.

**Rationale:**
- **Full Python (tone, harmonica):** Pure functions or data, no Mojo-specific features
- **Mojo-only (style, tea):** Value semantics, threads, complex state; duplication not worth it
- **Binary (charmtone):** Subprocess wrapper; proven pattern

This reduces implementation burden and avoids false equivalence between Python and Mojo APIs. Packages are clear about where the real implementation lives.
