<!-- entire-agent:begin -->
Read .entire/agent-guide.md for this repository's workflow, source inspection, and verification guidance.
@.entire/agent-guide.md
<!-- entire-agent:end -->

## RWX CLI

Full guide: `rwx` skill in `.agents/skills/rwx/`. Auth: tokens are injected as
`RWX_ACCESS_TOKEN_<WORKSPACE>` / `RWC_ACCESS_TOKEN_<WORKSPACE>`; the CLI reads only
`RWX_ACCESS_TOKEN`, so export the one matching the repo owner (never print it):

```bash
OWNER=$(git remote get-url origin | sed -E 's#.*[:/]([^/]+)/[^/]+(\.git)?$#\1#' | tr a-z A-Z)
export RWX_ACCESS_TOKEN="$(printenv "RWX_ACCESS_TOKEN_$OWNER" || printenv "RWC_ACCESS_TOKEN_$OWNER")"
```

- `rwx run .rwx/tui-landscape.yml --wait --fail-fast` runs CI (install + test)
  on your local changes (no push needed); `--target test`, `--init key=value`, `--json`.
- `rwx results <run-id>`, `rwx logs <task-id>`, `rwx artifacts`, `rwx runs list`.
- `rwx sandbox exec -- <cmd>`, `rwx lint .rwx/tui-landscape.yml`, `rwx docs search|pull`.

## Build & Test

```bash
pixi install --locked   # install the pinned Mojo toolchain from pixi.lock
pixi run test           # Mojo test suite (scripts/test.sh -> mojo run tests/test_*.mojo)
pixi run format         # mojo format -l 88 over src/ and tests/
```

Mojo is pinned exactly (`==` in `pixi.toml`); `pixi.lock` is committed and CI
installs with `--locked`.

## Conventions

- Source of truth is the tui-landscape spec (SanhedrinTech/bristol-ventures,
  `projects/tui-landscape/spec/`): numbered requirements plus owner decisions
  D1-D16, which override spec prose where they conflict.
- One package per upstream library: `tui.term`, `tui.style`, `tui.tone`,
  `tui.tea`, `tui.bubbles`, `tui.huh`, `tui.log`, `tui.pflag`, `tui.cobra`,
  `tui.fang`. New code goes in the matching module; do not add top-level
  modules.
- Layout: Mojo source lives directly in `src/` (`src/term`, `src/style`, ...),
  imported as the `tui` package via `build/tui -> ../src` (`mojo run -I build`; see `scripts/test.sh`). The
  Reflex starter app lives under `web/`; leave it alone unless a task is about it.
- Write new Mojo code; read upstream Go sources only for behaviour.
- Every requirement ID (TERM-, STY-, RT-, CMP-, FORM-, LOG-, CLI-, TONE-,
  COB-, FLG-) appears in the name or docstring of a test that checks it, so
  `grep -r TERM-042 tests/` finds its test.
- Golden tests compare bytes exactly against committed goldens; missing goldens
  are listed in the PR, never faked.
- RWX: a green run is not proof a step worked. Read task logs (`rwx logs`) for
  steps that talk to third parties.
- Use non-interactive flags (`-y`, `-f`) in scripted commands.

## Git workflow

- Commit only when the user explicitly asks; show what will be committed first.
- Do not push to the remote unless explicitly asked.
- Ask before using any escape hatch that bypasses a check (skip flags,
  `--no-verify`, lint/type ignores).

## CI (RWX)

`.rwx/tui-landscape.yml` runs `pixi install --locked && pixi run test` on every
push to `main` and on pull requests. Validate config edits with
`rwx lint .rwx/tui-landscape.yml`; validate changes with
`rwx run .rwx/tui-landscape.yml --wait` (stage new files with `git add` first).

## Issue claims
Before starting work on an issue, follow
https://github.com/elviskahoro/oss-hq/blob/main/AGENT-LABELS.md
