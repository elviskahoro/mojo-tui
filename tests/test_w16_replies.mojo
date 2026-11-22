"""W1.6 terminal-reply tests (00 §4.9; goldens tests/goldens/ultraviolet).

Covers tui.term.replies (the port of ultraviolet's reply decoder and reply
scanner). Every expectation is the byte-exact golden embedded via
tests/w16_replies_data.mojo (decode/replies.json cases 18..95,
decode/win32_input.json, the colour rows of events/event_methods.json,
scan/split_reads.json cases 4, 6, 7 and 23), compared through the canonical
describe_event rendering.

Requirement IDs covered (task W1.6; every ID below appears in a test name):

- TERM-085 (MUST): OSC terminates at BEL, `ESC \\`, or C1 ST; CAN/SUB cancel
  (consumed, reported as Ignored, dropped by the scanner); ESC not followed
  by `\\` cancels the sequence.
- TERM-086 (MUST): unterminated OSC/DCS/APC/CSI decode to a raw Unknown so
  the scanner waits; after the escape timeout expires the pending bytes are
  emitted as Unknown (split_reads goldens drive feed/timeout sequences).
- TERM-087 (MUST): OSC 10/11/12 replies parse XParseColor
  (`rgb:RRRR/GGGG/BBBB`, `rgba:...`, `#rgb`, `#rrggbb`) into colour events.
- TERM-088 (MUST): colour events expose is_dark (HSL lightness < 0.5); a
  nil colour counts as dark (D6 fix of upstream's nil panics).
- TERM-089 (MUST): OSC 52 clipboard; malformed -> empty event, bad base64
  -> raw content.
- TERM-090 (MUST): OSC 7501 `?...` -> ProgramStatusSupport.
- TERM-091 (MUST): unrecognized OSC -> UnknownOsc with the raw bytes.
- TERM-092 (MUST): DA1/DA2 -> int lists, sub-parameters zeroed.
- TERM-093 (MUST): DA3 hex unit id; invalid hex -> UnknownDcs.
- TERM-094 (MUST): XTVERSION -> TerminalVersion.
- TERM-095 (MUST): XTGETTCAP -> Capability name=value pairs; DCS 0 + r is
  not a capability.
- TERM-096 (MUST): DECRPM -> ModeReport (DEC vs ANSI).
- TERM-097 (MUST): window ops 4/6/8/48 -> size events, others -> WindowOp.
- TERM-098 (SHOULD): APC G -> KittyGraphics (options + payload); other
  APC, PM, SOS -> unknown.
- TERM-099 (MUST): Win32 input mode decodes into key press/release via the
  Windows VK mapping; the scanner recombines UTF-16 surrogate halves
  (decode/win32_input.json + split_reads case 23; case 25's scan needs the
  Kitty CSI u parser and is deferred to W1.4).
- TERM-100 (MUST): unknown CSI/SS3/DCS -> tagged Unknown with raw bytes;
  cancelled sequences produce no event.
- D6 (README): the two upstream panics the goldens record are fixed and
  asserted: the scanner crash on a CSI with more than 32 parameters
  (replies case 94) and nil-colour String()/IsDark() (event_methods rows).
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.key import Key
from tui.term.replies import (
    Event,
    ReplyDecoder,
    ReplyScanner,
    EV_BACKGROUND_COLOR,
    EV_CAPABILITY,
    EV_CELL_SIZE,
    EV_CLIPBOARD,
    EV_CURSOR_COLOR,
    EV_FOREGROUND_COLOR,
    EV_IGNORED,
    EV_KEY_PRESS,
    EV_KEY_RELEASE,
    EV_KITTY_GRAPHICS,
    EV_MODE_REPORT,
    EV_PIXEL_SIZE,
    EV_PRIMARY_DA,
    EV_PROGRAM_STATUS_SUPPORT,
    EV_SECONDARY_DA,
    EV_TERMINAL_VERSION,
    EV_TERTIARY_DA,
    EV_UNKNOWN,
    EV_WINDOW_OP,
    EV_WINDOW_SIZE,
)

from tests.w16_replies_data import (
    W16Case,
    W16ColorCase,
    W16ScanStep,
    W16_OP_EOF,
    W16_OP_FEED,
    W16_OP_TIMEOUT,
    hex_to_bytes,
    w16_color_cases,
    w16_reply_cases,
    w16_scan_cases,
    w16_win32_cases,
)

comptime _HEXD = "0123456789abcdef"


def _kind_name(kind: Int) -> String:
    if kind == 0:
        return "raw"
    if kind == 1:
        return "csi"
    if kind == 2:
        return "ss3"
    if kind == 3:
        return "osc"
    if kind == 4:
        return "dcs"
    if kind == 5:
        return "sos"
    if kind == 6:
        return "pm"
    return "apc"


def _hex2(v: Int) -> String:
    var hi = (v >> 4) & 0xF
    var lo = v & 0xF
    return _HEXD[byte = hi : hi + 1] + _HEXD[byte = lo : lo + 1]


def _hex_of_bytes(buf: List[UInt8]) -> String:
    var out = String()
    for b in buf:
        out += _hex2(Int(b))
    return out^


def _field_str(s: String) -> String:
    """Printable ASCII quoted, anything else (NULs, invalid UTF-8) as hex."""
    var printable = True
    for b in s.bytes():
        if Int(b) < 0x20 or Int(b) > 0x7E:
            printable = False
            break
    if printable:
        return '"' + s + '"'
    return "hex:" + _hex_of_bytes(List[UInt8](s.bytes()))


def _key_name_of(code: Int) -> String:
    """codeName: the keystroke of the bare code; 0 renders empty."""
    if code == 0:
        return ""
    return Key(code=code).keystroke()


def _mod_names(mod: Int) -> List[String]:
    """The modifier names in the fixed order Key.String()/Keystroke() uses
    (key.go KeyMod bits: shift, alt, ctrl, meta, hyper, super, capslock,
    numlock, scrolllock)."""
    var names = List[String]()
    var i = 0
    while i < 9:
        if (mod & (1 << i)) != 0:
            if i == 0:
                names.append("shift")
            elif i == 1:
                names.append("alt")
            elif i == 2:
                names.append("ctrl")
            elif i == 3:
                names.append("meta")
            elif i == 4:
                names.append("hyper")
            elif i == 5:
                names.append("super")
            elif i == 6:
                names.append("capslock")
            elif i == 7:
                names.append("numlock")
            else:
                names.append("scrolllock")
        i += 1
    return names^


def _mod_str(mod: Int) -> String:
    var out = String(mod)
    var names = _mod_names(mod)
    if len(names) > 0:
        out += "("
        var i = 0
        while i < len(names):
            if i > 0:
                out += ","
            out += names[i]
            i += 1
        out += ")"
    return out


def _key_str(typ: String, k: Key) -> String:
    var out = typ
    out += " code=" + String(k.code)
    out += " base=" + String(k.base_code)
    out += " shifted=" + String(k.shifted_code)
    if k.is_repeat:
        out += " repeat=true"
    out += " text=" + _field_str(k.text)
    out += " mod=" + _mod_str(k.mod.bits)
    out += " name=" + _field_str(_key_name_of(k.code))
    out += " str=" + _field_str(k.string())
    out += " ks=" + _field_str(k.keystroke())
    return out^


def _bool_str(b: Bool) -> String:
    if b:
        return "true"
    return "false"


def _color_str(typ: String, e: Event) -> String:
    var rgba = String("none")
    var s = String("")
    if e.has_color:
        rgba = (
            "#"
            + _hex2(e.color_r)
            + _hex2(e.color_g)
            + _hex2(e.color_b)
            + _hex2(e.color_a)
        )
        s = e.color_hex()
    return (
        typ
        + " color="
        + rgba
        + " dark="
        + _bool_str(e.is_dark())
        + " str="
        + _field_str(s)
    )


def _ints_str(items: List[Int]) -> String:
    var out = String("[")
    var i = 0
    while i < len(items):
        if i > 0:
            out += ","
        out += String(items[i])
        i += 1
    return out + "]"


def describe_event(e: Event) -> String:
    """The canonical rendering of one event; tools/goldens/gen_w16_data.py
    emits the same shape from the golden JSON."""
    if e.kind == EV_KEY_PRESS:
        return _key_str("KeyPress", e.key)
    if e.kind == EV_KEY_RELEASE:
        return _key_str("KeyRelease", e.key)
    if e.kind == EV_UNKNOWN:
        return (
            "Unknown kind="
            + _kind_name(e.unknown_kind)
            + " bytes=hex:"
            + _hex_of_bytes(e.raw)
        )
    if e.kind == EV_IGNORED:
        return "Ignored bytes=hex:" + _hex_of_bytes(e.raw)
    if e.kind == EV_FOREGROUND_COLOR:
        return _color_str("ForegroundColor", e)
    if e.kind == EV_BACKGROUND_COLOR:
        return _color_str("BackgroundColor", e)
    if e.kind == EV_CURSOR_COLOR:
        return _color_str("CursorColor", e)
    if e.kind == EV_CLIPBOARD:
        return (
            "Clipboard sel="
            + _field_str(e.selection)
            + " content="
            + _field_str(e.content)
        )
    if e.kind == EV_PROGRAM_STATUS_SUPPORT:
        return "ProgramStatusSupport"
    if e.kind == EV_PRIMARY_DA:
        return "DA1 params=" + _ints_str(e.params)
    if e.kind == EV_SECONDARY_DA:
        return "DA2 params=" + _ints_str(e.params)
    if e.kind == EV_TERTIARY_DA:
        return "DA3 unit=" + _field_str(e.unit_id)
    if e.kind == EV_TERMINAL_VERSION:
        return "TerminalVersion name=" + _field_str(e.name)
    if e.kind == EV_CAPABILITY:
        return "Capability content=" + _field_str(e.content)
    if e.kind == EV_MODE_REPORT:
        return (
            "ModeReport mode="
            + String(e.mode)
            + " value="
            + String(e.value)
            + " private="
            + _bool_str(e.mode_private)
        )
    if e.kind == EV_WINDOW_SIZE:
        return "WindowSize w=" + String(e.width) + " h=" + String(e.height)
    if e.kind == EV_PIXEL_SIZE:
        return "PixelSize w=" + String(e.width) + " h=" + String(e.height)
    if e.kind == EV_CELL_SIZE:
        return "CellSize w=" + String(e.width) + " h=" + String(e.height)
    if e.kind == EV_WINDOW_OP:
        return "WindowOp op=" + String(e.op) + " args=" + _ints_str(e.args)
    if e.kind == EV_KITTY_GRAPHICS:
        var out = String("KittyGraphics options=[")
        var i = 0
        while i < len(e.kitty_options):
            if i > 0:
                out += ","
            out += e.kitty_options[i][0]
            out += "="
            out += e.kitty_options[i][1]
            i += 1
        out += "] payload="
        return out + _field_str(String(unsafe_from_utf8=Span[UInt8](e.payload)))
    return "Unrendered:" + String(e.kind)


def describe_events(events: List[Event]) -> String:
    """One decode step: a single event renders itself, several render as
    Multi[...;...] like the golden's MultiEvent steps."""
    if len(events) == 0:
        return "None"
    if len(events) == 1:
        return describe_event(events[0])
    var out = String("Multi[")
    var i = 0
    while i < len(events):
        if i > 0:
            out += ";"
        out += describe_event(events[i])
        i += 1
    return out + "]"


