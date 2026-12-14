"""Python extension facade for tui.tone (P0 packaging spike, issue #88)."""

from std.os import abort
from std.python import Python, PythonObject
from std.python.bindings import PythonModuleBuilder
from tui.tone import keys


def palettes() raises -> PythonObject:
    """Palette key names, in upstream order."""
    var out = Python.list()
    for k in keys():
        out.append(k.name())
    return out


def hex_of(name: PythonObject) raises -> PythonObject:
    """Uppercase "#RRGGBB" for a palette key name; raises KeyError-like."""
    var want = String(name)
    for k in keys():
        if k.name() == want:
            return PythonObject(k.hex())
    raise Error("unknown palette key: " + want)


@export
def PyInit_tone_ext() -> PythonObject:
    try:
        var m = PythonModuleBuilder("tone_ext")
        m.def_function[palettes]("palettes", docstring="Palette key names")
        m.def_function[hex_of]("hex_of", docstring="Hex for a key name")
        return m.finalize()
    except e:
        abort(String("error creating tone_ext module: ", e))
