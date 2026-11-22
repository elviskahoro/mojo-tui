"""tui.tea.input: input translation, TERM- events to Msgs (02 §4.9; RT-100).

Ports upstream bubbletea `input.go`'s translation table onto the closed
`SystemMsg` union: every terminal event that has a Msg counterpart is
converted, everything else passes through unchanged as `UnknownEventMsg`
(primary/secondary device attributes, unknown OSC/DCS/APC strings and
cancelled sequences being the ones this surface can produce).

The term-side decoders that W1.5 (mouse, paste, focus, colour-scheme) and
W1.6 (terminal replies) will own do not exist yet, so — like W1.4, which
landed ahead of W1.3 the same way — this module carries faithful interim
decoders read from ultraviolet `decoder.go`/`event.go` for exactly the
sequences the RT-100 goldens exercise:

- raw C0/DEL control bytes and printable UTF-8 clusters (parseControl,
  parseUtf8),
- SGR and X10 mouse (parseSGRMouseEvent, parseX10MouseEvent,
  parseMouseButton),
- focus in/out (`CSI I`/`CSI O`),
- bracketed paste (CSI 200~/201~ markers, one-shot over the buffer),
- OSC 10/11/12 colour replies, OSC 52 clipboard replies and the OSC 7501
  support reply (parseOsc; colour strings per x/ansi XParseColor),
- DSR 6 cursor-position replies (with upstream's row-1/F3 ambiguity
  reported as both messages),
- XTVERSION and XTGETTCAP DCS replies (parseDcs, parseTermcap),
- DECRPM mode reports (`CSI [?] mode ; value $ y`),
- XTerm modifyOtherKeys key encodings (`CSI 27 ; mods ; code ~`),
- SS3 keys (parseSs3).

Key CSI sequences (letters, tilde, `CSI u`, kitty) delegate to the landed
W1.3/W1.4 decoder `tui.term.kitty.decode_kitty`. When W1.5/W1.6 land, the
interim decoders here should fold into `tui.term` and this module shrinks
to the pure translation table.

Nil-colour OSC replies (upstream constructs colour events with a nil
color and its String/IsDark later panic — bristol-ventures issue #20) are
treated as a Deviation (D6): an unparseable colour string passes through
as an unknown event instead of constructing a nil-colour message.
"""

from std.collections import List, Optional
from std import base64

from tui.term.key import (
    Key,
    KeyMod,
    KeyPressEvent,
    KeyReleaseEvent,
    rune_count,
    MOD_SHIFT,
    MOD_ALT,
    MOD_CTRL,
    KEY_SPACE,
    KEY_TAB,
    KEY_ENTER,
    KEY_ESCAPE,
    KEY_BACKSPACE,
    KEY_EXTENDED,
    KEY_F1,
    KEY_F3,
    KEY_UP,
    KEY_BEGIN,
    KEY_END,
    KEY_HOME,
    KEY_KP_ENTER,
    KEY_KP_EQUAL,
    KEY_KP_MULTIPLY,
)
from tui.term.kitty import (
    KeyboardEnhancementsEvent,
    UnknownCsiEvent,
    decode_kitty,
)
from tui.term.width import WidthTables, decode_rune, next_cluster_len
from tui.tea.messages import (
    SystemMsg,
    KeyPressMsg,
    KeyReleaseMsg,
    MouseClickMsg,
    MouseReleaseMsg,
    MouseWheelMsg,
    MouseMotionMsg,
    Mouse,
    PasteStartMsg,
    PasteEndMsg,
    PasteMsg,
    FocusMsg,
    BlurMsg,
    ClipboardMsg,
    ForegroundColorMsg,
    BackgroundColorMsg,
    CursorColorMsg,
    CursorPositionMsg,
    CapabilityMsg,
    TerminalVersionMsg,
    KeyboardEnhancementsMsg,
    ModeReportMsg,
    ProgramStatusSupportMsg,
    UnknownEventMsg,
    TerminalColor,
    is_wheel,
    MOUSE_NONE,
    MOUSE_LEFT,
    MOUSE_BACKWARD,
    MOUSE_WHEEL_UP,
)

comptime ESC = 0x1B
comptime BEL = 0x07
comptime CAN = 0x18
comptime SUB = 0x1A
comptime DEL = 0x7F
comptime US = 0x1F
comptime ST = 0x9C


def _list1(var m: SystemMsg) -> List[SystemMsg]:
    var out = List[SystemMsg]()
    out.append(m^)
    return out^


def _raw_string(b: List[UInt8], start: Int, end: Int) -> String:
    """Raw bytes b[start:end] as a string, verbatim (UTF-8 passes through
    untouched; ASCII surfaces are unaffected)."""
    if start >= end:
        return String()
    var sub = List[UInt8](capacity=end - start)
    var i = start
    while i < end:
        sub.append(b[i])
        i += 1
    return String(unsafe_from_utf8=Span[UInt8](sub))


def _bytes_list(s: String) -> List[UInt8]:
    var out = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        out.append(b)
    return out^


def _sub_buffer(b: List[UInt8], start: Int) -> List[UInt8]:
    var out = List[UInt8]()
    var i = start
    while i < len(b):
        out.append(b[i])
        i += 1
    return out^


# ---------------------------------------------------------------------------
# Raw control bytes (uv parseControl, legacy flags all off).
# ---------------------------------------------------------------------------


