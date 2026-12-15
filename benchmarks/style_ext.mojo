"""Benchmark extension (#84/#88): coarse-grained tui.style calls from Python."""

from std.os import abort
from std.python import Python, PythonObject
from std.python.bindings import PythonModuleBuilder
from tui.style import Table


def render_table(rows: PythonObject) raises -> PythonObject:
    """Render a bordered table from a Python list[list[str]] in one call."""
    var data = List[List[String]]()
    for r in rows:
        var row = List[String]()
        for c in r:
            row.append(String(c))
        data.append(row^)
    var t = Table().rows(data)
    return PythonObject(t.render())


def noop(x: PythonObject) raises -> PythonObject:
    return x


@export
def PyInit_style_ext() abi("C") -> PythonObject:
    try:
        var m = PythonModuleBuilder("style_ext")
        m.def_function[render_table]("render_table")
        m.def_function[noop]("noop")
        return m.finalize()
    except e:
        abort(String("error creating style_ext: ", e))
