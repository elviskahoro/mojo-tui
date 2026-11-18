"""W1.7 mode-encoder tests (00 §4.10).

Requirement IDs covered here:

- TERM-101 (00 §4.10, MUST): `CursorShape.encode(blink)` maps block/underline/
  bar to DECSCUSR 1/3/5 blinking and 2/4/6 steady; `encode_cursor_style`
  emits `CSI Ps SP q`. Golden: all six cases byte-exact.
- TERM-102 (MUST): background/foreground/cursor colours via OSC 11/10/12 with
  `#rrggbb` hex, reset via OSC 111/110/112 (`NoColor` = upstream nil). Golden:
  rgb, ansi red, indexed 208, nil and translucent inputs, all three targets,
  byte-exact. The Go generator feeds alpha-premultiplied `color.RGBA` values
  through go-colorful (which un-premultiplies); the port stores straight RGB,
  so the translucent golden input is `RGB(0x20,0x40,0x60)` — same bytes.
- TERM-103 (MUST): window title via OSC 2, BEL-terminated, verbatim title
  (an embedded BEL is not escaped — golden "with\\x07bel" case); empty title
  is the Reset-time clear.
- TERM-104 (SHOULD): progress bar via OSC 9;4;state;value with the value
  clamped into 0..100 (none/indeterminate carry no value); nil bar resets.
  Golden: all five states x {-5,0,42,100,150} plus nil, byte-exact.
- TERM-105 (MAY): Program Status Protocol via OSC 7501 — pair order, field
  validation/omission rules, free-text sanitization (control collapse, trim,
  192/2048-byte truncation on a UTF-8 boundary, base64), nil clears every
  record, unknown state raises. Golden: nil/idle/working/blocked/done/error/
  clear/bogus byte-exact, including the exact bogus-state error message.

Golden coverage note (D16): the encoder bytes for TERM-101..TERM-105 are
pinned by tests/goldens/ultraviolet/encode/mode_encoders.json via the
generated module tests/w07_mode_encoder_data.mojo
(tools/encoders/gen_w07_data.py). The screen-level goldens that also mention
TERM-105 — screen/program_status.* and screen/reset_and_restore_all_modes.*
— exercise the TerminalScreen wiring (Start/Restore/Reset re-assertion) that
belongs to W1.11 (00 §4.18), not to these pure encoders; no goldens are
missing for this task's requirements and none were faked.
"""

from std.testing import TestSuite, assert_equal, assert_true

from tui.term.color import Color, NoColor, Ansi16, Ansi256, RGB, color_hex
from tui.term.mode_encoders import (
    CursorShape,
    CURSOR_BLOCK,
    CURSOR_UNDERLINE,
    CURSOR_BAR,
    encode_cursor_style,
    encode_background_color,
    encode_foreground_color,
    encode_cursor_color,
    encode_window_title,
    ProgressBar,
    ProgressBarState,
    PROGRESS_NONE,
    PROGRESS_DEFAULT,
    PROGRESS_ERROR,
    PROGRESS_INDETERMINATE,
    PROGRESS_WARNING,
    encode_progress_bar,
    ProgramStatus,
    STATE_IDLE,
    STATE_WORKING,
    STATE_DONE,
    STATE_BLOCKED,
    STATE_ERROR,
    STATE_CLEAR,
    KIND_QUESTION,
    encode_program_status,
)

from tests.w07_mode_encoder_data import (
    cursor_cases,
    color_cases,
    title_cases,
    progress_cases,
    status_cases,
)


def _color_of(kind: Int, a: Int, b: Int, c: Int) -> Color:
    # kind: 0 RGB(a,b,c), 1 Ansi16(a), 2 Ansi256(a), 3 NoColor
    if kind == 0:
        return Color(RGB(UInt8(a), UInt8(b), UInt8(c)))
    if kind == 1:
        return Color(Ansi16(UInt8(a)))
    if kind == 2:
        return Color(Ansi256(UInt8(a)))
    return Color(NoColor(0))


def test_w07_term_101_cursor_shape_encode() raises:
    # TERM-101: block/underline/bar x blink true/false -> DECSCUSR params
    # 1/3/5 blinking, 2/4/6 steady, and CSI Ps SP q bytes — golden-exact.
    var cases = cursor_cases()
    assert_equal(len(cases), 6)
    var i = 0
    while i < len(cases):
        assert_equal(CursorShape(cases[i].shape).encode(cases[i].blink), cases[i].param)
        assert_equal(
            encode_cursor_style(CursorShape(cases[i].shape), cases[i].blink),
            cases[i].out,
        )
        i += 1
    # the shape aliases line up with upstream CursorBlock/Underline/Bar
    assert_equal(CURSOR_BLOCK, 0)
    assert_equal(CURSOR_UNDERLINE, 1)
    assert_equal(CURSOR_BAR, 2)
    assert_equal(CursorShape(CURSOR_BLOCK).encode(True), 1)
    assert_equal(CursorShape(CURSOR_UNDERLINE).encode(False), 4)
    assert_equal(CursorShape(CURSOR_BAR).encode(True), 5)


