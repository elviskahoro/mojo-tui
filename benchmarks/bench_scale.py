import sys
import time

sys.path.insert(0, sys.argv[1])
import style_ext

for n in (5, 10, 20, 40, 80):
    rows = [["name", "value", "note"]] + [
        [f"row{i}", f"value {i * 7}", "x" * (i % 9)] for i in range(n)
    ]
    t = time.perf_counter()
    style_ext.render_table(rows)
    print(n, "rows:", round((time.perf_counter() - t) * 1e3, 2), "ms", flush=True)