def _control_msg(b: Int) -> SystemMsg:
    if b == 0x00:
        return SystemMsg(KeyPressMsg(key=Key(code=KEY_SPACE, mod=KeyMod(MOD_CTRL))))
    if b == 0x08:  # BS
        return SystemMsg(KeyPressMsg(key=Key(code=104, mod=KeyMod(MOD_CTRL))))
    if b == 0x09:  # HT
        return SystemMsg(KeyPressMsg(key=Key(code=KEY_TAB)))
    if b == 0x0D:  # CR
        return SystemMsg(KeyPressMsg(key=Key(code=KEY_ENTER)))
    if b == 0x1B:  # ESC
        return SystemMsg(KeyPressMsg(key=Key(code=KEY_ESCAPE)))
    if b == DEL:
        return SystemMsg(KeyPressMsg(key=Key(code=KEY_BACKSPACE)))
    if b == 0x20:  # SP
        return SystemMsg(KeyPressMsg(key=Key(code=KEY_SPACE, text=" ")))
    if b >= 0x01 and b <= 0x1A:
        # SOH..SUB -> ctrl + lower-case letter
        return SystemMsg(KeyPressMsg(key=Key(code=b + 0x60, mod=KeyMod(MOD_CTRL))))
    if b >= 0x1C and b <= 0x1F:
        # FS..US -> ctrl + symbol
        return SystemMsg(KeyPressMsg(key=Key(code=b + 0x40, mod=KeyMod(MOD_CTRL))))
    return SystemMsg(UnknownEventMsg(data=chr(b)))


# ---------------------------------------------------------------------------
# Printable text (uv parseUtf8).
# ---------------------------------------------------------------------------


def _is_ascii_upper(c: Int) -> Bool:
    return c >= 0x41 and c <= 0x5A


def _to_lower(c: Int) -> Int:
    if _is_ascii_upper(c):
        return c + 0x20
    return c


def _text_msg(t: WidthTables, buf: List[UInt8]) -> Tuple[Int, List[SystemMsg]]:
    """One printable key from the start of buf: (consumed, messages)."""
    var c = Int(buf[0])
    if c > US and c < DEL:
        # ASCII printable: upper case becomes lower code + shift + text.
        var code = c
        var shifted = 0
        var mod = 0
        var text = chr(c)
        if _is_ascii_upper(c):
            code = _to_lower(c)
            shifted = c
            mod = MOD_SHIFT
        return (
            1,
            _list1(
                SystemMsg(
                    KeyPressMsg(
                        key=Key(
                            text=text,
                            mod=KeyMod(mod),
                            code=code,
                            shifted_code=shifted,
                        )
                    )
                )
            ),
        )
    var dec = decode_rune(buf, 0)
    var code = dec[0]
    if code == 0xFFFD and dec[1] == 1 and c != 0xFFFD:
        # Invalid UTF-8 start byte.
        return (
            1,
            _list1(SystemMsg(UnknownEventMsg(data=chr(c)))),
        )
    var clen = next_cluster_len(t, buf, 0)
    var text = _raw_string(buf, 0, clen)
    if rune_count(text) > 1:
        # Multi-rune graphemes use KeyExtended.
        code = KEY_EXTENDED
    return (clen, _list1(SystemMsg(KeyPressMsg(key=Key(text=text, code=code)))))


# ---------------------------------------------------------------------------
# Mouse (uv parseSGRMouseEvent, parseX10MouseEvent, parseMouseButton).
# ---------------------------------------------------------------------------


def _parse_mouse_button(b: Int) -> Tuple[KeyMod, Int, Bool, Bool]:
    """(mod, button, is_release, is_motion) from a raw button byte."""
    var mod = 0
    if b & 0x08 != 0:
        mod |= MOD_ALT
    if b & 0x10 != 0:
        mod |= MOD_CTRL
    if b & 0x04 != 0:
        mod |= MOD_SHIFT
    var btn = MOUSE_NONE
    var is_release = False
    var is_motion = False
    if b & 0x80 != 0:
        btn = MOUSE_BACKWARD + (b & 3)
    elif b & 0x40 != 0:
        btn = MOUSE_WHEEL_UP + (b & 3)
    else:
        btn = MOUSE_LEFT + (b & 3)
        if (b & 3) == 3:
            btn = MOUSE_NONE
            is_release = True
    if b & 0x20 != 0 and not is_wheel(btn):
        is_motion = True
    return (KeyMod(mod), btn, is_release, is_motion)


def _mouse_event(
    x: Int, y: Int, mod: KeyMod, btn: Int, is_release: Bool, is_motion: Bool
) -> SystemMsg:
    var m = Mouse(x=x, y=y, button=btn, mod=mod)
    if is_wheel(btn):
        return SystemMsg(MouseWheelMsg(mouse=m))
    if is_motion:
        return SystemMsg(MouseMotionMsg(mouse=m))
    if is_release:
        return SystemMsg(MouseReleaseMsg(mouse=m))
    return SystemMsg(MouseClickMsg(mouse=m))


def _sgr_mouse(params: List[Int], final: Int) -> SystemMsg:
    """parseSGRMouseEvent; `final` distinguishes press ('M') from release
    ('m'). Wheel buttons have no release; motion is reported as motion
    even when the terminal encodes it as a release."""
    var x = 1
    var y = 1
    var b = 0
    if len(params) > 1:
        x = params[1]
    if len(params) > 2:
        y = params[2]
    if len(params) > 0:
        b = params[0]
    var release = final == 0x6D  # 'm'
    var parts = _parse_mouse_button(b)
    # (1,1) is the upper left; normalize to (0,0).
    return _mouse_event(x - 1, y - 1, parts[0], parts[1], release, parts[3])


