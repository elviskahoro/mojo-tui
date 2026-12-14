# P0 spike: Packaging and Python extension export

**Goal:** Validate the packaging strategy (Path B + fork policy, D17) by building and publishing a pilot wheel to TestPyPI.

**Artifacts:** `tui-tone` (extension module) and `tui-charmtone` (binary CLI) wheels on TestPyPI.

**Success criteria:**
- [ ] `mojo build --emit shared-lib` exports `tui.tone` as a `.so` on Linux x86_64/aarch64 and macOS arm64/x86_64.
- [ ] Wheel installs in a clean Python 3.11+ venv without Mojo installed.
- [ ] `python -c "import tui.tone; print(tui.tone.palette('monokai_spectrum'))"` works.
- [ ] Mojo runtime (if bundled) is redistributable under its licence.
- [ ] `tui-charmtone` binary runs as a console script: `charmtone list`.
- [ ] Both wheels install on Linux and macOS, Python 3.11, 3.12, 3.13.

**Timeline:** 1 week (5 days single agent + 2 days review/publish).

---

## 1. Setup

### 1a. Create `pyproject.toml` and wheel build config

**Location:** `/home/vercel-sandbox/tui/`

**What it needs:**
- Workspace root that lists `tui-tone` and `tui-charmtone` as build targets.
- Use `pyproject.toml` for each with standard wheel metadata.
- Mojo build hooks: custom build backend or `build` + `subprocess` to call `mojo build`.

**Reference:** Compare with ruff's approach (ruff publishes both extension modules and CLI wheels). The pattern is:
```toml
[build-system]
requires = ["maturin>=1.0,<2.0"]  # or hatchling + custom hooks
build-backend = "maturin.build"

[project]
name = "tui-tone"
version = "0.1.0.dev0"
...
```

For Mojo, since there's no official `maturin` equivalent yet, we'll use a custom hook that:
1. Calls `mojo build --emit shared-lib src/tone -o build/`.
2. Runs `pip install build && python -m build --wheel`.

**Spike task:** Write a minimal `build.py` hook that integrates `mojo build` into the standard Python build pipeline.

### 1b. Determine Mojo runtime bundling

**Question:** Does the wheel need to ship `libKGENCompilerRTShared.so` etc., or is the Mojo runtime a separate dependency?

**How to test:**
1. Build `src/tone` with `mojo build --emit shared-lib src/tone -o /tmp/tone_so`.
2. Check for runtime symbol deps: `ldd /tmp/tone_so.so` (Linux) or `otool -L /tmp/tone_so.dylib` (macOS).
3. If `libKGENCompilerRT*` appears, those are runtime libraries. Check if they're already installed in the system Python or Mojo environment.
4. If bundling is needed, check Mojo's licence: can we redistribute them?

**Spike deliverable:** A `docs/decisions/P0-mojo-runtime-bundling.md` decision doc with the answer.

---

## 2. Build `tui.tone` as a Python extension module

### 2a. Write a Python facade for `tui.tone`

**What it exposes:**
- `tone.Palette` → struct with RGB fields.
- `tone.palette(name: str) -> Palette` → lookup by name (e.g., `"monokai_spectrum"`).
- `tone.palettes() -> list[str]` → list of available palette names.

**File structure:**
```text
src/tone/
  __init__.mojo        # (exists)
  python_binding.mojo  # NEW: exports fn for Python
  
src/tone/py/
  __init__.py          # NEW: minimal facade for IDE/typing
  tone.py              # (optional, for standalone testing)
```

**Implementation:**
In `python_binding.mojo`, define:
```mojo
@export  # (Mojo 1.2+ decorator, TBD if it exists; check Mojo docs)
fn py_palette(name: String) -> PythonObject:
    """Python-facing facade for tone.palette()."""
    # Call the Mojo implementation, return as Python dict or dataclass
```

Then `src/tone/py/__init__.py` can type-stub this for IDEs.

### 2b. Create wheel packaging

**File:** `/home/vercel-sandbox/tui/pyproject-tone.toml` (or use a monorepo layout with subdirs).

```toml
[project]
name = "tui-tone"
version = "0.1.0.dev0"
description = "Charm tone palettes, ported to Mojo and published as a Python extension"
authors = [{name = "Elvis Kahoro", email = "elvis@elvis.ai"}]
requires-python = ">=3.11"

[build-system]
requires = ["build", "wheel"]
build-backend = "build_mojo_tone:build_backend"  # Custom hook
```

**Custom build hook:** `build_mojo_tone.py`
```python
def build_wheel(wheel_directory, config_settings=None, metadata_directory=None):
    # 1. Run: mojo build --emit shared-lib src/tone -o build/tone_ext
    # 2. Copy .so to wheel layout: build/lib.*/tui/tone.so
    # 3. Run standard bdist_wheel
    # 4. Return wheel filename
```

---

## 3. Build `tui-charmtone` as a binary CLI wheel

### 3a. Compile the CLI

**Current state:** `cmd/charmtone/` exists (verify).

**Build:**
```bash
mojo build cmd/charmtone/main.mojo -o build/charmtone
```

