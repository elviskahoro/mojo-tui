#!/usr/bin/env python3
"""Generate the CharmTone palette tables and golden data for tui (task W2.1).

Sources (decision D16: goldens generated from the pinned upstream Go sources
and committed under tests/goldens/tone/; upstream pin
charm.land/tone@cebf5ba72409dd71f8507d5808a92047e591e099, spec 07-tone.md):

  tests/goldens/tone/palette.tsv          value<TAB>name<TAB>hex, Keys() order
  tests/goldens/tone/palette.json         per key: value, name, hex, rgba16
  tests/goldens/tone/groups.json          exact sequences of the six listings
  tests/goldens/tone/predicates.tsv       79 keys x 8 predicates matrix
  tests/goldens/tone/invalid.json         out-of-range keys: String/panic/predicates
  tests/goldens/tone/name_from_hex.json   NameFromHex inputs and outputs
  tests/goldens/tone/aliases.json         deprecated Charcoal/Ash aliases
  tests/goldens/tone/cli/{css,scss,vim}.golden  charmtone stdout

Outputs (regenerated in place, all checked in):

  src/tone/tables.mojo                    generated _name/_rgb tables
  src/tone/constants.mojo                 generated comptime Key constants
  tests/tone_golden_data.mojo             golden expectations for the test suite
  tests/test_w02_1_tone_constants.mojo    generated per-constant checks

The generator self-validates every source against the spec's requirements
(TONE-001..TONE-045, TONE-060, TONE-061) before emitting: 79 keys in iota
order, unique names and hexes, RGBA() == channel*0x101/0xFFFF semantics,
listing sequences, the predicate matrix (including the spec-pinned primary/
secondary sets), invalid-key behaviour, reverse lookup, aliases and the CLI
goldens. Any disagreement is a hard error.

Modes:
  gen_tables.py gen    regenerate + self-validate (default)
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
GOLDEN = REPO / "tests" / "goldens" / "tone"

# Spec-pinned sets (07-tone.md TONE-033/TONE-034); the golden matrix must agree.
SPEC_PRIMARIES = [
    "Charple",
    "Dolly",
    "Julep",
    "Zest",
    "Hazy",
    "Blush",
    "Bok",
    "Butter",
]
SPEC_SECONDARIES = [
    "Uni",
    "Coral",
    "Tuna",
    "Pinxy",
    "Violet",
    "Malibu",
    "Turtle",
    "Ice",
    "Minty",
]
SPEC_ALIASES = [("Charcoal", "Char"), ("Ash", "Sash")]

PREDICATE_COLUMNS = [
    "IsSpectrum",
    "IsNeutral",
    "IsCharple",
    "IsAddition",
    "IsDeletion",
    "IsPrimary",
    "IsSecondary",
    "IsTertiary",
]


def fail(msg: str) -> None:
    print(f"gen_tables: {msg}", file=sys.stderr)
    raise SystemExit(1)


def mojo_str(s: str) -> str:
    """Escape a Python str as a Mojo double-quoted string literal."""
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def load_sources():
    """Parse and cross-validate every golden source; return the data."""
    # --- palette.tsv (TONE-001, TONE-002, TONE-003, TONE-013) --------------
    rows = []
    for line in (GOLDEN / "palette.tsv").read_text(encoding="utf-8").splitlines():
        value, name, hex_ = line.split("\t")
        rows.append((int(value), name, hex_))
    if len(rows) != 79:
        fail(f"palette.tsv must have exactly 79 rows, got {len(rows)}")
    if [r[0] for r in rows] != list(range(79)):
        fail("palette.tsv values must be 0..78 in order (TONE-001, TONE-004)")
    names = [r[1] for r in rows]
    hexes = [r[2] for r in rows]
    if len(set(names)) != 79:
        fail("palette names must be unique (TONE-003)")
    if len(set(hexes)) != 79:
        fail("palette hexes must be unique (TONE-043 round trip needs this)")
    for value, name, hex_ in rows:
        if not name.isalpha():
            fail(f"palette name {name!r} is not a bare identifier")
        if not (len(hex_) == 7 and hex_[0] == "#"):
            fail(f"palette hex {hex_!r} is not #RRGGBB (TONE-013)")
        int(hex_[1:], 16)  # must parse as hex

    value_of = {name: value for value, name, _ in rows}
    hex_of = {name: hex_ for _, name, hex_ in rows}
    name_of_hex = {hex_: name for _, name, hex_ in rows}

    # --- palette.json (TONE-012: RGBA() 16-bit semantics) -------------------
    palette_json = json.loads((GOLDEN / "palette.json").read_text(encoding="utf-8"))
    rgba16 = {}
    for entry in palette_json:
        value, name, hex_ = entry["value"], entry["name"], entry["hex"]
        if (value, name, hex_) != rows[value]:
            fail(f"palette.json row {value} disagrees with palette.tsv")
        r, g, b, a = entry["rgba16"]
        c = int(hex_[1:], 16)
        expected = [(c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF]
        if [r, g, b] != [ch * 0x101 for ch in expected] or a != 0xFFFF:
            fail(f"palette.json rgba16 for {name} is not channel*0x101/0xFFFF")
        rgba16[value] = (r, g, b, a)

    # --- groups.json (TONE-020..TONE-025) ------------------------------------
    groups_json = json.loads((GOLDEN / "groups.json").read_text(encoding="utf-8"))
    groups = {}
    for group, blob in sorted(groups_json.items()):
        seq_names, seq_values = blob["names"], blob["values"]
        if [value_of[n] for n in seq_names] != seq_values:
            fail(f"groups.json {group}: names and values disagree")
        groups[group] = seq_values
    if groups["keys"] != list(range(79)):
        fail("groups.json keys must be 0..78 (TONE-020)")
    if groups["spectrum"] != [72, 73, 74, *list(range(48))]:
        fail(
            "groups.json spectrum must be Tahini,Tandoor,Bisque + Cumin..Zest (TONE-021)",
        )
    if groups["neutrals"] != list(range(49, 61)):
        fail("groups.json neutrals must be Pepper..Soda (TONE-022)")
    if groups["charples"] != [27, 61, 28, 62, 29]:
        fail("groups.json charples must be Jelly,Darple,Charple,Larple,Hazy (TONE-023)")
    if groups["additions"] != [65, 64, 63, 43, 75, 76]:
        fail(
            "groups.json additions must be Spinach,Gator,Pickle,Julep,Mojito,Dew (TONE-024)",
        )
    if groups["deletions"] != [68, 67, 66, 10, 77, 78]:
        fail(
            "groups.json deletions must be Toast,Steak,Pom,Cherry,Guava,Sakura (TONE-025)",
        )

    # --- predicates.tsv (TONE-030..TONE-035) ---------------------------------
    lines = (GOLDEN / "predicates.tsv").read_text(encoding="utf-8").splitlines()
    header = lines[0].split("\t")
    if header != ["value", "name", *PREDICATE_COLUMNS]:
        fail(f"predicates.tsv header mismatch: {header}")
    matrix = {}
    for line in lines[1:]:
        cells = line.split("\t")
        value, name = int(cells[0]), cells[1]
        if (value, name) != (rows[value][0], rows[value][1]):
            fail(f"predicates.tsv row {value} disagrees with palette.tsv")
        flags = [c == "true" for c in cells[2:]]
        matrix[value] = dict(zip(PREDICATE_COLUMNS, flags, strict=False))
    if len(matrix) != 79:
        fail(f"predicates.tsv must have 79 data rows, got {len(matrix)}")
    # Cross-check the matrix against the spec-pinned semantics.
    spectrum_set = set(groups["spectrum"])
    for value, flags in matrix.items():
        expect = {
            "IsSpectrum": value in spectrum_set,
            "IsNeutral": 49 <= value <= 60,
            "IsCharple": value in set(groups["charples"]),
            "IsAddition": value in set(groups["additions"]),
            "IsDeletion": value in set(groups["deletions"]),
            "IsPrimary": rows[value][1] in SPEC_PRIMARIES,
            "IsSecondary": rows[value][1] in SPEC_SECONDARIES,
        }
        expect["IsTertiary"] = expect["IsSecondary"]
        for col, want in expect.items():
            if flags[col] != want:
                fail(
                    f"predicates.tsv {rows[value][1]}.{col} is {flags[col]}, spec says {want}",
                )

    # --- invalid.json (TONE-010..TONE-012, TONE-036) --------------------------
    invalid = json.loads((GOLDEN / "invalid.json").read_text(encoding="utf-8"))
    for entry in invalid:
        value = entry["value"]
        if 0 <= value <= 78:
            fail(f"invalid.json value {value} is in range")
        if entry["string"] != "":
            fail(f"invalid.json {value}: String() must be ''")
        if entry["hex_panic"] != f"invalid color key {value}":
            fail(f"invalid.json {value}: hex panic text mismatch")
        if entry["rgba_panic"] != f"invalid color key {value}":
            fail(f"invalid.json {value}: rgba panic text mismatch")
        if any(entry["predicates"].values()):
            fail(f"invalid.json {value}: predicates must all be false (TONE-036)")

    # --- name_from_hex.json (TONE-040..TONE-045) ------------------------------
    lookups = json.loads((GOLDEN / "name_from_hex.json").read_text(encoding="utf-8"))
    for entry in lookups:
        inp, want = entry["input"], entry["output"]
        got = (
            name_of_hex.get("#" + inp[1:].upper(), "")
            if (len(inp) == 7 and inp.startswith("#"))
            else ""
        )
        if got != want:
            fail(
                f"name_from_hex.json {inp!r}: golden says {want!r}, palette says {got!r}",
            )

    # --- aliases.json (TONE-005, TONE-045) ------------------------------------
    aliases = json.loads((GOLDEN / "aliases.json").read_text(encoding="utf-8"))
    if [(a["alias"], a["equals"]) for a in aliases] != SPEC_ALIASES:
        fail("aliases.json must be exactly Charcoal->Char and Ash->Sash")
    for a in aliases:
        target = a["equals"]
        if a["value"] != value_of[target] or a["hex"] != hex_of[target]:
            fail(f"aliases.json {a['alias']} does not alias {target}")
        if a["string"] != target or a["name_from_hex"] != target:
            fail(f"aliases.json {a['alias']} must resolve to the new name (TONE-045)")

    # --- cli goldens (TONE-060, TONE-061) --------------------------------------
    def slug(name: str) -> str:
        return name.replace(" ", "-").lower()

    css = "".join(f"--charmtone-{slug(n)}: {h};\n" for _, n, h in rows)
    scss = "".join(f"${slug(n)}: {h};\n" for _, n, h in rows)
    vim = "".join(f"let {slug(n)} = '{h}'\n" for _, n, h in rows)
    for kind, want in (("css", css), ("scss", scss), ("vim", vim)):
        got = (GOLDEN / "cli" / f"{kind}.golden").read_text(encoding="utf-8")
        if got != want:
            fail(f"cli/{kind}.golden disagrees with the palette-derived expectation")

    return {
        "rows": rows,
        "rgba16": rgba16,
        "groups": groups,
        "matrix": matrix,
        "invalid": invalid,
        "lookups": lookups,
        "aliases": aliases,
        "cli": {"css": css, "scss": scss, "vim": vim},
    }


HEADER = '''"""GENERATED FILE — do not edit by hand.

