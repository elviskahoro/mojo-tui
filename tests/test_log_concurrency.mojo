"""LOG-140, LOG-141, LOG-142: records formatted into per-call buffers reach
the shared sink atomically, even from several threads (pthreads, D4)."""

from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.testing import TestSuite, assert_equal, assert_true

from tui.log import JSON, SINK_BUFFER, Logger, Options, Value, v_int, v_str
from tui.style.color import PROFILE_NOTTY
from tui.tea.ffi import I64, VoidPtr, join_thread

comptime THREADS = 4
comptime PER_THREAD = 40


def log_worker(arg: VoidPtr) -> VoidPtr:
    var l = arg.unsafe_bitcast[Logger]()
    for i in range(PER_THREAD):
        var kv = List[Value]()
        kv.append(v_str("i"))
        kv.append(v_int(i))
        try:
            l[].info("worker line", kv)
        except:
            pass
    return arg


def spawn(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), log_worker, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def test_log_concurrent_records_are_atomic() raises:
    """LOG-140, LOG-141, LOG-142: N threads x M records, every line intact."""
    var o = Options()
    o.formatter = JSON
    var l = Logger(SINK_BUFFER, o^)
    l.set_color_profile(PROFILE_NOTTY)
    var arg = (
        Pointer(to=l).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tids = List[I64]()
    for _ in range(THREADS):
        tids.append(spawn(arg))
    for t in tids:
        join_thread(t)
    var out = l.output()
    var lines = out.split("\n")
    # trailing empty segment after the final newline
    assert_equal(len(lines), THREADS * PER_THREAD + 1)
    for i in range(THREADS * PER_THREAD):
        var line = String(lines[i])
        assert_true(line.startswith('{"level":"info","msg":"worker line","i":'), line)
        assert_true(line.endswith("}"), line)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