**File:** `/home/vercel-sandbox/tui/pyproject-charmtone.toml`

```toml
[project]
name = "tui-charmtone"
version = "0.1.0.dev0"
description = "Charm tone palette CLI, ported to Mojo"
authors = [{name = "Elvis Kahoro", email = "elvis@elvis.ai"}]
requires-python = ">=3.11"
scripts = { charmtone = "tui_charmtone:main" }  # or console_scripts entry

[build-system]
requires = ["build", "wheel"]
build-backend = "build_mojo_charmtone:build_backend"
```

**Custom hook:** `build_mojo_charmtone.py`
```python
def build_wheel(wheel_directory, ...):
    # 1. Run: mojo build cmd/charmtone/main.mojo -o build/charmtone_bin
    # 2. Copy binary to: build/scripts/ or as package data
    # 3. Create console_scripts entry in wheel metadata
    # 4. Return wheel filename
```

---

## 4. Build, test, and publish

### 4a. Local build on Linux (x86_64)

```bash
cd /home/vercel-sandbox/tui
python -m build --wheel -C pyproject-tone.toml -o build/wheels/
python -m build --wheel -C pyproject-charmtone.toml -o build/wheels/

# Test install in a fresh venv
python -m venv /tmp/test-venv-linux
source /tmp/test-venv-linux/bin/activate
pip install build/wheels/tui_tone-0.1.0.dev0-cp311-cp311-linux_x86_64.whl
python -c "import tui.tone; print(tui.tone.palette('monokai_spectrum'))"
pip install build/wheels/tui_charmtone-0.1.0.dev0-py3-none-linux_x86_64.whl
charmtone list  # Should work
```

### 4b. Cross-build or use CI for aarch64/macOS

If Mojo's `mojo build` supports cross-compilation (check docs), build all variants locally. Otherwise:
- **aarch64 Linux:** RWX sandbox (`.rwx/p0-wheel-builds.yml` task targeting aarch64 runner).
- **macOS arm64/x86_64:** Use CI or build on a Mac with Mojo installed.

Collect wheels into `build/wheels/` for all platforms.

### 4c. Publish to TestPyPI

```bash
pip install twine
twine upload --repository testpypi build/wheels/tui_tone-*.whl build/wheels/tui_charmtone-*.whl
```

**Verify on TestPyPI:**
```bash
pip install --index-url https://test.pypi.org/simple/ tui-tone
python -c "import tui.tone; tui.tone.palette('monokai_spectrum')"
```

---

## 5. Documentation and decisions

### 5a. Update D11 to reflect Path B + forks

**File:** `spec/README.md` cross-cutting decisions table.

Change D11 from:
> Python-facing API: not in v0.

To:
> Python-facing API: Path B (extension modules). Hand-written per-library. Forks maintained under elviskahoro/*.

### 5b. Record runtime bundling decision

**File:** `docs/decisions/P0-mojo-runtime-bundling.md`

Answer:
- Does the wheel bundle Mojo's runtime libraries?
- Under what licence can we redistribute?
- Do we add `mojo>=1.2.0` as a wheel dependency, or vendor the runtime?

### 5c. Record build system choice

**File:** `docs/decisions/P0-wheel-build-backend.md`

Decide:
- Use custom `build_*.py` hooks (simplest for now)?
- Migrate to `maturin` if it gains Mojo support?
- Use Hatchling + custom hooks?

---

## 6. Work breakdown

**Task 1 (2 days):** Setup and build hooks
- Create `pyproject-tone.toml` and `pyproject-charmtone.toml`.
- Write `build_mojo_tone.py` and `build_mojo_charmtone.py` custom hooks.
- Local `mojo build` works for both on Linux x86_64.

**Task 2 (1 day):** Python facade for tone
- Implement `tui.tone.python_binding.mojo` with `@export fn py_palette(...)`.
- Write `src/tone/py/__init__.py` stubs.
- Local test: `import tui.tone; tui.tone.palette('monokai_spectrum')`.

**Task 3 (1 day):** Multi-platform builds
- RWX job for aarch64 Linux.
- macOS builds (local or CI).
- Collect wheels into `build/wheels/`.

**Task 4 (1 day):** Publish and test
- TestPyPI upload.
- Install from TestPyPI on Linux + macOS.
- Verify `import` and CLI execution.
- Document runtime bundling and build backend in decision files.

---

## 7. Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Mojo's Python export API may not support custom types | Spike includes prototyping `@export` on a simple function; fall back to returning `PythonObject` / JSON if needed |
| Runtime library linking on macOS differs from Linux | Build on both platforms early; check `ldd` / `otool` output |
| TestPyPI upload fails (wheel format, signatures) | Test locally with `twine check` before uploading |
| Mojo 1.2.0 has bugs in `--emit shared-lib` mode | File issues, seek workarounds, escalate to Modular if blocking |

---

## 8. Success handoff to P1

If P0 succeeds:
- Both wheels are available on TestPyPI.
- `tui-tone` can be imported and used from Python.
- `tui-charmtone` runs as a CLI.
- Build system is documented and reproducible.
- **Then:** Repeat pattern for `tui-style` and `tui-tea` (Phase P1).
