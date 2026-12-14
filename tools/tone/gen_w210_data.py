#!/usr/bin/env python3
"""Generate the W2.10 golden data for tui (task W2.10, spec 07-tone.md).

Sources (decision D16: goldens generated from the pinned upstream Go
sources and committed under tests/goldens/tone/; upstream pin
charm.land/tone@cebf5ba72409dd71f8507d580a92047e591e099, spec 07-tone.md):

  tests/goldens/tone/blend/blend1d.json  lipgloss.Blend1D(steps, keys...)
                                        results as #RRGGBB (TONE-053;
                                        includes spec §5 item 7: 4 steps
                                        Hazy->Blush)
  tests/goldens/tone/palette.tsv         value<TAB>name<TAB>hex, used to
                                        resolve stop names to Key values
  README decision D8 (spec-pinned below) the monokai_spectrum roles/hexes
                                        (TONE-063; owner decision
                                        2026-11-18, not an upstream golden)

Output (regenerated in place, checked in):

  tests/w02_10_tone_style_data.mojo      golden expectations for
                                        tests/test_w02_10_tone_style.mojo

The generator self-validates every source row before emitting: blend stop
names must resolve through palette.tsv, every expected hex must be
#RRGGBB with one entry per step, the first case must be the spec §5
item 7 blend, and the D8 table must have its ten roles in order. Any
disagreement is a hard error.

Modes:
    gen_w210_data.py gen    regenerate + self-validate (default)
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
GOLDEN = REPO / "tests" / "goldens" / "tone"

# Spec 07-tone.md TONE-063 / README D8 (Monokai Pro, Filter Spectrum),
# accepted as-is by the owner 2026-11-18. Field order of
# tui.tone.monokai.MonokaiSpectrum must match this order.
SPEC_MONOKAI_SPECTRUM = [
    ("background", "#222222"),
    ("foreground", "#f7f1ff"),
    ("red", "#fc618d"),
    ("orange", "#fd9353"),
    ("yellow", "#fce566"),
    ("green", "#7bd88f"),
    ("blue", "#5ad4e6"),
    ("purple", "#948ae3"),
    ("dimmed", "#8b888f"),
    ("gray", "#69676c"),
]

HEX_RE = re.compile(r"^#[0-9A-F]{6}$")


def fail(msg: str) -> None:
    print(f"gen_w210_data: {msg}", file=sys.stderr)
    raise SystemExit(1)


def mojo_str(s: str) -> str:
    """Escape a Python str as a Mojo double-quoted string literal."""
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def load_sources():
    """Parse and cross-validate every source; return the data."""
    # --- palette.tsv: name -> Key value (TONE-001) -------------------------
    value_of = {}
    for line in (GOLDEN / "palette.tsv").read_text(encoding="utf-8").splitlines():
        value, name, hex_ = line.split("\t")
        value_of[name] = int(value)
    if len(value_of) != 79 or sorted(value_of.values()) != list(range(79)):
        fail("palette.tsv must map 79 unique names to values 0..78")

    # --- blend/blend1d.json (TONE-053) --------------------------------------
    cases = json.loads(
        (GOLDEN / "blend" / "blend1d.json").read_text(encoding="utf-8"),
    )
    if not cases:
        fail("blend1d.json is empty")
    first = cases[0]
    if (
        first["steps"] != 4
        or first["stops"] != ["Hazy", "Blush"]
        or first["hex"] != ["#8B75FF", "#B67AFF", "#DC7FFF", "#FF84FF"]
    ):
        fail("blend1d.json case 0 must be spec 07 §5 item 7 (4 steps Hazy->Blush)")
    for case in cases:
        steps = case["steps"]
        if steps < 1:
            fail(f"blend case with non-positive steps {steps}")
        stops = []
        for name in case["stops"]:
            if name not in value_of:
                fail(f"blend stop {name!r} is not a palette key")
            stops.append(value_of[name])
        hexes = case["hex"]
        if len(hexes) != steps:
            fail(f"blend case steps={steps} has {len(hexes)} expected hexes")
        for hex_ in hexes:
            if not HEX_RE.match(hex_):
                fail(f"blend expected hex {hex_!r} is not #RRGGBB (uppercase)")
        case["stop_values"] = stops

    # --- README D8 (TONE-063) -----------------------------------------------
    roles = SPEC_MONOKAI_SPECTRUM
    if len(roles) != 10:
        fail("D8 table must have exactly ten roles")
    for role, hex_ in roles:
        if not re.match(r"^[a-z]+$", role):
            fail(f"D8 role {role!r} is not a lowercase identifier")
        if not re.match(r"^#[0-9a-f]{6}$", hex_):
            fail(f"D8 hex {hex_!r} is not #rrggbb (lowercase, as in README)")
    return cases, roles


HEADER = '''"""GENERATED FILE — do not edit by hand.