def _slice_from(buf: List[UInt8], start: Int) -> List[UInt8]:
    var out = List[UInt8](capacity=len(buf) - start)
    var i = start
    while i < len(buf):
        out.append(buf[i])
        i += 1
    return out^


def _find_case(cases: List[W16Case], idx: Int) raises -> W16Case:
    for c in cases:
        if c.idx == idx:
            return c.copy()
    raise Error("case " + String(idx) + " not found")


def run_decode_case(c: W16Case) raises:
    """Drive the stateless decoder exactly as the golden generator did:
    one Decode step per iteration, consuming n bytes."""
    var d = ReplyDecoder()
    var buf = hex_to_bytes(c.input_hex)
    var step = 0
    while len(buf) > 0:
        var r = d.decode_step(buf)
        var n = r[0]
        var evs = r[1].copy()
        if step >= len(c.steps):
            raise Error("case " + String(c.idx) + ": unexpected extra decode step")
        var want = c.steps[step].copy()
        if n != want.n:
            raise Error(
                "case "
                + String(c.idx)
                + " step "
                + String(step)
                + ": n="
                + String(n)
                + " want "
                + String(want.n)
            )
        var got = describe_events(evs)
        if len(want.events) != 1:
            raise Error("case " + String(c.idx) + ": bad want shape")
        if got != want.events[0]:
            raise Error(
                "case "
                + String(c.idx)
                + " step "
                + String(step)
                + ": got "
                + got
                + " want "
                + want.events[0]
            )
        if n <= 0:
            raise Error("case " + String(c.idx) + ": zero-length decode step")
        buf = _slice_from(buf, n)
        step += 1
    if step != len(c.steps):
        raise Error(
            "case "
            + String(c.idx)
            + ": "
            + String(step)
            + " steps, want "
            + String(len(c.steps))
        )