def _x10_mouse(buf: List[UInt8], consumed: Int) -> Tuple[Int, List[SystemMsg]]:
    """parseX10MouseEvent: `CSI M` followed by three raw bytes (button, x,
    y), each offset by 32."""
    if len(buf) < consumed + 3:
        # Truncated payload: pass through what arrived.
        return (
            len(buf),
            _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, len(buf))))),
        )
    var b = Int(buf[consumed])
    if b >= 32:
        b -= 32
    var x = Int(buf[consumed + 1]) - 32 - 1
    var y = Int(buf[consumed + 2]) - 32 - 1
    var parts = _parse_mouse_button(b)
    var msg = _mouse_event(x, y, parts[0], parts[1], parts[2], parts[3])
    return (consumed + 3, _list1(msg^))


# ---------------------------------------------------------------------------
# String helpers (hex, base64, splitting; x/ansi XParseColor).
# ---------------------------------------------------------------------------


def _hex_value(bs: List[UInt8], start: Int, end: Int) -> Int:
    var v = 0
    var i = start
    while i < end:
        var c = Int(bs[i])
        var d = -1
        if c >= 0x30 and c <= 0x39:
            d = c - 0x30
        elif c >= 0x61 and c <= 0x66:
            d = c - 0x57
        elif c >= 0x41 and c <= 0x46:
            d = c - 0x37
        if d < 0:
            return -1
        v = v * 16 + d
        i += 1
    return v


def _shifted(v: Int) -> Int:
    """uv shift(): 16-bit channel values scale to 8 bits."""
    if v > 0xFF:
        return v >> 8
    return v


def _shifted3(v: Int) -> Int:
    """12-bit channel to 8 bits (colorful.Hex scaling, rounded)."""
    return (v * 0xFF + 0x7FF) // 0xFFF


def _slice_from(s: String, start: Int) -> String:
    var out = String()
    var i = 0
    for b in s.bytes():
        if i >= start:
            out += chr(Int(b))
        i += 1
    return out


def _first_byte(s: String) -> Int:
    for b in s.bytes():
        return Int(b)
    return -1


def _split_char(s: String, sep: Int) -> List[String]:
    var out = List[String]()
    var cur = String()
    for b in s.bytes():
        if Int(b) == sep:
            out.append(cur^)
            cur = String()
        else:
            cur += chr(Int(b))
    out.append(cur^)
    return out^


def _split_at_first(s: String, sep: Int) -> List[String]:
    var out = List[String]()
    var cur = String()
    var split = False
    for b in s.bytes():
        if Int(b) == sep and not split:
            out.append(cur^)
            cur = String()
            split = True
        else:
            cur += chr(Int(b))
    out.append(cur^)
    return out^


def _hex_decode(s: String) -> Optional[String]:
    """Hex-decode a byte string (parseTermcap's name/value decoding)."""
    var bs = _bytes_list(s)
    if len(bs) % 2 != 0:
        return Optional[String](None)
    var out = String()
    var i = 0
    while i + 1 < len(bs):
        var hi = _hex_value(bs, i, i + 1)
        var lo = _hex_value(bs, i + 1, i + 2)
        if hi < 0 or lo < 0:
            return Optional[String](None)
        out += chr((hi << 4) | lo)
        i += 2
    return Optional[String](out)


def _b64_decode(s: String) -> Optional[String]:
    try:
        var raw = base64.b64decode(s)
        return Optional[String](String(unsafe_from_utf8=raw))
    except e:
        return Optional[String](None)


def x_parse_color(s: String) -> Optional[TerminalColor]:
    """XParseColor: "#..." hex forms (3/6/9/12 digits, per-channel scaled
    like go-colorful Hex) and "rgb:r/g/b" / "rgba:r/g/b/a" (channels
    scaled by uv shift()). Returns None when the string is not a colour
    (upstream returns a nil color; D6 treats that as no event)."""
    var bs = _bytes_list(s)
    var n = len(bs)
    if n > 0 and Int(bs[0]) == 0x23:  # '#'
        if (n - 1) % 3 != 0:
            return Optional[TerminalColor](None)
        var nd = (n - 1) / 3
        if nd < 1 or nd > 4:
            return Optional[TerminalColor](None)
        var vals = List[Int](capacity=3)
        var k = 0
        while k < 3:
            var v = _hex_value(bs, 1 + k * nd, 1 + (k + 1) * nd)
            if v < 0:
                return Optional[TerminalColor](None)
            vals.append(v)
            k += 1
        if nd == 1:
            return Optional[TerminalColor](
                TerminalColor(r=vals[0] * 0x11, g=vals[1] * 0x11, b=vals[2] * 0x11)
            )
        if nd == 2:
            return Optional[TerminalColor](
                TerminalColor(r=vals[0], g=vals[1], b=vals[2])
            )
        if nd == 3:
            return Optional[TerminalColor](
                TerminalColor(
                    r=_shifted3(vals[0]), g=_shifted3(vals[1]), b=_shifted3(vals[2])
                )
            )
        return Optional[TerminalColor](
            TerminalColor(r=vals[0] >> 8, g=vals[1] >> 8, b=vals[2] >> 8)
        )
    if s.startswith("rgba:"):
        var parts = _split_char(_slice_from(s, 5), 0x2F)  # '/'
        if len(parts) != 4:
            return Optional[TerminalColor](None)
        var vals = List[Int](capacity=3)
        var k = 0
        while k < 3:
            var pb = _bytes_list(parts[k])
            var v = _hex_value(pb, 0, len(pb))
            if v < 0:
                return Optional[TerminalColor](None)
            vals.append(v)
            k += 1
        return Optional[TerminalColor](
            TerminalColor(r=_shifted(vals[0]), g=_shifted(vals[1]), b=_shifted(vals[2]))
        )
    if s.startswith("rgb:"):
        var parts = _split_char(_slice_from(s, 4), 0x2F)  # '/'
        if len(parts) != 3:
            return Optional[TerminalColor](None)
        var vals = List[Int](capacity=3)
        for p in parts:
            var pb = _bytes_list(p)
            var v = _hex_value(pb, 0, len(pb))
            if v < 0:
                return Optional[TerminalColor](None)
            vals.append(v)
        return Optional[TerminalColor](
            TerminalColor(r=_shifted(vals[0]), g=_shifted(vals[1]), b=_shifted(vals[2]))
        )
    return Optional[TerminalColor](None)