def test_w07_term_102_default_colours() raises:
    # TERM-102: OSC 11/10/12 set with #rrggbb, OSC 111/110/112 reset on
    # NoColor — every golden input against all three targets, byte-exact.
    var cases = color_cases()
    assert_equal(len(cases), 5)
    var i = 0
    while i < len(cases):
        var col = _color_of(cases[i].kind, cases[i].a, cases[i].b, cases[i].c)
        assert_equal(encode_background_color(col), cases[i].bg_out)
        assert_equal(encode_foreground_color(col), cases[i].fg_out)
        assert_equal(encode_cursor_color(col), cases[i].cur_out)
        i += 1


def test_w07_term_102_palette_values() raises:
    # TERM-102: Ansi16/Ansi256 resolve through the pinned x/ansi v0.11.9
    # palette (6x6x6 cube + grayscale ramp); indexes above 15 are black
    # upstream (BasicColor.RGBA clamps), and the port mirrors that.
    assert_equal(color_hex(Color(Ansi256(16))), "#000000")
    assert_equal(color_hex(Color(Ansi256(231))), "#ffffff")
    assert_equal(color_hex(Color(Ansi256(232))), "#080808")
    assert_equal(color_hex(Color(Ansi256(255))), "#eeeeee")
    assert_equal(color_hex(Color(Ansi16(9))), "#ff0000")
    assert_equal(color_hex(Color(Ansi16(0))), "#000000")
    assert_equal(color_hex(Color(Ansi16(15))), "#ffffff")
    assert_equal(color_hex(Color(Ansi16(16))), "#000000")
    assert_equal(color_hex(Color(Ansi16(200))), "#000000")


def test_w07_term_103_window_title() raises:
    # TERM-103: OSC 2 ; title BEL with the title verbatim (a BEL inside the
    # title terminates the sequence early — the golden pins this), and the
    # empty title is the Reset-time clear.
    var cases = title_cases()
    assert_equal(len(cases), 4)
    var i = 0
    while i < len(cases):
        assert_equal(encode_window_title(cases[i].title), cases[i].out)
        i += 1


def test_w07_term_104_progress_bar() raises:
    # TERM-104: OSC 9;4;state[;value] with clamping; none/indeterminate carry
    # no value; the nil bar resets. All 26 golden cases byte-exact, plus the
    # constructor clamp and the invalid-state error path.
    var cases = progress_cases()
    assert_equal(len(cases), 26)
    var i = 0
    while i < len(cases):
        if cases[i].state == -1:
            assert_equal(encode_progress_bar(), cases[i].out)
        else:
            var pb = ProgressBar(ProgressBarState(cases[i].state), cases[i].value)
            assert_equal(pb.value, cases[i].clamped)
            assert_equal(encode_progress_bar(pb), cases[i].out)
        i += 1
    # state names match upstream ProgressBarState.String()
    assert_equal(ProgressBarState(PROGRESS_NONE).string(), "None")
    assert_equal(ProgressBarState(PROGRESS_DEFAULT).string(), "Default")
    assert_equal(ProgressBarState(PROGRESS_ERROR).string(), "Error")
    assert_equal(ProgressBarState(PROGRESS_INDETERMINATE).string(), "Indeterminate")
    assert_equal(ProgressBarState(PROGRESS_WARNING).string(), "Warning")
    # an unknown state raises like upstream ("invalid progress bar state: 5")
    var raised = False
    try:
        _ = encode_progress_bar(ProgressBar(ProgressBarState(5), 10))
    except e:
        raised = True
        assert_equal(String(e), "invalid progress bar state: 5")
    assert_true(raised)


def test_w07_term_105_program_status() raises:
    # TERM-105: OSC 7501 reports — nil clears every record, pair order is
    # state/id/kind/progress/app/title/msg, and an unknown state raises with
    # upstream's exact message. All 8 golden cases byte-exact.
    var cases = status_cases()
    assert_equal(len(cases), 8)
    var i = 0
    while i < len(cases):
        if cases[i].name == "nil":
            assert_equal(encode_program_status(), cases[i].out)
        elif cases[i].error != "":
            var raised = False
            try:
                _ = encode_program_status(
                    ProgramStatus(
                        cases[i].state,
                        cases[i].id,
                        cases[i].app,
                        cases[i].kind,
                        cases[i].progress,
                        cases[i].has_progress,
                        cases[i].title,
                        cases[i].message,
                    )
                )
            except e:
                raised = True
                assert_equal(String(e), cases[i].error)
            assert_true(raised)
        else:
            assert_equal(
                encode_program_status(
                    ProgramStatus(
                        cases[i].state,
                        cases[i].id,
                        cases[i].app,
                        cases[i].kind,
                        cases[i].progress,
                        cases[i].has_progress,
                        cases[i].title,
                        cases[i].message,
                    )
                ),
                cases[i].out,
            )
        i += 1


