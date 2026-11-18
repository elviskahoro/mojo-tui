"""tui.style.query — background colour detection (task W2.3, spec 01 §4.4).

Mojo port of lipgloss v2 `query.go` + `terminal.go` (pinned a79c946, read
for behaviour only): `BackgroundColor` / `HasDarkBackground` on top of the
`x/term`-style raw mode in `tui.term.tty`, with `ultraviolet`'s
cancel-reader timeout replaced by `poll(2)` + a 2 s wall-clock deadline
(spec 01 §3.2, STY-035..STY-041).

Protocol (STY-038, request bytes confirmed W0.5 against x/ansi v0.11.9):
write `ESC ] 11 ; ? BEL` (`ansi.RequestBackgroundColor`) immediately
followed by `ESC [ c` (`ansi.RequestPrimaryDeviceAttributes`) as one
write, then read and decode replies until DA1 arrives. An OSC 11 reply
`11;<color>` with exactly two `;`-separated parts is parsed with
`tui.style.profile.x_parse_color` (XParseColor); replies with any other
part count are ignored but keep the scan going. DA1 without a preceding
OSC 11 means "no colour" (None, no error; STY-040). Reads time out after
2 s with an error (STY-039); partial sequences split across reads are
accumulated by the decoder's carry state (STY-039).

Every attempt puts the queried descriptor into raw mode first and restores
the saved termios on every exit path (STY-037), including errors.
"""

from std.collections import List

from tui.style.color import Color, is_dark_color
from tui.style.profile import x_parse_color
from tui.term.seq import SeqParser, STATE_NORMAL, decode_sequence
from tui.term.tty import (
    is_terminal,
    make_raw,
    now_ms,
    poll_fd,
    read_fd,
    restore,
    write_fd,
)

comptime QUERY_TIMEOUT_MS = 2000
comptime REQUEST_BACKGROUND_COLOR = "\x1b]11;?\x07"
comptime REQUEST_PRIMARY_DEVICE_ATTRIBUTES = "\x1b[c"


@fieldwise_init
struct _BgResult(Copyable, Movable):
    """What the reply scan found (the Go closure's captured `c`)."""

    var color: Optional[Color]


def _scan_replies(in_fd: Int, mut out: _BgResult) raises:
    """The reply half of `queryBackgroundColor` after the query is written:
    read and decode replies until DA1 arrives (the filter stops the scan).

    Partial sequences across reads accumulate through the decoder state
    (STY-039); upstream's byte accumulator only feeds the filter, which
    reads everything from the parser, so the parser is authoritative here.
    """
    var state = STATE_NORMAL
    var p = SeqParser()  # persists across reads: OSC data accumulates
    var deadline = now_ms() + QUERY_TIMEOUT_MS
    while True:
        var remain = deadline - now_ms()
        if remain < 0:
            remain = 0
        if poll_fd(in_fd, Int(remain)) == 0:
            raise Error("could not read from input: timed out")
        var chunk = List[UInt8]()
        var got = read_fd(in_fd, chunk)
        if got == 0:
            raise Error("could not read from input: end of input")
        var off = 0
        while off < got:
            var res = decode_sequence(chunk, off, state, p)
            var read = res[0]
            state = res[1]
            off += read
            if state == STATE_NORMAL:
                # filter(seq, parser): parse OSC 11, stop at DA1.
                if p.was_osc:
                    if p.osc_cmd == 11:
                        var parts = p.data_string().split(";")
                        if len(parts) == 2:
                            # XParseColor; a nil result is still stored
                            # (upstream assigns unconditionally).
                            var spec = String(parts[1])
                            out.color = x_parse_color(spec)
                elif (
                    p.was_csi
                    and p.prefix_b == ord("?")
                    and p.intermed_b == 0
                    and p.final_b == ord("c")
                ):
                    return  # DA1: stop reading


def _query_background_color(in_fd: Int, out_fd: Int) raises -> Optional[Color]:
    """`queryBackgroundColor` (raw mode must already be set by the caller):
    ask for the background colour + DA1 in one write, then scan replies."""
    var out = _BgResult(color=Optional[Color](None))
    _ = write_fd(out_fd, REQUEST_BACKGROUND_COLOR + REQUEST_PRIMARY_DEVICE_ATTRIBUTES)
    _scan_replies(in_fd, out)
    return out.color


def _background_color_one(fd: Int) raises -> Optional[Color]:
    """One `backgroundColor(in, out)` attempt on a single descriptor: raw
    mode, query, restore on every exit path (STY-037)."""
    var state = make_raw(fd)
    var bg: Optional[Color] = Optional[Color](None)
    var caught: Optional[Error] = Optional[Error](None)
    try:
        bg = _query_background_color(fd, fd)
    except e:
        caught = Optional[Error](e)
    # Restore on every exit path; upstream ignores the restore error.
    try:
        restore(fd, state)
    except:
        pass
    if caught is not None:
        raise caught[]
    return bg


def background_color(in_fd: Int, out_fd: Int) raises -> Optional[Color]:
    """`lipgloss.BackgroundColor` (STY-035..STY-040).

    On Unix, fails when either descriptor is not a terminal; tries
    `(in, in)` then `(out, out)`, returning the first success or the last
    error. `None` (no error) means the terminal answered DA1 without an
    OSC 11 colour (STY-040).
    """
    if not is_terminal(in_fd) or not is_terminal(out_fd):
        raise Error("input/output is not a terminal")
    var last_err: Optional[Error] = Optional[Error](None)
    var bg: Optional[Color] = Optional[Color](None)
    for attempt in range(2):
        var fd = in_fd
        if attempt == 1:
            fd = out_fd
        try:
            bg = _background_color_one(fd)
            return bg
        except e:
            last_err = Optional[Error](e)
    if last_err is not None:
        raise last_err[]
    return bg


def has_dark_background(in_fd: Int, out_fd: Int) raises -> Bool:
    """`lipgloss.HasDarkBackground` (STY-041): true on error or no colour,
    else `isDarkColor(bg)`."""
    try:
        var bg = background_color(in_fd, out_fd)
        if bg is None:
            return True
        return is_dark_color(bg[])
    except:
        return True