# ---------------------------------------------------------------------------
# Terminal replies.
# ---------------------------------------------------------------------------


def _parse_termcap(data: String) raises -> CapabilityMsg:
    """parseTermcap: ';'-separated hex-encoded name[=value] pairs."""
    if data.byte_length() == 0:
        return CapabilityMsg(content="")
    var tc = String()
    var first = True
    for part in _split_char(data, 0x3B):  # ';'
        var pieces = _split_at_first(part, 0x3D)  # '='
        if len(pieces) == 0:
            return CapabilityMsg(content="")
        var name = _hex_decode(pieces[0])
        if name is None or name[].byte_length() == 0:
            continue
        var value = Optional[String](None)
        if len(pieces) > 1:
            value = _hex_decode(pieces[1])
            if value is None:
                continue
        if not first:
            tc += ";"
        first = False
        tc += name[]
        if value is not None and value[].byte_length() > 0:
            tc += "="
            tc += value[]
    return CapabilityMsg(content=tc)


# ---------------------------------------------------------------------------
# CSI scanning for the sequences decode_kitty returns Unknown for.
# ---------------------------------------------------------------------------


@fieldwise_init
struct _CsiParts(Copyable, Movable):
    """A re-scanned CSI sequence: parameter values (missing = -1), the
    private prefix byte, the intermediate byte and the final byte."""

    var params: List[Int]
    var prefix: Int
    var intermed: Int
    var final: Int


def _scan_csi_string(raw: String) -> _CsiParts:
    """Scan an `ESC [ ... final` sequence held in a raw string."""
    var bs = _bytes_list(raw)
    var n = len(bs)
    var i = 0
    if i < n and Int(bs[i]) == ESC:
        i += 1
    if i < n and Int(bs[i]) == 0x5B:  # '['
        i += 1
    var prefix = 0
    if i < n:
        var c0 = Int(bs[i])
        if c0 >= 0x3C and c0 <= 0x3F:
            prefix = c0
            # Not consumed: the parameter scan re-scans it (upstream).
    var params = List[Int]()
    var cur = -1
    while i < n:
        var c = Int(bs[i])
        if c >= 0x30 and c <= 0x39:
            if cur < 0:
                cur = 0
            cur = cur * 10 + (c - 0x30)
        elif c == 0x3B:  # ';'
            params.append(cur)
            cur = -1
        elif c >= 0x3C and c <= 0x3F:
            # Sub-parameter markers and the re-scanned prefix byte.
            pass
        else:
            break
        i += 1
    params.append(cur)
    var intermed = 0
    while i < n:
        var c = Int(bs[i])
        if c >= 0x20 and c <= 0x2F:
            intermed = c
            i += 1
        else:
            break
    var final = 0
    if i < n:
        var c = Int(bs[i])
        if c >= 0x40 and c <= 0x7E:
            final = c
    return _CsiParts(params=params^, prefix=prefix, intermed=intermed, final=final)


def _param(parts: _CsiParts, i: Int, default: Int) -> Int:
    if i < 0 or i >= len(parts.params):
        return default
    var v = parts.params[i]
    if v < 0:
        return default
    return v


def _no_params(parts: _CsiParts) -> Bool:
    """True when the sequence carried no parameters at all."""
    return len(parts.params) == 1 and parts.params[0] < 0


# ---------------------------------------------------------------------------
# SS3 keys (uv parseSs3; interim until W1.3's decoder lands).
# ---------------------------------------------------------------------------


def _ss3_key(gl: Int) -> Int:
    """The SS3 GL-character key table; 0 when not an SS3 key."""
    if gl >= 0x61 and gl <= 0x64:  # a-d: ctrl arrows
        return KEY_UP + (gl - 0x61)
    if gl >= 0x41 and gl <= 0x44:  # A-D: arrows
        return KEY_UP + (gl - 0x41)
    if gl == 0x45:  # E
        return KEY_BEGIN
    if gl == 0x46:  # F
        return KEY_END
    if gl == 0x48:  # H
        return KEY_HOME
    if gl >= 0x50 and gl <= 0x53:  # P-S: F1-F4
        return KEY_F1 + (gl - 0x50)
    if gl == 0x4D:  # M
        return KEY_KP_ENTER
    if gl == 0x58:  # X
        return KEY_KP_EQUAL
    if gl >= 0x6A and gl <= 0x79:  # j-y: keypad
        return KEY_KP_MULTIPLY + (gl - 0x6A)
    return 0


