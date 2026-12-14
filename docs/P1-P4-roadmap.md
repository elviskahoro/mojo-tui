# P1–P4 Roadmap: Implementation Phases

**Current state:** P0 complete, P1a/b complete, P1c (multi-platform CI) ready.

## Phase Breakdown

### Phase P0: Packaging & Strategy ✅ COMPLETE

- Decision D17 (Path B + forks): locked
- Decision D18/D19 (runtime bundling, build backend): locked  
- Pilot wheels built and tested:
  - `tui-tone` (8 KB, pure Python)
  - `tui-charmtone` (28 KB, CLI binary)
  - `tui-harmonica` (4 KB, pure Python)
- Build infrastructure created (setuptools + subprocess)
- Documentation stubs for complex packages (style, tea)

**Commits:** a184cd4, ada22bc, 71b1a10, 9d65fa6, 9adbdc9, 1da871a, fc6cbe0, 043418f

---

### Phase P1: Foundation Layer

**Goal:** Complete `tui.{tone,tea,style,harmonica}` and add `tui.{log,pflag,cobra}`.

#### P1a: Small utilities ✅ COMPLETE

- `tui.harmonica`: Spring physics library
  - Mojo source: 450 LOC (spring.mojo + projectile.mojo)
  - Python wrapper: 350 LOC
  - Status: **tested ✅**

#### P1b: Documentation stubs ✅ COMPLETE

- `tui.style`: 10.2k LOC Mojo (complete, fully functional)
  - Python wrapper: documentation only (4 KB wheel)
  - Status: **tested ✅**
  
- `tui.tea`: 6.6k LOC Mojo (complete, threads + signals)
  - Python wrapper: documentation only (4 KB wheel)
  - Status: **tested ✅**

#### P1c: Multi-platform CI ✅ READY

- RWX build config: `.rwx/p1-wheel-builds.yml`
- Builds all wheels on Linux x86_64
- Ready to extend to aarch64, macOS (platform-specific)
- Status: **config valid, ready to run**

#### P1d: Logging library (TODO)

- **Repo:** `charm/log` (1.8k LOC upstream)
- **Package:** `tui.log`
- **Scope:** Structured logger with levels, colors, formatting
- **Dependencies:** style (colors, formatting)
- **Effort:** 3–5 days (small, style dependency already done)
- **Blockers:** None

#### P1e: Pflag (command-line flags) (TODO)

- **Repo:** `spf13/pflag` (5.3k LOC upstream)
- **Package:** `tui.pflag` (already 5.3k LOC Mojo in src/pflag)
- **Scope:** POSIX-style flag parser with value binding
- **Dependencies:** None (pure parsing library)
- **Status:** Mojo implementation exists; create Python wrapper
- **Effort:** 2–3 days (wrapper + tests)
- **Blockers:** None

#### P1f: Cobra (command-line framework) (TODO)

- **Repo:** `spf13/cobra` (5.6k LOC upstream)
- **Package:** `tui.cobra` (already 5.6k LOC Mojo in src/cobra)
- **Scope:** Hierarchical command runner with help, usage, completions
- **Dependencies:** pflag (P1e)
- **Status:** Mojo implementation exists; create Python wrapper
- **Effort:** 3–4 days (wrapper, help templates, man pages)
- **Blockers:** P1e (pflag)

#### P1g: Bubbles components (TODO)

- **Repo:** `charm/bubbles` (10.8k LOC upstream)
- **Package:** `tui.bubbles`
- **Scope:** 18 components (cursor, spinner, progress, list, table, tree, etc.)
- **Components in dependency order:**
  1. Leaf utilities: `key`, `runeutil`, `memoization` (500 LOC)
  2. Leaf components: `cursor`, `spinner`, `timer`, `stopwatch`, `progress`, `paginator`, `help`, `viewport`, `filepicker` (3.5k LOC)
  3. Composite: `textinput` (cursor), `textarea`, `table`, `tree`, `list` (5k LOC)
- **Dependencies:** style, tea, harmonica (progress spring), pinned fuzzy (list filtering)
- **External algorithms needed:**
  - Spring physics animation (harmonica, done in P1a)
  - Fuzzy matching (pinned upstream/fuzzy v0.1.3, Mojo wrapper needed)
  - Width tables (term/width, exists in src/term)
  - Duration formatting (Go `time.Duration.String()`, must port or approximate)
  - File mode formatting (Go `os.FileMode`, must port for filepicker)
- **Effort:** 4–6 weeks (large, well-specified, many components)
- **Blockers:** Fuzzy wrapper (small), style/tea/harmonica (all done)

