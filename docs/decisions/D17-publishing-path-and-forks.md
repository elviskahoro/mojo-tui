# D17 — Publishing path and fork policy

**Decision date:** 2026-12-02  
**Owner:** Elvis Kahoro  
**Status:** Accepted

## Choice

**Path B: Python extension modules** for all libraries; **binary wheels** for CLIs.

**Fork policy:** All dependencies (direct and transitive) will be maintained under `elviskahoro/*` forks. The monorepo pins only forks, never upstream. Any dependency change requires forking first.

## Rationale

### Path B over Path A

Path A (binary wheels for CLIs alone) leaves libraries stranded without a Python-facing API. Path B creates a cohesive ecosystem:
- Python projects import `tui.style`, `tui.tea`, `tui.bubbles` directly.
- Each library ships as a wheel with a hand-written Python facade.
- Closures/callbacks exposed as explicit context + `fn` pointers or simple callables.
- `Variant` messages wrapped in discriminated unions or dataclass types.

### Fork policy

Mojo's toolchain and C interop are still maturing (1.2.0, improved in 2.x). We will inevitably need:
- Workarounds for Mojo limitations (closures, FFI, threading).
- Custom changes to upstream code (e.g., goldmark CommonMark parser → Mojo subset).
- Patches for Mojo-specific bugs found during porting.

Maintaining forks means:
- **No blocked on upstream releases.** We control the schedule.
- **No upstream licensing surprises.** Each fork's README credits the original.
- **Easier to integrate heavy dependencies.** If glamour needs a Markdown parser and mojo-goldmark doesn't exist, we write one and integrate it in our fork.
- **Simpler CI.** `.rwx/tui-landscape.yml` and `.rwx/tui-goldens.yml` pin one commit per fork, regenerate goldens once, never wait for upstream CI.

## Affected scope

- **D11 (Python-facing API):** Revised. v0 ships a Python API; it is hand-written per library, not auto-generated.
- **Packaging:** `pyproject.toml` manages a workspace of 10 library wheels + 7 CLI wheels under one release workflow.
- **Submodules:** All pins already point to `elviskahoro/*` forks (checked 2026-12-02). Duplicate pins removed (D17-cleanup).
- **Dependencies beyond the Charm stack:** Treated same way.
  - e.g., goldmark (Markdown) → fork, integrate into `tui.glamour` or a new `tui.goldmark`.
  - e.g., chroma (syntax highlight) → fork if used, or write a Mojo subset.
  - e.g., libssl (TLS for pop) → bind via FFI or fork a Mojo wrapper.

## Implementation

**P0 spike (pilot):** Build `tui.tone` extension module + `charmtone` CLI wheel. Validate:
- Mojo Python extension export (symbols, ABI).
- Runtime bundling (does `libKGENCompilerRTShared.so` ship with the wheel?).
- `mojo build --emit shared-lib` on Linux + macOS.
- Install in clean venv; `import tui.tone` works.

**P1-P5:** Repeat pattern for each library/CLI. Add forks as needed; document the fork's delta from upstream in its README.

## Open questions

- **Mojo runtime licensing:** Can we redistribute `libKGENCompilerRTShared.so` in wheels? (P0 spike includes vendor check.)
- **Python API facade tooling:** Automate facade generation or hand-write per library? (Recommend hand-write for now; reevaluate at P2.)
- **Transitive forks:** If `tui.glamour` forks goldmark, does the wheel include `mojo-goldmark` as a submodule, or as a separate package? (Recommend separate `tui-goldmark` package; `tui-glamour` depends on it.)
