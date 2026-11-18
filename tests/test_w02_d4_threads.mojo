"""W0.2 tests — README D4: input, ticker and command threads on pthreads
(02-runtime §3.4).

Proves the threading substrate with the shapes that are sound on Mojo
1.2.0 (see docs/decisions/w0-2-commands-callbacks-threads.md):

- pthread spawn/join with a named top-level entry mutating shared state;
- an input-style producer thread pushing messages into the queue while the
  main thread consumes (the D4 main-loop shape);
- a ticker-style producer thread (timer fires);
- a command-style consumer thread draining a command queue and executing
  quit (which closes the queue) — single-queue only, because foreign
  threads cannot reliably *consume* while other threads produce.

Everything generic lives in this module (cross-module instantiations
corrupt values — see the decision doc).
"""

from std.testing import TestSuite, assert_true, assert_equal
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.time import sleep
from std.utils import Variant

from tui.tea.ffi import VoidPtr, I64, join_thread, now_ns
from tui.tea.messages import Msg, KEY_UP
from tui.tea.cmd import Cmd
from tui.tea.queue import MsgQueue


@fieldwise_init
struct AppMsg(Copyable, Movable):
    var n: Int


comptime AppMsgUnion = Variant[AppMsg]
comptime MsgQPtr = Pointer[mut=True, MsgQueue[Msg[AppMsgUnion]], MutUntrackedOrigin]
comptime CmdQPtr = Pointer[mut=True, MsgQueue[Cmd[AppMsgUnion]], MutUntrackedOrigin]

comptime N_INPUT = 24
comptime N_TICKS = 10


# ---- shared state for the spawn/join probe (simple struct: safe in threads)


@fieldwise_init
struct Hits(Copyable, Movable):
    var count: Int


def hit_worker(arg: VoidPtr) -> VoidPtr:
    var h = arg.unsafe_bitcast[Hits]()
    for _ in range(50):
        h[].count += 1
    return arg


def spawn_hit(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), hit_worker, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def test_w02_d4_readme_d4_spawn_join_mutates_shared_state() raises:
    # W0.2 / README D4: a pthread runs a named Mojo entry that mutates
    # shared state through a pointer; join observes the result.
    var hits = Hits(count=0)
    var arg = (
        Pointer(to=hits).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = spawn_hit(arg)
    join_thread(tid)
    assert_equal(hits.count, 50)


# ---- input-style producer thread -> main consumer -------------------------


def input_worker(arg: VoidPtr) -> VoidPtr:
    """Input thread: posts N_INPUT key messages, then a quit message."""
    var q = arg.unsafe_bitcast[MsgQueue[Msg[AppMsgUnion]]]()
    for i in range(N_INPUT):
        _ = q[].push(Msg[AppMsgUnion].key(KEY_UP))
    _ = q[].push(Msg[AppMsgUnion].quit())
    return arg


def spawn_input(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), input_worker, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def test_w02_d4_02s4_input_thread_feeds_main_loop() raises:
    # W0.2 / README D4 / 02 §3.4: the input thread and the main loop share
    # one queue; every message arrives exactly once, in order, and quit
    # terminates the loop.
    var q = MsgQueue[Msg[AppMsgUnion]]()
    var arg = (
        Pointer(to=q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = spawn_input(arg)
    var keys = 0
    var deadline_ns = now_ns() + 2_000_000_000
    while True:
        if now_ns() > deadline_ns:
            break
        var maybe = q.pop_wait(0.05)
        if maybe is None:
            if q.is_closed():
                break
            continue
        var msg = maybe.value().copy()
        if msg.is_key():
            keys += 1
        elif msg.is_quit():
            q.close()
    join_thread(tid)
    assert_equal(keys, N_INPUT)


# ---- ticker-style producer thread -> main consumer ------------------------


def ticker_worker(arg: VoidPtr) -> VoidPtr:
    """Ticker thread: N_TICKS timer fires at a short interval."""
    var q = arg.unsafe_bitcast[MsgQueue[Msg[AppMsgUnion]]]()
    for _ in range(N_TICKS):
        sleep(0.005)
        _ = q[].push(Msg[AppMsgUnion].tick(now_ns()))
    return arg


def spawn_ticker(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), ticker_worker, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def test_w02_d4_02s4_ticker_thread_feeds_main_loop() raises:
    # W0.2 / README D4 / 02 §3.4: the ticker thread delivers timer fires
    # through the same queue; the main loop drains them all.
    var q = MsgQueue[Msg[AppMsgUnion]]()
    var arg = (
        Pointer(to=q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = spawn_ticker(arg)
    var ticks = 0
    var deadline_ns = now_ns() + 2_000_000_000
    while True:
        if now_ns() > deadline_ns:
            break
        var maybe = q.pop_wait(0.05)
        if maybe is None:
            if ticks >= N_TICKS:
                break
            continue
        var msg = maybe.value().copy()
        if msg.is_tick():
            ticks += 1
    join_thread(tid)
    assert_equal(ticks, N_TICKS)


# ---- command-style consumer thread (single queue) --------------------------


def cmd_worker(arg: VoidPtr) -> VoidPtr:
    """Command thread: drains its command queue; quit closes it.

    Single-queue on purpose: a foreign thread that consumes while other
    threads produce crashes on this toolchain when it touches a second
    queue (see the decision doc), so the emit-to-message-queue leg is
    exercised on the main thread in test_w02_d4_counter_countdown.mojo.
    """
    var cmd_q = arg.unsafe_bitcast[MsgQueue[Cmd[AppMsgUnion]]]()
    try:
        var executed = 0
        while True:
            var maybe = cmd_q[].pop_wait(0.05)
            if maybe is None:
                if cmd_q[].is_closed():
                    return arg
                continue
            var item = maybe.value().copy()
            executed += 1
            if item.is_quit():
                cmd_q[].close()
    except e:
        print("cmd worker failed:", e, flush=True)
    return arg


def spawn_cmd(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), cmd_worker, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def test_w02_d4_02s3_command_thread_executes_quit() raises:
    # W0.2 / README D2/D4 / 02 §3.3: a dedicated command thread consumes
    # data-commands from its own thread-safe queue; executing quit closes
    # the queue, which the main thread observes.
    var cmd_q = MsgQueue[Cmd[AppMsgUnion]]()
    var arg = (
        Pointer(to=cmd_q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = spawn_cmd(arg)
    _ = cmd_q.push(Cmd[AppMsgUnion].tick(0.001))
    _ = cmd_q.push(Cmd[AppMsgUnion].none())
    _ = cmd_q.push(Cmd[AppMsgUnion].quit())
    var deadline_ns = now_ns() + 2_000_000_000
    while not cmd_q.is_closed():
        if now_ns() > deadline_ns:
            break
    join_thread(tid)
    assert_true(cmd_q.is_closed())


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