def _csi_letter_key(final: Int) -> Tuple[Int, Int]:
    """The plain CSI letter keys without parameters (uv parseCsi; interim
    until W1.3's decoder owns them). Returns (code, base mod bits)."""
    if final >= 0x61 and final <= 0x64:  # rxvt a-d: shifted arrows
        return (KEY_UP + (final - 0x61), MOD_SHIFT)
    if final >= 0x41 and final <= 0x44:  # A-D: arrows
        return (KEY_UP + (final - 0x41), 0)
    if final == 0x45:  # E
        return (KEY_BEGIN, 0)
    if final == 0x46:  # F
        return (KEY_END, 0)
    if final == 0x48:  # H
        return (KEY_HOME, 0)
    if final == 0x50:  # P
        return (KEY_F1, 0)
    if final == 0x51:  # Q
        return (KEY_F1 + 1, 0)
    if final == 0x53:  # S
        return (KEY_F1 + 3, 0)
    if final == 0x5A:  # Z: shift+tab
        return (KEY_TAB, MOD_SHIFT)
    return (0, 0)


def _translate_ss3(buf: List[UInt8]) -> Tuple[Int, List[SystemMsg]]:
    """`ESC O <digits> <GL char>` (uv parseSs3)."""
    var n = len(buf)
    if n == 2 and Int(buf[0]) == ESC:
        # alt+O shortcut (shift+alt+o).
        return (
            2,
            _list1(
                SystemMsg(
                    KeyPressMsg(
                        key=Key(
                            code=_to_lower(Int(buf[1])),
                            mod=KeyMod(MOD_SHIFT | MOD_ALT),
                        )
                    )
                )
            ),
        )
    var i = 0
    if i < n and (Int(buf[i]) == 0x8F or Int(buf[i]) == ESC):
        i += 1
    if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x4F:  # 'O'
        i += 1
    var mod = 0
    while i < n and Int(buf[i]) >= 0x30 and Int(buf[i]) <= 0x39:
        mod = mod * 10 + (Int(buf[i]) - 0x30)
        i += 1
    if i >= n:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    var gl = Int(buf[i])
    if gl < 0x21 or gl > 0x7E:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    i += 1
    var code = _ss3_key(gl)
    if code == 0:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    var k = Key(code=code)
    if mod > 0:
        k.mod = KeyMod(k.mod.bits | (mod - 1))
    return (i, _list1(SystemMsg(KeyPressMsg(key=k))))


# ---------------------------------------------------------------------------
# OSC replies (uv parseOsc).
# ---------------------------------------------------------------------------


def _translate_osc(buf: List[UInt8]) raises -> Tuple[Int, List[SystemMsg]]:
    var n = len(buf)
    if n == 2 and Int(buf[0]) == ESC:
        # alt+] shortcut.
        return (
            2,
            _list1(
                SystemMsg(KeyPressMsg(key=Key(code=Int(buf[1]), mod=KeyMod(MOD_ALT))))
            ),
        )
    var i = 0
    if i < n and (Int(buf[i]) == 0x9D or Int(buf[i]) == ESC):
        i += 1
    if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x5D:  # ']'
        i += 1
    var cmd = -1
    while i < n and Int(buf[i]) >= 0x30 and Int(buf[i]) <= 0x39:
        if cmd == -1:
            cmd = 0
        else:
            cmd *= 10
        cmd += Int(buf[i]) - 0x30
        i += 1
    var start = 0
    if i < n and Int(buf[i]) == 0x3B:  # ';'
        i += 1
        start = i
    while i < n:
        var c = Int(buf[i])
        if c == BEL or c == ESC or c == ST or c == CAN or c == SUB:
            break
        i += 1
    if i >= n:
        # Unterminated: pass through what arrived.
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    var end = i
    i += 1
    var terminator = Int(buf[end])
    if terminator == CAN or terminator == SUB:
        # Cancelled: ignored (dropped), like upstream's ignoredEvent.
        return (i, List[SystemMsg]())
    if terminator == ESC:
        if i < n and Int(buf[i]) == 0x5C:  # '\'
            i += 1
        else:
            # Cancelled sequence: ignored.
            return (i, List[SystemMsg]())
    if end <= start:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    var data = _raw_string(buf, start, end)
    if cmd == 10:
        var c = x_parse_color(data)
        if c is None:
            return (
                i,
                _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))),
            )
        return (i, _list1(SystemMsg(ForegroundColorMsg(color=c[]))))
    if cmd == 11:
        var c = x_parse_color(data)
        if c is None:
            return (
                i,
                _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))),
            )
        return (i, _list1(SystemMsg(BackgroundColorMsg(color=c[]))))
    if cmd == 12:
        var c = x_parse_color(data)
        if c is None:
            return (
                i,
                _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))),
            )
        return (i, _list1(SystemMsg(CursorColorMsg(color=c[]))))
    if cmd == 52:
        var parts = _split_char(data, 0x3B)  # ';'
        if len(parts) != 2 or parts[0].byte_length() < 1:
            return (i, _list1(SystemMsg(ClipboardMsg(content="", selection=0))))
        var b64 = parts[1]
        var decoded = _b64_decode(b64)
        if decoded is None:
            return (i, _list1(SystemMsg(ClipboardMsg(content=b64, selection=0))))
        var sel = _first_byte(parts[0])
        return (
            i,
            _list1(SystemMsg(ClipboardMsg(content=decoded[], selection=UInt8(sel)))),
        )
    if cmd == 7501:
        if _first_byte(data) == 0x3F:  # '?'
            return (i, _list1(SystemMsg(ProgramStatusSupportMsg(_pad=0))))
    return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))


