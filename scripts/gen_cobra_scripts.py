#!/usr/bin/env python3
r"""Derive the cobra completion script templates from the committed goldens.

Source: tests/goldens/cobra/scripts/<variant>/<program>.golden (cobra
adbc881, scripts adapted verbatim, spec COB-340..COB-348). Each template is
the `prog` golden with name occurrences replaced by markers, learnt by
diffing against the dash/colon/dot goldens, and is verified against every
golden before writing src/cobra/script_templates.mojo.

Markers: \\x01R raw name, \\x01I name with - and : as _, \\x01U upper ident,
\\x01H raw name left-justified to 36, \\x01C the __complete command word.
Regenerate: python3 scripts/gen_cobra_scripts.py
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "goldens" / "cobra" / "scripts"
NAMES = {
    "prog": "prog",
    "prog-dash": "prog-dash",
    "progx2edot": "prog.dot",
    "progx3acolon": "prog:colon",
    "a-very-long-program-name-over-36-chars": "a-very-long-program-name-over-36-chars",
}
VARIANTS = ["bash-v2", "zsh", "fish", "powershell", "bash-v1"]
ESC = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}


def ident(name: str) -> str:
    """Name with '-' and ':' replaced by '_'."""
    return name.replace("-", "_").replace(":", "_")


def upper(name: str) -> str:
    """Upper-case name with every non [A-Z0-9_] rune replaced by '_'."""
    return re.sub(r"[^A-Z0-9_]", "_", name.upper())


def render(tpl: str, name: str, compcmd: str) -> str:
    """Substitute the markers for one program name."""
    out = tpl.replace("\x01H", name.ljust(36))
    out = out.replace("\x01R", name).replace("\x01I", ident(name))
    out = out.replace("\x01U", upper(name)).replace("\x01C", compcmd)
    out = out.replace("\x01F", name.replace(":", "__"))
    return out


def read(variant: str, key: str) -> str:
    """Read one golden."""
    return (GOLDEN / variant / f"{key}.golden").read_text(encoding="utf-8")


def derive(variant: str) -> str:
    """Build the marker template for one script variant."""
    base = read(variant, "prog").split("\n")
    dash = read(variant, "prog-dash").split("\n")
    colon = read(variant, "progx3acolon").split("\n")
    out = []
    for a, d, c in zip(base, dash, colon, strict=True):
        if a == d == c:
            out.append(a)
            continue
        if "-*- shell-script -*-" in a:
            head = a[: a.index("prog")]
            tail = a[a.index("-*- shell-script") :]
            out.append(head + "\x01H" + " " + tail)
            continue
        parts = re.split(r"(prog|PROG)", a)
        line = []
        gi = 0
        pat_d = "".join(
            "(.*?)" if p in ("prog", "PROG") else re.escape(p) for p in parts
        )
        md = re.fullmatch(pat_d, d)
        mc = re.fullmatch(pat_d, c)
        if md is None or mc is None:
            raise SystemExit(f"{variant}: cannot align line {a!r}")
        for p in parts:
            if p not in ("prog", "PROG"):
                line.append(p)
                continue
            gd, gc = md.group(gi + 1), mc.group(gi + 1)
            gi += 1
            if (gd == "prog" and gc == "prog") or (gd == "PROG" and gc == "PROG"):
                line.append(p)
            elif (gd, gc) == ("prog-dash", "prog:colon"):
                line.append("\x01R")
            elif (gd, gc) == ("prog_dash", "prog_colon"):
                line.append("\x01I")
            elif (gd, gc) == ("PROG_DASH", "PROG_COLON"):
                line.append("\x01U")
            elif (gd, gc) == ("prog-dash", "prog__colon"):
                line.append("\x01F")
            else:
                raise SystemExit(f"{variant}: unknown form {gd!r}/{gc!r} in {a!r}")
        out.append("".join(line))
    return "\n".join(out)


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    return (
        '"'
        + "".join(
            ESC.get(ch, ch if ord(ch) >= 0x20 else f"\\x{ord(ch):02x}") for ch in text
        )
        + '"'
    )


def main() -> None:
    """Derive, verify against every golden and write the Mojo module."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Completion script templates (cobra adbc881, COB-340..COB-348), derived",
        "from tests/goldens/cobra/scripts. Markers: \\\\x01R raw name, \\\\x01I ident,",
        "\\\\x01U upper ident, \\\\x01H header-padded name, \\\\x01C the compcmd.",
        "",
        "The scripts are adapted from spf13/cobra's completion templates",
        "(Copyright 2013-2023 The Cobra Authors), licensed under the Apache",
        "License, Version 2.0 (CLI-064); see LICENSE and README.md.",
        'Regenerate with `python3 scripts/gen_cobra_scripts.py`."""',
        "",
    ]
    checks = {
        "bash-v2": [("bash-v2", "__complete"), ("bash-v2-nodesc", "__completeNoDesc")],
        "zsh": [("zsh", "__complete"), ("zsh-nodesc", "__completeNoDesc")],
        "fish": [("fish", "__complete"), ("fish-nodesc", "__completeNoDesc")],
        "powershell": [
            ("powershell", "__completeNoDesc"),
            ("powershell-desc", "__complete"),
        ],
        "bash-v1": [("bash-v1", "__completeNoDesc")],
    }
    for variant in VARIANTS:
        tpl = derive(variant)
        # The compcmd line is the one that differs between desc variants.
        first, cmd = checks[variant][0]
        for key, name in NAMES.items():
            if render(tpl, name, cmd) != read(first, key):
                raise SystemExit(f"{variant}/{key}: mismatch before compcmd")
        if len(checks[variant]) > 1:
            other, _ocmd = checks[variant][1]
            a = read(first, "prog").split("\n")
            b = read(other, "prog").split("\n")
            diff = [i for i, (x, y) in enumerate(zip(a, b, strict=True)) if x != y]
            if len(diff) != 1:
                raise SystemExit(f"{variant}: {len(diff)} compcmd lines differ")
            tl = tpl.split("\n")
            tl[diff[0]] = tl[diff[0]].replace(cmd, "\x01C")
            tpl = "\n".join(tl)
        for v, c in checks[variant]:
            for key, name in NAMES.items():
                if render(tpl, name, c) != read(v, key):
                    raise SystemExit(f"{v}/{key}: render mismatch")
        fn = variant.replace("-", "_")
        lines += [f"def {fn}_template() -> String:", f"    return {lit(tpl)}", "", ""]
        if variant == "bash-v1":
            # prefix = up to the first command function, suffix = from __start_.
            first_fn = tpl.index("\n_\x01F_sub()\n") + 1
            start = tpl.index("\n__start_") + 1
            pre, post = tpl[:first_fn], tpl[start:]
            lines += [
                "def bash_v1_pre() -> String:",
                f"    return {lit(pre)}",
                "",
                "",
                "def bash_v1_post() -> String:",
                f"    return {lit(post)}",
                "",
                "",
            ]
    data = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Completion script goldens (prog, prog-dash) for tests/test_cob_scripts.mojo.",
        'Regenerate with `python3 scripts/gen_cobra_scripts.py`."""',
        "",
        "from std.collections import List",
        "",
        "",
        "def script_goldens() -> List[String]:",
        "    var o = List[String]()",
    ]
    for variant in [
        "bash-v2",
        "bash-v2-nodesc",
        "zsh",
        "zsh-nodesc",
        "fish",
        "fish-nodesc",
        "powershell",
        "powershell-desc",
        "bash-v1",
    ]:
        for key in ("prog", "prog-dash"):
            row = (variant, NAMES[key], read(variant, key))
            data.extend(f"    o.append({lit(v)})" for v in row)
    data.extend(["    return o^", ""])
    (ROOT / "tests" / "cobra_script_data.mojo").write_text("\n".join(data))
    (ROOT / "src" / "cobra" / "script_templates.mojo").write_text(
        "\n".join(lines).rstrip("\n") + "\n",
    )


if __name__ == "__main__":
    main()