{doc}

Regenerate with `python3 tools/tone/gen_tables.py gen` (the generator
self-validates every source row before emitting). Sources: the committed
D16 goldens under tests/goldens/tone/, generated from upstream
charm.land/tone@cebf5ba72409dd71f8507d5808a92047e591e099 by
tests/goldens/gen/cmd/tone.
"""
'''


def emit_tables(data) -> str:
    rows = data["rows"]
    out = [
        HEADER.format(
            doc=(
                "CharmTone palette tables for tui.tone (task W2.1, spec 07-tone.md).\n"
                "TONE-002: each key's sRGB value packed 0xRRGGBB (alpha 0xFF), and\n"
                "TONE-003: each key's canonical name, in upstream iota order 0..78."
            ),
        ),
    ]
    out.append("def _name(i: Int) -> String:")
    out.append(
        '    """Canonical name of key i (TONE-003); "" outside 0..78 (TONE-010)."""',
    )
    for value, name, _ in rows:
        out.append(f"    if i == {value}:")
        out.append(f'        return "{name}"')
    out.append('    return ""')
    out.append("")
    out.append("def _rgb(i: Int) -> UInt32:")
    out.append(
        '    """sRGB value of key i packed 0xRRGGBB (TONE-002); 0 outside 0..78.',
    )
    out.append("")
    out.append("    Callers must reject invalid keys before use (Go panics; we raise).")
    out.append('    """')
    for value, _, hex_ in rows:
        out.append(f"    if i == {value}:")
        out.append(f"        return 0x{hex_[1:]}")
    out.append("    return 0")
    out.append("")
    return "\n".join(out)