# ---------------------------------------------------------------------------
# DCS replies (uv parseDcs).
# ---------------------------------------------------------------------------


def _translate_dcs(buf: List[UInt8]) raises -> Tuple[Int, List[SystemMsg]]:
    var n = len(buf)
    if n == 2 and Int(buf[0]) == ESC:
        # alt+P shortcut (shift+alt+p).
        return (
            2,
            _list1(
                SystemMsg(
                    KeyPressMsg(
                        key=Key(
                            code=_to_lower(Int(buf[1])),
                            mod=KeyMod(MOD_SHIFT | MOD_ALT),
                        )
                    )
                )
            ),
        )
    var i = 0
    if i < n and (Int(buf[i]) == 0x90 or Int(buf[i]) == ESC):
        i += 1
    if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x50:  # 'P'
        i += 1
    var prefix = 0
    if i < n:
        var c0 = Int(buf[i])
        if c0 >= 0x3C and c0 <= 0x3F:
            prefix = c0
            i += 1
    var params = List[Int]()
    var cur = -1
    var scanned = False
    while i < n and Int(buf[i]) >= 0x30 and Int(buf[i]) <= 0x3F:
        var c = Int(buf[i])
        if c >= 0x30 and c <= 0x39:
            if cur < 0:
                cur = 0
            cur = cur * 10 + (c - 0x30)
        elif c == 0x3B:  # ';'
            params.append(cur)
            cur = -1
        scanned = True
        i += 1
    if scanned:
        params.append(cur)
    var intermed = 0
    while i < n:
        var c = Int(buf[i])
        if c >= 0x20 and c <= 0x2F:
            intermed = c
            i += 1
        else:
            break
    if i >= n:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    var final = Int(buf[i])
    if final < 0x40 or final > 0x7E:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    i += 1
    var start = i
    while i < n:
        var c = Int(buf[i])
        if c == ST or c == ESC:
            break
        i += 1
    if i >= n:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    var end = i
    i += 1
    if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x5C:  # '\'
        i += 1
    var data = _raw_string(buf, start, end)
    # XTGETTCAP: DCS 1 + r <hex data> ST (invalid responses pass through).
    if final == 0x72 and intermed == 0x2B:  # 'r', '+'
        var p0 = -1
        if len(params) > 0:
            p0 = params[0]
        if p0 == 1:
            return (
                i,
                _list1(SystemMsg(CapabilityMsg(content=_parse_termcap(data).content))),
            )
    # XTVERSION: DCS > | <name> ST.
    if final == 0x7C and prefix == 0x3E:  # '|', '>'
        return (i, _list1(SystemMsg(TerminalVersionMsg(name=data))))
    return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))


# ---------------------------------------------------------------------------
# CSI dispatch: kitty keys first, then the W3.6-owned sequences.
# ---------------------------------------------------------------------------


def _find_paste_end(buf: List[UInt8], from_: Int) -> Int:
    """Offset of the `CSI 201~` end marker at or after from_, else -1."""
    var n = len(buf)
    var i = from_
    while i + 6 <= n:
        if (
            Int(buf[i]) == ESC
            and Int(buf[i + 1]) == 0x5B
            and Int(buf[i + 2]) == 0x32
            and Int(buf[i + 3]) == 0x30
            and Int(buf[i + 4]) == 0x31
            and Int(buf[i + 5]) == 0x7E
        ):
            return i
        i += 1
    return -1