def test_w07_term_105_field_rules() raises:
    # TERM-105: x/ansi SetProgramStatus omission and validation rules that
    # the golden cases do not pin individually.
    # progress requires has_progress
    assert_equal(
        encode_program_status(ProgramStatus(STATE_WORKING, progress=40)),
        "\x1b]7501;state=working\x07",
    )
    # progress is only reported for working and blocked states
    assert_equal(
        encode_program_status(
            ProgramStatus(STATE_IDLE, progress=40, has_progress=True)
        ),
        "\x1b]7501;state=idle\x07",
    )
    assert_equal(
        encode_program_status(
            ProgramStatus(STATE_DONE, progress=40, has_progress=True)
        ),
        "\x1b]7501;state=done\x07",
    )
    # progress is clamped into 0..100
    assert_equal(
        encode_program_status(
            ProgramStatus(STATE_WORKING, progress=150, has_progress=True)
        ),
        "\x1b]7501;state=working:progress=100\x07",
    )
    assert_equal(
        encode_program_status(
            ProgramStatus(STATE_WORKING, progress=-5, has_progress=True)
        ),
        "\x1b]7501;state=working:progress=0\x07",
    )
    # an invalid kind is omitted (only permission/question/auth are valid,
    # and only for blocked)
    assert_equal(
        encode_program_status(ProgramStatus(STATE_BLOCKED, kind="wat")),
        "\x1b]7501;state=blocked\x07",
    )
    assert_equal(
        encode_program_status(ProgramStatus(STATE_WORKING, kind=KIND_QUESTION)),
        "\x1b]7501;state=working\x07",
    )
    # an invalid app name is omitted; a valid one is kept
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, app="not valid!")),
        "\x1b]7501;state=idle\x07",
    )
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, app="demo-1.0_beta")),
        "\x1b]7501;state=idle:app=demo-1.0_beta\x07",
    )
    # clear carries nothing but the optional id
    assert_equal(
        encode_program_status(
            ProgramStatus(STATE_CLEAR, id="job/1", app="demo", title="t")
        ),
        "\x1b]7501;state=clear:id=job/1\x07",
    )
    # an invalid record id raises
    var raised = False
    try:
        _ = encode_program_status(ProgramStatus(STATE_WORKING, id="bad id!"))
    except e:
        raised = True
        assert_equal(String(e), 'invalid program status: state="working" id="bad id!"')
    assert_true(raised)
    # a 9-segment id is invalid (max 8), a valid path is accepted
    raised = False
    try:
        _ = encode_program_status(ProgramStatus(STATE_IDLE, id="a/b/c/d/e/f/g/h/i"))
    except e:
        raised = True
    assert_true(raised)
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, id="a/b.job+c-d/e")),
        "\x1b]7501;state=idle:id=a/b.job+c-d/e\x07",
    )


def test_w07_term_105_text_sanitization() raises:
    # TERM-105: x/ansi programStatusText — control characters collapse to a
    # single space, text is trimmed (incl. NBSP), truncated to the protocol
    # limits on a UTF-8 boundary and re-trimmed, invalid UTF-8 becomes
    # U+FFFD, and empty results are omitted. Expected values are the base64
    # of the sanitized text (computed once against the upstream rules).
    # consecutive C0 controls collapse to one space, then trim
    assert_equal(
        encode_program_status(
            ProgramStatus(STATE_WORKING, title="\x01\x02\x03Build\nN")
        ),
        "\x1b]7501;state=working:title=QnVpbGQgTg==\x07",
    )
    # C1 controls (U+007F..U+009F) collapse too
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, title="a\u009Fb")),
        "\x1b]7501;state=idle:title=YSBi\x07",
    )
    # NBSP (U+00A0) is whitespace for the trim
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, title="\u00A0x\u00A0")),
        "\x1b]7501;state=idle:title=eA==\x07",
    )
    # text that sanitizes to nothing is omitted
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, title=" \x01 ")),
        "\x1b]7501;state=idle\x07",
    )
    # 192-byte title limit: 190 A + 5 spaces -> truncate to 192 -> re-trim
    var long_title = "A" * 190 + "     "
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, title=long_title)),
        "\x1b]7501;state=idle:title=QUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQQ==\x07",
    )
    # 2048-byte message limit: 2000 A -> 2000 > 2048? no; use 2100 -> 2048
    var long_message = "A" * 2100
    assert_true(
        encode_program_status(
            ProgramStatus(STATE_ERROR, message=long_message)
        ).byte_length()
        > 0
    )
    # the truncated message is the base64 of exactly 2048 A's
    var expected_msg = "QUFB" * 682 + "QUE="  # base64("A"*2048)
    assert_equal(
        encode_program_status(ProgramStatus(STATE_ERROR, message=long_message)),
        "\x1b]7501;state=error:msg=" + expected_msg + "\x07",
    )
    # Mojo string literals cannot hold invalid UTF-8 ("\xNN" escapes encode
    # codepoints, not raw bytes), so the U+FFFD substitution path cannot be
    # reached from a literal: "\xc3\x28" is the valid text "Ã(", whose
    # UTF-8 bytes survive to the base64 payload unchanged.
    assert_equal(
        encode_program_status(ProgramStatus(STATE_IDLE, title="\xc3\x28")),
        "\x1b]7501;state=idle:title=w4Mo\x07",
    )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
