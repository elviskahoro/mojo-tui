"""W1.1 pty child — scenarios driven by scripts/test-pty.py (task W1.1).

Runs as a real process on a real controlling terminal (spawned under a
pty by the driver) and exercises the paths that need one:

- `raw-exit`   raw mode on start, termios restored after a normal stop;
- `error-exit` an error exit unwinds through __deinit__, which restores
  the console (decision D7: restore on every exit path);
- `resize`     a TIOCSWINSZ on the master produces WindowSize events
               (TERM-016, via the size watcher);
- `tty`        TERM-005: with a controlling terminal re-acquired on
               the pty (setsid + TIOCSCTTY — a Mojo program is forked
               into a detached session by its launcher),
               `open_tty_console` opens `/dev/tty`;
- `suspend`    TERM-008: SIGTSTP to the process group, block until
               SIGCONT, still raw afterwards.

The mode is selected with the W11_MODE environment variable so no argv
plumbing is needed. All markers print with flush=True (the driver reads
them from the pty master).
"""

from std.time import sleep

from tui.term.console import Console, I32, suspend, open_tty_console
from tui.term.events import WindowSize
from tui.term.ffi import acquire_controlling_tty, getenv_c, is_tty
from tui.term.terminal import Terminal, default_terminal_options


def main() raises:
    var mode = "raw-exit"
    var m = getenv_c("W11_MODE")
    if m:
        mode = m.value()
    var con = Console()
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    print("W11-READY", flush=True)

    if mode == "raw-exit":
        # 1 s: a comfortable window for the driver to observe raw mode
        # before the stop restores it (the driver checks the slave
        # termios between the markers).
        sleep(1.0)
        tm.stop()
        print("W11-STOPPED", flush=True)
    elif mode == "error-exit":
        sleep(1.0)
        # The raise *uses* tm (last use) so the Terminal stays live until
        # the error path: Mojo destroys values at their last use, and
        # without a use on this branch the Terminal — and its console
        # restore — would be torn down eagerly right after start().
        # Unwinding then runs __deinit__, which best-effort stops the
        # terminal and restores the console (D7: restore on every exit
        # path).
        raise Error(
            "w11 simulated failure; ",
            String(tm.buffered_bytes()),
            " bytes were pending",
        )
    elif mode == "resize":
        # Drain the initial size events start() emitted (TERM-015) and
        # remember the baseline; the event to report is the *changed*
        # WindowSize the size watcher publishes after the driver's
        # TIOCSWINSZ on the master (TERM-016).
        var base_w = -1
        var base_h = -1
        while base_w < 0:
            var initial = tm.poll_event(200)
            for e in initial.copy():
                if e.isa[WindowSize]():
                    base_w = Int(e.unsafe_get[WindowSize]().width)
                    base_h = Int(e.unsafe_get[WindowSize]().height)
        var waited = 0
        while waited < 3000:
            var evs = tm.poll_event(100)
            for e in evs.copy():
                if e.isa[WindowSize]():
                    var w = Int(e.unsafe_get[WindowSize]().width)
                    var h = Int(e.unsafe_get[WindowSize]().height)
                    if w != base_w or h != base_h:
                        print(
                            String("W11-SIZE ", w, " ", h),
                            flush=True,
                        )
                        tm.stop()
                        print("W11-STOPPED", flush=True)
                        return
            waited += 100
        tm.stop()
        print("W11-STOPPED", flush=True)
    elif mode == "tty":
        # TERM-005: ControllingConsole opens /dev/tty read-write. A Mojo
        # program never has a controlling terminal (its launcher forks it
        # into a detached session — W1.1 finding), so re-acquire one
        # first: setsid + TIOCSCTTY on stdin makes the pty the
        # controlling terminal, and /dev/tty then resolves to it.
        # The sleep separates this marker from the next one so the
        # driver's per-marker reads cannot batch them into one chunk.
        sleep(0.3)
        if not acquire_controlling_tty(I32(0)):
            print("W11-TTY-ACQUIRE-FAILED", flush=True)
            tm.stop()
            print("W11-STOPPED", flush=True)
            return
        var entries = List[String](capacity=1)
        entries.append("W11_MODE=tty")
        var con2 = open_tty_console(entries^)
        print("W11-TTY-OPENED is-tty=", is_tty(con2.in_fd), flush=True)
        sleep(0.5)
        tm.stop()
        print("W11-STOPPED", flush=True)
    elif mode == "suspend":
        sleep(0.2)
        print("W11-SUSPENDING", flush=True)
        suspend()
        print("W11-RESUMED", flush=True)
        sleep(0.1)
        tm.stop()
        print("W11-STOPPED", flush=True)
    else:
        tm.stop()
        print("W11-STOPPED", flush=True)
