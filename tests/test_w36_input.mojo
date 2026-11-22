"""W3.6 input translation tests (02 §4.9).

Requirement IDs covered here (golden data from tests/w36_data.mojo,
generated from tests/goldens/bubbletea/ per D16 — see
tools/goldens/gen_w36_data.py):

- RT-100 (MUST): every TERM- event converts to its Msg counterpart and
  unknown events pass through unchanged — the full input/translation.json
  corpus (keys, kitty, modifyOtherKeys, mouse SGR/X10, paste, focus,
  colour replies, clipboard replies, CPR, XTVERSION, XTGETTCAP, DECRPM,
  primary DA and unknown CSI), plus the unit goldens for the message
  String()s (mouse, keys, replies).
- RT-103 (MUST): the XTGETTCAP "RGB" row upgrades ANSI256 to TrueColor
  and emits ColorProfileMsg (corpus row + apply_capability; full test in
  test_w36_queries.mojo).
- RT-104 (MUST): DECRPM 2026 reset arrives as ModeReportMsg (corpus row;
  renderer wiring tested in test_w36_queries.mojo).
- RT-105 (MUST): DECRPM 2027 replies arrive as ModeReportMsg (corpus
  rows; width-method wiring tested in test_w36_queries.mojo).
- RT-108 (MUST): `CSI ? 3 u` arrives as KeyboardEnhancementsMsg (corpus
  row; accessor table tested in test_w36_queries.mojo).
- RT-110 (MUST): OSC 52 replies arrive as ClipboardMsg (corpus rows).
- RT-111 (MUST): OSC 11/10/12 replies arrive as colour messages with
  hex String() and IsDark() (corpus rows + unit/msg_strings.json rows).
- RT-112 (MUST): `CSI 5;10 R` arrives as CursorPositionMsg (corpus row).
- RT-113 (MUST): XTVERSION replies arrive as TerminalVersionMsg (corpus
  row).
- RT-114 (MUST): XTGETTCAP replies arrive as CapabilityMsg (corpus rows).

Not covered here (blocked on the W3.1 event loop / W3.7 cursed renderer,
which do not exist yet): RT-101/RT-102 (mouse dispatch to the last
rendered view's on_mouse) and RT-107's before-update ordering. RT-117's
full-session goldens (upstream/testdata/TestClearMsg/*) are likewise
blocked on a running Program; no goldens were faked.
"""

from std.collections import List
from std.testing import TestSuite, assert_equal, assert_true

from tui.term.key import Key, KeyMod
from tui.tea.input import translate_all, x_parse_color
from tui.tea.messages import (
    SystemMsg,
    KeyPressMsg,
    PasteStartMsg,
    PasteEndMsg,
    FocusMsg,
    BlurMsg,
    KeyReleaseMsg,
    MouseClickMsg,
    MouseReleaseMsg,
    MouseWheelMsg,
    MouseMotionMsg,
    Mouse,
    PasteMsg,
    ClipboardMsg,
    ForegroundColorMsg,
    BackgroundColorMsg,
    CursorColorMsg,
    CursorPositionMsg,
    CapabilityMsg,
    TerminalVersionMsg,
    KeyboardEnhancementsMsg,
    ModeReportMsg,
    ColorProfileMsg,
    UnknownEventMsg,
    TerminalColor,
)
from tui.tea.queries import apply_capability
from tui.style.color import PROFILE_ANSI256

from tests.w36_data import (
    W36Case,
    W36Expect,
    w36_translation_cases,
    w36_mouse_rows,
    w36_key_rows,
    w36_msg_rows,
)

# The translation golden ran with TERM=xterm-256color: the profile the
# capability upgrade starts from.
comptime CORPUS_PROFILE = 3  # ANSI256 (tui.style ordering)


def _profile_of(name: String) -> Int:
    if name == "NoTTY":
        return 0
    if name == "Ascii":
        return 1
    if name == "ANSI":
        return 2
    if name == "ANSI256":
        return 3
    if name == "TrueColor":
        return 4
    return 5


