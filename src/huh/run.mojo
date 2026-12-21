"""tui.huh.run: run a form on a terminal.

`run_tty` puts `in_fd` in raw mode, draws `Form.view()` to `out_fd`, reads key
bytes, feeds them to the form (`feed_bytes`) and redraws until the form
completes or is aborted, then erases the form and restores the terminal. It
returns True when the form completed and False when it was aborted. The pure
model stays testable without a terminal; this is the thin I/O layer.
"""

from tui.huh.accessible import LineReader
from tui.huh.form import Form, run_result
from tui.huh.input import feed_bytes
from tui.term.tty import (
    TermiosState,
    is_terminal,
    make_raw,
    now_ms,
    poll_fd,
    read_fd,
    restore,
    window_size_fd,
    write_fd,
)


def _line_count(view: String) -> Int:
    var n = 1
    for cp in view.codepoint_slices():
        if cp == "\n":
            n += 1
    return n


def _erase(last_lines: Int) -> String:
    """Move to the top of the previous frame and clear from there down."""
    var s = String("\r")
    if last_lines > 1:
        s += "\x1b[" + String(last_lines - 1) + "A"
    return s + "\x1b[J"


def sync_window_size(mut form: Form, fd: Int, mut last_w: Int, mut last_h: Int) -> Bool:
    """FORM-030: reflow the form when the terminal on `fd` changed size.
    False when nothing changed or `fd` has no size (not a terminal)."""
    var size: Tuple[Int, Int]
    try:
        size = window_size_fd(fd)
    except:
        return False
    if size[0] <= 0:
        return False
    if size[0] == last_w and size[1] == last_h:
        return False
    last_w = size[0]
    last_h = size[1]
    form.window_size(size[0], size[1])
    return True


def _loop(mut form: Form, in_fd: Int, out_fd: Int, deadline: Int) raises -> Bool:
    """Returns True when the deadline (ms, 0 = none) ended the run."""
    var last_lines = 0
    var win_w = 0
    var win_h = 0
    while True:
        _ = sync_window_size(form, out_fd, win_w, win_h)
        var view = form.view()
        var frame = String()
        if last_lines > 0:
            frame += _erase(last_lines)
        if not form.done():
            frame += view.replace("\n", "\r\n")
            last_lines = _line_count(view)
        else:
            last_lines = 0
        _ = write_fd(out_fd, frame)
        if form.done():
            return False
        if deadline > 0 and now_ms() >= deadline:
            _ = write_fd(out_fd, _erase(last_lines))
            return True
        if poll_fd(in_fd, 100) > 0:
            var chunk = List[UInt8]()
            var n = read_fd(in_fd, chunk)
            if n == 0:
                # End of input: nobody can answer any more.
                form.key("ctrl+c")
                continue
            feed_bytes(form, String(unsafe_from_utf8=chunk))


def _read_all(fd: Int) raises -> String:
    """Everything up to end of input (a closed pipe or file)."""
    var acc = List[UInt8]()
    while poll_fd(fd, 5000) > 0:
        if read_fd(fd, acc) == 0:
            break
    return String(unsafe_from_utf8=acc)


def _run_accessible(mut form: Form, in_fd: Int, out_fd: Int) raises -> Bool:
    """Accessible mode (FORM-021): no raw mode and no redraws. On a terminal
    each prompt is written before its answer is awaited; on a pipe or file
    the answers are read up front."""
    var out = String()
    var err: String
    if is_terminal(in_fd):
        var rd = LineReader.from_fd(in_fd, out_fd)
        err = form.run_accessible_reader(rd, out, False, True)
    else:
        err = form.run_accessible(_read_all(in_fd), out)
    _ = write_fd(out_fd, out)
    if err != "":
        raise Error(err)
    return True


def run_form(
    mut form: Form, in_fd: Int, out_fd: Int, timeout_ms: Int = 0
) raises -> String:
    """Run `form`; "" when it completed, else the error text of
    `run_result` (`user aborted`, `timeout`). A timeout is not supported in
    accessible mode (FORM-022). A non-terminal input skips raw mode, so keys
    can be piped in."""
    if form.accessible:
        if timeout_ms > 0:
            return "timeout is not supported in accessible mode"
        _ = _run_accessible(form, in_fd, out_fd)
        return String()
    var raw = is_terminal(in_fd)
    var saved = TermiosState()
    if raw:
        saved = make_raw(in_fd)
    _ = write_fd(out_fd, "\x1b[?25l")
    var failed = False
    var message = String()
    var timed_out = False
    var deadline = now_ms() + timeout_ms if timeout_ms > 0 else 0
    try:
        timed_out = _loop(form, in_fd, out_fd, deadline)
    except e:
        failed = True
        message = String(e)
    _ = write_fd(out_fd, "\x1b[?25h")
    if raw:
        restore(in_fd, saved)
    if failed:
        raise Error(message)
    return run_result(form.nav.aborted, False, timed_out, "")


def run_tty(mut form: Form, in_fd: Int, out_fd: Int) raises -> Bool:
    """Run `form` until it ends; True if completed, False if aborted."""
    return run_form(form, in_fd, out_fd) == ""
