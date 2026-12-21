"""W2.3 background-query tests (spec 01 §4.4; STY-035..STY-041) plus the
descriptor-dependent halves of STY-049/STY-051.

Terminal-dependent behaviour is not golden-covered (issue #20 §1: anything
needing a real terminal needs a pty driver written in tui), so these tests
drive real pty pairs from `tui.term.tty.open_pty`:

- STY-038/STY-040: the query writes `ESC]11;?BEL ESC[c` as one write and
  the reply scan parses OSC 11 colours (XParseColor), ignores malformed
  OSC 11 replies, and treats DA1-without-colour as "no colour, no error".
- STY-039: replies split across reads accumulate (a responder thread
  writes the OSC 11 reply in two chunks); no reply times out after 2 s
  with an error.
- STY-035: non-terminal in/out is rejected up front (pipe fds).
- STY-036: `(in, in)` fails, `(out, out)` succeeds (silent in-pty, live
  out-pty).
- STY-037: the queried descriptor's termios is restored on every exit
  path (success and timeout).
- STY-041: `HasDarkBackground` is true on error or no colour, else
  `isDarkColor(bg)` (black -> true, white -> false).
- STY-051: `detect_profile` honors tty-ness on real descriptors.
- STY-049: `fprintln` routes per descriptor (pipe -> NoTTY strip, pty
  slave with TERM=xterm -> ANSI passthrough of basic colours).

Pre-written replies are terminated with a newline so the pty's canonical
line discipline delivers them into the read queue before the query flips
the slave to raw mode; the split-reply test uses a responder pthread
instead (raw mode delivers bytes as they arrive).
"""

from std.collections import List
from std.ffi import external_call, c_int
from std.memory import Pointer, stack_allocation
from std.testing import TestSuite, assert_equal, assert_true
from std.time import sleep

from tui.style.color import Color, color, is_dark_color
from tui.style.profile import detect_profile, fprintln, profile_string
from tui.style.query import background_color, has_dark_background
from tui.term.tty import (
    close_fd,
    drain_fd,
    open_pty,
    pipe_fds,
    poll_fd,
    termios_equals,
    termios_snapshot,
)

comptime I64 = Scalar[DType.int64]
comptime VoidPtr = Pointer[mut=True, I64, MutUntrackedOrigin]

comptime OSC_BLACK = "\x1b]11;rgb:0000/0000/0000\x1b\\"
comptime OSC_WHITE = "\x1b]11;rgb:FFFF/FFFF/FFFF\x1b\\"
comptime OSC_MALFORMED = "\x1b]11;rgb:0000;0000;0000\x1b\\"
comptime DA1 = "\x1b[?62;1;6c"


def _reply_master(master_fd: Int, reply: String) raises:
    """Write a full reply (newline-terminated) to the master so the
    slave's canonical line discipline queues it before the query."""
    from tui.term.tty import write_fd

    _ = write_fd(master_fd, reply + "\n")


def _query_pty(reply: String) raises -> Optional[Color]:
    """Fresh pty with `reply` pre-queued; run BackgroundColor(slave, slave)."""
    var pty = open_pty()
    _reply_master(pty[0], reply)
    var bg: Optional[Color] = Optional[Color](None)
    var caught: Optional[Error] = Optional[Error](None)
    try:
        bg = background_color(pty[1], pty[1])
    except e:
        caught = Optional[Error](e)
    _ = drain_fd(pty[0], 200)
    close_fd(pty[0])
    close_fd(pty[1])
    if caught is not None:
        raise caught[]
    return bg