def _compare_events(got: List[Event], want: List[String], ctx: String) raises:
    if len(got) != len(want):
        raise Error(
            ctx + ": " + String(len(got)) + " events, want " + String(len(want))
        )
    var i = 0
    while i < len(got):
        var g = describe_event(got[i])
        if g != want[i]:
            raise Error(ctx + ": got " + g + " want " + want[i])
        i += 1


def run_scan_case(c: W16Case) raises:
    """Scan the whole input unexpired; if bytes remain, scan the remainder
    with the timeout fired (exactly the golden harness). scan_panic marks
    an upstream crash: the fixed port must produce the same clamped
    n/events without panicking."""
    var sc = ReplyScanner()
    var buf = hex_to_bytes(c.input_hex)
    var ctx = "case " + String(c.idx) + " scan"
    var s1 = sc.scan(buf, False)
    if s1[0] != c.scan_n:
        raise Error(ctx + ": n=" + String(s1[0]) + " want " + String(c.scan_n))
    _compare_events(s1[1].copy(), c.scan_events, ctx)
    if c.scan_has_expired:
        var rest = _slice_from(buf, s1[0])
        var s2 = sc.scan(rest, True)
        if s2[0] != c.scan_expired_n:
            raise Error(
                ctx
                + " expired: n="
                + String(s2[0])
                + " want "
                + String(c.scan_expired_n)
            )
        _compare_events(s2[1].copy(), c.scan_expired_events, ctx + " expired")