def emit_constants(data) -> str:
    rows = data["rows"]
    out = [
        HEADER.format(
            doc=(
                "The 79 CharmTone key constants for tui.tone (task W2.1, spec 07-tone.md).\n"
                "TONE-001: numeric values equal upstream's iota, 0 (Cumin) .. 78 (Sakura),\n"
                "append-only for stability (TONE-004). TONE-005: deprecated aliases\n"
                "Charcoal == Char and Ash == Sash (same numeric value, so name() and\n"
                "NameFromHex resolve to the new names)."
            ),
        ),
    ]
    out.append("from tui.tone.key import Key")
    out.append("")
    for value, name, _ in rows:
        out.append(f"comptime {name} = Key({value})")
    out.append("")
    out.append(
        "# Deprecated aliases (TONE-005): Charcoal was renamed to Char, Ash to Sash.",
    )
    out.append("comptime Charcoal = Char")
    out.append("comptime Ash = Sash")
    out.append("")
    return "\n".join(out)


def emit_golden_data(data) -> str:
    rows = data["rows"]
    groups = data["groups"]
    matrix = data["matrix"]
    invalid = data["invalid"]
    lookups = data["lookups"]
    aliases = data["aliases"]
    cli = data["cli"]
    out = [
        HEADER.format(
            doc=(
                "Golden expectations for tests/test_w02_1_tone.mojo, embedded as Mojo\n"
                "source because the Mojo test runner has no golden-file reader (the\n"
                "w03 width suite set this precedent with tests/w03_corpus_data.mojo).\n"
                "The true byte-exact golden comparison for the CLI runs in\n"
                "scripts/test.sh (build/charmtone css|scss|vim | cmp goldens)."
            ),
        ),
    ]
    out.append("from std.collections import List")
    out.append("")
    out.append("@fieldwise_init")
    out.append("struct GoldenKey(Copyable, Movable):")
    out.append(
        '    """One palette.tsv row plus palette.json rgba16 (TONE-001..TONE-013)."""',
    )
    out.append("    var value: Int")
    out.append("    var name: String")
    out.append("    var hex: String")
    out.append("    var r16: Int")
    out.append("    var g16: Int")
    out.append("    var b16: Int")
    out.append("    var a16: Int")
    out.append("")
    out.append("@fieldwise_init")
    out.append("struct GoldenGroup(Copyable, Movable):")
    out.append(
        '    """One groups.json listing: exact value sequence (TONE-020..025)."""',
    )
    out.append("    var values: List[Int]")
    out.append("    var names: List[String]")
    out.append("")
    out.append("@fieldwise_init")
    out.append("struct GoldenPredicates(Copyable, Movable):")
    out.append('    """One predicates.tsv row (TONE-030..TONE-035)."""')
    for col in PREDICATE_COLUMNS:
        mojo_name = "is_" + col[2:].lower()
        out.append(f"    var {mojo_name}: Bool")
    out.append("    var value: Int")
    out.append("    var name: String")
    out.append("")
    out.append("@fieldwise_init")
    out.append("struct GoldenInvalid(Copyable, Movable):")
    out.append('    """One invalid.json case (TONE-010..TONE-012, TONE-036)."""')
    out.append("    var value: Int")
    out.append("    var hex_panic: String")
    out.append("")
    out.append("@fieldwise_init")
    out.append("struct GoldenHexLookup(Copyable, Movable):")
    out.append('    """One name_from_hex.json case (TONE-040..TONE-045)."""')
    out.append("    var input: String")
    out.append("    var output: String")
    out.append("")
    out.append("@fieldwise_init")
    out.append("struct GoldenAlias(Copyable, Movable):")
    out.append('    """One aliases.json case (TONE-005, TONE-045)."""')
    out.append("    var alias: String")
    out.append("    var equals: String")
    out.append("    var value: Int")
    out.append("    var hex: String")
    out.append("    var name_from_hex: String")
    out.append("")

    def group_builder(fn_name: str, group: str, values: list[int]) -> list[str]:
        names = [rows[v][1] for v in values]
        lines = [f"def {fn_name}() -> GoldenGroup:"]
        lines.append(f"    var values = List[Int](capacity={len(values)})")
        for v in values:
            lines.append(f"    values.append({v})")
        lines.append(f"    var names = List[String](capacity={len(names)})")
        for n in names:
            lines.append(f"    names.append({mojo_str(n)})")
        lines.append("    return GoldenGroup(values=values^, names=names^)")
        lines.append("")
        return lines

    out.append("def golden_keys() -> List[GoldenKey]:")
    out.append("    var out = List[GoldenKey](capacity=79)")
    for value, name, hex_ in rows:
        r, g, b, a = data["rgba16"][value]
        out.append(
            f"    out.append(GoldenKey(value={value}, name={mojo_str(name)}, "
            f"hex={mojo_str(hex_)}, r16={r}, g16={g}, b16={b}, a16={a}))",
        )
    out.append("    return out^")
    out.append("")
    for group in ("keys", "spectrum", "neutrals", "charples", "additions", "deletions"):
        fn_name = "golden_keys_group" if group == "keys" else f"golden_{group}"
        out.extend(group_builder(fn_name, group, groups[group]))

    out.append("def golden_predicates() -> List[GoldenPredicates]:")
    out.append("    var out = List[GoldenPredicates]()")
    for value, name, _ in rows:
        flags = matrix[value]
        fields = ", ".join(
            "is_" + col[2:].lower() + "=" + ("True" if flags[col] else "False")
            for col in PREDICATE_COLUMNS
        )
        out.append(
            f"    out.append(GoldenPredicates({fields}, value={value}, name={mojo_str(name)}))",
        )
    out.append("    return out^")
    out.append("")

    out.append("def golden_invalid() -> List[GoldenInvalid]:")
    out.append("    var out = List[GoldenInvalid]()")
    for entry in invalid:
        out.append(
            f"    out.append(GoldenInvalid(value={entry['value']}, "
            f"hex_panic={mojo_str(entry['hex_panic'])}))",
        )
    out.append("    return out^")
    out.append("")

    out.append("def golden_name_from_hex() -> List[GoldenHexLookup]:")
    out.append("    var out = List[GoldenHexLookup]()")
    for entry in lookups:
        out.append(
            f"    out.append(GoldenHexLookup(input={mojo_str(entry['input'])}, "
            f"output={mojo_str(entry['output'])}))",
        )
    out.append("    return out^")
    out.append("")

    out.append("def golden_aliases() -> List[GoldenAlias]:")
    out.append("    var out = List[GoldenAlias]()")
    for a in aliases:
        out.append(
            f"    out.append(GoldenAlias(alias={mojo_str(a['alias'])}, equals={mojo_str(a['equals'])}, "
            f"value={a['value']}, hex={mojo_str(a['hex'])}, "
            f"name_from_hex={mojo_str(a['name_from_hex'])}))",
        )
    out.append("    return out^")
    out.append("")

    for kind in ("css", "scss", "vim"):
        out.append(f"comptime GOLDEN_{kind.upper()} = {mojo_str(cli[kind])}")
        out.append("")
    return "\n".join(out)


