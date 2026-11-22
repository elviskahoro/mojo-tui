"""W3.9 example — the inline (scrollback) demo.

The inline member of the W3.9 example set (counter, countdown, fullscreen,
inline; 08-work-breakdown wave 3, PLAN.md build order step 3). It
demonstrates the program loop rendered in inline mode — no alt screen, the
frame lives in the terminal's scrollback and its height follows the
content:

- the same per-app loop shape the W0.2 decision doc forces
  (docs/decisions/w0-2-commands-callbacks-threads.md): everything that
  touches `Msg[InlineMsg]` / `Cmd[InlineMsg]` lives in this module,
  producer threads only push into the queue, and the main thread is the
  only consumer and model owner, executing data commands (emit / quit)
  inline.
- `tui.term.TerminalScreen` (W1.11) in its default inline mode: the
  window is resized to the content's line count each phase (frame height
  = content height, the RT-120 shape), and only the bottom lines exist —
  there is nothing above the frame in the renderer's model.
- `insert_above` (W1.10, the `Println` mechanism): each tick inserts a
  persistent log line above the inline frame; the inserted lines are
  unmanaged — the renderer never clears or updates them, so they stay in
  the scrollback after exit.
- real input when stdin is a tty (`q`, `esc` or `ctrl+c` quits, raw mode
  restored on every exit path); headless (ticker only) otherwise.

Script (headless): frame height cycles 1 -> 3 -> 5 -> 2 -> 0 lines, one
tick per phase, a log line inserted above each frame, then done.

Run: mkdir -p build && ln -sfn ../src build/tui
     pixi run mojo run -I build -I . examples/inline.mojo
"""

from std.collections import List
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.time import sleep
from std.utils import Variant

from tui.term.screen import Environ, TerminalScreen, new_terminal_screen
from tui.term.styled import StyledString
from tui.term.tty import (
    TermiosState,
    is_terminal,
    make_raw,
    poll_fd,
    read_fd,
    restore,
    write_fd,
)
from tui.tea.ffi import VoidPtr, I64, join_thread, now_ns
from tui.tea.messages import Msg, KEY_QUIT
from tui.tea.cmd import Cmd
from tui.tea.queue import MsgQueue


comptime TICK_INTERVAL_S = 0.5
comptime WIDTH = 40
comptime PHASES = 5
comptime DEADLINE_S = 30.0


# ---- the app's own message union (D1) --------------------------------------


@fieldwise_init
struct DoneMsg(Copyable, Movable):
    """App message: the phase cycle finished (round-trips through a command)."""

    var marker: Int


comptime InlineMsg = Variant[DoneMsg]


# ---- the model ---------------------------------------------------------------


def phase_height(step: Int) -> Int:
    """Frame height per phase: 1 -> 3 -> 5 -> 2 -> 0 lines."""
    if step == 0:
        return 1
    if step == 1:
        return 3
    if step == 2:
        return 5
    if step == 3:
        return 2
    return 0


@fieldwise_init
struct InlineModel(Copyable, Movable):
    var step: Int
    var ticks_seen: Int
    var logs_seen: Int
    var done: Bool
    var quitting: Bool
    var frames: Int