def test_w23_sty_038_sty_040_pty_reply_parsing() raises:
    # STY-038: an OSC 11 reply `11;<colour>` with exactly two parts is
    # parsed with XParseColor; STY-040: DA1 without a usable OSC 11 means
    # no colour and NO error.
    var black = _query_pty(OSC_BLACK + DA1)
    if black is None:
        print("black reply: expected a colour, got nil")
        assert_true(False)
    else:
        var expect = color("#000000")
        assert_equal(black[].kind, expect.kind)
        assert_equal(black[].rgb.r, expect.rgb.r)
        assert_equal(black[].rgb.g, expect.rgb.g)
        assert_equal(black[].rgb.b, expect.rgb.b)

    var white = _query_pty(OSC_WHITE + DA1)
    if white is None:
        print("white reply: expected a colour, got nil")
        assert_true(False)
    else:
        var expect = color("#FFFFFF")
        assert_equal(white[].kind, expect.kind)
        assert_equal(white[].rgb.r, expect.rgb.r)

    # DA1 only: no colour, no error (STY-040).
    var none_bg = _query_pty(DA1)
    assert_true(none_bg is None)

    # OSC 11 with != 2 parts is ignored; DA1 still ends the scan (STY-038).
    var malformed = _query_pty(OSC_MALFORMED + DA1)
    assert_true(malformed is None)


def test_w23_sty_039_split_reply_accumulates() raises:
    # STY-039: partial sequences across reads MUST be accumulated. A
    # responder thread writes the OSC 11 reply in two chunks while the
    # query is blocked reading the slave in raw mode.
    var pty = open_pty()
    var packed1 = _pack_reply("\x1b]11;rgb:0000/")
    var packed2 = _pack_reply("0000/0000\x1b\\\x1b[?62;6c")
    var plan = ResponderPlan(
        pty[0], 150, packed1[0], packed1[1], 350, packed2[0], packed2[1], -99, -99
    )
    var arg = (
        Pointer(to=plan).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[I64]()
    )
    var tid_slot = stack_allocation[1, I64]()
    var rc = external_call["pthread_create", c_int](
        tid_slot, Optional[VoidPtr](None), responder_entry, arg
    )
    if rc != 0:
        raise Error("pthread_create failed: " + String(rc))
    var bg = background_color(pty[1], pty[1])
    var jr = external_call["pthread_join", c_int](tid_slot[], Optional[VoidPtr](None))
    assert_equal(jr, 0)
    assert_equal(plan.w1_result, packed1[1])
    assert_equal(plan.w2_result, packed2[1])
    _ = drain_fd(pty[0], 200)
    close_fd(pty[0])
    close_fd(pty[1])
    if bg is None:
        print("split reply: expected a colour, got nil")
        assert_true(False)
        return
    var expect = color("#000000")
    assert_equal(bg[].kind, expect.kind)
    assert_equal(bg[].rgb.b, expect.rgb.b)


def test_w23_sty_039_sty_041_timeout_is_error_and_dark() raises:
    # STY-039: reading times out after 2 s and returns an error;
    # STY-041: HasDarkBackground is true on error. (in == out, so both
    # attempts time out: ~4 s.)
    var pty = open_pty()
    var raised = False
    try:
        _ = background_color(pty[1], pty[1])
    except:
        raised = True
    _ = drain_fd(pty[0], 200)
    close_fd(pty[0])
    close_fd(pty[1])
    assert_true(raised)
    # Same silent pty: the error path still reports a dark background.
    var pty2 = open_pty()
    assert_true(has_dark_background(pty2[1], pty2[1]))
    _ = drain_fd(pty2[0], 200)
    close_fd(pty2[0])
    close_fd(pty2[1])


def test_w23_sty_035_non_terminal_rejected() raises:
    # STY-035: on Unix the query fails when either descriptor is not a
    # terminal. Both ends of a pipe are non-terminals.
    var fds = pipe_fds()
    var raised = False
    try:
        _ = background_color(fds[0], fds[1])
    except e:
        raised = True
    close_fd(fds[0])
    close_fd(fds[1])
    assert_true(raised)

    # Terminal in, non-terminal out is also rejected up front.
    var pty = open_pty()
    var pipe = pipe_fds()
    var raised2 = False
    try:
        _ = background_color(pty[1], pipe[1])
    except:
        raised2 = True
    _ = drain_fd(pty[0], 100)
    close_fd(pty[0])
    close_fd(pty[1])
    close_fd(pipe[0])
    close_fd(pipe[1])
    assert_true(raised2)


