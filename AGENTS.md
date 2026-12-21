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

## Sandbox first (default for running Mojo)

**Never run builds, tests, or `mojo`/`pixi` locally. Always use the RWX
sandbox.** Setup is already done (`.rwx/sandbox.yml`; created with
`rwx sandbox init`, docs: https://www.rwx.com/docs/sandboxes). Do not
re-create it; just export the token and run `rwx sandbox exec -- ...`.
Keep the RWX agent skill current with `rwx skill status` / `rwx skill update`
(it overwrites `.agents/skills/rwx/SKILL.md`; the "Repo specifics" section at
the end of that file is ours, so re-add it if `--force` wipes it).

Run builds and tests in the RWX sandbox (`.rwx/sandbox.yml`) rather than on
the local machine: it is Linux like CI (catches Linux-only failures such as
pty `EIO`, no controlling tty), has the pinned toolchain cached, 4 CPUs, and
syncs your uncommitted edits up/down automatically, so there is no commit or
push. Export `RWX_ACCESS_TOKEN` first (see above).

```bash
rwx sandbox exec -- pixi run mojo run -I build -I . tests/test_cmp_spn.mojo   # one file
rwx sandbox exec -- bash -c 'TUI_TEST_PART=mojo RWX_PARALLEL_INDEX=0 RWX_PARALLEL_TOTAL=8 pixi run bash scripts/test.sh'  # a shard
rwx sandbox exec -- pixi run test                                              # whole suite
rwx sandbox stop                                                               # when finished
```

- **Monorepo sandbox workaround (until RWX's GitHub app is installed on
  `elviskahoro/mojo-monorepo`):** `.rwx/sandbox.yml` and
  `.rwx/tui-landscape.yml` still clone `elviskahoro/tui.git` — RWX has clone
  credentials only there, so repointing them at the monorepo fails with
  `Authentication failed` in `code.get-latest-sha-for-ref`. The monorepo HEAD
  sha isn't in `tui.git`, so pass a `tui.git` sha as the clone ref; local
  edits sync up as a patch regardless, so the base commit doesn't matter:
  `rwx sandbox exec --init commit-sha=eac550a1cfdb3dc23e3be3c509501cb531b2f9dc -- ...`
  (refresh that sha from `tui.git` HEAD if it ever stops resolving), and run
  commands from `packages/mojo-tui` inside the sandbox. Note `rwx run` with
  an explicit `commit-sha` skips the git patch, so the landscape workflow
  cannot test uncommitted monorepo changes at all until the app is installed
  — verify in the sandbox instead, and run the workflow for real only after
  the repo switch.
- Wrap `mojo` in `pixi run`; direct calls need `build/tui -> ../src` first
  (`mkdir -p build && ln -sfn ../src build/tui`).
- First start ~1 min, then a single file ~4 s. Use the sandbox to reproduce
  any CI-only failure before guessing.
- Confirm with `rwx run .rwx/tui-landscape.yml --wait` (sharded: 4 shards x 4
  jobs, ~4 min) before merging; check the run's logs, not just its colour.
- Read `docs/learnings.md` first: Mojo quirks (value lifetime/keepalive,
  no globals, variadic-call crash) and CI gotchas that cost hours.
- Test runner knobs (`scripts/test.sh`): `TUI_TEST_PART=mojo|extras|all`,
  `TUI_TEST_JOBS`, `TUI_TEST_FILE_TIMEOUT` (default 300 s), plus
  `RWX_PARALLEL_INDEX/TOTAL` for sharding.

## Mojo skills

Installed in `.agents/skills/` (from `elviskahoro/mojo-skills`): `mojo-gotchas`,
`mojo-lifetimes-threads-ffi`, `mojo-testing`, `mojo-compile-time`,
`mojo-ci-sandbox`, `mojo-port-from-go`. Read the relevant one before touching
Mojo code. Refresh with `npx skills update` (or re-run
`npx skills add elviskahoro/mojo-skills -y`).

Contributing back: when you learn something durable and non-obvious about Mojo
(a compiler/JIT quirk, crash, lifetime bug, CI gotcha, test-runner trick) that
the skills do not cover or get wrong, file an issue at
https://github.com/elviskahoro/mojo-skills/issues via
`gh issue create -R elviskahoro/mojo-skills`. Search existing issues first to
avoid duplicates. Title: `[skill-name] short summary` (or `[new-skill]`). Body:
symptom, cause, fix/snippet, Mojo version, and which skill it belongs in. Never
include secrets, private repo code, or personal details.

## Build & Test

```bash
pixi install --locked   # install the pinned Mojo toolchain from pixi.lock
pixi run test           # Mojo test suite (scripts/test.sh -> mojo run tests/test_*.mojo)
pixi run format         # mojo format -l 88 over src/ and tests/
```

Mojo tracks the nightly channel (`mojo = "*"` in `pixi.toml`), pinned to a build
by the committed `pixi.lock`; CI installs with `--locked`.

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

### Fixing failing PR checks

Do not wait for every check to finish: `pullfrog-approval` is slow. Fix and
re-push until every other check passes (read failing task logs with
`rwx logs`), and only then deal with `pullfrog-approval`.

## Working issues and labels

Label hygiene decides what humans see: gh-dash hides issues labeled `status::*`
and `gas-city`, so a missed or wrong label changes their view.

### Labels

| Label | Meaning |
| --- | --- |
| `status::in_progress` | Claimed and being worked on by an agent. Do not pick up. |
| `status::blocked` | Waiting on another issue in this repo ("blocked by #N"). |
| `status::blocked-external` | Waiting on something outside the repo (another repo, upstream, a vendor). |
| `status::deferred` | Parked on purpose; revisit date is in a comment. |
| `needs-human` | A person must decide. Agents must not pick up. |
| `gas-city` | Routed to Gas City. Conductor dispatch must not pick up. |
| `stale-claim` | Claim has no recent heartbeat; reclaimable. |

### Rules

Rules 1-2 cover picking up work, 3-6 claiming (required before any work),
7-9 releasing, and 10-12 blocked and deferred work.

1. Never pick up an issue labeled `needs-human`, `status::in_progress`,
   `status::blocked`, `status::blocked-external`, `status::deferred`, or `gas-city`.
2. An issue labeled `stale-claim` may be reclaimed. Re-claim it and comment that you
   took over.
3. When you start an issue, claim it first: add `status::in_progress`, assign
   yourself, and leave a one-line "starting" comment.
4. If `status::in_progress` is already present, stop. Two agents must never work one
   issue.
5. Re-read the labels right after claiming. If another agent claimed at the same
   moment, back off.
6. For long-running work, comment periodically so the claim does not become a
   `stale-claim`.
7. When done, put `Closes #N` in the PR body and remove `status::in_progress` once
   the PR is open. Merge closes the issue.
8. If you abandon or fail, remove `status::in_progress` and comment what happened and
   what remains. Never leave a dead claim.
9. If you need a decision you cannot make, remove `status::in_progress`, add
   `needs-human`, and comment the exact question. Do not guess. Never remove
   `needs-human` yourself.
10. Blocked by another issue in this repo: add `status::blocked`, comment
    "blocked by #N", and release the claim.
11. Blocked by something outside the repo: add `status::blocked-external`, comment
    what you are waiting on, and release the claim.
12. Never set `status::deferred` yourself. Only a human parks work.
