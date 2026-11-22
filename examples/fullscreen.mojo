"""W3.9 example — the fullscreen (alt screen) countdown.

The fullscreen member of the W3.9 example set (counter, countdown,
fullscreen, inline; 08-work-breakdown wave 3, PLAN.md build order step 3).
It demonstrates the program loop rendered in fullscreen mode:

- the same per-app loop shape the W0.2 decision doc forces
  (docs/decisions/w0-2-commands-callbacks-threads.md): everything that
  touches `Msg[FullscreenMsg]` / `Cmd[FullscreenMsg]` lives in this
  module, producer threads only push into the queue, and the main thread
  is the only consumer and model owner, executing data commands (emit /
  quit) inline at the point their triggering message was handled.
- `tui.term.TerminalScreen` (W1.11) as the renderer: `enter_alt_screen`
  at startup emits CSI ? 1049 h and switches to fullscreen absolute-
  cursor rendering over the whole 80x24 window; `exit_alt_screen` on
  quit emits CSI ? 1049 l and restores inline relative-cursor mode.
- real input when stdin is a tty: raw mode via libc FFI (`tui.term.tty`,
  W1.1) with a poll-based reader thread — `q`, `esc` or `ctrl+c` quits
  and the terminal is restored on every exit path. Without a tty the
  example runs the same loop headless (ticker only) so it can be piped
  or run in CI.

Script (headless): 5 ticks at 1 s -> remaining reaches 0 -> liftoff
emitted through a data command -> quit. Alt screen is entered and exited
around the frames either way.

Run: mkdir -p build && ln -sfn ../src build/tui
     pixi run mojo run -I build -I . examples/fullscreen.mojo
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


comptime START = 5
comptime TICK_INTERVAL_S = 1.0
comptime WIDTH = 80
comptime HEIGHT = 24
comptime DEADLINE_S = 30.0


# ---- the app's own message union (D1) --------------------------------------


@fieldwise_init
struct LiftoffMsg(Copyable, Movable):
    """App message: the countdown reached zero (round-trips through a command)."""

    var marker: Int


comptime FullscreenMsg = Variant[LiftoffMsg]


# ---- the model ---------------------------------------------------------------


@fieldwise_init
struct FullscreenModel(Copyable, Movable):
    var remaining: Int
    var liftoff: Bool
    var quitting: Bool
    var frames: Int


def fullscreen_update(
    mut model: FullscreenModel, var msg: Msg[FullscreenMsg]
) raises -> Cmd[FullscreenMsg]:
    if msg.is_key():
        var k = msg^.take_key()
        if k.key_code == KEY_QUIT:
            model.quitting = True
            return Cmd[FullscreenMsg].quit()
        return Cmd[FullscreenMsg].none()
    if msg.is_tick():
        var t = msg^.take_tick()
        model.remaining -= 1
        if model.remaining <= 0:
            # D2: emit the liftoff app message through a data command.
            return Cmd[FullscreenMsg].emit(
                Msg[FullscreenMsg].app(FullscreenMsg(LiftoffMsg(marker=0)))
            )
        return Cmd[FullscreenMsg].none()
    if msg.is_app():
        var a = msg^.take_app()
        if a.isa[LiftoffMsg]():
            _ = a^.unwrap[LiftoffMsg]()
            model.liftoff = True
            model.quitting = True
            return Cmd[FullscreenMsg].quit()
        return Cmd[FullscreenMsg].none()
    return Cmd[FullscreenMsg].none()


def fullscreen_view(model: FullscreenModel) raises -> String:
    if model.liftoff:
        return "\n\n     Liftoff! Leaving the alt screen now..."
    var remaining = model.remaining
    return (
        "\n\n     Hi. This program will exit in "
        + String(remaining)
        + " seconds..."
        + "\n\n     (fullscreen demo; q, esc or ctrl+c quits sooner)"
    )


# ---- the producer threads (push only; see the decision doc) ----------------


def fullscreen_ticker_entry(arg: VoidPtr) -> VoidPtr:
    """Producer thread: START ticks at TICK_INTERVAL_S, then goes quiet."""
    var q = arg.unsafe_bitcast[MsgQueue[Msg[FullscreenMsg]]]()
    try:
        for _ in range(START):
            sleep(TICK_INTERVAL_S)
            if q[].is_closed():
                break
            _ = q[].push(Msg[FullscreenMsg].tick(now_ns()))
    except e:
        print("fullscreen ticker thread failed:", e, flush=True)
    return arg


def fullscreen_input_entry(arg: VoidPtr) -> VoidPtr:
    """Producer thread: raw stdin bytes; q / esc / ctrl+c posts the quit key.

    Polls with a timeout so the thread notices a closed queue and exits
    when the program quits for any other reason.
    """
    var q = arg.unsafe_bitcast[MsgQueue[Msg[FullscreenMsg]]]()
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
                    _ = q[].push(Msg[FullscreenMsg].key(KEY_QUIT))
                    return arg
    except e:
        print("fullscreen input thread failed:", e, flush=True)
    return arg


def start_ticker(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), fullscreen_ticker_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create(ticker) failed: " + String(rc))
    return tid_slot[]


def start_input(arg: VoidPtr) raises -> I64:
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), fullscreen_input_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create(input) failed: " + String(rc))
    return tid_slot[]


# ---- the main-thread loop (the only consumer, model owner and renderer) ----


def run_fullscreen_loop(
    var model: FullscreenModel,
    msg_queue: Pointer[mut=True, MsgQueue[Msg[FullscreenMsg]], MutUntrackedOrigin],
    cmd_queue: Pointer[mut=True, MsgQueue[Cmd[FullscreenMsg]], MutUntrackedOrigin],
    mut screen: TerminalScreen,
    deadline_s: Float64,
) raises -> FullscreenModel:
    """Pop, update, render, execute data-commands — all on the main thread.

    The initial view is rendered once before any message is handled, then
    the view is re-rendered whenever it changes (the renderer itself diffs
    frames; the check keeps identical frames off the wire). The deadline is
    the safety valve so no run can hang.
    """
    var deadline_ns = now_ns() + Int(deadline_s * 1_000_000_000.0)

    # enter the alt screen and render the initial view (RT-003 shape)
    screen.enter_alt_screen()
    var view = fullscreen_view(model)
    screen.display(Optional[StyledString](StyledString(view)))
    _ = write_fd(1, screen.take_output())
    model.frames += 1
    var last_view = view

    while True:
        if now_ns() > deadline_ns:
            break
        var maybe = msg_queue[].pop_wait(0.05)
        if maybe is None:
            if msg_queue[].is_closed() and cmd_queue[].size() == 0:
                break
            continue
        var msg = maybe.value().copy()
        var cmd = fullscreen_update(model, msg^)

        view = fullscreen_view(model)
        if view != last_view:
            screen.display(Optional[StyledString](StyledString(view)))
            _ = write_fd(1, screen.take_output())
            model.frames += 1
            last_view = view

        # D2 command execution (inline: see the decision doc)
        if cmd.is_emit():
            var e = cmd^.take_emit()
            _ = msg_queue[].push(e.msg.copy())
        elif cmd.is_quit():
            msg_queue[].close()

    # graceful close: leave the alt screen and flush the final bytes
    screen.exit_alt_screen()
    screen.flush()
    _ = write_fd(1, screen.take_output())
    msg_queue[].close()
    cmd_queue[].close()
    return model^


# ---- wire it all up --------------------------------------------------------


def main() raises:
    var msg_q = MsgQueue[Msg[FullscreenMsg]]()
    var cmd_q = MsgQueue[Cmd[FullscreenMsg]]()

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
    screen.resize(WIDTH, HEIGHT)

    var model = FullscreenModel(
        remaining=START, liftoff=False, quitting=False, frames=0
    )
    var final_model = FullscreenModel(
        remaining=0, liftoff=False, quitting=True, frames=0
    )
    var run_error: Optional[String] = Optional[String](None)
    try:
        final_model = run_fullscreen_loop(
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
        raise Error("fullscreen example failed: " + run_error.value())

    var final_remaining = final_model.remaining
    var liftoff = final_model.liftoff
    var frames = final_model.frames
    print("final remaining: " + String(final_remaining) + " (expected 0)")
    print("liftoff: " + String(liftoff) + " (expected True)")
    print("frames rendered: " + String(frames))
    print("fullscreen example done")