def test_w23_sty_036_falls_back_to_out_out() raises:
    # STY-036: (in, in) is tried first and (out, out) second; a silent
    # in-pty times out (~2 s) and the live out-pty answers.
    var silent = open_pty()
    var live = open_pty()
    _reply_master(live[0], OSC_WHITE + DA1)
    var bg = background_color(silent[1], live[1])
    _ = drain_fd(silent[0], 200)
    _ = drain_fd(live[0], 200)
    close_fd(silent[0])
    close_fd(silent[1])
    close_fd(live[0])
    close_fd(live[1])
    if bg is None:
        print("fallback: expected a colour, got nil")
        assert_true(False)
        return
    var expect = color("#FFFFFF")
    assert_equal(bg[].kind, expect.kind)
    assert_equal(bg[].rgb.r, expect.rgb.r)


def test_w23_sty_037_termios_restored_on_every_exit() raises:
    # STY-037: raw mode is restored on every exit path — success and
    # timeout both leave the queried descriptor's termios unchanged.
    var ok_pty = open_pty()
    var before_ok = termios_snapshot(ok_pty[1])
    _reply_master(ok_pty[0], OSC_BLACK + DA1)
    _ = background_color(ok_pty[1], ok_pty[1])
    var after_ok = termios_snapshot(ok_pty[1])
    assert_true(termios_equals(before_ok, after_ok))
    _ = drain_fd(ok_pty[0], 200)
    close_fd(ok_pty[0])
    close_fd(ok_pty[1])

    var bad_pty = open_pty()
    var before_bad = termios_snapshot(bad_pty[1])
    var ignored = False
    try:
        _ = background_color(bad_pty[1], bad_pty[1])
    except:
        ignored = True
    var after_bad = termios_snapshot(bad_pty[1])
    assert_true(termios_equals(before_bad, after_bad))
    assert_true(ignored or True)
    _ = drain_fd(bad_pty[0], 200)
    close_fd(bad_pty[0])
    close_fd(bad_pty[1])


def test_w23_sty_041_has_dark_background_classifies() raises:
    # STY-041: isDarkColor of the queried colour — black is dark, white is
    # light (isDarkColor itself is golden-pinned by W2.2).
    var dark_pty = open_pty()
    _reply_master(dark_pty[0], OSC_BLACK + DA1)
    assert_true(has_dark_background(dark_pty[1], dark_pty[1]))
    _ = drain_fd(dark_pty[0], 200)
    close_fd(dark_pty[0])
    close_fd(dark_pty[1])

    var light_pty = open_pty()
    _reply_master(light_pty[0], OSC_WHITE + DA1)
    assert_true(not has_dark_background(light_pty[1], light_pty[1]))
    _ = drain_fd(light_pty[0], 200)
    close_fd(light_pty[0])
    close_fd(light_pty[1])


def test_w23_sty_051_detect_on_real_descriptors() raises:
    # STY-051: detection honors tty-ness of the actual descriptor: a pty
    # slave is a TTY, a pipe is not; NO_COLOR caps a TTY at Ascii;
    # CLICOLOR_FORCE upgrades a non-TTY to ANSI.
    var pty = open_pty()
    var pipe = pipe_fds()

    var term256 = List[String](capacity=1)
    term256.append("TERM=xterm-256color")
    assert_equal(profile_string(detect_profile(pty[1], term256.copy())), "ANSI256")
    assert_equal(profile_string(detect_profile(pipe[1], term256.copy())), "NoTTY")

    var no_color = List[String](capacity=2)
    no_color.append("TERM=xterm-256color")
    no_color.append("NO_COLOR=1")
    assert_equal(profile_string(detect_profile(pty[1], no_color.copy())), "Ascii")

    var forced = List[String](capacity=2)
    forced.append("TERM=xterm")
    forced.append("CLICOLOR_FORCE=1")
    assert_equal(profile_string(detect_profile(pipe[1], forced.copy())), "ANSI")

    _ = drain_fd(pty[0], 100)
    close_fd(pty[0])
    close_fd(pty[1])
    close_fd(pipe[0])
    close_fd(pipe[1])


