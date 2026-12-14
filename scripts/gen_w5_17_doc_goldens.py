#!/usr/bin/env python3
"""Generate tests/w5_17_doc_golden_data.mojo from the committed cobra doc
goldens.

Task W5.17 (issue #68, 09 §4.19 COB-390..COB-395): the doc goldens under
tests/goldens/cobra/docs/ are ported as data instead of by hand — the Mojo
test runner has no golden-file reader (tests/w59_parse_cases.mojo set this
precedent). The generator embeds every docs/** file (path relative to
tests/goldens/cobra/, byte-exact) plus its MANIFEST requirement IDs, and the
test file renders the same scenarios the Go generator
(tests/goldens/gen/cmd/cobra/docs.go) produced them with.

Regenerate: python3 scripts/gen_w5_17_doc_goldens.py
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "tests" / "goldens" / "cobra" / "docs"
OUT = ROOT / "tests" / "w5_17_doc_golden_data.mojo"


def mojo_string(data: bytes) -> str:
    out = ['"']
    for b in data:
        if b == 0x0A:
            out.append("\\n")
        elif b == 0x09:
            out.append("\\t")
        elif b == 0x0D:
            out.append("\\r")
        elif b == 0x5C:
            out.append("\\\\")
        elif b == 0x22:
            out.append('\\"')
        elif 0x20 <= b < 0x7F:
            out.append(chr(b))
        else:
            raise SystemExit(f"non-embeddable byte {b:#x} in golden")
    out.append('"')
    return "".join(out)


def main() -> None:
    entries = []
    for path in sorted(DOCS.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(ROOT / "tests" / "goldens" / "cobra")
        data = path.read_bytes()
        if data == b"":
            continue
        entries.append((str(rel), data))
    if len(entries) != 153:
        print(
            f"warning: found {len(entries)} golden files (expected 153)",
            file=sys.stderr,
        )

    lines = [
        '"""GENERATED FILE — do not edit by hand.',
        "",
        "W5.17 doc generator goldens, embedded as Mojo source because the",
        "Mojo test runner has no golden-file reader (tests/w59_parse_cases.mojo",
        "set this precedent). Regenerate with",
        "`python3 scripts/gen_w5_17_doc_goldens.py`.",
        "",
        "Source: tests/goldens/cobra/docs/** (one entry per file: its path",
        "relative to tests/goldens/cobra/ and its exact bytes). The scenarios",
        "that produced them are described in tests/goldens/gen/cmd/cobra/docs.go",
        "(single pages for every walked command in tag/notag variants, man",
        "header SOURCE_DATE_EPOCH variants, and the tree generators).",
        '"""',
        "",
        "from std.collections import List",
        "",
        "",
        "struct DocGolden(Movable):",
        "    var path: String",
        "    var content: String",
        "",
        "    def __init__(out self, path: String, content: String):",
        "        self.path = path",
        "        self.content = content",
        "",
        "",
        "def w5_17_doc_golden_count() -> Int:",
        f"    return {len(entries)}",
        "",
        "",
        "def w5_17_doc_goldens() -> List[DocGolden]:",
        "    var out = List[DocGolden](capacity=" + str(len(entries)) + ")",
    ]
    for rel, data in entries:
        lines.append(
            f"    out.append(DocGolden({mojo_string(rel.encode())}, {mojo_string(data)}))",
        )
    lines.append("    return out^")
    lines.append("")
    lines.append("")
    lines.append("def w5_17_doc_golden_for(path: String) raises -> String:")
    lines.append('    """The exact bytes of one docs golden (path relative to')
    lines.append('    tests/goldens/cobra/), or a raise when absent."""')
    lines.append("    for g in w5_17_doc_goldens():")
    lines.append("        if g.path == path:")
    lines.append("            return g.content")
    lines.append('    raise Error("w5_17 doc golden not embedded: " + path)')
    lines.append("")
    OUT.write_text("\n".join(lines))
    total = sum(len(d) for _, d in entries)
    print(f"wrote {OUT} ({len(entries)} files, {total} content bytes)")


if __name__ == "__main__":
    main()
