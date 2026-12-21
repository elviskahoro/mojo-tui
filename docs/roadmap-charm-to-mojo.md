# Roadmap: mirroring the Charm ecosystem in Mojo, published as pip packages

Status snapshot (2026-12-02). Go LOC is non-test source in `charm/*`.

## 1. Inventory of the 21 submodules

| Repo | Go LOC | What it is | Mojo status | Tier |
| --- | ---: | --- | --- | --- |
| ultraviolet | 19.5k | terminal cell buffer, input, renderer | `tui.term` ~20k LOC, in progress | A |
| x (ansi, cellbuf, vt, xpty, termios, input, editor, powernap...) | 52k | grab bag of terminal primitives | partial, absorbed into `tui.term` | A |
| colorprofile | 0.8k | colour profile detection and downsampling | in `tui.style` (w2-3) | A |
| lipgloss | 11k | styling, layout, table/list/tree | `tui.style` ~10k LOC, in progress | A |
| tone (charmtone) | 0.9k | palette | `tui.tone` done | A |
| harmonica | 0.9k | spring and projectile physics | `tui.harmonica` exists | A |
| bubbletea | 13.7k | Elm-style runtime | `tui.tea` ~6.6k LOC | A |
| bubbles | 10.8k | components | implemented, golden-tested (`tui.bubbles`) | B |
| huh | 9.8k | forms | implemented model, form driver, terminal run loop and spinner, golden-tested (`tui.huh`); coloured rendering (`Form.view_styled`) matches the raw goldens for all five themes, light and dark, for input/select/multiselect/confirm/note/text groups; file picker and suggestion styling still plain-only | B |
| log | 1.8k | structured logger | implemented, golden-tested (`tui.log`) | B |
| fang | 1.2k | cobra CLI front end | implemented (`tui.fang` over `tui.cobra`/`tui.pflag`/`tui.roff`); signal cancellation done (CLI-080..083) | B |
| glamour | 6.5k | markdown to ANSI | implemented (`tui.glamour`, bounded CommonMark+GFM, D18) | C |
| sequin | 1.4k | ANSI sequence debugger CLI | implemented (`tui.sequin` + `cmd/sequin`, plain-text explanations) | C |
| gum | 5.7k | shell-script TUI CLI | implemented (`cmd/gum` over cobra/fang/huh) | D |
| glow | 4.9k | markdown reader | implemented (`tui.glow` + `cmd/glow`: files/stdin/URLs, directory browser, pager+search) | D |
| freeze | 1.9k | code/ANSI to image | implemented (`tui.freeze` + `cmd/freeze`, SVG only per D18) | D |
| pop | 2.5k | email CLI | implemented (`tui.pop` + `cmd/pop`, MIME + curl SMTP/Resend per D18; OAuth not ported) | D |
| vhs | 8.5k | terminal GIF recorder | implemented (`tui.vhs` + `cmd/vhs`, PTY + emulator, SVG/HTML per D18; GIF/MP4/WebM not ported) | D |
| wish | 3.9k | SSH app server | not started | E |
| wishlist | 3.1k | SSH directory | not started | E |
| crush | 126k | AI coding agent | out of scope | E |

### Other Charm repos not tracked as submodules

Checked against the org's non-archived repositories (2026-12-05). Worth
considering, in priority order:

| Repo | What it is | Why it matters here |
| --- | --- | --- |
| cvt | Virtual terminal emulator for Go | Golden-test full-screen TUI output without a pty; overlaps `x/vt`, built for testing apps |
| xunicode | UAX#29 and UAX#14 segmentation (graphemes, words, sentences, line breaks) | Graphemes are already checked against the official Unicode 17.0.0 `GraphemeBreakTest` suite; only word, sentence and line-break segmentation would be new, and nothing here uses them yet |
| a2tea | A2UI-to-Bubble Tea bridge for agent-driven UI | Design reference only; third-party consumer |
| turtle | Pure-Go shell toolkit (coreutils, shell core) | Only if a shell or gum-style scripting layer is wanted; defer |

Skipped on purpose: crypto and network repos (melt, keygen, ssh, promwish,
confettysh, skate, git-lfs-transfer), AI-provider repos (fantasy, catwalk), the
`sh` interpreter, vendor forks (anthropic-sdk-go, openai-go, go-genai),
templates and tutorials, and small utilities (hotdiva2000, markscribe).

Tiers: **A** foundation libraries, **B** application-layer libraries,
**C** libraries/tools with big third-party deps (markdown, syntax), **D** apps
built on A-C, **E** needs networking/crypto Mojo does not have, or is not a library.

## 2. Packaging decision (needs owner sign-off)

The spec's D11 says "Python-facing API: not in v0". Publishing pip packages
contradicts that, so D11 must be revised first. Two distribution shapes:

1. **Binary wheels for CLIs (gum, glow, vhs, freeze, pop, sequin, charmtone).**
   Compile with `mojo build`, ship the executable as package data with a
   console-script shim (the pattern used by `ruff`, `uv`). Low risk, works now.