def _check_expect(m: SystemMsg, e: W36Expect) raises:
    if e.kind == "KeyPressMsg":
        assert_true(m.isa[KeyPressMsg]())
        assert_equal(m.unsafe_get[KeyPressMsg]().string(), e.text)
    elif e.kind == "KeyReleaseMsg":
        assert_true(m.isa[KeyReleaseMsg]())
        assert_equal(m.unsafe_get[KeyReleaseMsg]().string(), e.text)
    elif e.kind == "MouseClickMsg":
        assert_true(m.isa[MouseClickMsg]())
        assert_equal(m.unsafe_get[MouseClickMsg]().string(), e.text)
    elif e.kind == "MouseReleaseMsg":
        assert_true(m.isa[MouseReleaseMsg]())
        assert_equal(m.unsafe_get[MouseReleaseMsg]().string(), e.text)
    elif e.kind == "MouseWheelMsg":
        assert_true(m.isa[MouseWheelMsg]())
        assert_equal(m.unsafe_get[MouseWheelMsg]().string(), e.text)
    elif e.kind == "MouseMotionMsg":
        assert_true(m.isa[MouseMotionMsg]())
        assert_equal(m.unsafe_get[MouseMotionMsg]().string(), e.text)
    elif e.kind == "PasteStartMsg":
        assert_true(m.isa[PasteStartMsg]())
    elif e.kind == "PasteEndMsg":
        assert_true(m.isa[PasteEndMsg]())
    elif e.kind == "PasteMsg":
        assert_true(m.isa[PasteMsg]())
        assert_equal(m.unsafe_get[PasteMsg]().string(), e.text)
    elif e.kind == "FocusMsg":
        assert_true(m.isa[FocusMsg]())
    elif e.kind == "BlurMsg":
        assert_true(m.isa[BlurMsg]())
    elif e.kind == "ClipboardMsg":
        assert_true(m.isa[ClipboardMsg]())
        assert_equal(m.unsafe_get[ClipboardMsg]().string(), e.text)
    elif e.kind == "ForegroundColorMsg":
        assert_true(m.isa[ForegroundColorMsg]())
        assert_equal(m.unsafe_get[ForegroundColorMsg]().string(), e.text)
    elif e.kind == "BackgroundColorMsg":
        assert_true(m.isa[BackgroundColorMsg]())
        assert_equal(m.unsafe_get[BackgroundColorMsg]().string(), e.text)
    elif e.kind == "CursorColorMsg":
        assert_true(m.isa[CursorColorMsg]())
        assert_equal(m.unsafe_get[CursorColorMsg]().string(), e.text)
    elif e.kind == "CursorPositionMsg":
        assert_true(m.isa[CursorPositionMsg]())
        assert_equal(m.unsafe_get[CursorPositionMsg]().x, e.x)
        assert_equal(m.unsafe_get[CursorPositionMsg]().y, e.y)
    elif e.kind == "CapabilityMsg":
        assert_true(m.isa[CapabilityMsg]())
        assert_equal(m.unsafe_get[CapabilityMsg]().string(), e.text)
    elif e.kind == "TerminalVersionMsg":
        assert_true(m.isa[TerminalVersionMsg]())
        assert_equal(m.unsafe_get[TerminalVersionMsg]().string(), e.text)
    elif e.kind == "KeyboardEnhancementsMsg":
        assert_true(m.isa[KeyboardEnhancementsMsg]())
        assert_equal(m.unsafe_get[KeyboardEnhancementsMsg]().flags, e.flags)
    elif e.kind == "ModeReportMsg":
        assert_true(m.isa[ModeReportMsg]())
        assert_equal(m.unsafe_get[ModeReportMsg]().mode, e.mode)
        assert_equal(m.unsafe_get[ModeReportMsg]().value, e.value)
    else:
        # Unknown events pass through unchanged (RT-100).
        assert_true(m.isa[UnknownEventMsg]())