def _translate_csi(buf: List[UInt8]) raises -> Tuple[Int, List[SystemMsg]]:
    """`ESC [ ...` (or 8-bit CSI): keys via decode_kitty, then the mouse /
    focus / paste / reply surfaces W3.6 owns."""
    var r = decode_kitty(buf)
    var consumed = r[0]
    var ev = r[1]
    if ev.isa[KeyPressEvent]():
        return (
            consumed,
            _list1(SystemMsg(KeyPressMsg(key=ev.unsafe_get[KeyPressEvent]().key))),
        )
    if ev.isa[KeyReleaseEvent]():
        return (
            consumed,
            _list1(SystemMsg(KeyReleaseMsg(key=ev.unsafe_get[KeyReleaseEvent]().key))),
        )
    if ev.isa[KeyboardEnhancementsEvent]():
        return (
            consumed,
            _list1(
                SystemMsg(
                    KeyboardEnhancementsMsg(
                        flags=ev.unsafe_get[KeyboardEnhancementsEvent]().flags
                    )
                )
            ),
        )
    # UnknownCsiEvent: re-scan the raw bytes for the sequences W3.6 owns.
    var raw = ev.unsafe_get[UnknownCsiEvent]().data
    var parts = _scan_csi_string(raw)
    var final = parts.final
    var prefix = parts.prefix
    var intermed = parts.intermed

    # SGR mouse: CSI < b ; x ; y M/m (three parameters).
    if prefix == 0x3C and (final == 0x4D or final == 0x6D) and len(parts.params) == 3:
        return (consumed, _list1(_sgr_mouse(parts.params, final)))

    # X10 mouse: CSI M followed by three payload bytes.
    if prefix == 0 and intermed == 0 and final == 0x4D and _no_params(parts):
        return _x10_mouse(buf, consumed)

    # Paramless CSI letter keys (uv parseCsi's letter cases; the kitty
    # decoder only owns them with parameters — W1.3 will fold this table).
    # 'I'/'O' (focus/blur), 'M' (X10 mouse) and 'R' (F3/CPR) are handled
    # above and below, never here.
    if prefix == 0 and intermed == 0 and _no_params(parts):
        var lk = _csi_letter_key(final)
        if lk[0] != 0:
            return (
                consumed,
                _list1(SystemMsg(KeyPressMsg(key=Key(code=lk[0], mod=KeyMod(lk[1]))))),
            )

    # Focus in/out.
    if prefix == 0 and intermed == 0 and final == 0x49 and _no_params(parts):
        return (consumed, _list1(SystemMsg(FocusMsg(_pad=0))))
    if prefix == 0 and intermed == 0 and final == 0x4F and _no_params(parts):
        return (consumed, _list1(SystemMsg(BlurMsg(_pad=0))))

    # Cursor position report: CSI row ; col R (plain `CSI R` is F3).
    if prefix == 0 and intermed == 0 and final == 0x52:
        if len(parts.params) == 2:
            var row = _param(parts, 0, 1)
            var col = _param(parts, 1, 1)
            var cpr = CursorPositionMsg(x=col - 1, y=row - 1)
            if row == 1 and col - 1 <= 15:
                # Upstream reports both: row 1 is indistinguishable from a
                # modified F3 (`CSI 1 ; <mod> R`).
                var out = List[SystemMsg]()
                out.append(
                    SystemMsg(KeyPressMsg(key=Key(code=KEY_F3, mod=KeyMod(col - 1))))
                )
                out.append(SystemMsg(CursorPositionMsg(x=cpr.x, y=cpr.y)))
                return (consumed, out^)
            return (consumed, _list1(SystemMsg(cpr)))
        if _no_params(parts):
            # Unmodified F3 (CSI R).
            return (consumed, _list1(SystemMsg(KeyPressMsg(key=Key(code=KEY_F3)))))

    # DECRPM: CSI [?] mode ; value $ y.
    if final == 0x79 and intermed == 0x24:  # 'y', '$'
        var mode = _param(parts, 0, -1)
        var value = _param(parts, 1, 0)
        if mode >= 0:
            return (
                consumed,
                _list1(SystemMsg(ModeReportMsg(mode=mode, value=value))),
            )

    # XTerm modifyOtherKeys and bracketed paste (kitty returns these
    # finals as Unknown on purpose).
    if prefix == 0 and intermed == 0 and final == 0x7E:  # '~'
        var p0 = _param(parts, 0, -1)
        if p0 == 27:
            return (consumed, _list1(_modify_other_keys(parts)))
        if p0 == 200:
            return _translate_paste(buf, consumed)
        if p0 == 201:
            return (consumed, _list1(SystemMsg(PasteEndMsg(_pad=0))))

    # Everything else (primary/secondary DA, modifyOtherKeys mode reports,
    # light/dark reports, window ops, win32 input) passes through.
    return (consumed, _list1(SystemMsg(UnknownEventMsg(data=raw))))


def _modify_other_keys(parts: _CsiParts) -> SystemMsg:
    """parseXTermModifyOtherKeys: `CSI 27 ; <mods> ; <code> ~` (the mods
    parameter is one-based in xterm order shift/alt/ctrl)."""
    var xmod = _param(parts, 1, 1)
    var xrune = _param(parts, 2, 1)
    var mod = KeyMod(xmod - 1)
    var r = xrune
    if r == 0x08:
        return SystemMsg(KeyPressMsg(key=Key(mod=mod, code=KEY_BACKSPACE)))
    if r == 0x09:
        return SystemMsg(KeyPressMsg(key=Key(mod=mod, code=KEY_TAB)))
    if r == 0x0D:
        return SystemMsg(KeyPressMsg(key=Key(mod=mod, code=KEY_ENTER)))
    if r == 0x1B:
        return SystemMsg(KeyPressMsg(key=Key(mod=mod, code=KEY_ESCAPE)))
    if r == DEL:
        return SystemMsg(KeyPressMsg(key=Key(mod=mod, code=KEY_BACKSPACE)))
    var k = Key(code=r, mod=mod)
    if mod.bits <= MOD_SHIFT:
        k.text = chr(r)
    return SystemMsg(KeyPressMsg(key=k))


def _translate_paste(buf: List[UInt8], consumed: Int) -> Tuple[Int, List[SystemMsg]]:
    """Bracketed paste: the `CSI 200~` marker is consumed; text runs until
    the `CSI 201~` marker. A complete paste emits start, data and end (the
    streaming decoder emits the same three in order); an unterminated
    buffer emits start plus the partial data."""
    var end = _find_paste_end(buf, consumed)
    var out = List[SystemMsg]()
    out.append(SystemMsg(PasteStartMsg(_pad=0)))
    if end < 0:
        out.append(SystemMsg(PasteMsg(text=_raw_string(buf, consumed, len(buf)))))
        return (len(buf), out^)
    out.append(SystemMsg(PasteMsg(text=_raw_string(buf, consumed, end))))
    out.append(SystemMsg(PasteEndMsg(_pad=0)))
    return (end + 6, out^)


