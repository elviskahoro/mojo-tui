"""W1.1 pty child — scenarios driven by scripts/test-pty.py (task W1.1).

Runs as a real process on a real controlling terminal (spawned under a
pty by the driver) and exercises the paths that need one:

- `raw-exit`   raw mode on start, termios restored after a normal stop;
- `error-exit` an error exit unwinds through __deinit__, which restores
  the console (decision D7: restore on every exit path);
- `resize`     a TIOCSWINSZ on the master produces WindowSize events
               (TERM-016, via the size watcher);
- `suspend`    TERM-008: SIGTSTP to the process group, block until
               SIGCONT, still raw afterwards.

The mode is selected with the W11_MODE environment variable so no argv
plumbing is needed. All markers print with flush=True (the driver reads
them from the pty master).
"""

from std.time import sleep

from tui.term.console import Console, suspend
from tui.term.events import WindowSize
from tui.term.ffi import getenv_c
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
        sleep(0.2)
        tm.stop()
        print("W11-STOPPED", flush=True)
    elif mode == "error-exit":
        sleep(0.2)
        # The raise unwinds through __deinit__, which best-effort stops
        # the terminal and restores the console (D7).
        raise Error("w11 simulated failure")
    elif mode == "resize":
        var waited = 0
        while waited < 3000:
            var evs = tm.poll_event(100)
            for e in evs.copy():
                if e.isa[WindowSize]():
                    var w = e.unsafe_get[WindowSize]()
                    print(String("W11-SIZE ", w.width, " ", w.height), flush=True)
                    tm.stop()
                    print("W11-STOPPED", flush=True)
                    return
            waited += 100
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
