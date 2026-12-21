"""tui.term.spawn — PTY child spawning (W2.x, for vhs).

Binds libc `forkpty` (modelled on charmbracelet/x/xpty, read for
behaviour): the child gets the pty slave as its controlling terminal
on fds 0/1/2 and execs `/bin/sh -c <command>` (the shell vhs tapes
drive); the parent keeps the master fd. Environment additions are
applied with `setenv` in the child before exec.
"""

from std.memory import stack_allocation

from std.ffi import c_int, external_call

from tui.term.ffi import NULL, string_to_c_bytes
from tui.term.tty import read_fd, set_window_size_fd, write_fd


struct PtyChild(Movable):
    var master_fd: Int
    var pid: Int

    def __init__(out self, master_fd: Int, pid: Int):
        self.master_fd = master_fd
        self.pid = pid


def spawn_pty(
    command: String,
    cols: Int,
    rows: Int,
    env: List[Tuple[String, String]],
) raises -> PtyChild:
    """Fork a child on a fresh pty running `command` via `/bin/sh -c`.

    The winsize is applied to the master right after the fork (the
    child shell may briefly see 0x0; tapes sleep before typing)."""
    var master = stack_allocation[1, c_int]()
    master[unsafe_offset=0] = c_int(-1)
    var pid = external_call["forkpty", c_int](
        Pointer(to=master[unsafe_offset=0]).unsafe_bitcast[c_int](),
        NULL,
        NULL,
        NULL,
    )
    if pid < 0:
        raise Error("forkpty failed")
    if pid == 0:
        # Child: slave is now stdin/stdout/stderr (login_tty by forkpty).
        for kv in env:
            var k = string_to_c_bytes(kv[0])
            var v = string_to_c_bytes(kv[1])
            _ = external_call["setenv", c_int](
                Pointer(to=k[0]).unsafe_bitcast[c_int](),
                Pointer(to=v[0]).unsafe_bitcast[c_int](),
                c_int(1),
            )
        var sh = string_to_c_bytes("/bin/sh")
        var sh_arg = string_to_c_bytes("sh")
        var cflag = string_to_c_bytes("-c")
        var cmd = string_to_c_bytes(command)
        _ = external_call["execlp", c_int, num_fixed_args=4](
            Pointer(to=sh[0]).unsafe_bitcast[c_int](),
            Pointer(to=sh_arg[0]).unsafe_bitcast[c_int](),
            Pointer(to=cflag[0]).unsafe_bitcast[c_int](),
            Pointer(to=cmd[0]).unsafe_bitcast[c_int](),
        )
        _ = external_call["_exit", c_int](c_int(127))
    var mfd = Int(master[unsafe_offset=0])
    try:
        set_window_size_fd(mfd, cols, rows)
    except:
        pass
    return PtyChild(mfd, Int(pid))


def pty_write(child: PtyChild, data: String) -> Int:
    try:
        return write_fd(child.master_fd, data)
    except:
        return -1


def pty_read_into(child: PtyChild, mut acc: List[UInt8]) -> Int:
    """One non-blocking-ish read (caller polls first). -1 on EOF/EIO."""
    try:
        return read_fd(child.master_fd, acc)
    except:
        return -1


def pty_wait(child: PtyChild) -> Int:
    """waitpid; returns the exit code (128+sig when signalled)."""
    var status = stack_allocation[1, c_int]()
    status[unsafe_offset=0] = c_int(0)
    var rc = external_call["waitpid", c_int](
        c_int(child.pid),
        Pointer(to=status[unsafe_offset=0]).unsafe_bitcast[c_int](),
        c_int(0),
    )
    if rc < 0:
        return -1
    var st = Int(status[unsafe_offset=0])
    if st & 0x7F == 0:
        return (st >> 8) & 0xFF
    return 128 + (st & 0x7F)


def pty_close(child: PtyChild):
    _ = external_call["close", c_int](c_int(child.master_fd))