# ---------------------------------------------------------------------------
# APC/PM/SOS strings (uv parseStTerminated / parseApc): passthrough.
# ---------------------------------------------------------------------------


def _translate_st_terminated(buf: List[UInt8]) -> Tuple[Int, List[SystemMsg]]:
    var n = len(buf)
    if n == 2 and Int(buf[0]) == ESC:
        var c = Int(buf[1])
        if c == 0x58:  # 'X' (SOS): shift+alt+lower
            return (
                2,
                _list1(
                    SystemMsg(
                        KeyPressMsg(
                            key=Key(code=_to_lower(c), mod=KeyMod(MOD_SHIFT | MOD_ALT))
                        )
                    )
                ),
            )
        # '_' (APC) / '^' (PM): alt+char
        return (
            2,
            _list1(SystemMsg(KeyPressMsg(key=Key(code=c, mod=KeyMod(MOD_ALT))))),
        )
    var i = 0
    if i < n and (Int(buf[i]) == ESC or Int(buf[i]) >= 0x98):
        i += 1
    if i < n and Int(buf[i - 1]) == ESC:
        i += 1  # the 7-bit introducer's second byte
    while i < n:
        var c = Int(buf[i])
        if c == ESC or c == ST or c == CAN or c == SUB:
            break
        i += 1
    if i >= n:
        return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))
    i += 1
    if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x5C:  # '\'
        i += 1
    return (i, _list1(SystemMsg(UnknownEventMsg(data=_raw_string(buf, 0, i)))))


# ---------------------------------------------------------------------------
# Top-level translation (uv Decode + tea translateInputEvent).
# ---------------------------------------------------------------------------


def translate_input(buf: List[UInt8]) raises -> Tuple[Int, List[SystemMsg]]:
    """Translate one input event from the start of buf: (bytes consumed,
    messages). Unknown events pass through as UnknownEventMsg (RT-100).

    A lone ESC at the end of the buffer decodes as the escape key (the
    streaming reader's timeout flush); a streaming program should only
    call this once a sequence is complete or the read timed out.
    """
    if len(buf) == 0:
        return (0, List[SystemMsg]())
    var b = Int(buf[0])
    if b == ESC:
        if len(buf) == 1:
            return (
                1,
                _list1(SystemMsg(KeyPressMsg(key=Key(code=KEY_ESCAPE)))),
            )
        var nx = Int(buf[1])
        if nx == 0x4F:  # 'O'
            return _translate_ss3(buf)
        if nx == 0x50:  # 'P'
            return _translate_dcs(buf)
        if nx == 0x5B:  # '['
            return _translate_csi(buf)
        if nx == 0x5D:  # ']'
            return _translate_osc(buf)
        if nx == 0x5F or nx == 0x5E or nx == 0x58:  # '_' '^' 'X'
            return _translate_st_terminated(buf)
        # alt-modified key: decode the rest, clear the text, add alt.
        var sub = _sub_buffer(buf, 1)
        var r = translate_input(sub)
        if len(r[1]) == 1 and r[1][0].isa[KeyPressMsg]():
            var k = r[1][0].unsafe_get[KeyPressMsg]().key
            k.text = ""
            k.mod = KeyMod(k.mod.bits | MOD_ALT)
            return (r[0] + 1, _list1(SystemMsg(KeyPressMsg(key=k))))
        # Not a key sequence: report a single escape key (upstream).
        return (
            1,
            _list1(SystemMsg(KeyPressMsg(key=Key(code=KEY_ESCAPE)))),
        )
    if b == 0x8F:  # 8-bit SS3
        return _translate_ss3(buf)
    if b == 0x90:  # 8-bit DCS
        return _translate_dcs(buf)
    if b == 0x9B:  # 8-bit CSI
        return _translate_csi(buf)
    if b == 0x9D:  # 8-bit OSC
        return _translate_osc(buf)
    if b == 0x9F or b == 0x9E or b == 0x98:  # 8-bit APC/PM/SOS
        return _translate_st_terminated(buf)
    if b <= US or b == DEL or b == 0x20:
        return (1, _list1(_control_msg(b)))
    if b >= 0x80 and b <= 0x9F:
        # Remaining C1 controls: ctrl+alt+<code-0x40>.
        return (
            1,
            _list1(
                SystemMsg(
                    KeyPressMsg(key=Key(code=b - 0x40, mod=KeyMod(MOD_CTRL | MOD_ALT)))
                )
            ),
        )
    var t = WidthTables()
    return _text_msg(t, buf)


def translate_all(buf: List[UInt8]) raises -> List[SystemMsg]:
    """Translate every complete event in buf (test/driver convenience)."""
    var out = List[SystemMsg]()
    var i = 0
    var n = len(buf)
    while i < n:
        var r = translate_input(_sub_buffer(buf, i))
        var consumed = r[0]
        if consumed <= 0:
            raise Error("translate_input made no progress")
        for m in r[1]:
            out.append(m.copy())
        i += consumed
    return out^