def emit_constants_test(data) -> str:
    rows = data["rows"]
    out = [
        HEADER.format(
            doc=(
                "W2.1 generated test: every tui.tone key constant, by name, against\n"
                "the palette golden (TONE-001: numeric value equals upstream iota;\n"
                "TONE-003: constant name == canonical name; TONE-002: hex value;\n"
                "TONE-004: Keys() is the append-only 0..78 sequence; TONE-005: the\n"
                "deprecated Charcoal/Ash aliases). Generated so a typo'd constant\n"
                "cannot slip through: each constant is referenced by its own name."
            ),
        ),
    ]
    out.append("from std.testing import TestSuite, assert_equal, assert_true")
    out.append("")
    out.append("from tui.tone import Key, keys")
    names = [name for _, name, _ in rows]
    out.append(
        "from tui.tone.constants import (" + ", ".join(names) + ", Charcoal, Ash)",
    )
    out.append("")
    out.append("def test_w02_1_tone_001_002_003_004_005_constants() raises:")
    out.append("    var ks = keys()")
    out.append("    assert_equal(len(ks), 79)")
    for value, name, hex_ in rows:
        out.append(f"    assert_true({name} == Key({value}))")
        out.append(f'    assert_equal({name}.name(), "{name}")')
        out.append(f'    assert_equal({name}.hex(), "{hex_}")')
        out.append(f"    assert_true(ks[{value}] == {name})")
    out.append('    assert_true(Charcoal == Key(51) and Charcoal.name() == "Char")')
    out.append('    assert_true(Ash == Key(58) and Ash.name() == "Sash")')
    out.append("")
    out.append("def main() raises:")
    out.append("    TestSuite.discover_tests[__functions_in_module()]().run()")
    out.append("")
    return "\n".join(out)


def main(argv: list[str]) -> None:
    mode = argv[1] if len(argv) > 1 else "gen"
    if mode != "gen":
        fail(f"unknown mode {mode!r} (only 'gen')")
    data = load_sources()

    outputs = {
        REPO / "src" / "tone" / "tables.mojo": emit_tables(data),
        REPO / "src" / "tone" / "constants.mojo": emit_constants(data),
        REPO / "tests" / "tone_golden_data.mojo": emit_golden_data(data),
        REPO / "tests" / "test_w02_1_tone_constants.mojo": emit_constants_test(data),
    }
    for path, text in outputs.items():
        path.write_text(text, encoding="utf-8")
        print(
            f"gen_tables: wrote {path.relative_to(REPO)} ({len(text.splitlines())} lines)",
        )


if __name__ == "__main__":
    main(sys.argv)