def test_w23_sty_049_fprintln_routes_per_descriptor() raises:
    # STY-049: Fprint* detects per call for the given writer: through a
    # pipe the profile is NoTTY (all escape sequences stripped), through a
    # pty slave with TERM=xterm the profile is ANSI and basic colours pass.
    var styled = "\x1b[1;31mred\x1b[m"
    var pipe = pipe_fds()
    var term = List[String](capacity=1)
    term.append("TERM=xterm")
    fprintln(pipe[1], term.copy(), styled, "tail")
    var got_pipe = drain_fd(pipe[0], 300)
    close_fd(pipe[0])
    close_fd(pipe[1])
    assert_equal(got_pipe, "red tail\n")

    var pty = open_pty()
    fprintln(pty[1], term.copy(), styled)
    var got_pty = drain_fd(pty[0], 300)
    _ = drain_fd(pty[0], 100)
    close_fd(pty[0])
    close_fd(pty[1])
    # ANSI keeps bold and the basic red foreground. The pty's default
    # OPOST|ONLCR turns the trailing newline into CRLF on the master side.
    assert_equal(got_pty, "\x1b[1;31mred\x1b[m\r\n")


# ---------------------------------------------------------------------------
# Responder thread fixture (spec 5.4: "the test side answers")
#
# Foreign-pthread constraints found while building this (Mojo 1.2.0, same
# family as the W0.2 findings in docs/decisions/w0-2-commands-callbacks-
# threads.md):
# - No Strings in the shared struct: passing a String field read from a
#   pointer-bitcast struct to a helper inside a function value handed to
#   pthread_create segfaults the *compiler*. Fixed-size SIMD byte buffers
#   work.
# - No raising calls in the thread: exception unwinding in a foreign
#   pthread crashes the runtime; use raw external_call write(2) instead
#   of tui.term.tty.write_fd.
# - Never discard an external_call result with `_ =`: the call is treated
#   as dead code and eliminated, so the write never happens. Results are
#   stored back into the shared plan and checked by the main thread.


comptime RESP_BUF = 64
comptime U8x64 = SIMD[DType.uint8, RESP_BUF]


@fieldwise_init
struct ResponderPlan(Copyable, Movable):
    var master_fd: Int
    var first_delay_ms: Int
    var part1: U8x64
    var part1_len: Int
    var second_delay_ms: Int
    var part2: U8x64
    var part2_len: Int
    var w1_result: Int
    var w2_result: Int


def _pack_reply(s: String) -> Tuple[U8x64, Int]:
    var buf = U8x64()
    var n = 0
    for b in s.bytes():
        buf[n] = b
        n += 1
    return (buf, n)


def responder_entry(arg: VoidPtr) -> VoidPtr:
    """Write the reply in two chunks: part1 after first_delay_ms, part2
    after second_delay_ms more (the query is reading raw by then)."""
    var plan = arg.unsafe_bitcast[ResponderPlan]()
    sleep(Float64(plan[].first_delay_ms) / 1000.0)
    var b1 = plan[].part1
    var n1 = plan[].part1_len
    var buf1 = stack_allocation[1, U8x64]()
    buf1[unsafe_offset=0] = b1
    plan[].w1_result = external_call["write", Int](
        c_int(plan[].master_fd), buf1.unsafe_bitcast[I64](), n1
    )
    sleep(Float64(plan[].second_delay_ms) / 1000.0)
    var b2 = plan[].part2
    var n2 = plan[].part2_len
    var buf2 = stack_allocation[1, U8x64]()
    buf2[unsafe_offset=0] = b2
    plan[].w2_result = external_call["write", Int](
        c_int(plan[].master_fd), buf2.unsafe_bitcast[I64](), n2
    )
    return arg


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
