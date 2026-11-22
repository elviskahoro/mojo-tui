#!/usr/bin/env python3
"""Generate tests/w511_usage_data.mojo from the committed pflag usage goldens.

Task W5.11 (issue #62, 10-pflag.md §4.21): the usage goldens under
tests/goldens/pflag/usage/ are ported as data instead of by hand —
two dozen multi-width cases would be impossible to transcribe reliably.
The generator reads every usage/** case, resolves its requirement IDs
from MANIFEST.tsv, and emits one embedded case per input file with the
byte-exact .w*.golden outputs transported as hex (the Mojo test runner
has no golden-file reader; tests/tone_golden_data.mojo set this
precedent).

Kind policy (W5.8 adaptation #1, carried by W5.10's decision record):
cases whose flags need kinds outside the FlagValue union (func, boolfunc,
custom, custom_bool, tristate, flagvar) are skipped and listed here,
except `print_defaults` (FLG-253), which gets a *derived subset* case:
its three custom flags are dropped and the golden is filtered of exactly
their lines. That is only emitted when the guard holds — the removed
lines are exactly the blocked flags' lines and the description column
(alignment) is unchanged without them — so the remaining lines are
byte-identical to the untouched golden. The limitation is recorded in
docs/decisions/w5-11-pflag-usage.md and the task summary; the golden
tree itself is never modified (D16).

Regenerate: python3 scripts/gen_w511_usage_cases.py
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "goldens" / "pflag"
USAGE = GOLDEN / "usage"

# Kinds the closed FlagValue union cannot represent on Mojo 1.2
# (storable callables / custom Value types; see W5.10 decision 3).
BLOCKED_KINDS = {"func", "boolfunc", "custom", "custom_bool", "tristate", "flagvar"}

# The one case that is emitted as a guarded derived subset instead of
# being skipped whole (see module docstring).
DERIVED_SUBSET = "print_defaults"

ZERO_DEFAULT = {
    "bool": "false",
    "count": "0",
    "string": "",
    "int": "0",
    "int8": "0",
    "int16": "0",
    "int32": "0",
    "int64": "0",
    "uint": "0",
    "uint8": "0",
    "uint16": "0",
    "uint32": "0",
    "uint64": "0",
    "float32": "0",
    "float64": "0",
    "duration": "0s",
    "ip": "<nil>",
    "ipMask": "<nil>",
    "ipNet": "<nil>",
    "bytesHex": "[]",
    "bytesBase64": "[]",
    "time": "0001-01-01T00:00:00Z",
    "boolSlice": "[]",
    "intSlice": "[]",
    "int32Slice": "[]",
    "int64Slice": "[]",
    "uintSlice": "[]",
    "float32Slice": "[]",
    "float64Slice": "[]",
    "durationSlice": "[]",
    "ipSlice": "[]",
    "ipNetSlice": "[]",
    "stringSlice": "[]",
    "stringArray": "[]",
    "stringToString": "[]",
    "stringToInt": "[]",
    "stringToInt64": "[]",
}


def moj_str(s: str) -> str:
    out = ['"']
    for ch in s:
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\t":
            out.append("\\t")
        elif ch == "\r":
            out.append("\\r")
        elif ord(ch) < 0x20:
            out.append("\\x%02x" % ord(ch))
        else:
            out.append(ch)
    out.append('"')
    return "".join(out)


def hex_str(data: bytes) -> str:
    return data.hex()


def load_manifest() -> dict[str, list[str]]:
    ids: dict[str, list[str]] = {}
    with open(GOLDEN / "MANIFEST.tsv") as f:
        next(f)  # header
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 2:
                ids[parts[0]] = [p for p in parts[1].split(",") if p]
    return ids


def desc_col(line: str) -> tuple[int, int]:
    """(description start column, prefix length) for one golden line."""
    i = line.find("  ", 6)
    while i != -1:
        j = i
        while j < len(line) and line[j] == " ":
            j += 1
        if j < len(line) and j - i >= 2:
            return j, i
        i = line.find("  ", i + 1)
    return len(line), len(line)


def golden_line_name(line: str) -> str:
    if "--" not in line:
        return ""  # blank/trailing-space lines belong to no flag
    body = line[6:] if line.startswith("      --") else line[4:]
    return body.split("--", 1)[1].split(" ")[0].split("[")[0]


def main() -> int:
    manifest = load_manifest()
    cases: list[dict] = []
    skipped: list[tuple[str, str]] = []
    derived_notes: list[str] = []

    for path in sorted(USAGE.glob("*.input.json")):
        stem = path.name[: -len(".input.json")]
        rel = f"usage/{path.name}"
        data = json.loads(path.read_text())
        inp = data["input"]
        row = manifest.get(rel, [])
        flags = inp["flags"]
        kinds = {fl["kind"] for fl in flags}
        missing = kinds & BLOCKED_KINDS
        widths = [int(w) for w in data["widths"]]
        goldens = {
            w: (USAGE / f"{stem}.w{w}.golden").read_bytes() for w in widths
        }

        if missing and stem != DERIVED_SUBSET:
            skipped.append((rel, ",".join(sorted(missing))))
            continue

        emitted_flags = [fl for fl in flags if fl["kind"] not in BLOCKED_KINDS]
        emitted_goldens = goldens
        if missing and stem == DERIVED_SUBSET:
            # Guarded derived subset: drop the blocked flags' lines from
            # each golden; refuse unless alignment is preserved and the
            # dropped lines are exactly theirs.
            blocked_names = {fl["name"] for fl in flags if fl["kind"] in BLOCKED_KINDS}
            ok = True
            filtered: dict[int, bytes] = {}
            for w, raw in goldens.items():
                lines = raw.decode().split("\n")
                assert lines[-1] == ""
                lines = lines[:-1]
                keep = [l for l in lines if golden_line_name(l) not in blocked_names]
                dropped = [l for l in lines if golden_line_name(l) in blocked_names]
                if {golden_line_name(l) for l in dropped} != blocked_names:
                    ok = False
                    break
                if any(desc_col(l)[1] == 0 for l in keep):
                    ok = False
                    break
                cols_all = {desc_col(l)[0] for l in lines}
                cols_keep = {desc_col(l)[0] for l in keep}
                if cols_all != cols_keep or len(cols_keep) != 1:
                    ok = False
                    break
                filtered[w] = ("\n".join(keep) + "\n").encode()
            if not ok:
                skipped.append((rel, "derived-subset guard failed"))
                continue
            emitted_goldens = filtered
            derived_notes.append(
                f"{rel}: emitted without the {len(blocked_names)} blocked "
                f"custom flags ({','.join(sorted(blocked_names))}); golden "
                "filtered of exactly their lines, alignment unchanged"
            )

        # upstream TestUnHiddenDeprecatedFlagInDocs resets Hidden=false
        # after MarkDeprecated; its input JSON is byte-identical to the
        # hidden variant, so the override rides on the case name.
        unhide = stem == "unhidden_deprecated_in_docs"
        cases.append(
            {
                "source": rel,
                "unhide": unhide,
                "name": inp["name"],
                "ids": [i for i in row if i != "DEVIATION"],
                "set": inp["set"],
                "flags": emitted_flags,
                "widths": widths,
                "goldens": emitted_goldens,
            }
        )

    by_req: dict[str, list[dict]] = {}
    for c in cases:
        for rid in c["ids"]:
            by_req.setdefault(rid, []).append(c)
    all_reqs = [f"FLG-{n:03d}" for n in range(240, 255)]
    uncovered = [r for r in all_reqs if r not in by_req]

    lines: list[str] = []
    w = lines.append
    w('"""GENERATED FILE — do not edit by hand.')
    w("")
    w("W5.11 usage golden cases, embedded as Mojo source because the Mojo")
    w("test runner has no golden-file reader (tests/tone_golden_data.mojo")
    w("set this precedent). Regenerate with")
    w("`python3 scripts/gen_w511_usage_cases.py`.")
    w("")
    w("Sources: tests/goldens/pflag/usage/* — every case whose flag kinds")
    w("all exist in the FlagValue union, plus the guarded print_defaults")
    w("derived subset (custom flags dropped, alignment-preserving; see the")
    w("generator docstring). Cases needing blocked kinds are skipped and")
    w("listed in docs/decisions/w5-11-pflag-usage.md; their requirements")
    w("are asserted by hand-written tests in tests/test_w511_pflag_usage.mojo.")
    w("Golden outputs are transported as hex and decoded byte for byte.")
    w('"""')
    w("")
    w("from std.collections import List")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct UsageFlag(Copyable, Movable):")
    w("    var kind: String")
    w("    var name: String")
    w("    var short: String")
    w("    var default: String")
    w("    var usage: String")
    w("    var no_opt: String")
    w("    var has_no_opt: Bool")
    w("    var hidden: Bool")
    w("    var deprecated: String")
    w("    var shorthand_deprecated: String")
    w("")
    w("")
    w("@fieldwise_init")
    w("struct UsageSetSpec(Copyable, Movable):")
    w("    var name: String")
    w("    var sort_flags: Bool")
    w("    var interspersed: Bool")
    w('    var unknown_flags: String  # "error" | "ignore" | "ignore_bool" | "pass"')
    w('    var normalizer: String  # "identity" | "word_sep_dot" | "alias_old_valid" | "alias_dir_src"')
    w("")
    w("")
    w("@fieldwise_init")
    w("struct UsageCase(Copyable, Movable):")
    w("    var source: String")
    w("    var name: String")
    w("    var set: UsageSetSpec")
    w("    var flags: List[UsageFlag]")
    w("    var widths: List[Int]")
    w("    var goldens: List[String]  # hex, parallel to widths")
    w("    var unhide_deprecated: Bool  # UnHiddenDeprecated override")
    w("")
    w("")
    w("def w511_usage_cases() -> List[UsageCase]:")
    w("    var out = List[UsageCase]()")
    for c in cases:
        s = c["set"]
        flags = ", ".join(
            f'UsageFlag({moj_str(fl["kind"])}, {moj_str(fl["name"])}, '
            f'{moj_str(fl.get("short", ""))}, '
            f'{moj_str(fl.get("default", ZERO_DEFAULT[fl["kind"]]))}, '
            f'{moj_str(fl.get("usage", ""))}, '
            f'{moj_str(fl["no_opt_def_val"]) if "no_opt_def_val" in fl else moj_str("")}, '
            f'{"True" if "no_opt_def_val" in fl else "False"}, '
            f'{"True" if fl.get("hidden", False) else "False"}, '
            f'{moj_str(fl.get("deprecated", ""))}, '
            f'{moj_str(fl.get("shorthand_deprecated", ""))})'
            for fl in c["flags"]
        )
        goldens = ", ".join(f'"{hex_str(c["goldens"][wd])}"' for wd in c["widths"])
        widths = ", ".join(str(wd) for wd in c["widths"])
        w("    out.append(")
        w("        UsageCase(")
        w(f'            {moj_str(c["source"])},')
        w(f'            {moj_str(c["name"])},')
        w(
            f'            UsageSetSpec({moj_str(s["name"])}, '
            f'{"True" if s["sort_flags"] else "False"}, '
            f'{"True" if s["interspersed"] else "False"}, '
            f'{moj_str(s["unknown_flags"])}, {moj_str(s["normalizer"])}),'
        )
        w(f"            [{flags}],")
        w(f"            [{widths}],")
        w(f"            [{goldens}],")
        w(f'            {"True" if c["unhide"] else "False"},')
        w("        )")
        w("    )")
    w("    return out^")
    w("")
    w("")
    w("def w511_usage_cases_for(req: String) -> List[UsageCase]:")
    w("    \"\"\"Cases whose MANIFEST row names `req` (resolved at generation")
    w("    time from the exact source paths; no file IO here).\"\"\"")
    w("    var all = w511_usage_cases()")
    w("    var out = List[UsageCase]()")
    w("    # (req, exact case source paths), generated:")
    for rid in sorted(by_req):
        w(f"    if req == {moj_str(rid)}:")
        w("        for c in all:")
        srcs = [c["source"] for c in by_req[rid]]
        conds = [f"c.source == {moj_str(s)}" for s in srcs]
        w("            if (")
        for j, cond in enumerate(conds):
            tail = " or" if j < len(conds) - 1 else ""
            w(f"                {cond}{tail}")
        w("            ):")
        w("                out.append(c.copy())")
    w("    return out^")
    w("")

    out_path = ROOT / "tests" / "w511_usage_data.mojo"
    out_path.write_text("\n".join(lines) + "\n")

    print(f"generated {out_path} with {len(cases)} cases")
    print(f"requirement IDs covered by generated cases: {len(by_req)}")
    if uncovered:
        print("IDs with no runnable golden (hand-written or deferred):")
        print("  " + " ".join(uncovered))
    if derived_notes:
        print("derived-subset cases:")
        for n in derived_notes:
            print("  " + n)
    if skipped:
        print("cases skipped (blocked kinds):")
        for rel, why in skipped:
            print(f"  {rel}: {why}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
