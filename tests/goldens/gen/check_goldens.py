"""Compare generated goldens, allowing paths marked DEVIATION in the manifest."""

from __future__ import annotations

import difflib
import sys
from pathlib import Path

MANIFEST_FIELDS = 3
USAGE_ARGS = 3


def files_under(root: Path) -> dict[str, Path]:
    return {
        path.relative_to(root).as_posix(): path
        for path in root.rglob("*")
        if path.is_file()
    }


def main() -> int:
    if len(sys.argv) != USAGE_ARGS:
        print("usage: check_goldens.py EXPECTED GENERATED", file=sys.stderr)
        return 2

    expected_root = Path(sys.argv[1])
    generated_root = Path(sys.argv[2])
    manifest = expected_root / "MANIFEST.tsv"
    deviations: set[str] = set()
    for line in manifest.read_text(encoding="utf-8").splitlines()[1:]:
        fields = line.split("\t", 2)
        if len(fields) == MANIFEST_FIELDS and "DEVIATION" in fields[1].split(","):
            deviations.add(fields[0])

    expected = files_under(expected_root)
    generated = files_under(generated_root)
    failed = False

    for name in sorted(deviations):
        if name not in expected:
            print(f"documented deviation missing from expected goldens: {name}")
            failed = True
        if name not in generated:
            print(f"documented deviation missing from generated goldens: {name}")
            failed = True

    for name in sorted((expected.keys() | generated.keys()) - deviations):
        expected_path = expected.get(name)
        generated_path = generated.get(name)
        if expected_path is None:
            print(f"unexpected generated file: {name}")
            failed = True
        elif generated_path is None:
            print(f"missing generated file: {name}")
            failed = True
        else:
            expected_bytes = expected_path.read_bytes()
            generated_bytes = generated_path.read_bytes()
            if expected_bytes != generated_bytes:
                print(f"golden differs: {name}")
                expected_text = expected_bytes.decode(
                    "utf-8", errors="replace",
                ).splitlines(
                    keepends=True,
                )
                generated_text = generated_bytes.decode(
                    "utf-8", errors="replace",
                ).splitlines(
                    keepends=True,
                )
                sys.stdout.writelines(
                    difflib.unified_diff(
                        expected_text,
                        generated_text,
                        fromfile=f"expected/{name}",
                        tofile=f"generated/{name}",
                    ),
                )
                failed = True

    if failed:
        return 1

    print(f"goldens reproduce (ignoring {len(deviations)} documented deviations)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
