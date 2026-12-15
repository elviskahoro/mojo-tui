from std.time import perf_counter_ns
from tui.style import Style, Table

def main() raises:
    var s = Style().width(10)
    var n = 1000
    var t0 = perf_counter_ns()
    for _ in range(n):
        _ = s.render("hello")
    print("Style.width(10).render us/op:", Float64(perf_counter_ns() - t0) / Float64(n) / 1000.0)
    var p = Style()
    t0 = perf_counter_ns()
    for _ in range(n):
        _ = p.render("hello")
    print("Style().render us/op:", Float64(perf_counter_ns() - t0) / Float64(n) / 1000.0)
    t0 = perf_counter_ns()
    for _ in range(n):
        _ = Style().width(10)
    print("Style().width(10) construct us/op:", Float64(perf_counter_ns() - t0) / Float64(n) / 1000.0)
    t0 = perf_counter_ns()
    for _ in range(100):
        _ = s.copy()
    print("Style.copy us/op:", Float64(perf_counter_ns() - t0) / 100.0 / 1000.0)