def _run_reply_range(lo: Int, hi: Int) raises:
    var cases = w16_reply_cases()
    var idx = lo
    while idx <= hi:
        var c = _find_case(cases, idx)
        run_decode_case(c^)
        if not c.scan_deferred:
            run_scan_case(c)
        idx += 1


# ---------------------------------------------------------------------------
# TERM-085: OSC terminators and cancels
# ---------------------------------------------------------------------------


def test_w16_term_085_osc_terminators_and_cancels() raises:
    # C1 ST (78), 8-bit OSC introducer (79), CAN (80), SUB (81), ESC not
    # followed by '\' (82: Ignored then the following key press).
    _run_reply_range(78, 82)


# ---------------------------------------------------------------------------
# TERM-086: unterminated sequences wait, expiry emits Unknown
# ---------------------------------------------------------------------------


def test_w16_term_086_unterminated_wait_then_expiry() raises:
    # Empty-payload OSC 11 (63) plus the split_reads feed/timeout cases:
    # a partial CSI and an unterminated OSC wait, then flush as Unknown on
    # the timeout; a split OSC completes once the rest arrives (case 6).
    _run_reply_range(63, 63)
    var scan_cases = w16_scan_cases()
    for steps in scan_cases:
        var sc = ReplyScanner()
        var buf = List[UInt8]()
        for st in steps:
            var ctx = "scan step op=" + String(st.op)
            if st.op == W16_OP_FEED:
                var chunk = hex_to_bytes(st.bytes_hex)
                for b in chunk:
                    buf.append(b)
            var expired = st.op != W16_OP_FEED
            var sr = sc.scan(buf, expired)
            var raw_n = sr[0]
            # The golden harness clamps an over-reporting scan to the
            # buffer length and records n_exceeds_buffer; tui reproduces
            # the same over-report after surrogate recombination.
            var over = raw_n > len(buf)
            if over != st.n_exceeded:
                raise Error(
                    ctx
                    + ": over-report="
                    + String(over)
                    + " want marker="
                    + String(st.n_exceeded)
                )
            var n = raw_n
            if over:
                n = len(buf)
            if n != st.n:
                raise Error(ctx + ": n=" + String(n) + " want " + String(st.n))
            buf = _slice_from(buf, n)
            if _hex_of_bytes(buf) != st.buffered_hex:
                raise Error(
                    ctx
                    + ": buffered "
                    + _hex_of_bytes(buf)
                    + " want "
                    + st.buffered_hex
                )