def inline_update(
    mut model: InlineModel, var msg: Msg[InlineMsg]
) raises -> Cmd[InlineMsg]:
    if msg.is_key():
        var k = msg^.take_key()
        if k.key_code == KEY_QUIT:
            model.quitting = True
            return Cmd[InlineMsg].quit()
        return Cmd[InlineMsg].none()
    if msg.is_tick():
        var t = msg^.take_tick()
        model.ticks_seen += 1
        if model.step >= PHASES - 1:
            # D2: emit the done app message through a data command.
            return Cmd[InlineMsg].emit(Msg[InlineMsg].app(InlineMsg(DoneMsg(marker=0))))
        model.step += 1
        return Cmd[InlineMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[DoneMsg]():
            _ = a^.unwrap[DoneMsg]()
            model.done = True
            model.quitting = True
            return Cmd[InlineMsg].quit()
        return Cmd[InlineMsg].none()
    return Cmd[InlineMsg].none()


def inline_view(model: InlineModel) raises -> String:
    """One line per frame row; the empty string is the 0-height frame."""
    var h = phase_height(model.step)
    if h == 0:
        return ""
    var sb = String()
    for i in range(h):
        if i > 0:
            sb += "\n"
        sb += "inline frame: line " + String(i + 1) + " of " + String(h)
    return sb


def inline_log_line(model: InlineModel) raises -> String:
    """The persistent line inserted above the frame on each tick."""
    var h = phase_height(model.step)
    return (
        "tick " + String(model.ticks_seen) + ": frame height " + String(h) + " line(s)"
    )


# ---- the producer threads (push only; see the decision doc) ----------------


def inline_ticker_entry(arg: VoidPtr) -> VoidPtr:
    """Producer thread: PHASES ticks at TICK_INTERVAL_S, then goes quiet."""
    var q = arg.unsafe_bitcast[MsgQueue[Msg[InlineMsg]]]()
    try:
        for _ in range(PHASES):
            sleep(TICK_INTERVAL_S)
            if q[].is_closed():
                break
            _ = q[].push(Msg[InlineMsg].tick(now_ns()))
    except e:
        print("inline ticker thread failed:", e, flush=True)
    return arg


def inline_input_entry(arg: VoidPtr) -> VoidPtr:
    """Producer thread: raw stdin bytes; q / esc / ctrl+c posts the quit key.

    Polls with a timeout so the thread notices a closed queue and exits
    when the program quits for any other reason.
    """
    var q = arg.unsafe_bitcast[MsgQueue[Msg[InlineMsg]]]()
    try:
        while not q[].is_closed():
            var ready = poll_fd(0, 100)
            if ready <= 0:
                continue
            var sink = List[UInt8]()
            _ = read_fd(0, sink)
            for b in sink:
                var c = Int(b)
                if c == 0x71 or c == 0x1B or c == 0x03:  # q, esc, ctrl+c
                    _ = q[].push(Msg[InlineMsg].key(KEY_QUIT))
                    return arg
    except e:
        print("inline input thread failed:", e, flush=True)
    return arg


def start_ticker(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), inline_ticker_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create(ticker) failed: " + String(rc))
    return tid_slot[]


def start_input(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), inline_input_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create(input) failed: " + String(rc))
    return tid_slot[]


# ---- the main-thread loop (the only consumer, model owner and renderer) ----


def run_inline_loop(
    var model: InlineModel,
    msg_queue: Pointer[mut=True, MsgQueue[Msg[InlineMsg]], MutUntrackedOrigin],
    cmd_queue: Pointer[mut=True, MsgQueue[Cmd[InlineMsg]], MutUntrackedOrigin],
    mut screen: TerminalScreen,
    deadline_s: Float64,
) raises -> InlineModel:
    """Pop, update, render, execute data-commands — all on the main thread.

    Each frame: resize the window to the content height when it changed
    (the renderer erases and force-redraws on a real size change), insert
    the tick's log line above the frame, then draw the frame. The deadline
    is the safety valve so no run can hang.
    """
    var deadline_ns = now_ns() + Int(deadline_s * 1_000_000_000.0)
    var last_height = -1

    # initial view before any message is handled (RT-003 shape)
    var height = phase_height(model.step)
    screen.resize(WIDTH, height)
    screen.display(Optional[StyledString](StyledString(inline_view(model))))
    _ = write_fd(1, screen.take_output())
    model.frames += 1
    last_height = height

    while True:
        if now_ns() > deadline_ns:
            break
        var maybe = msg_queue[].pop_wait(0.05)
        if maybe is None:
            if msg_queue[].is_closed() and cmd_queue[].size() == 0:
                break
            continue
        var was_tick = maybe.value().is_tick()
        var msg = maybe.value().copy()
        var cmd = inline_update(model, msg^)

        height = phase_height(model.step)
        if was_tick and not model.quitting:
            # persistent log line above the inline frame (the Println path)
            screen.insert_above(inline_log_line(model))
            model.logs_seen += 1
        if height != last_height:
            screen.resize(WIDTH, height)
        screen.display(Optional[StyledString](StyledString(inline_view(model))))
        _ = write_fd(1, screen.take_output())
        model.frames += 1
        last_height = height

        # D2 command execution (inline: see the decision doc)
        if cmd.is_emit():
            var e = cmd^.take_emit()
            _ = msg_queue[].push(e.msg.copy())
        elif cmd.is_quit():
            msg_queue[].close()

    # graceful close: park below the last frame row and show the cursor
    # (a 0-height frame leaves no row to park on, so adopt a 1-row window)
    if last_height < 1:
        screen.resize(WIDTH, 1)
    screen.reset()
    screen.display(Optional[StyledString](None))
    _ = write_fd(1, screen.take_output())
    msg_queue[].close()
    cmd_queue[].close()
    return model^


# ---- wire it all up --------------------------------------------------------


def main() raises:
    var msg_q = MsgQueue[Msg[InlineMsg]]()
    var cmd_q = MsgQueue[Cmd[InlineMsg]]()

    var interactive = is_terminal(0)
    var saved = TermiosState()
    if interactive:
        saved = make_raw(0)

    var msg_q_arg = (
        Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var t_ticker = start_ticker(msg_q_arg)
    var t_input = I64(0)
    var have_input = False
    if interactive:
        t_input = start_input(msg_q_arg)
        have_input = True

    var screen = new_terminal_screen(
        Environ(term="xterm-256color"), is_tty=is_terminal(1)
    )

    var model = InlineModel(
        step=0, ticks_seen=0, logs_seen=0, done=False, quitting=False, frames=0
    )
    var final_model = InlineModel(
        step=0, ticks_seen=0, logs_seen=0, done=False, quitting=True, frames=0
    )
    var run_error: Optional[String] = Optional[String](None)
    try:
        final_model = run_inline_loop(
            model^,
            Pointer(to=msg_q).unsafe_origin_cast[MutUntrackedOrigin](),
            Pointer(to=cmd_q).unsafe_origin_cast[MutUntrackedOrigin](),
            screen,
            DEADLINE_S,
        )
    except e:
        run_error = Optional[String](String(e))

    # teardown on every exit path: close the queue so the input thread's
    # poll loop notices, join the producers, restore termios.
    msg_q.close()
    join_thread(t_ticker)
    if have_input:
        join_thread(t_input)
    if interactive:
        restore(0, saved)

    if run_error != None:
        raise Error("inline example failed: " + run_error.value())

    var ticks = final_model.ticks_seen
    var logs = final_model.logs_seen
    var frames = final_model.frames
    var done = final_model.done
    print("ticks seen: " + String(ticks) + " (expected 5)")
    print("log lines inserted: " + String(logs) + " (expected 5)")
    print("frames rendered: " + String(frames))
    print("done: " + String(done) + " (expected True)")
    print("inline example done")
