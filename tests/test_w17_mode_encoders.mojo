"""W1.1/W1.7 mode-encoder tests (00 §4.10; TERM-101..TERM-104, TERM-066,
TERM-067, TERM-074, TERM-075, TERM-082).

Golden source: tests/goldens/ultraviolet/encode/mode_encoders.json (byte
exact, D16). TERM-105's TerminalScreen lifecycle half (restored on Start,
not reset on Stop) needs TerminalScreen (W1.11) and is covered by
tests/goldens/ultraviolet/screen/program_status.golden later.
"""

from std.testing import TestSuite, assert_equal, assert_true
from std.collections import List, Optional

from tests.goldens import parse_json_file

from tui.style.color import BasicColor, Color, IndexedColor, RGBAColor, RGBColor
from tui.term.encode import (
    CURSOR_BAR,
    CURSOR_BLOCK,
    CURSOR_UNDERLINE,
    KeyboardEnhancements,
    MouseEncoding,
    MouseMode,
    MOUSE_ENCODING_LEGACY,
    MOUSE_MODE_MOTION,
    MOUSE_MODE_NONE,
    ProgressBar,
    ProgramStatus,
    encode_background_color,
    encode_bracketed_paste,
    encode_cursor_color,
    encode_cursor_shape,
    encode_cursor_style,
    encode_foreground_color,
    encode_keyboard_enhancements,
    encode_mouse_encoding,
    encode_mouse_mode,
    encode_progress_bar,
    encode_program_status,
    encode_window_title,
    keyboard_enhancements_flags,
    new_keyboard_enhancements,
    new_progress_bar,
    progress_state_name,
    set_program_status,
)


def _color_for_name(name: String) -> Optional[Color]:
    # Mirrors the golden generator's inputs (gen/cmd/ultraviolet/screen.go).
    if "rgba" in name:
        return Optional[Color](Color(RGBAColor(0x10, 0x20, 0x30, 0x80)))
    if "rgb" in name:
        return Optional[Color](Color(RGBColor(0x22, 0x22, 0x22)))
    if "ansi red" in name:
        return Optional[Color](Color(BasicColor(1)))
    if "indexed 208" in name:
        return Optional[Color](Color(IndexedColor(208)))
    return Optional[Color](None)


def _atoi(s: String) raises -> Int:
    var out = 0
    var neg = False
    var b = List[UInt8]()
    for x in s.bytes():
        b.append(x)
    var i = 0
    if len(b) > 0 and b[0] == UInt8(ord("-")):
        neg = True
        i = 1
    while i < len(b):
        out = out * 10 + Int(b[i] - UInt8(ord("0")))
        i += 1
    if neg:
        return -out
    return out


def _status_for_name(name: String) -> Optional[ProgramStatus]:
    if "nil" in name:
        return Optional[ProgramStatus](None)
    if "idle" in name:
        return Optional[ProgramStatus](
            ProgramStatus("idle", "", "", "", 0, False, "", "")
        )
    if "working" in name:
        return Optional[ProgramStatus](
            ProgramStatus("working", "", "demo", "", 40, True, "Build", "compiling")
        )
    if "blocked" in name:
        return Optional[ProgramStatus](
            ProgramStatus("blocked", "job/1", "", "question", 0, False, "", "")
        )
    if "done" in name:
        return Optional[ProgramStatus](
            ProgramStatus("done", "", "", "", 0, False, "", "")
        )
    if "error" in name:
        return Optional[ProgramStatus](
            ProgramStatus("error", "", "", "", 0, False, "", "boom; with=chars")
        )
    if "clear" in name:
        return Optional[ProgramStatus](
            ProgramStatus("clear", "job/1", "", "", 0, False, "", "")
        )
    return Optional[ProgramStatus](
        ProgramStatus("bogus", "", "", "", 0, False, "", "")
    )


