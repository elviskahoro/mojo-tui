"""Smoke test for the modular-community package: import the installed
`tui` mojoc and exercise a small piece of the public API."""

from tui.tone.key import Key


def main() raises:
    var cumin = Key(0)
    if cumin.name() != "Cumin":
        raise Error("Key(0) name mismatch")
    if not cumin.is_valid():
        raise Error("Key(0) should be valid")
    var invalid = Key(-1)
    if invalid.name() != "":
        raise Error("invalid key should have empty name")
    print("mojo_tui smoke ok:", cumin.name())