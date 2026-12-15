# tui

A Charm-style terminal UI stack, written from scratch in [Mojo](https://modx.rs):
a port of the Charm TUI libraries (and the two non-Charm libraries they sit on)
for personal use. Behaviour is pinned to the upstream Go sources listed below;
no upstream code is copied.

## Layout

- `src/`: the Mojo source, imported as the `tui` package (`scripts/test.sh` links `build/tui` to it).
- `tests/`: Mojo tests, plus `tests/goldens/` — expected-output data pinning
  upstream behaviour (decision D16), one directory per library with a
  `MANIFEST.tsv` mapping files to requirement IDs; see
  [tests/goldens/README.md](tests/goldens/README.md).
- `docs/`: registry of places where goldens contradict spec prose
  ([docs/spec-corrections.md](docs/spec-corrections.md)).
- `web/`: the Reflex starter web app (Python), with its own tooling and deploy config.

## Modules

| Package | Ports | Upstream |
| --- | --- | --- |
| `tui.term` | terminal control | [ultraviolet](https://github.com/charmbracelet/ultraviolet) |
| `tui.style` | styling and layout | [lipgloss](https://github.com/charmbracelet/lipgloss) |
| `tui.tone` | colour palettes | [tone](https://github.com/charmbracelet/tone) |
| `tui.tea` | program runtime | [bubbletea](https://github.com/charmbracelet/bubbletea) |
| `tui.bubbles` | ready-made components | [bubbles](https://github.com/charmbracelet/bubbles) |
| `tui.huh` | forms | [huh](https://github.com/charmbracelet/huh) |
| `tui.log` | logging | [log](https://github.com/charmbracelet/log) |
| `tui.pflag` | flag parsing | [pflag](https://github.com/spf13/pflag) |
| `tui.cobra` | command framework | [cobra](https://github.com/spf13/cobra) |
| `tui.fang` | CLI front end | [fang](https://github.com/charmbracelet/fang) |
| `tui.harmonica` | spring and projectile physics | [harmonica](https://github.com/charmbracelet/harmonica) |
| `tui.roff` | shared roff writer (cobra man pages, fang `man`) | go-md2man |
| `tui.gocompat` | Go standard-library compatibility (quote, strconv, duration, csv, net, time) | Go stdlib |

## Running a form

`tui.huh` builds a form from fields and runs it on a terminal. This is
`cmd/huhrun/main.mojo`, which `scripts/run_huh_pty_checks.py` drives under a
real pty:

```mojo
from tui.huh.form import Form, FormField
from tui.huh.run import run_form

def main() raises:
    var group = List[FormField]()
    var name = FormField.input("name")
    name.title = "Name"
    group.append(name^)
    var ok = FormField.confirm_field("ok")
    ok.title = "Proceed?"
    group.append(ok^)
    var groups = List[List[FormField]]()
    groups.append(group^)
    var form = Form(groups^)
    var result = run_form(form, 0, 1)  # "" when completed
    if result == "":
        print(form.groups[0][0].value(), form.groups[0][1].value())
```

`run_form` reads keys from fd 0, redraws the form on fd 1, and returns `""`,
`user aborted` or `timeout`. Under `TERM=dumb` it runs in accessible mode on
plain streams. Select, multiselect, confirm, note and text fields work the same
way, and `Form.view()` / `Form.key()` are available for driving a form
without a terminal.

## Development

Toolchain is managed with [pixi](https://pixi.sh); Mojo is pinned to the exact
latest stable release at scaffold time (`mojo == 1.2.0`, from
`https://conda.modular.com/max`) via the committed `pixi.lock`.

```bash
pixi install --locked   # install the pinned toolchain
pixi run test           # run the Mojo test suite + charmtone golden checks
pixi run format         # format src/ and tests/ in place
pixi run charmtone      # build the charmtone CLI to build/charmtone
```

CI runs on [RWX](https://cloud.rwx.com): `.rwx/tui-landscape.yml` runs
`pixi run test` on every push to `main` and on pull requests, and
`.rwx/tui-goldens.yml` regenerates every library's committed goldens from
the pinned upstream Go sources and fails on any byte difference.

## Unicode width tables (D5)

`tui.term.width` measures display width with tables generated from Unicode
17.0.0 data (checked in under `tools/width/data/17.0.0/`), validated against
the pinned upstream `charmbracelet/x/ansi` v0.11.9 — see
[`docs/decisions/D5-width-tables.md`](docs/decisions/D5-width-tables.md) and
[`tools/width/README.md`](tools/width/README.md) for the corpus, goldens and
regeneration workflow.

## Credits and licences

- The [Charm](https://github.com/charmbracelet) libraries — ultraviolet,
  lipgloss, bubbletea, bubbles, huh, log, fang and tone — are **MIT** licensed.
  This project reads their sources and tests to pin behaviour and reimplements
  it in Mojo; it is not affiliated with or endorsed by Charm. Upstream's own
  test goldens are copied verbatim under `tests/goldens/<lib>/upstream/` with
  their MIT license files kept; all other goldens were generated from the
  pinned upstream sources by the Go generator in `tests/goldens/gen/`
  (originally built in SanhedrinTech/bristol-ventures, `projects/tui-landscape/goldens`).
  No upstream implementation code is copied.
- [spf13/cobra](https://github.com/spf13/cobra) is **Apache-2.0** licensed and
  is ported in full (fang's command layer).
- [spf13/pflag](https://github.com/spf13/pflag) is **BSD-3-Clause** licensed
  and is ported in full (cobra's flag parser).

This repository's own code is Apache-2.0 (see [LICENSE](LICENSE)).

[tui-landscape spec]: https://github.com/SanhedrinTech/bristol-ventures/tree/309e712a129401063d1f7bf742498f2386f1c5d6/projects/tui-landscape
