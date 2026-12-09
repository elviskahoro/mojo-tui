"""tui.huh.run: run a form on a terminal.

`run_tty` puts `in_fd` in raw mode, draws `Form.view()` to `out_fd`, reads key
bytes, feeds them to the form (`feed_bytes`) and redraws until the form
completes or is aborted, then erases the form and restores the terminal. It
returns True when the form completed and False when it was aborted. The pure
model stays testable without a terminal; this is the thin I/O layer.
"""

from tui.huh.form import Form
from tui.huh.input import feed_bytes
from tui.term.tty import make_raw, poll_fd, read_fd, restore, write_fd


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


def _loop(mut form: Form, in_fd: Int, out_fd: Int) raises:
    var last_lines = 0
    while True:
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
            return
        if poll_fd(in_fd, 250) > 0:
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
    """Accessible mode (FORM-021): no raw mode and no redraws; the answers
    come from the input stream and the prompts go to the output stream."""
    var out = String()
    var err = form.run_accessible(_read_all(in_fd), out)
    _ = write_fd(out_fd, out)
    if err != "":
        raise Error(err)
    return True


def run_tty(mut form: Form, in_fd: Int, out_fd: Int) raises -> Bool:
    """Run `form` until it ends; True if completed, False if aborted. A form
    in accessible mode (`TERM=dumb`) reads plain lines instead."""
    if form.accessible:
        return _run_accessible(form, in_fd, out_fd)
    var saved = make_raw(in_fd)
    _ = write_fd(out_fd, "\x1b[?25l")
    var failed = False
    var message = String()
    try:
        _loop(form, in_fd, out_fd)
    except e:
        failed = True
        message = String(e)
    _ = write_fd(out_fd, "\x1b[?25h")
    restore(in_fd, saved)
    if failed:
        raise Error(message)
    return not form.nav.aborted
