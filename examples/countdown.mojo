"""W0.2 spike example — the countdown, on the closed message union.

The countdown side of the spike (README D1/D2/D4): a ticker thread posts
TickMsgs into the thread-safe queue; the main loop (the only consumer)
counts down on each tick, and at zero emits an app message through a data
command, then quits. Same module shape as examples/counter.mojo — see that
file's docstring and docs/decisions/w0-2-commands-callbacks-threads.md for
why everything lives in this module and why the producer thread receives
the queue pointer directly.

Run: mkdir -p build && ln -sfn ../src build/tui
     pixi run mojo run -I build -I . examples/countdown.mojo
"""

from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.time import sleep
from std.utils import Variant

from tui.tea.ffi import VoidPtr, I64, join_thread, now_ns
from tui.tea.messages import Msg
from tui.tea.cmd import Cmd
from tui.tea.queue import MsgQueue


# ---- the app's own message union (D1) --------------------------------------


@fieldwise_init
struct LiftoffMsg(Copyable, Movable):
    """App message: the countdown reached zero (round-trips through a command)."""

    var marker: Int


comptime CountdownMsg = Variant[LiftoffMsg]

comptime START = 5
comptime TICK_INTERVAL_S = 0.02


# ---- the model ---------------------------------------------------------------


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
            # D2: emit the liftoff app message through a data command.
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


def countdown_view(model: CountdownModel) raises -> String:
    if model.liftoff:
        return "liftoff!"
    var remaining = model.remaining
    return "T-" + String(remaining)


# ---- the ticker thread -----------------------------------------------------


def countdown_ticker_entry(arg: VoidPtr) -> VoidPtr:
    """Producer thread: START ticks at TICK_INTERVAL_S, then goes quiet."""
    var q = arg.unsafe_bitcast[MsgQueue[Msg[CountdownMsg]]]()
    try:
        for _ in range(START):
            sleep(TICK_INTERVAL_S)
            _ = q[].push(Msg[CountdownMsg].tick(now_ns()))
    except e:
        print("countdown ticker thread failed:", e, flush=True)
    return arg


def start_ticker(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), countdown_ticker_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create(ticker) failed: " + String(rc))
    return tid_slot[]


# ---- the main-thread loop --------------------------------------------------


def run_countdown_loop(
    var model: CountdownModel,
    msg_queue: Pointer[mut=True, MsgQueue[Msg[CountdownMsg]], MutUntrackedOrigin],
    cmd_queue: Pointer[mut=True, MsgQueue[Cmd[CountdownMsg]], MutUntrackedOrigin],
    deadline_s: Float64,
) raises -> CountdownModel:
    var deadline_ns = now_ns() + Int(deadline_s * 1_000_000_000.0)
    while True:
        if now_ns() > deadline_ns:
            break
        var maybe = msg_queue[].pop_wait(0.05)
        if maybe is None:
            if msg_queue[].is_closed() and cmd_queue[].size() == 0:
                break
            continue
        var msg = maybe.value().copy()
        var cmd = countdown_update(model, msg^)
        if cmd.is_emit():
            var e = cmd^.take_emit()
            _ = msg_queue[].push(e.msg.copy())
        elif cmd.is_quit():
            msg_queue[].close()
    msg_queue[].close()
    cmd_queue[].close()
    return model^


# ---- wire it all up --------------------------------------------------------


def main() raises:
    var msg_q = MsgQueue[Msg[CountdownMsg]]()
    var cmd_q = MsgQueue[Cmd[CountdownMsg]]()

    var msg_q_arg = (
        Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var t_ticker = start_ticker(msg_q_arg)

    var model = run_countdown_loop(
        CountdownModel(remaining=START, liftoff=False, quitting=False),
        Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin](),
        Pointer(to=cmd_q).unsafe_origin_cast[MutUntrackedOrigin](),
        3.0,
    )

    join_thread(t_ticker)

    var final_remaining = model.remaining
    var liftoff = model.liftoff
    print("final remaining: " + String(final_remaining) + " (expected 0)")
    print("liftoff: " + String(liftoff) + " (expected True)")
    var final_view = countdown_view(model)
    print("final view: " + final_view)
    print("countdown spike done")