**P1 total effort:** 5–7 weeks from start

---

### Phase P2: Application Layer

**Goal:** Add forms, logging, and CLI framework.

#### P2a: Huh (Forms library) (TODO)

- **Repo:** `charm/huh` (9.8k LOC upstream)
- **Package:** `tui.huh`
- **Scope:** Form builder with text input, select, multiselect, confirm
- **Dependencies:** bubbles, style, tea
- **Status:** Spec exists (spec/04-forms.md)
- **Effort:** 3–4 weeks (depends on bubbles completion)
- **Blockers:** P1g (bubbles)

#### P2b: Fang (CLI front end) (TODO)

- **Repo:** `charm/fang` (1.2k LOC upstream)
- **Package:** `tui.fang`
- **Scope:** Thin wrapper around cobra for interactive CLI
- **Dependencies:** cobra, style, tea
- **Status:** Spec exists (spec/06-cli.md)
- **Effort:** 1–2 weeks
- **Blockers:** P1f (cobra)

#### P2c: Roff (man page generator) (TODO)

- **Repo:** `muesli/roff` (200 LOC)
- **Package:** `tui.roff` (already 900 LOC Mojo in src/roff)
- **Scope:** Generate roff (man page) markup
- **Dependencies:** None
- **Status:** Mojo implementation exists; create Python wrapper
- **Effort:** 2–3 days
- **Blockers:** None

**P2 total effort:** 4–5 weeks

---

### Phase P3: Tools & CLI Applications

**Goal:** Add CLI tools: glamour (markdown renderer), gum (shell script UI), glow (markdown reader).

#### P3a: Glamour (Markdown to ANSI) (BLOCKED on GH#87)