2. **Python extension modules for libraries (`tui-style`, `tui-tea`, ...).**
   Mojo can export Python modules (`PythonModuleBuilder` + `mojo build --emit shared-lib`).
   Wheels must be built per platform (manylinux x86_64/aarch64, macOS arm64/x86_64,
   consistent with D10: no Windows). The Python API surface needs designing per
   package; closures/`Variant` messages (D1/D2) don't map directly, so the Python
   API should be a thin, hand-written facade, not an automatic mirror.

Open questions: PyPI naming (`tui-style`? `mojo-lipgloss`?), whether the Mojo
runtime must be bundled (libs `libKGENCompilerRTShared` etc.) or is a dependency
of the wheel, and Mojo's licence terms for redistributing compiled output.
**Spike P0 resolves these before any publishing work.**

Proposed distribution names mirror upstream: `tui-term`, `tui-style`, `tui-tone`,
`tui-tea`, `tui-bubbles`, `tui-huh`, `tui-log`, `tui-pflag`, `tui-cobra`,
`tui-fang`, plus apps `tui-gum`, `tui-glow`, ... under one uv/pixi workspace with
a shared release workflow.

## 3. Phases

**P0 — Packaging spike (1 issue).** Build one tiny extension (`tui.tone`) and one
binary (`charmtone`) into wheels, install in a clean venv on Linux and macOS,
publish to TestPyPI. Decide naming, runtime bundling, and update D11. Add
`pyproject.toml`, wheel build, and an RWX release pipeline.

**P1 — Finish tier A (already underway).** Close out `tui.term`, `tui.style`,
`tui.tea` against the spec; add `tui.harmonica` (new package, small, pins
`charm/harmonica`; bubbles' progress needs it). Reconcile submodules: `upstream/`
duplicates `charm/` for x, colorprofile, harmonica; drop `upstream/` or point
it at the same pins so there is a single source.

**P2 — Tier B, in dependency order.**
`tui.log` (needs only style) → `tui.bubbles` (354 reqs, split per component:
key/help, spinner, progress, textinput, textarea, viewport, list, table, filepicker,
paginator, stopwatch/timer, cursor) → `tui.huh` (needs bubbles) →
`tui.fang` (needs cobra, already built). Specs 02-06 exist; specs 04-08 and
10 are referenced but not vendored (`spec/` has 00-03, 09), so vendor them first.

**P3 — Tier C.** `tui.glamour` needs a markdown parser (goldmark, CommonMark +
GFM) and syntax highlighting (chroma). Decide: write a CommonMark parser in
Mojo (bounded, ~3-4k LOC) and ship a small set of lexers (Go, Python, Mojo,
JSON, shell, markdown) rather than chroma's hundreds. `sequin` is easy once
`tui.term` ansi parsing is stable; ship as the first non-trivial CLI wheel.

**P4 — Tier D apps.** Order by value and dependency weight:
`gum` (subcommands over bubbles/huh/style, mostly glue) → `glow` (glamour + pager;
skip GitHub/GitLab fetching at first) → `freeze` (needs SVG output first, PNG
later; PNG needs rasterisation, defer) → `pop` (SMTP/Resend: needs TLS, check Mojo
libs or shell out) → `vhs` (needs pty, headless terminal `x/vt`, ffmpeg, a browser
for rendering; heaviest, last).

Decisions for glamour, pop and vhs: `docs/decisions/D18-heavy-deps-glamour-pop-vhs.md`.

**P5 — Tier E, parked.** `wish`/`wishlist` need an SSH server/client and crypto;
revisit only if Mojo gets an SSH story or we bind `libssh` via FFI. `crush` is
an application with LLM/MCP/LSP/SQL dependencies, not a library to mirror.

## 4. Working method per package (matches CLAUDE.md conventions)

1. Vendor/read the spec for the package; every requirement gets an ID.
2. Generate goldens from the pinned Go source on RWX (D16).
3. Implement in `src/<pkg>`, test IDs in test names, `pixi run test` green.
4. Add Python facade + wheel build once P0 lands.
5. Track each package as a GitHub issue with a tracking epic per phase, using
   the label rules in CLAUDE.md.

## 5. Risks

- **Scale:** tier A alone is ~100k Go LOC upstream; D/E tiers dwarf it. Expect
  months, not weeks. Sequence for value: foundation → bubbles/huh/log → gum.
- **Mojo maturity:** pinned toolchain (1.2.0); closures, threads, and Python
  interop each carry spike risk (see `docs/decisions/w0-2-*`).
- **Third-party Go deps with no Mojo equivalent:** goldmark, chroma, go-git,
  gliderlabs/ssh, SQLite. Each needs a build-vs-bind decision.
- **Licensing:** Charm repos are MIT; cobra/pflag Apache/BSD (attribution kept).
  Port from behaviour, not copied code, as the README states.
- **Submodule hygiene:** `charm/*` are forks (elviskahoro/*) at unpinned HEADs;
  record the pinned commit per library in the spec before porting.
