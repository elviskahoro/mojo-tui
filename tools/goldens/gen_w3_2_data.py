#!/usr/bin/env python3
"""Generate the W3.2 compaction golden data module for tui (task W3.2, 02 §4.3).

Reads the bubbletea golden checked in under tests/goldens/bubbletea/
(generated upstream from the pinned Go sources; see tests/goldens/README.md)
and emits tests/w3_2_compaction_data.mojo: one plain-Mojo data module the
W3.2 test file asserts against, case for case.

Consumed golden (requirement_ids in MANIFEST.tsv):
  unit/batch_sequence_compaction.json   RT-034, RT-036, RT-037

The golden records, per case, what Go's `tea.Batch`/`tea.Sequence`
compaction (`compactCmds`) returns: "nil" for no valid commands, the single
command itself, or a BatchMsg/sequenceMsg carrying the remaining children
(nesting preserved). The port is commands-as-data (README D2): the same
compaction produces `none()`, the command itself, or a
`BatchCmd`/`SequenceCmd` whose `Cmd.shape()` string mirrors the golden's
tree. Translation table (recorded here because the golden stores outputs,
not inputs; the inputs are the canonical ones the golden generator used,
matching upstream's `testMultipleCommands` subtests plus its nested
extensions):

  case                    input (cmd codes)
  no cmds                 []
  single nil              [0]
  all nil                 [0, 0]
  single cmd              [1]
  single cmd among nils   [0, 1, 0]
  two cmds                [1, 2]
  mixed nil cmds          [0, 3, 0, 3, 0, 0]
  nested batch            [1, 4]
  nested sequence         [1, 5]

  cmd codes: 0 none, 1 emit "a", 2 emit "b", 3 quit, 4 batch(a, b),
  5 sequence(a, b)

Delivered-marker map (the observable messages once the compacted command
runs): "a" -> 1, "b" -> 2, QuitMsg -> -1 (system quit message). Go type
names (main.namedMsg, tea.BatchMsg, ...) are representation, not behaviour,
and are not reproduced — see docs/decisions/w3-2-commands.md.

Usage: python3 tools/goldens/gen_w3_2_data.py
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GOLDEN = os.path.join(
    ROOT, "tests", "goldens", "bubbletea", "unit", "batch_sequence_compaction.json"
)
OUT = os.path.join(ROOT, "tests", "w3_2_compaction_data.mojo")

# case name -> input cmd codes (see module docstring)
INPUTS = {
    "no cmds": [],
    "single nil": [0],
    "all nil": [0, 0],
    "single cmd": [1],
    "single cmd among nils": [0, 1, 0],
    "two cmds": [1, 2],
    "mixed nil cmds": [0, 3, 0, 3, 0, 0],
    "nested batch": [1, 4],
    "nested sequence": [1, 5],
}

MSG_MARKER = {"a": 1, "b": 2}
QUIT_MARKER = -1


def shape_and_delivered(result):
    """Golden result record -> (shape string, delivered marker list).

    "nil"                     -> ("none", [])
    {"type": "main.namedMsg"} -> ("emit", [marker])
    {"type": "tea.QuitMsg"}   -> ("quit", [QUIT_MARKER])
    {"type": "tea.BatchMsg",
     "children": [...]}       -> ("batch[c1,c2,...]", concat)
    {"type": "tea.sequenceMsg",
     "children": [...]}       -> ("seq[c1,c2,...]", concat)
    """
    if result == "nil":
        return "none", []
    kind = result["type"]
    if kind == "main.namedMsg":
        return "emit", [MSG_MARKER[result["msg"]]]
    if kind == "tea.QuitMsg":
        return "quit", [QUIT_MARKER]
    if kind == "tea.BatchMsg":
        inner = "batch["
    elif kind == "tea.sequenceMsg":
        inner = "seq["
    else:
        raise ValueError(f"unknown golden result type {kind!r}")
    shapes, delivered = [], []
    for child in result["children"]:
        s, d = shape_and_delivered(child)
        shapes.append(s)
        delivered.extend(d)
    return inner + ",".join(shapes) + "]", delivered


def main():
    with open(GOLDEN) as f:
        cases = json.load(f)

    lines = []
    lines.append('"""GENERATED FILE — do not edit by hand.')
    lines.append("")
    lines.append("Golden cases for tests/test_w3_2_commands.mojo (task W3.2,")
    lines.append("02-runtime §4.3, decisions D2/D16). Source of truth:")
    lines.append("tests/goldens/bubbletea/unit/batch_sequence_compaction.json")
    lines.append("(RT-034, RT-036, RT-037 per MANIFEST.tsv).")
    lines.append("Regenerate with: python3 tools/goldens/gen_w3_2_data.py")
    lines.append('"""')
    lines.append("")
    lines.append("from std.collections import List")
    lines.append("")
    lines.append("")
    lines.append("def _ints(*xs: Int) -> List[Int]:")
    lines.append("    var out = List[Int](capacity=len(xs))")
    lines.append("    for v in xs:")
    lines.append("        out.append(v)")
    lines.append("    return out^")
    lines.append("")
    lines.append("")
    lines.append("@fieldwise_init")
    lines.append("struct CompactionCase(Copyable, Movable):")
    lines.append('    """One compaction case: input cmd codes, the expected')
    lines.append("    Cmd.shape() of batch(input)/sequence(input), and the")
    lines.append("    markers of the messages delivered once the compacted")
    lines.append('    command runs. Input codes: 0 none, 1 emit "a", 2 emit')
    lines.append('    "b", 3 quit, 4 batch(a, b), 5 sequence(a, b). Delivered')
    lines.append("    markers: 1 = app msg a, 2 = app msg b, -1 = QuitMsg.")
    lines.append('    """')
    lines.append("")
    lines.append("    var name: String")
    lines.append("    var input: List[Int]")
    lines.append("    var batch_shape: String")
    lines.append("    var sequence_shape: String")
    lines.append("    var batch_delivered: List[Int]")
    lines.append("    var sequence_delivered: List[Int]")
    lines.append("")
    lines.append("")
    lines.append("def compaction_cases() -> List[CompactionCase]:")
    lines.append("    var out = List[CompactionCase]()")

    seen = []
    for case in cases:
        name = case["case"]
        if name not in INPUTS:
            raise ValueError(f"unknown golden case {name!r}; update INPUTS")
        seen.append(name)
        batch_shape, batch_delivered = shape_and_delivered(case["Batch"])
        seq_shape, seq_delivered = shape_and_delivered(case["Sequence"])
        input_codes = INPUTS[name]
        lines.append(
            "    out.append("
            f'CompactionCase(name=String("{name}"), '
            f"input=_ints({', '.join(str(c) for c in input_codes) or ''}), "
            f'batch_shape=String("{batch_shape}"), '
            f'sequence_shape=String("{seq_shape}"), '
            f"batch_delivered=_ints({', '.join(str(m) for m in batch_delivered) or ''}), "
            f"sequence_delivered=_ints({', '.join(str(m) for m in seq_delivered) or ''})))"
        )

    missing = set(INPUTS) - set(seen)
    if missing:
        raise ValueError(f"golden is missing cases: {sorted(missing)}")

    lines.append("    return out^")
    lines.append("")

    with open(OUT, "w") as f:
        f.write("\n".join(lines))
    print(f"wrote {OUT} ({len(seen)} cases)")


if __name__ == "__main__":
    main()
