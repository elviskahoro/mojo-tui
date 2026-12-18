"""Compare Mojo tui.style table render vs rich vs boundary-call overhead."""

import sys
import timeit

sys.path.insert(0, sys.argv[1])
import style_ext

rows = [[f"row{i}", f"value {i * 7}", "x" * (i % 9)] for i in range(200)]
rows.insert(0, ["name", "value", "note"])
n = 200


def t(f):
    return min(timeit.repeat(f, number=n, repeat=5)) / n * 1e6


print("noop call (us):", round(t(lambda: style_ext.noop(1)), 2))
print(
    "mojo render_table 201 rows (us):",
    round(t(lambda: style_ext.render_table(rows)), 1),
)
try:
    import io

    from rich.console import Console
    from rich.table import Table

    def rich_render():
        tb = Table()
        [tb.add_column(h) for h in rows[0]]
        for r in rows[1:]:
            tb.add_row(*r)
        Console(file=io.StringIO(), width=80).print(tb)

    print("rich same table (us):", round(t(rich_render), 1))
except ImportError:
    print("rich not installed")