# ---------------------------------------------------------------------------
# TERM-087: OSC 10/11/12 colour replies (XParseColor)
# ---------------------------------------------------------------------------


def test_w16_term_087_osc_colour_replies() raises:
    # rgb:/rgba:/#rgb/#rrggbb forms, single-digit components, unparseable
    # colours (nil event colour), and the lightness boundary greys.
    _run_reply_range(55, 65)


# ---------------------------------------------------------------------------
# TERM-088: colour events is_dark (nil counts as dark; D6 nil fix)
# ---------------------------------------------------------------------------


def test_w16_term_088_colour_events_is_dark() raises:
    var cases = w16_color_cases()
    if len(cases) < 30:
        raise Error("expected the full colour row set")
    for c in cases:
        var e = Event(
            kind=EV_FOREGROUND_COLOR + c.typ,
            has_color=c.has_color,
            color_r=c.r,
            color_g=c.g,
            color_b=c.b,
            color_a=c.a,
        )
        var ctx = "colour case " + c.name
        if e.is_dark() != c.is_dark:
            raise Error(
                ctx + ": is_dark=" + String(e.is_dark()) + " want " + String(c.is_dark)
            )
        if e.color_hex() != c.str:
            raise Error(ctx + ": str=" + e.color_hex() + " want " + c.str)
        # The nil rows are upstream panics (bg/cursor String(), cursor
        # IsDark); the fixed port returns dark and "" for every nil colour.
        if not c.has_color:
            assert_true(e.is_dark())
            assert_equal(e.color_hex(), "")


# ---------------------------------------------------------------------------
# TERM-089: OSC 52 clipboard
# ---------------------------------------------------------------------------


def test_w16_term_089_osc52_clipboard() raises:
    # System/primary selections, empty and malformed forms, bad base64
    # (raw content), multi-char selections.
    _run_reply_range(66, 72)


# ---------------------------------------------------------------------------
# TERM-090: OSC 7501 program status support
# ---------------------------------------------------------------------------


def test_w16_term_090_osc7501_program_status() raises:
    _run_reply_range(73, 75)


# ---------------------------------------------------------------------------
# TERM-091: unrecognized OSC -> UnknownOsc
# ---------------------------------------------------------------------------


def test_w16_term_091_unknown_osc() raises:
    # Empty payload (63), state=idle (75), title (76), iTerm (77).
    _run_reply_range(63, 63)
    _run_reply_range(75, 77)


# ---------------------------------------------------------------------------
# TERM-092: DA1 / DA2
# ---------------------------------------------------------------------------


def test_w16_term_092_da1_da2() raises:
    # Including the lone-prefix quirk (CSI ? c -> [0]) and ':'-sub-params.
    _run_reply_range(18, 24)


