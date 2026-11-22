# Golden files (decision D16)

Expected-output data pinning the behaviour the `tui` port must reproduce,
generated from the upstream Go libraries at the exact commits the
[tui-landscape spec] pins. Copied verbatim from
SanhedrinTech/bristol-ventures at commit `dbb1e62`
(`projects/tui-landscape/goldens/`, merged 2026-11-18); per task W0.4 the
tree is owned by this repo from now on.

## Layout

- One directory per upstream library: `bubbletea/ bubbles/ cobra/ fang/
  huh/ lipgloss/ log/ pflag/ tone/ ultraviolet/` (module names, not spec
  numbers). `tea/` is the one exception: tui's own headless-harness
  reference output (W3.3, RT-161), generated in-repo by
  `tools/goldens/gen_w33_data.py` — see `tea/README.md`.
- `<lib>/MANIFEST.tsv` maps every file to the requirement IDs it pins
  (columns `file`, `requirement_ids`, `description`; `-` means "not a
  numbered requirement"). Pick a task's goldens with
  `grep STY-031 lipgloss/MANIFEST.tsv`.
- Rows whose description is tagged `DEVIATION` record upstream bugs the port
  fixes (spec decision D6): the task replaces that golden with the fixed
  expectation and says so in its notes. No `.upstream.golden` files are kept.
- `<lib>/upstream/` holds upstream's own test goldens, copied verbatim with
  their `LICENSE` (MIT for the Charm libraries). Keep the license files.
- `gen/` is the Go generator that produced all of it, pinned in
  `gen/go.mod` to the upstream commits below.

## Upstream pins

| Library | Upstream commit |
| --- | --- |
| ultraviolet | `a45b7c86333f9dfedb95f81064e80259b02937f0` |
| lipgloss | `a79c946156da0e2998027c6c208d0828e9661f8e` |
| bubbletea | `6b30ecf3280d88d949dcc916bb91fc5e9d56f667` |
| bubbles | `1deada954e6eead9c054837f1cd3d669e912cd4d` |
| huh | `ffb6a97195b4a031925a31cc70c62fc1d309e69d` |
| log | `394fd9b15aba02cf7dd118b345248855174a90a4` |
| fang | `e4b230db8d1536e25c644d19431e777d1e209b69` |
| tone | `cebf5ba72409dd71f8507d5808a92047e591e099` |
| cobra | `adbc8813901bba65827259daa8e22ff94ec1f30e` |
| pflag | `d77ebfaebd65f3d860d1351b6b4b01827e54e8e5` |

## Regenerating / extending

The goldens tree requires a **case-sensitive checkout**: `cobra/exec/suggest/`
contains both `typo_timeS.json` and `typo_TIMES.json`, which collide on
case-insensitive filesystems (macos APFS default silently drops one).
Linux (RWX CI) is authoritative; verify locally with `git ls-files` if your
filesystem folds case.

Never hand-write a golden. If a task finds a missing scenario, extend the
generator (`gen/cmd/<lib>/…`) and regenerate, so every golden stays
reproducible from the pinned Go sources (D16).

```bash
cd tests/goldens/gen
go run ./cmd/<lib> -out ../<lib>     # regenerate one library in place
```

`bubbletea`, `ultraviolet` and `fang` also read upstream's own goldens, so
they need a clone of the upstream repo at the pinned commit:

```bash
export UPSTREAM_BUBBLETEA=/path/to/bubbletea@6b30ecf3
export UPSTREAM_ULTRAVIOLET=/path/to/ultraviolet@a45b7c86
export UPSTREAM_FANG=/path/to/fang@e4b230db
```

Reproducibility is proven on RWX by `.rwx/tui-goldens.yml`: one task per
library regenerates the goldens into a scratch directory and fails on any
byte difference from the committed copies. Run it with
`rwx run .rwx/tui-goldens.yml --wait` (add `--target <lib>` for one library).

## Not covered by goldens

Anything needing a real terminal or real time (raw mode, signals, suspend,
pty detection, FPS, timers, spinner timing), concurrency, and the Monokai
default palette (D8 is ours, not upstream's). Those need pty or headless
tests written directly in `tui` (see each spec's §5 test plan).

## Spec contradictions

Some goldens contradict spec prose (the golden is what Go actually does).
bristol-ventures issue #20 §2 lists them. The implementing task decides per
item — follow the golden (spec error) or treat it as a D6 deviation — and
records the call in [`docs/spec-corrections.md`](../../docs/spec-corrections.md).

[tui-landscape spec]: https://github.com/SanhedrinTech/bristol-ventures/tree/309e712a129401063d1f7bf742498f2386f1c5d6/projects/tui-landscape/spec
