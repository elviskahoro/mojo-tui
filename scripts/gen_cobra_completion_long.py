#!/usr/bin/env python3
r"""Derive the long help texts of the default `completion <shell>` commands
(COB-263) from the committed goldens exec/simple/completion_<shell>_help.json.

Markers: \\x01N is the root command name (`simple` in the fixture).
Regenerate: python3 scripts/gen_cobra_completion_long.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tests" / "goldens" / "cobra" / "exec" / "simple"
ESC = {"\\": "\\\\", '"': '\\"', "\n": "\\n", "\t": "\\t", "\r": "\\r"}


def lit(text: str) -> str:
    """Render text as a Mojo string literal."""
    return (
        '"'
        + "".join(ESC.get(c, c if ord(c) >= 0x20 else f"\\x{ord(c):02x}") for c in text)
        + '"'
    )


def main() -> None:
    """Write src/cobra/completion_long.mojo."""
    lines = [
        '"""GENERATED FILE - do not edit by hand.',
        "",
        "Long texts of the default completion subcommands (COB-263).",
        'Regenerate with `python3 scripts/gen_cobra_completion_long.py`."""',
        "",
        "",
        "def completion_long(shell: String, program: String) -> String:",
    ]
    for shell in ("bash", "zsh", "fish", "powershell"):
        data = json.loads((SRC / f"completion_{shell}_help.json").read_text("utf-8"))
        text = data["out"].split("\n\nUsage:")[0] + "\n"
        text = text.replace("simple", "\x01N")
        lines.append(f"    if shell == {lit(shell)}:")
        lines.append(f'        return String({lit(text)}).replace("\\x01N", program)')
    lines += ["    return String()", ""]
    (ROOT / "src" / "cobra" / "completion_long.mojo").write_text("\n".join(lines))


if __name__ == "__main__":
    main()