def test_w17_mode_encoders_golden() raises:
    # TERM-101..TERM-104 (+ TERM-066/067/074/075/082 encode halves) against
    # the committed golden, byte for byte.
    var doc = parse_json_file("tests/goldens/ultraviolet/encode/mode_encoders.json")
    var bad = 0
    var n = 0
    for entry in doc["cases"].elements():
        var name = entry["name"].to_string()
        var result = entry["result"]
        var got: String
        if name.startswith("CursorShape.Encode"):
            var shape = CURSOR_BLOCK
            if "underline" in name:
                shape = CURSOR_UNDERLINE
            elif "bar" in name:
                shape = CURSOR_BAR
            var blink = "blink=true" in name
            assert_equal(
                encode_cursor_shape(shape, blink),
                result["param"].to_int(),
            )
            got = encode_cursor_style(shape, blink)
            if got != result["encode_cursor_style"]["out"].to_string():
                bad += 1
            n += 1
            continue
        if name.startswith("EncodeBackgroundColor"):
            got = encode_background_color(_color_for_name(name))
        elif name.startswith("EncodeForegroundColor"):
            got = encode_foreground_color(_color_for_name(name))
        elif name.startswith("EncodeCursorColor"):
            got = encode_cursor_color(_color_for_name(name))
        elif name.startswith("EncodeBracketedPaste"):
            got = encode_bracketed_paste("true" in name)
        elif name.startswith("EncodeMouseMode"):
            var m = MOUSE_MODE_NONE
            if "press" in name:
                m = MouseMode(1)
            elif "click" in name:
                m = MouseMode(2)
            elif "drag" in name:
                m = MouseMode(3)
            elif "motion" in name:
                m = MOUSE_MODE_MOTION
            got = encode_mouse_mode(m)
        elif name.startswith("EncodeMouseEncoding"):
            var e = MOUSE_ENCODING_LEGACY
            if "sgr-pixel" in name:
                e = MouseEncoding(2)
            elif "sgr" in name:
                e = MouseEncoding(1)
            got = encode_mouse_encoding(e)
        elif name.startswith("EncodeProgressBar"):
            if "nil" in name:
                got = encode_progress_bar(Optional[ProgressBar](None))
            else:
                var st = UInt8(0)
                if "Default" in name:
                    st = UInt8(1)
                elif "Error" in name:
                    st = UInt8(2)
                elif "Indeterminate" in name:
                    st = UInt8(3)
                elif "Warning" in name:
                    st = UInt8(4)
                var v = _atoi(String(name[byte=name.rfind(" ") + 1 :]))
                var pb = new_progress_bar(st, v)
                assert_equal(pb.value, result["clamped_value"].to_int())
                got = encode_progress_bar(Optional[ProgressBar](pb))
        elif name.startswith("EncodeProgramStatus"):
            var ps = _status_for_name(name)
            if "bogus" in name:
                var raised = False
                try:
                    _ = encode_program_status(ps)
                except e:
                    raised = True
                    assert_equal(
                        String(e), result["error"].to_string()
                    )
                assert_true(raised)
                n += 1
                continue
            got = encode_program_status(ps)
        elif name.startswith("EncodeKeyboardEnhancements"):
            if "nil" in name:
                got = encode_keyboard_enhancements(
                    Optional[KeyboardEnhancements](None)
                )
            else:
                var open = name.rfind("(")
                var close = name.rfind(")")
                var f = _atoi(String(name[byte=open + 1 : close]))
                got = encode_keyboard_enhancements(
                    Optional[KeyboardEnhancements](
                        new_keyboard_enhancements(f)
                    )
                )
        elif name.startswith("EncodeWindowTitle"):
            var title = String(name[byte=18 :])
            if title == "withbel":
                title = "with\x07bel"
            got = encode_window_title(title)
        else:
            bad += 1
            continue
        var want = result["out"]
        var want_str: String
        if want.is_string():
            want_str = want.to_string()
        else:
            want_str = want["out"].to_string()
        if got != want_str:
            print("mismatch:", name, repr(got), repr(want_str))
            bad += 1
        n += 1
    assert_equal(n, 74)
    assert_equal(bad, 0)


def test_w17_term_101_cursor_shapes() raises:
    # TERM-101: block/underline/bar -> DECSCUSR 1/3/5 blinking, 2/4/6 steady.
    assert_equal(encode_cursor_shape(CURSOR_BLOCK, True), 1)
    assert_equal(encode_cursor_shape(CURSOR_BLOCK, False), 2)
    assert_equal(encode_cursor_shape(CURSOR_UNDERLINE, True), 3)
    assert_equal(encode_cursor_shape(CURSOR_UNDERLINE, False), 4)
    assert_equal(encode_cursor_shape(CURSOR_BAR, True), 5)
    assert_equal(encode_cursor_shape(CURSOR_BAR, False), 6)


def test_w17_term_066_keyboard_enhancements_flags() raises:
    # TERM-066: flags() maps 1/2/4/8/16; NewKeyboardEnhancements(flags<=0)
    # is empty and only reads bits 1 and 2.
    assert_equal(
        keyboard_enhancements_flags(
            KeyboardEnhancements(True, False, False, False, False)
        ),
        1,
    )
    assert_equal(
        keyboard_enhancements_flags(
            KeyboardEnhancements(False, True, False, False, False)
        ),
        2,
    )
    assert_equal(
        keyboard_enhancements_flags(
            KeyboardEnhancements(False, False, True, False, False)
        ),
        4,
    )
    assert_equal(
        keyboard_enhancements_flags(
            KeyboardEnhancements(False, False, False, True, False)
        ),
        8,
    )
    assert_equal(
        keyboard_enhancements_flags(
            KeyboardEnhancements(False, False, False, False, True)
        ),
        16,
    )
    assert_equal(
        keyboard_enhancements_flags(new_keyboard_enhancements(0)), 0
    )
    assert_equal(
        keyboard_enhancements_flags(new_keyboard_enhancements(-3)), 0
    )
    assert_equal(
        keyboard_enhancements_flags(new_keyboard_enhancements(31)), 3
    )


def test_w17_term_104_progress_bar_clamping() raises:
    # TERM-104: the value is clamped to 0..100 for every state.
    assert_equal(new_progress_bar(UInt8(1), -5).value, 0)
    assert_equal(new_progress_bar(UInt8(1), 150).value, 100)
    assert_equal(new_progress_bar(UInt8(3), 42).value, 42)
    assert_equal(progress_state_name(UInt8(0)), "none")
    assert_equal(progress_state_name(UInt8(1)), "default")
    assert_equal(progress_state_name(UInt8(2)), "error")
    assert_equal(progress_state_name(UInt8(3)), "indeterminate")
    assert_equal(progress_state_name(UInt8(4)), "warning")


def test_w17_term_105_program_status_encode() raises:
    # TERM-105 encode half: nil clears; invalid states are rejected.
    assert_equal(
        encode_program_status(Optional[ProgramStatus](None)),
        "\x1b]7501;state=clear\x07",
    )
    assert_equal(
        set_program_status(
            ProgramStatus("bogus", "", "", "", 0, False, "", "")
        ),
        "",
    )
    # invalid id (bad character)
    assert_equal(
        set_program_status(
            ProgramStatus("idle", "job/1;bad", "", "", 0, False, "", "")
        ),
        "",
    )


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