- **Repo:** `charm/glamour` (6.5k LOC upstream)
- **Package:** `tui.glamour`
- **Scope:** Markdown rendering with syntax highlighting
- **Dependencies:** style, term, (goldmark parser?, chroma lexers?)
- **Decision needed (GH#87):**
  - Write CommonMark parser in Mojo (3–4k LOC) or use Go goldmark?
  - Implement lexer subset vs. full chroma port?
  - Skip highlighting for v0?
- **Effort:** 2–3 weeks (after decision)
- **Blockers:** GH#87 (parser/lexer decisions)

#### P3b: Gum (Shell script TUI) (TODO)

- **Repo:** `charm/gum` (5.7k LOC upstream)
- **Package:** `tui.gum` (CLI executable)
- **Scope:** Subcommands (choose, confirm, input, filter, etc.) over bubbles
- **Dependencies:** bubbles, style, tea, huh, cobra, pflag
- **Effort:** 2–3 weeks (mostly glue + CLI args)
- **Blockers:** P1g (bubbles), P1f (pflag), P1e (cobra)

#### P3c: Glow (Markdown reader) (TODO)

- **Repo:** `charm/glow` (4.9k LOC upstream)
- **Package:** `tui.glow` (CLI executable)
- **Scope:** TUI markdown viewer with paging, search, remote fetch (optional)
- **Dependencies:** glamour, bubbles, style, tea, cobra
- **Effort:** 1–2 weeks (pager + UI)
- **Blockers:** P3a (glamour), P1g (bubbles)

**P3 total effort:** 3–4 weeks (sequential, decisions needed)

---

### Phase P4: Advanced Tools

**Goal:** Add freeze (code-to-image), pop (email CLI), vhs (terminal recorder).

#### P4a: Freeze (Code to image) (BLOCKED on GH#87)

- **Repo:** `charm/freeze` (1.9k LOC upstream)
- **Package:** `tui.freeze` (CLI executable)
- **Scope:** Render code/ANSI as SVG or PNG
- **Dependencies:** style, (SVG output easy; PNG needs rasterization)
- **Decision needed (GH#87):**
  - SVG output only (easy, deferred to v1)?
  - PNG output requires SVG→PNG rendering (needs browser or rasterizer)?
- **Effort:** 1–2 weeks (SVG), 2–3 weeks (PNG)
- **Blockers:** GH#87 (rendering decision)

#### P4b: Pop (Email CLI) (BLOCKED on GH#87)

- **Repo:** `charm/pop` (2.5k LOC upstream)
- **Package:** `tui.pop` (CLI executable)
- **Scope:** Compose and send emails via SMTP/Resend API
- **Dependencies:** huh, style, tea, (TLS library?)
- **Decision needed (GH#87):**
  - Shell out to system `mail` command?
  - Bind `libssl` via FFI for SMTP/TLS?
  - Resend API (HTTP, no TLS if using HTTPS library)?
- **Effort:** 1 week (subprocess), 2–3 weeks (libssl binding)
- **Blockers:** GH#87 (TLS decision), P2a (huh)

#### P4c: VHS (Terminal recorder) (BLOCKED on GH#87)

- **Repo:** `charm/vhs` (8.5k LOC upstream)
- **Package:** `tui.vhs` (CLI executable)
- **Scope:** Record terminal sessions to GIF/MP4 via script language
- **Dependencies:** style, term (PTY), (terminal emulator), ffmpeg
- **Decision needed (GH#87):**
  - PTY abstraction: Mojo-ify `x/xpty` or use `creack/pty`?
  - Terminal emulation: write VT100 parser or bind xterm.js?
  - Frame output: SVG/PNG/raw framebuffer?
  - Video encoding: delegate to ffmpeg subprocess?
- **Effort:** 2–4 weeks (pty) + 3–4 weeks (emulator) + 1 week (ffmpeg) = 6–9 weeks
- **Blockers:** GH#87 (PTY/emulation decisions), term stability

**P4 total effort:** 2–4 weeks (decisions block most work)

---

### Phase P5: Networking Tools (Deferred)

**Goal:** SSH apps (wish, wishlist) — requires SSH server/client bindings.

- **wish:** SSH app server (3.9k LOC)
- **wishlist:** SSH directory (3.1k LOC)
- **Blockers:** Mojo has no SSH stdlib; would need `libssh` FFI binding
- **Status:** Out of scope for v0 (D10: Linux/macOS only, no networking yet)
- **Deferred to:** v1 or when Mojo has better C FFI story

---

### Phase P6: Excluded

- **crush:** 126k LOC AI coding agent — not a library to mirror, out of scope
- **Windows support (D10):** Deferred; Linux/macOS only for v0
- **vhs GIF/MP4 output:** Deferred if complexity is too high

---

## Critical Path & Dependencies

```text
P1 (foundation):
  harmonica ✅ → bubbles (depends on style, tea, harmonica)
  style ✅ → bubbles, glamour, freeze
  tea ✅ → bubbles, huh, gum, glow
  pflag ✅ (cobra) → cobra → fang, gum
  cobra ✅ (pflag) → fang, gum, glow
  
P2 (application):
  bubbles ← huh, gum, glow
  huh → pop
  
P3 (tools):
  glamour ← glow, (gum subcommands)
  gum ← bubbles, huh, cobra
  glow ← glamour, bubbles
  
P4 (advanced):
  freeze (blocked on rendering decision)
  pop (blocked on TLS decision)
  vhs (blocked on PTY/emulator decisions)
```

**Critical blockers before P3:**
1. P1g (bubbles) must complete before P2a (huh) and P3b (gum, glow)
2. GH#87 (heavy deps decisions) blocks P3a (glamour), P4a (freeze), P4b (pop), P4c (vhs)

---

## Work Estimates

| Phase | Effort | Blockers |
|-------|--------|----------|
| P0 | 1 week | ✅ Done |
| P1 | 5–7 weeks | None; sequential but independent |
| P2 | 4–5 weeks | P1 completion |
| P3 | 3–4 weeks | P2 (bubbles, huh), GH#87 decisions |
| P4 | 2–4 weeks | GH#87 decisions (significant blocking) |
| P5 | TBD | SSH FFI story, out of scope for v0 |

**Total to v0 feature-complete (without GH#87 decisions):** 12–18 weeks (3–4.5 months)

---

## Next Immediate Actions

1. **Multi-platform test (P1c):** Run `.rwx/p1-wheel-builds.yml` on aarch64 to validate cross-compile
2. **Bubbles spike (P1g):** Start with leaf utilities (key, runeutil, memoization) — 1 week, unblocks composites
3. **GH#87 resolution:** Schedule design review for heavy deps (glamour/pop/vhs) — blocks P3/P4
4. **Pflag/cobra wrappers (P1e/P1f):** Create Python documentation stubs (ready, low effort)
5. **Fuzzy wrapper (P1g dependency):** Small Mojo wrapper for sahilm/fuzzy scoring algorithm

---

## Notes for Future Work

- **Incremental releases:** Can ship v0.1 with just P0–P1; v0.2 with P2; v0.3 with P3 (minus blocked items)
- **Parallelizable work:** P1g (bubbles components) can be split across multiple workers once contract (CMP spec) is finalized
- **Testing debt:** Each component needs golden files from upstream (D16); RWX job needed to regenerate
- **Documentation:** Each package needs README, examples, API docs — plan ~1 day per package
- **Performance:** No benchmarks yet; tone, harmonica likely need perf tuning post-port
