"""W1.1 tests — console, raw mode, TTY handling, terminal lifecycle
(spec 00 §4.1/§4.2; ultraviolet console.go / terminal_unix.go / tty_unix.go
/ terminal.go ported under decisions D4/D7).

Every test names the requirement IDs it covers. Raw-mode and lifecycle
tests drive real ptys (posix_openpt) instead of ultraviolet's pipe
consoles: Mojo has no interface values to fake a Console with, and a pty
gives the same code the real termios path. Suspend (TERM-008, SHOULD) and
signal-exit restoration need a real controlling terminal, so they are
covered by scripts/test-pty.py driving tests/pty/w11_pty_child.mojo.
TERM-026 (StreamEvents 50 ms) belongs to W1.2's cancelable reader.

Darwin note: after a raw-mode round-trip the kernel may set PENDIN
(lflag bit 0x20000000, a kernel-managed pending-input flag) in the
restored state, so "restored exactly" comparisons mask that one bit.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.console import Console, Environ, Winsize, open_tty_console
from tui.term.events import (
    MODE_NOT_RECOGNIZED,
    MODE_PERMANENTLY_RESET,
    MODE_PERMANENTLY_SET,
    MODE_RESET,
    MODE_SET,
    MODE_UNICODE_CORE,
    Event,
    ModeReport,
    PixelSize,
    WindowSize,
    mode_setting_is_set,
)
from tui.term.ffi import (
    BSDLY,
    CS8,
    CSIZE,
    dup_fd,
    ECHO,
    ECHONL,
    ICRNL,
    ICANON,
    IEXTEN,
    ISIG,
    IXON,
    OPOST,
    TABDLY,
    Termios,
    fd_close,
    fd_read,
    fd_write_slice,
    is_tty,
    make_pipe_pair,
    open_pty,
    set_winsize_raw,
    termios_get,
    termios_set,
)
from tui.term.screen import TerminalScreen
from tui.term.terminal import (
    Terminal,
    TerminalOptions,
    default_terminal_options,
    normalized_terminal_options,
)

from std.time import sleep


comptime PENDIN_DARWIN = 0x20000000


# ---- helpers --------------------------------------------------------------


def _bytes_to_string(mut b: List[UInt8]) -> String:
    var s = String()
    for x in b:
        s += chr(Int(x))
    return s


def _string_to_bytes(s: String) -> List[UInt8]:
    var b = List[UInt8](capacity=s.byte_length())
    for x in s.bytes():
        b.append(x)
    return b^


def _read_available(fd: Int32, timeout_ms: Int) raises -> List[UInt8]:
    """Drain everything currently readable from `fd` (bounded wait)."""
    from tui.term.ffi import CUInt, c_int
    from std.ffi import external_call, get_errno

    var out = List[UInt8](capacity=256)
    var buf = List[UInt8](capacity=256)
    for _ in range(256):
        buf.append(0)
    var bufp = (
        Pointer(to=buf[0])
        .unsafe_origin_cast[MutUntrackedOrigin]()
        .unsafe_bitcast[Scalar[DType.int64]]()
    )
    var items = List[UInt32](capacity=2)
    items.append(UInt32(Int(fd)))
    items.append(UInt32(1))  # POLLIN
    var itemp = Pointer(to=items[0]).unsafe_origin_cast[MutUntrackedOrigin]()
    var waited = 0
    while True:
        var rc = external_call["poll", Int](
            itemp, CUInt(1), c_int(timeout_ms if waited == 0 else 0)
        )
        waited += 1
        if rc <= 0:
            break
        if (items[1] >> 16 & 1) == 0:
            break
        var n = fd_read(fd, bufp, 256)
        if n <= 0:
            break
        var i = 0
        while i < n:
            out.append(buf[i])
            i += 1
    return out^


def _masked_equal(mut a: Termios, mut b: Termios) -> Bool:
    """Termios equality ignoring Darwin's kernel-managed PENDIN bit
    (bit 29 of lflag, set by the tty after a mode round-trip; masking it
    is a no-op on Linux where the bit is unused)."""
    return (
        a.iflag() == b.iflag()
        and a.oflag() == b.oflag()
        and a.cflag() == b.cflag()
        and (a.lflag() & ~UInt64(PENDIN_DARWIN)) == (b.lflag() & ~UInt64(PENDIN_DARWIN))
        and a.cc_vm() == b.cc_vm()
        and a.cc_vt() == b.cc_vt()
    )


# ---- TERM-007: Environ last-wins lookup ----------------------------------


def test_w11_term_007_environ_last_entry_wins() raises:
    var entries = List[String](capacity=3)
    entries.append("A=1")
    entries.append("B=2")
    entries.append("A=3")
    var env = Environ(entries=entries^)
    var (v, ok) = env.lookup_env("A")
    assert_true(ok)
    assert_equal(v, "3")
    var (v2, ok2) = env.lookup_env("B")
    assert_true(ok2)
    assert_equal(v2, "2")
    var (v3, ok3) = env.lookup_env("MISSING")
    assert_true(not ok3)
    assert_equal(v3, "")


def test_w11_term_007_environ_present_but_empty() raises:
    var entries = List[String](capacity=1)
    entries.append("EMPTY=")
    var env = Environ(entries=entries^)
    var (v, ok) = env.lookup_env("EMPTY")
    assert_true(ok)
    assert_equal(v, "")


# ---- TERM-004: NewConsole defaults ---------------------------------------


def test_w11_term_004_console_defaults_to_stdio() raises:
    var con = Console()
    assert_equal(Int(con.in_fd), 0)
    assert_equal(Int(con.out_fd), 1)
    # The default environment is the process environment.
    assert_true(con.getenv("PATH").byte_length() > 0)


# ---- TERM-001, TERM-002, TERM-003: MakeRaw / Restore ----------------------------------


def test_w11_term_001_make_raw_rejects_non_terminal() raises:
    var (r, w) = make_pipe_pair()
    var con = Console(in_fd=r, out_fd=w)
    assert_true(not is_tty(r))
    var raised = False
    var msg = ""
    try:
        con.make_raw()
    except e:
        raised = True
        msg = String(e)
    assert_true(raised)
    assert_equal(msg, "not a terminal")
    assert_true(not con.is_raw())
    fd_close(r)
    fd_close(w)


def test_w11_term_002_make_raw_is_cfmakeraw_equivalent() raises:
    var (master, slave) = open_pty()
    var con = Console(in_fd=slave, out_fd=slave)
    var before = termios_get(slave)
    con.make_raw()
    var raw = termios_get(slave)
    # TERM-002: the x/term makeRaw surgery (clear IGNBRK..IXON, OPOST,
    # ECHO..IEXTEN, CSIZE|PARENB -> CS8, VMIN=1, VTIME=0).
    assert_equal(raw.iflag() & UInt64(IXON | ICRNL), 0)
    assert_equal(raw.oflag() & UInt64(OPOST), 0)
    assert_equal(raw.lflag() & UInt64(ECHO | ECHONL | ICANON | ISIG | IEXTEN), 0)
    assert_equal(raw.cflag() & UInt64(CSIZE), UInt64(CS8))
    assert_equal(Int(raw.cc_vm()), 1)
    assert_equal(Int(raw.cc_vt()), 0)
    # The saved state is the pre-raw state.
    var saved = con.saved_in_state()
    var saved_v = saved.take()
    assert_true(_masked_equal(saved_v, before))
    # TERM-003: restore puts it back, and a second restore is a no-op.
    con.restore()
    con.restore()
    var after = termios_get(slave)
    assert_true(_masked_equal(after, before))
    assert_true(not con.is_raw())
    fd_close(master)
    fd_close(slave)


# ---- TERM-005: ControllingConsole / open /dev/tty ------------------------


def test_w11_term_005_open_tty_opens_controlling_terminal() raises:
    # With a controlling terminal the fd pair is a tty; without one
    # (headless CI) the call raises the documented open error — upstream
    # OpenTTY returns the open error too. The pty child covers the real
    # controlling-terminal path end to end (scripts/test-pty.py tty).
    var fd: Int32 = -1
    var msg = ""
    var raised = False
    try:
        var entries = List[String](capacity=1)
        entries.append("A=B")
        var con = open_tty_console(entries^)
        fd = con.in_fd
    except e:
        raised = True
        msg = String(e)
    if raised:
        assert_true(msg.startswith("open /dev/tty"))
    else:
        assert_true(is_tty(fd))
        fd_close(fd)


# ---- TERM-006: GetWinsize -------------------------------------------------


def test_w11_term_006_get_winsize_reports_cells_and_pixels() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 192, 144)
    var con = Console(in_fd=slave, out_fd=slave)
    var ws = con.get_winsize()
    assert_equal(Int(ws.row), 24)
    assert_equal(Int(ws.col), 80)
    assert_equal(Int(ws.xpixel), 192)
    assert_equal(Int(ws.ypixel), 144)
    var (w, h) = con.get_size()
    assert_equal(w, 80)
    assert_equal(h, 24)
    # The output fd answers too when the input fd is not a tty.
    var (r, pipe_w) = make_pipe_pair()
    var con2 = Console(in_fd=r, out_fd=slave)
    var ws2 = con2.get_winsize()
    assert_equal(Int(ws2.col), 80)
    fd_close(r)
    fd_close(pipe_w)
    fd_close(master)
    fd_close(slave)


# ---- TERM-009, TERM-010: hard tabs / backspace capabilities --------------------


def test_w11_term_009_hard_tabs_follow_tabdly() raises:
    var (master, slave) = open_pty()
    var con = Console(in_fd=slave, out_fd=slave)
    # A fresh pty is TAB0 -> hard tabs usable.
    assert_true(con.hard_tabs_usable())
    # TAB3 disables them.
    var t = termios_get(slave)
    t.set_oflag(t.oflag() | UInt64(TABDLY))
    termios_set(slave, t)
    assert_true(not con.hard_tabs_usable())
    fd_close(master)
    fd_close(slave)


def test_w11_term_010_backspace_follows_bsdly_in_lflag() raises:
    var (master, slave) = open_pty()
    var con = Console(in_fd=slave, out_fd=slave)
    # Fresh pty: lflag has no BSDLY bits -> backspace usable.
    assert_true(con.backspace_usable())
    # Setting the BSDLY bits in the *local* flag word (upstream reads
    # lflag for this output-delay mask) disables it.
    var t = termios_get(slave)
    t.set_lflag(t.lflag() | UInt64(BSDLY))
    termios_set(slave, t)
    assert_true(not con.backspace_usable())
    fd_close(master)
    fd_close(slave)


# ---- TERM-011: Restore emits DECST8C --------------------------------------


def test_w11_term_011_restore_emits_decst8c_only_with_hard_tabs() raises:
    var scr = TerminalScreen(hard_tabs=True)
    scr.restore()
    scr.flush()
    var b = scr.take_output()
    assert_true(b.startswith("\x1b[?5W"))
    var scr2 = TerminalScreen(hard_tabs=False)
    scr2.restore()
    scr2.flush()
    var b2 = scr2.take_output()
    assert_true(not b2.startswith("\x1b[?5W"))


# ---- TERM-013: Options defaults -------------------------------------------


def test_w11_term_013_option_defaults_and_clamping() raises:
    var d = default_terminal_options()
    assert_equal(d.buffer_size, 4096)
    assert_equal(d.event_timeout_ms, 100)
    assert_true(d.lookup_keys)
    assert_true(not d.use_terminfo_keys)
    # Zero/negative values fall back to the defaults.
    var n = normalized_terminal_options(
        TerminalOptions(
            buffer_size=0,
            event_timeout_ms=-1,
            lookup_keys=False,
            use_terminfo_keys=True,
        )
    )
    assert_equal(n.buffer_size, 4096)
    assert_equal(n.event_timeout_ms, 100)
    assert_true(not n.lookup_keys)
    assert_true(n.use_terminfo_keys)


# ---- TERM-014: Start fails on a non-terminal ------------------------------


def test_w11_term_014_start_wraps_raw_mode_failure() raises:
    var (r, w) = make_pipe_pair()
    var con = Console(in_fd=r, out_fd=w)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    var raised = False
    var msg = ""
    try:
        tm.start()
    except e:
        raised = True
        msg = String(e)
    assert_true(raised)
    assert_true(msg.startswith("failed to set terminal to raw mode"))
    # Nothing was written to the output side.
    var drained = _read_available(w, 50)
    assert_equal(len(drained), 0)
    fd_close(r)
    fd_close(w)


# ---- TERM-015, TERM-016: initial and resize size events -------------------------


def test_w11_term_015_initial_size_events_only_when_positive() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 192, 144)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    var evs = tm.poll_event(300)
    assert_equal(len(evs), 2)
    var saw_window = False
    var saw_pixel = False
    for e in evs.copy():
        if e.isa[WindowSize]():
            saw_window = True
            assert_equal(e.unsafe_get[WindowSize]().width, 80)
            assert_equal(e.unsafe_get[WindowSize]().height, 24)
        if e.isa[PixelSize]():
            saw_pixel = True
            assert_equal(e.unsafe_get[PixelSize]().width, 192)
            assert_equal(e.unsafe_get[PixelSize]().height, 144)
    assert_true(saw_window)
    assert_true(saw_pixel)
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


def test_w11_term_015_zero_dimensions_emit_no_events() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 0, 0, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    var evs = tm.poll_event(150)
    assert_equal(len(evs), 0)
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


def test_w11_term_016_resize_reemits_size_events() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 192, 144)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    _ = tm.poll_event(300)
    set_winsize_raw(master, 30, 100, 300, 200)
    var evs = tm.poll_event(500)
    assert_equal(len(evs), 2)
    var saw = False
    for e in evs.copy():
        if e.isa[WindowSize]():
            saw = True
            assert_equal(e.unsafe_get[WindowSize]().width, 100)
            assert_equal(e.unsafe_get[WindowSize]().height, 30)
    assert_true(saw)
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


# ---- TERM-017, TERM-019: Start output bytes -------------------------------------


def test_w11_term_017_start_writes_restore_then_decrqm_2027() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    _ = tm.poll_event(100)
    var got = _read_available(master, 200)
    # A fresh pty has TAB0 -> hard tabs -> DECST8C first; then the default
    # (hidden) cursor; then the DECRQM query for mode 2027.
    assert_equal(_bytes_to_string(got), "\x1b[?5W\x1b[?25l\x1b[?2027$p")
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


def test_w11_term_019_width_override_suppresses_2027_query() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.screen_set_width_method_override()
    tm.start()
    _ = tm.poll_event(100)
    var got = _read_available(master, 200)
    assert_equal(_bytes_to_string(got), "\x1b[?5W\x1b[?25l")
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


# ---- TERM-018: mode 2027 negotiation --------------------------------------


def test_w11_term_018_mode_report_values_gate_grapheme_width() raises:
    var (master, slave) = open_pty()
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    _ = _read_available(master, 100)
    # set(1), reset(2) and permanently-set(3) all enable mode 2027
    # (upstream: IsSet() covers 1 and 3, plus the reset-but-settable 2).
    for value in [MODE_SET, MODE_RESET, MODE_PERMANENTLY_SET]:
        _ = _read_available(master, 20)
        tm.handle_event(
            Event(ModeReport(mode=MODE_UNICODE_CORE, is_private=True, value=value))
        )
        var got = _read_available(master, 100)
        assert_equal(_bytes_to_string(got), "\x1b[?2027h")
    # Not-recognized(0) and permanently-reset(4) do not.
    for value in [MODE_NOT_RECOGNIZED, MODE_PERMANENTLY_RESET]:
        _ = _read_available(master, 20)
        tm.handle_event(
            Event(ModeReport(mode=MODE_UNICODE_CORE, is_private=True, value=value))
        )
        var got2 = _read_available(master, 100)
        assert_equal(len(got2), 0)
    assert_true(mode_setting_is_set(MODE_SET))
    assert_true(mode_setting_is_set(MODE_PERMANENTLY_SET))
    assert_true(not mode_setting_is_set(MODE_RESET))
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


# ---- TERM-020, TERM-021: read buffering and escape timeout ----------------------


def test_w11_term_020_reads_are_private_copies() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    _ = tm.poll_event(100)
    # Two writes with a drain in between: the accumulation keeps both
    # (the read buffer is never aliased across reads — TERM-020).
    var hello = _string_to_bytes("hello")
    _ = fd_write_slice(master, hello, 0, 5)
    _ = tm.poll_event(80)
    assert_equal(tm.buffered_bytes(), 5)
    var world = _string_to_bytes(" world")
    _ = fd_write_slice(master, world, 0, 6)
    _ = tm.poll_event(80)
    assert_equal(tm.buffered_bytes(), 11)
    var stored = tm.take_buffered()
    assert_equal(_bytes_to_string(stored), "hello world")
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


def test_w11_term_021_incomplete_bytes_expire_at_timeout() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var opts = default_terminal_options()
    opts.event_timeout_ms = 50
    var tm = Terminal(con=con^, opts=opts^)
    tm.start()
    _ = tm.poll_event(100)
    # Bytes that do not yet form a complete event are kept ...
    var partial = _string_to_bytes("\x1b[1;")
    tm.feed_bytes(partial)
    _ = tm.poll_event(0)
    assert_equal(tm.buffered_bytes(), 4)
    assert_true(not tm.last_expired())
    # ... until the escape timeout passes, then flushed as expired
    # (decoding them is the W1.3 seam; expiry is observable here).
    sleep(0.2)
    _ = tm.poll_event(0)
    assert_equal(tm.buffered_bytes(), 0)
    assert_true(tm.last_expired())
    tm.stop()
    _ = _read_available(master, 100)
    fd_close(master)
    fd_close(slave)


# ---- TERM-022, TERM-023, TERM-024, TERM-025: Stop / restart / SendEvent ---------------------


def test_w11_term_022_stop_safe_before_start_and_idempotent() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    # Stop before Start writes Reset bytes and returns without error.
    tm.stop()
    sleep(0.05)
    var got = _read_available(master, 100)
    # W1.11 semantics (golden reset_defaults; spec-corrections
    # TERM-181/TERM-185): Reset's move to the last row is queued in the
    # renderer and only written by the next Render, so Stop's Reset+Flush
    # commits just the mode bytes (upstream Stop = Reset + Flush).
    assert_equal(_bytes_to_string(got), "\x1b[?25h")
    # A second Stop is safe (idempotent): like upstream's Stop it re-writes
    # the Reset sequence rather than crashing on closed channels.
    tm.stop()
    _ = _read_available(master, 50)
    fd_close(master)
    fd_close(slave)


def test_w11_term_022_stop_restores_console_even_when_flush_fails() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    var before = termios_get(slave)
    tm.start()
    _ = tm.poll_event(100)
    # Break the output fd so the Reset flush fails: the console must still
    # be restored (upstream Stop restores even when flushing fails).
    var broken = dup_fd(slave)
    tm.replace_output_fd(broken)
    fd_close(broken)
    var raised = False
    try:
        tm.stop()
    except e:
        raised = True
    assert_true(raised)
    # The input tty is back to the saved (non-raw) state.
    var after = termios_get(slave)
    assert_true(_masked_equal(after, before))
    fd_close(master)
    fd_close(slave)


def test_w11_term_023_start_after_stop_resumes() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    var before = termios_get(slave)
    tm.start()
    _ = tm.poll_event(100)
    tm.stop()
    _ = _read_available(master, 100)
    # Start again: fresh threads, re-raw, Restore re-applied, and the
    # initial size events are emitted again.
    tm.start()
    var raw = termios_get(slave)
    assert_true(raw.is_raw_equivalent())
    var evs = tm.poll_event(300)
    assert_equal(len(evs), 1)
    assert_true(evs[0].isa[WindowSize]())
    var got = _read_available(master, 200)
    # The intervening Stop's Reset queued its move to the last row in the
    # renderer; this Restore's Render writes it out (CR then cursor-up,
    # the renderer's first inline move), exactly like upstream.
    assert_equal(_bytes_to_string(got), "\x1b[?5W\x1b[?25l\r\x1b[A\x1b[?2027$p")
    tm.stop()
    _ = _read_available(master, 100)
    var after = termios_get(slave)
    assert_true(_masked_equal(after, before))
    fd_close(master)
    fd_close(slave)


def test_w11_term_024_stop_with_input_in_flight_is_safe() raises:
    # terminal_stop_test.go TestStopWithInputInFlightDoesNotPanic: stop
    # immediately after input arrives must not crash or hang, and the
    # console must be restored (no use of freed reader state).
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    var before = termios_get(slave)
    tm.start()
    _ = tm.poll_event(100)
    for _ in range(8):
        var one = _string_to_bytes("x")
        _ = fd_write_slice(master, one, 0, 1)
    tm.stop()
    var after = termios_get(slave)
    assert_true(_masked_equal(after, before))
    fd_close(master)
    fd_close(slave)


def test_w11_term_025_send_event_never_blocks() raises:
    var (master, slave) = open_pty()
    set_winsize_raw(master, 24, 80, 0, 0)
    var con = Console(in_fd=slave, out_fd=slave)
    var tm = Terminal(con=con^, opts=default_terminal_options())
    tm.start()
    _ = tm.poll_event(100)
    # While running: injected events come back out.
    assert_true(
        tm.send_event(
            Event(ModeReport(mode=MODE_UNICODE_CORE, is_private=True, value=MODE_SET))
        )
    )
    var evs = tm.poll_event(200)
    assert_equal(len(evs), 1)
    assert_true(evs[0].isa[ModeReport]())
    # After stop: dropped, never blocking (upstream SendEvent's select).
    tm.stop()
    _ = _read_available(master, 100)
    assert_true(
        not tm.send_event(
            Event(ModeReport(mode=MODE_UNICODE_CORE, is_private=True, value=MODE_SET))
        )
    )
    fd_close(master)
    fd_close(slave)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