def test_w36_rt_100_translation_corpus() raises:
    # RT-100: every TERM- event converts to its Msg counterpart; unknown
    # events (primary DA, unknown CSI) pass through unchanged.
    for tc in w36_translation_cases():
        var msgs = translate_all(tc.input)
        # ColorProfileMsg expectations come from the program loop's
        # capability upgrade (RT-103), not from the translator itself.
        var translated = 0
        for e in tc.expected:
            if e.kind != "ColorProfileMsg":
                translated += 1
        assert_equal(
            len(msgs),
            translated,
            tc.label + ": message count",
        )
        var cap_content = ""
        var mi = 0
        for e in tc.expected:
            if e.kind == "ColorProfileMsg":
                # The golden's program loop upgrades the profile on the
                # capability reply before delivery (RT-103); mirror it.
                var up = apply_capability(cap_content, CORPUS_PROFILE)
                assert_true(up is not None, tc.label + ": expected upgrade")
                assert_equal(up[].string(), e.text, tc.label)
            else:
                if e.kind == "CapabilityMsg":
                    cap_content = e.text
                _check_expect(msgs[mi], e)
                mi += 1


def test_w36_rt_100_mouse_message_strings() raises:
    # RT-100: the four mouse message String()s over every button x
    # modifier combination (unit/mouse_strings.json).
    for row in w36_mouse_rows():
        var m = Mouse(x=0, y=0, button=row.button, mod=KeyMod(row.mod))
        assert_equal(
            MouseClickMsg(mouse=m).string(),
            row.click,
            "click b=" + String(row.button) + " mod=" + String(row.mod),
        )
        assert_equal(MouseReleaseMsg(mouse=m).string(), row.release)
        assert_equal(MouseWheelMsg(mouse=m).string(), row.wheel)
        assert_equal(MouseMotionMsg(mouse=m).string(), row.motion)


def test_w36_rt_100_key_message_strings() raises:
    # RT-100/RT-067: KeyPress/KeyReleaseMsg.String and Key.String/
    # Keystroke for representative keys (unit/key_strings.json).
    for row in w36_key_rows():
        var k = Key(
            text=row.text,
            mod=KeyMod(row.mod),
            code=row.code,
            shifted_code=row.shifted_code,
            base_code=row.base_code,
            is_repeat=row.is_repeat,
        )
        assert_equal(k.string(), row.key_string, "case " + row.text)
        assert_equal(k.keystroke(), row.keystroke)
        assert_equal(KeyPressMsg(key=k).string(), row.press_string)
        assert_equal(KeyReleaseMsg(key=k).string(), row.press_string)


def test_w36_rt_110_rt_111_rt_113_rt_114_reply_message_strings() raises:
    # RT-110/111/113/114 (+RT-100): String()/IsDark()/Clipboard() of the
    # terminal reply messages (unit/msg_strings.json).
    for row in w36_msg_rows():
        if row.kind == "ClipboardMsg":
            var sel = UInt8(99)  # 'c'
            if row.selection == "p":
                sel = 112
            var m = ClipboardMsg(content=row.text, selection=sel)
            assert_equal(m.string(), row.text)
            assert_equal(chr(Int(m.clipboard())), row.selection)
        elif row.kind == "PasteMsg":
            assert_equal(PasteMsg(text=row.text).string(), row.text)
        elif row.kind == "TerminalVersionMsg":
            assert_equal(TerminalVersionMsg(name=row.text).string(), row.text)
        elif row.kind == "CapabilityMsg":
            assert_equal(CapabilityMsg(content=row.text).string(), row.text)
        elif row.kind == "ColorProfileMsg":
            assert_equal(
                ColorProfileMsg(profile=_profile_of(row.profile)).string(), row.text
            )
        else:
            # Foreground/Background/Cursor colour rows: the hex text is
            # also the XParseColor round trip (rgb:/# forms land here as
            # parsed TerminalColors).
            var parsed = x_parse_color(row.text)
            assert_true(parsed is not None, "parse " + row.text)
            var c = parsed[]
            if row.kind == "ForegroundColorMsg":
                var m = ForegroundColorMsg(color=c)
                assert_equal(m.string(), row.text)
                assert_equal(m.is_dark(), row.is_dark)
            elif row.kind == "BackgroundColorMsg":
                var m = BackgroundColorMsg(color=c)
                assert_equal(m.string(), row.text)
                assert_equal(m.is_dark(), row.is_dark)
            elif row.kind == "CursorColorMsg":
                var m = CursorColorMsg(color=c)
                assert_equal(m.string(), row.text)
                assert_equal(m.is_dark(), row.is_dark)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
