"""W0.2 spike example — the counter, on the closed message union.

Proves together: README D1 (closed `Variant` messages with an app-defined
member), README D2 (commands as data, executed by the loop), README D4 (an
input/event thread and a ticker posting into one thread-safe bounded queue
while the main thread runs the only message loop).

Shape notes (all forced by Mojo 1.2.0 codegen bugs; see
docs/decisions/w0-2-commands-callbacks-threads.md):

- Everything that touches `Msg[CounterMsg]` / `Cmd[CounterMsg]` lives in
  this module: values of generic types are corrupted when they cross module
  boundaries between different instantiations.
- `pthread_create` receives its entry as a directly named function here;
  entries through generic parameters SIGBUS at start.
- The producer thread receives the queue pointer directly as its pthread
  arg (foreign threads misread struct fields, so no shared context struct).
- The main loop is the *only* consumer: foreign threads can push into the
  queue but crash on the pop path under contention, so command execution
  (the D2 data-commands: emit / quit) runs inside the loop instead of a
  separate command thread. The queue itself never allocates or frees on
  push/pop (preallocated ring buffer), which is what makes the producer
  thread sound.

Script: up, up, down, r (reset via emit -> loop -> app message), up, q
(quit), with a tick between each key. Count goes 1, 2,1,(reset),1 then
quits; the reset emit is executed by the loop before the quit key is
processed, because commands run at the point their triggering message is
handled.

Run: mkdir -p build && ln -sfn ../src build/tui
     pixi run mojo run -I build -I . examples/counter.mojo
"""

from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.time import sleep
from std.utils import Variant

from tui.tea.ffi import VoidPtr, I64, join_thread, now_ns
from tui.tea.messages import Msg, KEY_UP, KEY_DOWN, KEY_RESET, KEY_QUIT
from tui.tea.cmd import Cmd
from tui.tea.queue import MsgQueue


# ---- the app's own message union (D1): the "component" slot --------------


@fieldwise_init
struct ResetMsg(Copyable, Movable):
    """App message: reset the counter (round-trips through a data command)."""

    var marker: Int


comptime CounterMsg = Variant[ResetMsg]


# ---- the model: plain data + free functions -------------------------------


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
            # D2: a data command re-enters the loop as an app message.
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


def counter_view(model: CounterModel) raises -> String:
    var count = model.count
    var ticks = model.ticks_seen
    var resets = model.resets_seen
    return (
        "count: "
        + String(count)
        + "  ticks: "
        + String(ticks)
        + "  resets: "
        + String(resets)
    )


# ---- the event-source thread (input + ticker in one producer) -------------


def counter_events_entry(arg: VoidPtr) -> VoidPtr:
    """Producer thread: keys and ticks, straight into the message queue.

    The pthread arg is the message queue pointer itself (see module
    docstring). The real runtime splits this into a stdin reader thread and
    a timer-wheel ticker thread; the spike proves the queue with one
    producer, which is the shape that is sound on this toolchain.
    """
    var q = arg.unsafe_bitcast[MsgQueue[Msg[CounterMsg]]]()
    try:
        var script = SIMD[DType.int64, 8](
            KEY_UP, KEY_UP, KEY_DOWN, KEY_RESET, KEY_UP, KEY_QUIT, 0, 0
        )
        for i in range(6):
            # a tick, then a key: exercises both message kinds
            _ = q[].push(Msg[CounterMsg].tick(now_ns()))
            sleep(0.01)
            _ = q[].push(Msg[CounterMsg].key(Int(script[i])))
            sleep(0.01)
    except e:
        print("counter event thread failed:", e, flush=True)
    return arg


def start_events(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), counter_events_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create(events) failed: " + String(rc))
    return tid_slot[]


# ---- the main-thread loop (the only consumer and model owner) -------------


def run_counter_loop(
    var model: CounterModel,
    msg_queue: Pointer[mut=True, MsgQueue[Msg[CounterMsg]], MutUntrackedOrigin],
    cmd_queue: Pointer[mut=True, MsgQueue[Cmd[CounterMsg]], MutUntrackedOrigin],
    deadline_s: Float64,
) raises -> CounterModel:
    """Pop, update, execute data-commands — all on the main thread.

    The deadline is the spike's safety valve so no run can hang.
    """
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
        var cmd = counter_update(model, msg^)
        # D2 command execution (inline: see module docstring)
        if cmd.is_emit():
            var e = cmd^.take_emit()
            _ = msg_queue[].push(e.msg.copy())
        elif cmd.is_quit():
            msg_queue[].close()
    msg_queue[].close()
    cmd_queue[].close()
    return model^


# ---- wire it all up -------------------------------------------------------


def main() raises:
    var msg_q = MsgQueue[Msg[CounterMsg]]()
    var cmd_q = MsgQueue[Cmd[CounterMsg]]()

    var msg_q_arg = (
        Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var t_events = start_events(msg_q_arg)

    var model = run_counter_loop(
        CounterModel(count=0, ticks_seen=0, resets_seen=0, quitting=False),
        Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin](),
        Pointer(to=cmd_q).unsafe_origin_cast[MutUntrackedOrigin](),
        3.0,
    )

    join_thread(t_events)

    var final_count = model.count
    var final_resets = model.resets_seen
    var final_ticks = model.ticks_seen
    print("final count: " + String(final_count) + " (expected 1)")
    print("resets applied: " + String(final_resets) + " (expected 1)")
    print("ticks seen: " + String(final_ticks) + " (expected 6)")
    var final_view = counter_view(model)
    print("final view: " + final_view)
    print("counter spike done")
