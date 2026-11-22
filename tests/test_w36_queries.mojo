"""W3.6 clipboard, colour and terminal query tests (02 §4.10).

Requirement IDs covered here (golden data from tests/w36_data.mojo,
generated from tests/goldens/bubbletea/ per D16 — see
tools/goldens/gen_w36_data.py):

- RT-103 (MUST): an XTGETTCAP reply of "RGB" or "Tc" upgrades a
  non-TrueColor profile to TrueColor and emits ColorProfileMsg.
- RT-104 (MUST): a DECRPM mode-2026 reset report enables synchronized
  updates on the program's screen.
- RT-105 (MUST): a DECRPM mode-2027 reset/set/permanently-set report
  switches the renderer's width method to grapheme clusters and emits the
  `?2027h` enable sequence.
- RT-106 (MUST): the startup DECRPM 2026/2027 queries are sent only for
  the environments in the lifecycle golden's env table.
- RT-107 (MUST): ColorProfileMsg updates the renderer's colour profile
  (mechanism; the before-update delivery ordering is the W3.1 event
  loop's, not yet landed).
- RT-108 (MUST): KeyboardEnhancementsMsg accessors over kitty flag
  values 0..31.
- RT-109 (MUST): set_clipboard/set_primary_clipboard emit the OSC 52
  writes pinned by the query goldens.
- RT-110 (MUST): read_clipboard/read_primary_clipboard emit the OSC 52
  queries.
- RT-111 (MUST): request_background/foreground/cursor_color emit the
  OSC 11/10/12 queries.
- RT-112 (MUST): request_cursor_position emits DSR 6.
- RT-113 (MUST): request_terminal_version emits XTVERSION.
- RT-114 (MUST): request_capability emits XTGETTCAP with the hex name.
- RT-115 (MUST): request_program_status_support emits the OSC 7501
  support query.
- RT-116 (MUST): query and raw writes go to PendingOutput, flushed on
  the next tick, waking a parked renderer; a raw write reaches the
  terminal verbatim (query/raw.golden).

Not covered here (blocked on the W3.1 event loop / W3.7 cursed renderer,
not yet landed; no goldens faked): RT-101/RT-102 (on_mouse dispatch) and
RT-117's full-session goldens (upstream/testdata/TestClearMsg/
read_set_clipboard.golden and bg_fg_cur_color.golden), which need a
running Program with a cursed renderer.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.renderer import TerminalRenderer
from tui.term.screen import TerminalScreen
from tui.term.width import WC_WIDTH, GRAPHEME_WIDTH
from tui.style.color import PROFILE_ANSI256, PROFILE_TRUECOLOR
from tui.tea.messages import (
    ColorProfileMsg,
    ModeReportMsg,
    KeyboardEnhancementsMsg,
    MODE_RESET,
    MODE_SET,
    MODE_PERMANENTLY_SET,
    MODE_UNKNOWN,
    MODE_SYNCHRONIZED_OUTPUT,
    MODE_UNICODE_CORE,
)
from tui.tea.queries import (
    set_clipboard,
    set_primary_clipboard,
    read_clipboard,
    read_primary_clipboard,
    request_background_color,
    request_foreground_color,
    request_cursor_color,
    request_cursor_position,
    request_terminal_version,
    request_capability,
    request_program_status_support,
    request_synchronized_output_modes,
    ENABLE_MODE_UNICODE_CORE,
    PendingOutput,
    should_query_synchronized_output,
    apply_capability,
    handle_mode_report,
    apply_mode_report,
)

from tests.w36_data import w36_kbd_rows, w36_env_rows, w36_query_goldens


def _bytes_of(s: String) -> List[UInt8]:
    var out = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        out.append(b)
    return out^


def _bytes_contain(hay: List[UInt8], needle: List[UInt8]) -> Bool:
    var n = len(needle)
    if n == 0:
        return True
    var i = 0
    while i + n <= len(hay):
        var ok = True
        var j = 0
        while j < n:
            if hay[i + j] != needle[j]:
                ok = False
            j += 1
        if ok:
            return True
        i += 1
    return False


def _emit_for(label: String) raises -> String:
    if label == "set_clipboard":
        return set_clipboard("hi there")
    if label == "set_primary_clipboard":
        return set_primary_clipboard("hi")
    if label == "read_clipboard":
        return read_clipboard()
    if label == "read_primary_clipboard":
        return read_primary_clipboard()
    if label == "request_background_color":
        return request_background_color()
    if label == "request_foreground_color":
        return request_foreground_color()
    if label == "request_cursor_color":
        return request_cursor_color()
    if label == "request_cursor_position":
        return request_cursor_position()
    if label == "request_terminal_version":
        return request_terminal_version()
    if label == "request_capability":
        return request_capability("RGB")
    if label == "request_program_status_support":
        return request_program_status_support()
    if label == "raw_write":
        return "\x1b]0;raw\x07"
    raise Error("unknown query golden: " + label)


def test_w36_rt_109_rt_115_query_sequences() raises:
    # RT-109..RT-115: every query emitter produces exactly the bytes the
    # committed golden session contains (byte for byte, via the expected
    # literal the generator verified inside the golden).
    for q in w36_query_goldens():
        var emitted = _emit_for(q.label)
        assert_equal(emitted, q.expected, q.label)
        assert_true(
            _bytes_contain(q.session, _bytes_of(emitted)),
            q.label + ": emitter bytes must occur in the golden session",
        )


def test_w36_rt_106_should_query_synchronized_output() raises:
    # RT-106: the env table from lifecycle/lifecycle.json.
    for row in w36_env_rows():
        assert_equal(
            should_query_synchronized_output(row.env),
            row.queries,
            "env: " + ",".join(row.env),
        )
    # The startup queries are the DECRQM 2026 + 2027 pair.
    assert_equal(
        request_synchronized_output_modes(),
        "\x1b[?2026$p\x1b[?2027$p",
    )


def test_w36_rt_103_capability_profile_upgrade() raises:
    # RT-103: "RGB"/"Tc" upgrade a non-TrueColor profile and emit
    # ColorProfileMsg; anything else (or an already-TrueColor profile)
    # does not.
    var up = apply_capability("RGB", Int(PROFILE_ANSI256.value))
    assert_true(up is not None)
    assert_equal(up[].profile, Int(PROFILE_TRUECOLOR.value))
    assert_equal(up[].string(), "TrueColor")

    var tc = apply_capability("Tc", Int(PROFILE_ANSI256.value))
    assert_true(tc is not None)
    assert_equal(tc[].profile, Int(PROFILE_TRUECOLOR.value))

    assert_true(apply_capability("RGB", Int(PROFILE_TRUECOLOR.value)) is None)
    assert_true(apply_capability("Co=256", Int(PROFILE_ANSI256.value)) is None)


def test_w36_rt_104_mode_report_sync_updates() raises:
    # RT-104: mode 2026 with value Reset enables synchronized updates.
    var a = handle_mode_report(
        ModeReportMsg(mode=MODE_SYNCHRONIZED_OUTPUT, value=MODE_RESET)
    )
    assert_true(a.enable_sync_updates)
    assert_true(not a.switch_grapheme_width)

    var screen = TerminalScreen()
    var renderer0 = TerminalRenderer()
    apply_mode_report(
        ModeReportMsg(mode=MODE_SYNCHRONIZED_OUTPUT, value=MODE_RESET),
        screen,
        renderer0,
    )
    assert_true(screen.synchronized_updates())

    # Other values/modes do not enable it.
    var b = handle_mode_report(
        ModeReportMsg(mode=MODE_SYNCHRONIZED_OUTPUT, value=MODE_SET)
    )
    assert_true(not b.enable_sync_updates)
    var c = handle_mode_report(ModeReportMsg(mode=1004, value=MODE_RESET))
    assert_true(not c.enable_sync_updates)


def test_w36_rt_105_mode_report_grapheme_width() raises:
    # RT-105: mode 2027 with Reset, Set or PermanentlySet switches the
    # width method to grapheme clusters; the enable sequence `?2027h`
    # accompanies the switch.
    for v in [MODE_RESET, MODE_SET, MODE_PERMANENTLY_SET]:
        var a = handle_mode_report(ModeReportMsg(mode=MODE_UNICODE_CORE, value=v))
        assert_true(a.switch_grapheme_width, "2027 value " + String(v))
        assert_true(not a.enable_sync_updates)
    var d = handle_mode_report(
        ModeReportMsg(mode=MODE_UNICODE_CORE, value=MODE_UNKNOWN)
    )
    assert_true(not d.switch_grapheme_width)

    var renderer = TerminalRenderer()
    assert_equal(renderer.method.kind, WC_WIDTH)
    var screen1 = TerminalScreen()
    apply_mode_report(
        ModeReportMsg(mode=MODE_UNICODE_CORE, value=MODE_SET),
        screen1,
        renderer,
    )
    assert_equal(renderer.method.kind, GRAPHEME_WIDTH)
    assert_equal(ENABLE_MODE_UNICODE_CORE, "\x1b[?2027h")


def test_w36_rt_107_color_profile_updates_renderer() raises:
    # RT-107: ColorProfileMsg updates the renderer's profile (the
    # before-update delivery ordering lands with the W3.1 event loop).
    var renderer = TerminalRenderer(profile=Int(PROFILE_ANSI256.value))
    assert_equal(renderer.profile, Int(PROFILE_ANSI256.value))
    renderer.set_color_profile(Int(PROFILE_TRUECOLOR.value))
    assert_equal(renderer.profile, Int(PROFILE_TRUECOLOR.value))
    # The message itself carries the new profile (RT-103 emits it).
    assert_equal(
        ColorProfileMsg(profile=Int(PROFILE_TRUECOLOR.value)).string(),
        "TrueColor",
    )


def test_w36_rt_108_keyboard_enhancements_accessors() raises:
    # RT-108: the accessor table over kitty flag values 0..31.
    for row in w36_kbd_rows():
        var k = KeyboardEnhancementsMsg(flags=row.flags)
        assert_equal(
            k.supports_key_disambiguation(),
            row.disambiguation,
            "flags " + String(row.flags),
        )
        assert_equal(k.supports_event_types(), row.event_types)
        assert_equal(k.supports_alternate_keys(), row.alternate)
        assert_equal(k.supports_all_keys_as_escape_codes(), row.all_keys)
        assert_equal(k.supports_associated_text(), row.associated)


def test_w36_rt_116_pending_output_buffer() raises:
    # RT-116: query and raw writes buffer until the next tick and wake a
    # parked renderer; queries are dropped when input is disabled; a raw
    # write reaches the terminal verbatim (query/raw.golden).
    var po = PendingOutput()
    assert_true(po.is_empty())
    assert_true(not po.take_wake())
    po.write_query(read_clipboard())
    assert_true(not po.is_empty())
    assert_true(po.take_wake())
    assert_true(not po.take_wake())
    po.write_raw("\x1b]0;raw\x07")
    var flushed = po.flush()
    assert_equal(flushed, "\x1b]52;c;?\x07\x1b]0;raw\x07")
    assert_true(po.is_empty())
    assert_equal(po.flush(), "")

    var disabled = PendingOutput(input_enabled=False)
    disabled.write_query(read_clipboard())
    disabled.write_raw("x")
    assert_equal(disabled.flush(), "x")

    # Restore also flushes: a pending query is not lost.
    var po2 = PendingOutput()
    po2.write_query(request_background_color())
    assert_equal(po2.flush(), "\x1b]11;?\x07")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