Golden expectations for tests/test_w02_10_tone_style.mojo (task W2.10,
spec 07-tone.md), embedded as Mojo source because the Mojo test runner
has no golden-file reader (precedent: tests/tone_golden_data.mojo and
tests/w03_corpus_data.mojo).

Regenerate with `python3 tools/tone/gen_w210_data.py gen` (the generator
self-validates every source row before emitting). Sources:

- tests/goldens/tone/blend/blend1d.json (TONE-053), generated from the
  pinned upstream lipgloss by tests/goldens/gen; stop names resolved to
  Key numeric values via tests/goldens/tone/palette.tsv.
- README decision D8 (TONE-063): the monokai_spectrum roles and hexes,
  pinned in the generator (owner decision 2026-11-18, not upstream).
"""

from std.collections import List


@fieldwise_init
struct GoldenBlend1D(Copyable, Movable):
    """One blend1d.json case (TONE-053): stops as Key values, expected
    #RRGGBB per step."""

    var steps: Int
    var stops: List[Int]
    var hex: List[String]


@fieldwise_init
struct GoldenMonokaiRole(Copyable, Movable):
    """One README D8 row (TONE-063): role name and #rrggbb hex."""

    var role: String
    var hex: String


def golden_blend1d() -> List[GoldenBlend1D]:'''


def emit_data(cases, roles) -> str:
    out = [HEADER]
    out.append("    var out = List[GoldenBlend1D]()")
    for i, case in enumerate(cases):
        out.append(
            f"    var stops_{i} = List[Int](capacity={len(case['stop_values'])})",
        )
        for stop in case["stop_values"]:
            out.append(f"    stops_{i}.append({stop})")
        out.append(f"    var hex_{i} = List[String](capacity={len(case['hex'])})")
        for hex_ in case["hex"]:
            out.append(f"    hex_{i}.append({mojo_str(hex_)})")
        out.append(
            f"    out.append(GoldenBlend1D({case['steps']}, stops_{i}^, hex_{i}^))",
        )
    out.append("    return out^")
    out.append("")
    out.append("")
    out.append("def golden_monokai_roles() -> List[GoldenMonokaiRole]:")
    out.append("    var out = List[GoldenMonokaiRole]()")
    for role, hex_ in roles:
        out.append(
            f"    out.append(GoldenMonokaiRole({mojo_str(role)}, {mojo_str(hex_)}))",
        )
    out.append("    return out^")
    out.append("")
    return "\n".join(out)


def main(argv: list[str]) -> None:
    mode = argv[1] if len(argv) > 1 else "gen"
    if mode != "gen":
        print(f"gen_w210_data: unknown mode {mode!r}", file=sys.stderr)
        raise SystemExit(2)
    cases, roles = load_sources()
    text = emit_data(cases, roles)
    out_path = REPO / "tests" / "w02_10_tone_style_data.mojo"
    out_path.write_text(text, encoding="utf-8")
    print(f"gen_w210_data: wrote {out_path.relative_to(REPO)}")


if __name__ == "__main__":
    main(sys.argv)
