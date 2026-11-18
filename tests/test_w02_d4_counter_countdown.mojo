"""W0.2 tests — README D1/D2/D4 end to end: the counter and the countdown
on the closed message union, driven by real threads (02-runtime §3).

Each program runs with one producer thread posting into the thread-safe
queue and the main thread as the only consumer and model owner, executing
D2 data-commands (emit re-entry, quit) inline. Same module shape as
examples/counter.mojo — see that docstring and the decision doc for why
everything lives in this module.
"""

from std.testing import TestSuite, assert_true, assert_equal
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.time import sleep
from std.utils import Variant

from tui.tea.ffi import VoidPtr, I64, join_thread, now_ns
from tui.tea.messages import Msg, KEY_UP, KEY_DOWN, KEY_RESET, KEY_QUIT
from tui.tea.cmd import Cmd
from tui.tea.queue import MsgQueue


# ---- the counter ------------------------------------------------------------


@fieldwise_init
struct ResetMsg(Copyable, Movable):
    var marker: Int


comptime CounterMsg = Variant[ResetMsg]


@fieldwise_init
struct CounterModel(Copyable, Movable):
    var count: Int
    var ticks_seen: Int
    var resets_seen: Int
    var quitting: Bool


def counter_update(
    mut model: CounterModel, var msg: Msg[CounterMsg]
) raises -> Cmd[CounterMsg]:
    if msg.is_key():
        var k = msg^.take_key()
        if k.key_code == KEY_UP:
            model.count += 1
        elif k.key_code == KEY_DOWN:
            model.count -= 1
        elif k.key_code == KEY_RESET:
            return Cmd[CounterMsg].emit(
                Msg[CounterMsg].app(CounterMsg(ResetMsg(marker=0)))
            )
        elif k.key_code == KEY_QUIT:
            model.quitting = True
            return Cmd[CounterMsg].quit()
        return Cmd[CounterMsg].none()
    if msg.is_tick():
        var t = msg^.take_tick()
        model.ticks_seen += 1
        return Cmd[CounterMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[ResetMsg]():
            _ = a^.unwrap[ResetMsg]()
            model.count = 0
            model.resets_seen += 1
        return Cmd[CounterMsg].none()
    return Cmd[CounterMsg].none()


def counter_events_entry(arg: VoidPtr) -> VoidPtr:
    """Producer thread: tick+key pairs, then quit (see the counter example)."""
    var q = arg.unsafe_bitcast[MsgQueue[Msg[CounterMsg]]]()
    try:
        var script = SIMD[DType.int64, 8](
            KEY_UP, KEY_UP, KEY_DOWN, KEY_RESET, KEY_UP, KEY_QUIT, 0, 0
        )
        for i in range(6):
            _ = q[].push(Msg[CounterMsg].tick(now_ns()))
            sleep(0.005)
            _ = q[].push(Msg[CounterMsg].key(Int(script[i])))
            sleep(0.005)
    except e:
        print("counter event thread failed:", e, flush=True)
    return arg


def spawn_counter_events(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), counter_events_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def test_w02_d4_readme_d1_counter_end_to_end_with_threads() raises:
    # W0.2 / README D1+D2+D4 / 02 §3: the counter runs on the closed union
    # with a producer thread; the reset emit round-trips through a data
    # command; quit ends the loop. Script: up, up, down, reset, up, quit.
    var msg_q = MsgQueue[Msg[CounterMsg]]()
    var cmd_q = MsgQueue[Cmd[CounterMsg]]()
    var arg = (
        Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = spawn_counter_events(arg)
    var model = CounterModel(count=0, ticks_seen=0, resets_seen=0, quitting=False)
    var deadline_ns = now_ns() + 3_000_000_000
    while True:
        if now_ns() > deadline_ns:
            break
        var maybe = msg_q.pop_wait(0.05)
        if maybe is None:
            if msg_q.is_closed() and cmd_q.size() == 0:
                break
            continue
        var msg = maybe.value().copy()
        var cmd = counter_update(model, msg^)
        if cmd.is_emit():
            var e = cmd^.take_emit()
            _ = msg_q.push(e.msg.copy())
        elif cmd.is_quit():
            msg_q.close()
    msg_q.close()
    cmd_q.close()
    join_thread(tid)
    assert_equal(model.count, 1)
    assert_equal(model.resets_seen, 1)
    assert_equal(model.ticks_seen, 6)
    assert_true(model.quitting)


# ---- the countdown -----------------------------------------------------------


@fieldwise_init
struct LiftoffMsg(Copyable, Movable):
    var marker: Int


comptime CountdownMsg = Variant[LiftoffMsg]

comptime START = 5


@fieldwise_init
struct CountdownModel(Copyable, Movable):
    var remaining: Int
    var liftoff: Bool
    var quitting: Bool


def countdown_update(
    mut model: CountdownModel, var msg: Msg[CountdownMsg]
) raises -> Cmd[CountdownMsg]:
    if msg.is_tick():
        var t = msg^.take_tick()
        model.remaining -= 1
        if model.remaining <= 0:
            return Cmd[CountdownMsg].emit(
                Msg[CountdownMsg].app(CountdownMsg(LiftoffMsg(marker=0)))
            )
        return Cmd[CountdownMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[LiftoffMsg]():
            _ = a^.unwrap[LiftoffMsg]()
            model.liftoff = True
            model.quitting = True
            return Cmd[CountdownMsg].quit()
        return Cmd[CountdownMsg].none()
    return Cmd[CountdownMsg].none()


def countdown_ticker_entry(arg: VoidPtr) -> VoidPtr:
    var q = arg.unsafe_bitcast[MsgQueue[Msg[CountdownMsg]]]()
    try:
        for _ in range(START):
            sleep(0.005)
            _ = q[].push(Msg[CountdownMsg].tick(now_ns()))
    except e:
        print("countdown ticker thread failed:", e, flush=True)
    return arg


def spawn_countdown_ticker(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), countdown_ticker_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    return tid_slot[]


def test_w02_d4_readme_d1_countdown_end_to_end_with_threads() raises:
    # W0.2 / README D1+D2+D4 / 02 §3: the countdown ticks to zero on the
    # closed union, emits liftoff through a data command, and quits.
    var msg_q = MsgQueue[Msg[CountdownMsg]]()
    var cmd_q = MsgQueue[Cmd[CountdownMsg]]()
    var arg = (
        Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid = spawn_countdown_ticker(arg)
    var model = CountdownModel(remaining=START, liftoff=False, quitting=False)
    var deadline_ns = now_ns() + 3_000_000_000
    while True:
        if now_ns() > deadline_ns:
            break
        var maybe = msg_q.pop_wait(0.05)
        if maybe is None:
            if msg_q.is_closed() and cmd_q.size() == 0:
                break
            continue
        var msg = maybe.value().copy()
        var cmd = countdown_update(model, msg^)
        if cmd.is_emit():
            var e = cmd^.take_emit()
            _ = msg_q.push(e.msg.copy())
        elif cmd.is_quit():
            msg_q.close()
    msg_q.close()
    cmd_q.close()
    join_thread(tid)
    assert_equal(model.remaining, 0)
    assert_true(model.liftoff)
    assert_true(model.quitting)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