# ---------------------------------------------------------------------------
# TERM-093: DA3
# ---------------------------------------------------------------------------


def test_w16_term_093_da3() raises:
    # Hex unit ids, NUL ids, empty, invalid hex -> UnknownDcs.
    _run_reply_range(25, 28)


# ---------------------------------------------------------------------------
# TERM-094: XTVERSION
# ---------------------------------------------------------------------------


def test_w16_term_094_xtversion() raises:
    _run_reply_range(29, 31)


# ---------------------------------------------------------------------------
# TERM-095: XTGETTCAP
# ---------------------------------------------------------------------------


def test_w16_term_095_xtgettcap() raises:
    # name, name=value, several pairs, invalid responses (0 + r -> Unknown).
    _run_reply_range(32, 37)


# ---------------------------------------------------------------------------
# TERM-096: DECRPM
# ---------------------------------------------------------------------------


def test_w16_term_096_decrpm() raises:
    # DEC (private) and ANSI mode reports, no-value and modeless forms.
    _run_reply_range(38, 45)


# ---------------------------------------------------------------------------
# TERM-097: window ops
# ---------------------------------------------------------------------------


def test_w16_term_097_window_ops() raises:
    # Pixel/cell/window sizes, in-band 48, plain ops, missing params.
    _run_reply_range(46, 54)


# ---------------------------------------------------------------------------
# TERM-098: APC kitty graphics, PM, SOS
# ---------------------------------------------------------------------------


def test_w16_term_098_apc_kitty_graphics_pm_sos() raises:
    # Kitty graphics replies (options + payload, 8-bit APC), non-G APC, PM,
    # SOS, and unknown DCS with params.
    _run_reply_range(83, 90)


# ---------------------------------------------------------------------------
# TERM-099: Win32 input mode
# ---------------------------------------------------------------------------


def test_w16_term_099_win32_input_mode() raises:
    # All decode steps of every win32 golden case (press/release, control
    # key states, OEM keys, keypad, F keys, vkc == 0 text events, repeat
    # counts, surrogate halves; scan deferred on case 25 for W1.4).
    var cases = w16_win32_cases()
    if len(cases) != 27:
        raise Error("expected 27 win32 cases")
    for c in cases.copy():
        run_decode_case(c.copy())
        if not c.scan_deferred:
            run_scan_case(c.copy())


# ---------------------------------------------------------------------------
# TERM-100: unknown CSI/SS3/DCS, cancelled sequences
# ---------------------------------------------------------------------------


def test_w16_term_100_unknown_csi_ss3_dcs() raises:
    # Unknown CSI (91), SS3 (92), prefix-run CSI (93), unknown DCS (90),
    # DA3 invalid hex (27), XTGETTCAP 0+r (36), DECRPM-less (44), CSI t
    # without params (54).
    _run_reply_range(90, 93)


# ---------------------------------------------------------------------------
# D6: the upstream panics the goldens record are fixed
# ---------------------------------------------------------------------------


def test_w16_d6_upstream_panics_fixed() raises:
    # Case 94: a CSI with 33 parameters crashed the upstream scanner (index
    # out of range). The fixed port decodes it as a raw Unknown (waiting)
    # and the scanner returns the same clamped result without panicking.
    var cases = w16_reply_cases()
    var c = _find_case(cases, 94)
    assert_true(c.scan_panic)
    run_decode_case(c)
    run_scan_case(c)

    # The nil-colour String()/IsDark() panics are covered by the nil rows
    # of test_w16_term_088_colour_events_is_dark.

    # Extra guard: >32-param CSIs of every shape stay panic-free.
    var d = ReplyDecoder()
    var buf = hex_to_bytes(c.input_hex)
    var total = 0
    while len(buf) > 0:
        var r = d.decode_step(buf)
        if r[0] <= 0:
            raise Error("stuck decode")
        buf = _slice_from(buf, r[0])
        total += r[0]
    var want_total = c.input_hex.byte_length() // 2
    assert_equal(total, want_total)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
