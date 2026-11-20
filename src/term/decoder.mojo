"""tui.term.decoder: stateless input-event decoding (task W1.5; 00 §4.7-§4.8).

Ports ultraviolet's `decoder.go` (pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0) reduced to the events W1.5 owns,
plus the minimum shared machinery those events ride on: UTF-8 text and
control keys (the paste scanner accumulates their text), CSI/SS3 string
scanning, and the cancelled/unknown sequence events the scanner drops.

Requirements covered (all pinned byte-exact by the committed goldens,
decision D16):

- TERM-070 (MUST): SGR mouse `CSI < b;x;y M|m` with exactly 3 params; wire
  coordinates are 1-based, events are 0-based. Wrong param counts decode
  as unknown CSI. Golden: decode/mouse_sgr.json.
- TERM-071 (MUST): the button byte bits — 0-1 button, 4 shift, 8 alt,
  16 ctrl, 32 motion, 64 wheel, 128 extra buttons. Golden:
  decode/mouse_sgr.json, decode/mouse_x10.json.
- TERM-072 (MUST): wheel reports are always `MouseWheel` (never release);
  the motion bit makes `MouseMotion` even with an `m` final (Windows
  Terminal); otherwise `m` releases and `M` clicks. Golden:
  decode/mouse_sgr.json, decode/mouse_x10.json.
- TERM-073 (MUST): X10 mouse `CSI M Cb Cx Cy` consumes 3 raw bytes after
  the final, subtracting 32 (and 1 more for the 1-based wire coords);
  button 3 is a release of no button; fewer than 3 bytes is an unknown CSI
  of `ESC [ M`. Golden: decode/mouse_x10.json.
- TERM-078/TERM-081 (decode side): `CSI 200 ~` / `CSI 201 ~` decode as
  PasteStart/PasteEnd. Golden: decode/csi_tilde_keys.json (paste-marker
  rows), scan/bracketed_paste.json.
- TERM-083 (MUST): `CSI I` focuses, `CSI O` blurs. Golden: decode/replies
  rows focus/blur.
- TERM-084 (MUST): `CSI ? 997 ; 1 n` is a dark scheme, `; 2 n` light;
  other values are unknown CSI. Golden: decode/replies color-scheme rows.

The key model is `tui.term.key` (landed with W1.4) and the CSI letter-key
table is `tui.term.kitty.csi_letter_key` — the shared tables W1.4 seeded
for the later decoder waves. W1.3 owns the rest of upstream's decoder
(function/xterm key tables, legacy encodings, the full SS3 surface and
the tilde keys), W1.4 the kitty protocol and W1.6 the OSC/DCS reply
events; the dispatch here decodes only the sequences W1.5's goldens
exercise and returns unknown CSI for everything else, which keeps
`tui.term.reader` (the scanner) byte-exact for the bracketed-paste
goldens regardless: unhandled sequences are dropped inside a paste and
consumed outside it.
"""

from std.collections import List

from tui.term.key import (
    Key,
    KeyMod,
    MOD_ALT,
    MOD_CAPS_LOCK,
    MOD_CTRL,
    MOD_NUM_LOCK,
    MOD_SCROLL_LOCK,
    MOD_SHIFT,
    KEY_BACKSPACE,
    KEY_BEGIN,
    KEY_DELETE,
    KEY_END,
    KEY_ENTER,
    KEY_ESCAPE,
    KEY_EXTENDED,
    KEY_F1,
    KEY_HOME,
    KEY_KP_ENTER,
    KEY_KP_EQUAL,
    KEY_KP_MULTIPLY,
    KEY_TAB,
    KEY_UP,
    is_print,
)
from tui.term.kitty import csi_letter_key
from tui.term.mouse import (
    Mouse,
    MOUSE_BACKWARD,
    MOUSE_LEFT,
    MOUSE_NONE,
    MOUSE_WHEEL_UP,
    is_wheel,
    mouse_motion_string,
)
from tui.term.parser import (
    HAS_MORE_FLAG,
    MISSING_PARAM,
    param_has_more,
    param_value,
)
from tui.term.styled import string_from_bytes
from tui.term.width import WidthTables, next_cluster_len


# Control and C1 bytes (upstream x/ansi constants).
comptime ESC = 0x1B
comptime BEL = 0x07
comptime CAN = 0x18
comptime SUB = 0x1A
comptime DEL = 0x7F
comptime US = 0x1F
comptime SP = 0x20
comptime ST = 0x9C
comptime CSI_8BIT = 0x9B
comptime DCS_8BIT = 0x90
comptime OSC_8BIT = 0x9D
comptime APC_8BIT = 0x9F
comptime SOS_8BIT = 0x98
comptime PM_8BIT = 0x9E
comptime SS3_8BIT = 0x8F
comptime PAD = 0x80

comptime MAX_PARAMS = 32

# Legacy key-encoding flag bits (upstream LegacyKeyEncoding; W1.3 owns the
# flags, the bits are pinned by the decode goldens' `legacy` field).
comptime FLAG_CTRL_AT = 1
comptime FLAG_CTRL_I = 2
comptime FLAG_CTRL_M = 4
comptime CTRL_OPEN_BRACKET = 8
comptime FLAG_BACKSPACE = 16
comptime FLAG_FIND = 32
comptime FLAG_SELECT = 64
comptime FLAG_FKEYS = 128


# --- Event kinds (upstream event.go closed event set, W1.5 slice) ---


comptime EVENT_NONE = 0
comptime EVENT_KEY_PRESS = 1
comptime EVENT_KEY_RELEASE = 2
comptime EVENT_MOUSE_CLICK = 3
comptime EVENT_MOUSE_RELEASE = 4
comptime EVENT_MOUSE_WHEEL = 5
comptime EVENT_MOUSE_MOTION = 6
comptime EVENT_PASTE_START = 7
comptime EVENT_PASTE_END = 8
comptime EVENT_PASTE = 9
comptime EVENT_FOCUS = 10
comptime EVENT_BLUR = 11
comptime EVENT_DARK_COLOR_SCHEME = 12
comptime EVENT_LIGHT_COLOR_SCHEME = 13
comptime EVENT_IGNORED = 14  # cancelled sequence: consumed, never emitted
comptime EVENT_UNKNOWN = 15
comptime EVENT_UNKNOWN_CSI = 16
comptime EVENT_UNKNOWN_SS3 = 17
comptime EVENT_UNKNOWN_OSC = 18
comptime EVENT_UNKNOWN_DCS = 19
comptime EVENT_UNKNOWN_APC = 20
comptime EVENT_UNKNOWN_SOS = 21
comptime EVENT_UNKNOWN_PM = 22


@fieldwise_init
struct Event(Copyable, Movable):
    """One decoded terminal event (upstream event.go Event, tagged-struct
    form: Mojo has no interface dispatch, so the closed set carries its
    payload fields directly).

    `key` serves the key press/release kinds, `mouse` the mouse kinds,
    `text` the paste content, and `data` the raw bytes of unknown
    sequences (compared byte-exact by the goldens). At most one field is
    meaningful per kind.
    """

    var kind: Int
    var key: Key
    var mouse: Mouse
    var text: String
    var data: List[UInt8]


def _empty_mouse() -> Mouse:
    return Mouse(0, 0, 0, KeyMod())


def simple_event(kind: Int) -> Event:
    """An event with no payload (focus, blur, scheme, paste markers)."""
    return Event(
        kind, Key(), _empty_mouse(), "", List[UInt8]()
    )


def key_event(kind: Int, k: Key) -> Event:
    """A key press/release event."""
    return Event(kind, k, _empty_mouse(), "", List[UInt8]())


def mouse_event(kind: Int, m: Mouse) -> Event:
    """A mouse click/release/wheel/motion event."""
    return Event(kind, Key(), m, "", List[UInt8]())


def paste_event(content: String) -> Event:
    """TERM-078: one PasteEvent carrying the accumulated paste text."""
    return Event(
        EVENT_PASTE,
        Key(),
        _empty_mouse(),
        content,
        List[UInt8](),
    )


def data_event(kind: Int, buf: List[UInt8], start: Int, end_: Int) -> Event:
    """An unknown/cancelled sequence carrying its raw bytes
    [start, end_)."""
    var data = List[UInt8](capacity=max(end_ - start, 0))
    for i in range(start, end_):
        data.append(buf[i])
    return Event(kind, Key(), _empty_mouse(), "", data^)


def event_string(e: Event) -> String:
    """The event String() renderings the goldens pin (upstream event.go):
    keys render Key.String(), mouse events Mouse.string() (motion gets its
    `motion` suffix), Paste renders its content, unknown sequences their
    raw bytes."""
    if e.kind == EVENT_KEY_PRESS or e.kind == EVENT_KEY_RELEASE:
        return e.key.string()
    if e.kind == EVENT_MOUSE_MOTION:
        return mouse_motion_string(e.mouse)
    if (
        e.kind == EVENT_MOUSE_CLICK
        or e.kind == EVENT_MOUSE_RELEASE
        or e.kind == EVENT_MOUSE_WHEEL
    ):
        return e.mouse.string()
    if e.kind == EVENT_PASTE:
        return e.text
    if len(e.data) > 0:
        return string_from_bytes(e.data, 0, len(e.data))
    return ""


# --- Button-byte decoding (upstream decoder.go parseMouseButton) ---


def parse_mouse_button(
    b: Int,
) -> Tuple[KeyMod, Int, Bool, Bool]:
    """TERM-071: split a button byte into (mod, button, release, motion).

    Bits: 0-1 button (3 = release of no button), 4 shift, 8 alt, 16 ctrl,
    32 motion, 64 wheel, 128 extra buttons (backward/forward/10/11). The
    motion bit never applies to wheel buttons.
    """
    var bits = 0
    if b & 0x08 != 0:
        bits |= MOD_ALT
    if b & 0x10 != 0:
        bits |= MOD_CTRL
    if b & 0x04 != 0:
        bits |= MOD_SHIFT
    var mod = KeyMod(bits)

    var btn: Int
    var is_release = False
    if b & 0x80 != 0:
        btn = MOUSE_BACKWARD + (b & 0b11)
    elif b & 0x40 != 0:
        btn = MOUSE_WHEEL_UP + (b & 0b11)
    else:
        btn = MOUSE_LEFT + (b & 0b11)
        # X10 reports a button release as 0b11.
        if b & 0b11 == 0b11:
            btn = MOUSE_NONE
            is_release = True

    var is_motion = False
    if b & 0x20 != 0 and not is_wheel(btn):
        is_motion = True
    return (mod, btn, is_release, is_motion)


# --- The stateless decoder (upstream decoder.go EventDecoder) ---


struct EventDecoder(Copyable, Movable):
    """Decode one event per call from the head of a byte buffer
    (upstream EventDecoder.Decode). Stateless: every call starts from the
    ground state, so a caller re-feeds the unconsumed tail.

    `legacy` holds the LegacyKeyEncoding bits (W1.3); only the
    control-character spellings consult them today.
    """

    var legacy: Int

    def __init__(out self, legacy: Int = 0):
        self.legacy = legacy

    def decode(self, buf: List[UInt8], start: Int = 0) -> Tuple[Int, Event]:
        """Decode one event at `start`; returns (consumed, event).

        A lone `n` of 0 with EVENT_NONE only happens for an empty buffer.
        Possibly-incomplete sequences (a truncated CSI/OSC/DCS, a lone ESC)
        still return their bytes as EVENT_UNKNOWN so the scanner can hold
        them until more input or the escape timeout — exactly upstream's
        UnknownEvent contract.
        """
        var n = len(buf)
        if start >= n:
            return (0, simple_event(EVENT_NONE))

        var b = Int(buf[start])
        if b == ESC:
            if start + 1 >= n:
                # Escape key.
                return (
                    1,
                    key_event(EVENT_KEY_PRESS, Key(code=KEY_ESCAPE)),
                )
            var b2 = Int(buf[start + 1])
            if b2 == ord("O"):
                return self._parse_ss3(buf, start)
            if b2 == ord("P"):
                return self._parse_dcs(buf, start)
            if b2 == ord("["):
                return self._parse_csi(buf, start)
            if b2 == ord("]"):
                return self._parse_osc(buf, start)
            if b2 == ord("_"):
                return self._parse_st_terminated(
                    buf, start, ord("_"), EVENT_UNKNOWN_APC
                )
            if b2 == ord("^"):
                return self._parse_st_terminated(
                    buf, start, ord("^"), EVENT_UNKNOWN_PM
                )
            if b2 == ord("X"):
                return self._parse_st_terminated(
                    buf, start, ord("X"), EVENT_UNKNOWN_SOS
                )
            # Alt-modified key: decode the byte after ESC and add alt.
            var res = self.decode(buf, start + 1)
            var n_sub = res[0]
            var sub_ev = res[1].copy()
            if sub_ev.kind == EVENT_KEY_PRESS:
                sub_ev.key.text = ""
                sub_ev.key.mod = KeyMod(sub_ev.key.mod.bits | MOD_ALT)
                return (n_sub + 1, key_event(EVENT_KEY_PRESS, sub_ev.key))
            # Not a key sequence: a single escape key press.
            return (
                1,
                key_event(EVENT_KEY_PRESS, Key(code=KEY_ESCAPE)),
            )
        elif b == SS3_8BIT:
            return self._parse_ss3(buf, start)
        elif b == DCS_8BIT:
            return self._parse_dcs(buf, start)
        elif b == CSI_8BIT:
            return self._parse_csi(buf, start)
        elif b == OSC_8BIT:
            return self._parse_osc(buf, start)
        elif b == APC_8BIT:
            return self._parse_st_terminated(
                buf, start, ord("_"), EVENT_UNKNOWN_APC
            )
        elif b == PM_8BIT:
            return self._parse_st_terminated(
                buf, start, ord("^"), EVENT_UNKNOWN_PM
            )
        elif b == SOS_8BIT:
            return self._parse_st_terminated(
                buf, start, ord("X"), EVENT_UNKNOWN_SOS
            )
        elif b <= US or b == DEL or b == SP:
            return (1, self._control_event(b))
        elif b >= PAD and b <= APC_8BIT:
            # C1 control: ctrl+alt+<code-0x40> (UTF-8 never starts here).
            return (
                1,
                key_event(
                    EVENT_KEY_PRESS,
                    Key(mod=KeyMod(MOD_CTRL | MOD_ALT), code=b - 0x40),
                ),
            )
        else:
            return self._parse_utf8(buf, start)

    # --- control characters (upstream parseControl) ---

    def _control_event(self, b: Int) -> Event:
        """Control characters decode as their ctrl-spelled keys
        (upstream parseControl); the legacy bits select the alternate
        spellings W1.3 pins."""
        if b == 0x00:
            if self.legacy & FLAG_CTRL_AT != 0:
                return key_event(
                    EVENT_KEY_PRESS, Key(mod=KeyMod(MOD_CTRL), code=ord("@"))
                )
            return key_event(
                EVENT_KEY_PRESS, Key(mod=KeyMod(MOD_CTRL), code=ord(" "))
            )
        if b == 0x08:  # BS
            return key_event(
                EVENT_KEY_PRESS, Key(mod=KeyMod(MOD_CTRL), code=ord("h"))
            )
        if b == 0x09:  # HT
            if self.legacy & FLAG_CTRL_I != 0:
                return key_event(
                    EVENT_KEY_PRESS,
                    Key(mod=KeyMod(MOD_CTRL), code=ord("i")),
                )
            return key_event(EVENT_KEY_PRESS, Key(code=KEY_TAB))
        if b == 0x0D:  # CR
            if self.legacy & FLAG_CTRL_M != 0:
                return key_event(
                    EVENT_KEY_PRESS,
                    Key(mod=KeyMod(MOD_CTRL), code=ord("m")),
                )
            return key_event(EVENT_KEY_PRESS, Key(code=KEY_ENTER))
        if b == 0x1B:  # ESC
            if self.legacy & CTRL_OPEN_BRACKET != 0:
                return key_event(
                    EVENT_KEY_PRESS,
                    Key(mod=KeyMod(MOD_CTRL), code=ord("[")),
                )
            return key_event(EVENT_KEY_PRESS, Key(code=KEY_ESCAPE))
        if b == 0x7F:  # DEL
            if self.legacy & FLAG_BACKSPACE != 0:
                return key_event(EVENT_KEY_PRESS, Key(code=KEY_DELETE))
            return key_event(EVENT_KEY_PRESS, Key(code=KEY_BACKSPACE))
        if b == 0x20:  # SP
            return key_event(
                EVENT_KEY_PRESS, Key(text=" ", code=ord(" "))
            )
        if b >= 0x01 and b <= 0x1A:
            return key_event(
                EVENT_KEY_PRESS,
                Key(mod=KeyMod(MOD_CTRL), code=b + 0x60),
            )
        if b >= 0x1C and b <= 0x1F:
            return key_event(
                EVENT_KEY_PRESS,
                Key(mod=KeyMod(MOD_CTRL), code=b + 0x40),
            )
        var single = List[UInt8](capacity=1)
        single.append(UInt8(b))
        return Event(
            EVENT_UNKNOWN, Key(), _empty_mouse(), "", single^
        )

    # --- UTF-8 text (upstream parseUtf8) ---

    def _parse_utf8(self, buf: List[UInt8], start: Int) -> Tuple[Int, Event]:
        var c = Int(buf[start])
        if c <= US or c == DEL:
            return (1, self._control_event(c))
        if c > US and c < DEL:
            # ASCII printable; upper case becomes lower+shift.
            var code = c
            var shifted = 0
            var mod = KeyMod()
            if code >= ord("A") and code <= ord("Z"):
                shifted = code
                code += 32
                mod = KeyMod(MOD_SHIFT)
            return (
                1,
                key_event(
                    EVENT_KEY_PRESS,
                    Key(
                        text=String(chr(code)),
                        mod=mod,
                        code=code,
                        shifted_code=shifted,
                    ),
                ),
            )

        var dec = utf8_decode(buf, start)
        if not dec[2]:
            # Invalid UTF-8: one unknown byte (upstream utf8.RuneError).
            return (1, data_event(EVENT_UNKNOWN, buf, start, start + 1))

        # A whole grapheme cluster is one key event; multi-rune clusters
        # (emoji ZWJ families, flags) carry KEY_EXTENDED as their code.
        var t = WidthTables()
        var clen = next_cluster_len(t, buf, start)
        if clen < dec[1]:
            clen = dec[1]
        var text = string_from_bytes(buf, start, clen)
        var code = dec[0]
        if clen > dec[1]:
            code = KEY_EXTENDED
        return (
            clen,
            key_event(EVENT_KEY_PRESS, Key(text=text, code=code)),
        )

    # --- CSI (upstream parseCsi) ---

    def _parse_csi(
        self, buf: List[UInt8], start: Int
    ) -> Tuple[Int, Event]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # alt+[ shortcut.
            return (
                2,
                key_event(
                    EVENT_KEY_PRESS,
                    Key(mod=KeyMod(MOD_ALT), code=Int(buf[start + 1])),
                ),
            )

        var i = start
        if Int(buf[i]) == CSI_8BIT or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == ord("["):
            i += 1

        # Private-parameter prefix byte, 0x3C-0x3F ('<' '=' '>' '?'):
        # recorded, not consumed — the parameter scan re-scans it (the
        # first slot is zero-initialised exactly like upstream's local
        # array, so `CSI ? u`-style empty fields read 0; see the kitty
        # module docstring for the quirk's provenance).
        var prefix = 0
        if i < n:
            var pb = Int(buf[i])
            if pb >= 0x3C and pb <= 0x3F:
                prefix = pb

        # Parameter bytes 0x30-0x3F, packed like tui.term.parser
        # (value | HAS_MORE_FLAG, MISSING_PARAM after a separator).
        var params = List[Int](capacity=MAX_PARAMS)
        params.append(0)  # zero-initialised, like upstream
        var params_len = 0
        var j = 0
        while i < n and params_len < MAX_PARAMS:
            var c = Int(buf[i])
            if c < 0x30 or c > 0x3F:
                break
            if c >= ord("0") and c <= ord("9"):
                var v = param_value(params[params_len], 0)
                params[params_len] = (v * 10 + (c - ord("0"))) | (
                    params[params_len] & HAS_MORE_FLAG
                )
            if c == 0x3A:  # ':' subparameters (kitty protocol, W1.4)
                params[params_len] |= HAS_MORE_FLAG
            if c == 0x3B or c == 0x3A:
                params_len += 1
                if params_len < MAX_PARAMS:
                    params.append(MISSING_PARAM)
            i += 1
            j += 1
        if j > 0 and params_len < MAX_PARAMS:
            params_len += 1

        # Intermediate bytes 0x20-0x2F.
        var intermed = 0
        while i < n and Int(buf[i]) >= 0x20 and Int(buf[i]) <= 0x2F:
            intermed = Int(buf[i])
            i += 1

        # Final byte 0x40-0x7E.
        if i >= n or Int(buf[i]) < 0x40 or Int(buf[i]) > 0x7E:
            # Truncated: hand back the bytes as unknown so the scanner can
            # wait for more input. (The URxvt `CSI n $` repair is W1.3's;
            # kitty._scan_csi carries it for the kitty surface.)
            return (i - start, data_event(EVENT_UNKNOWN, buf, start, i))
        var final = Int(buf[i])
        i += 1

        # --- dispatch ---

        # TERM-070..072: SGR mouse, `CSI < b;x;y (M|m)` with 3 params.
        if prefix == 0x3C and (final == ord("M") or final == ord("m")):
            if params_len == 3:
                return (
                    i - start,
                    _parse_sgr_mouse(final, params, params_len),
                )
            return (
                i - start,
                data_event(EVENT_UNKNOWN_CSI, buf, start, i),
            )

        # TERM-073: X10 mouse, `CSI M Cb Cx Cy`.
        if prefix == 0 and intermed == 0 and final == ord("M"):
            if i + 3 > n:
                return (
                    i - start,
                    data_event(EVENT_UNKNOWN_CSI, buf, start, i),
                )
            return (
                i + 3 - start,
                _parse_x10_mouse(buf, i),
            )

        # TERM-084: colour-scheme DSR reply `CSI ? 997 ; n`.
        if prefix == 0x3F and final == ord("n"):
            var report = _param(params, params_len, 0, -1)
            var dark_light = _param(params, params_len, 1, -1)
            if report == 997:
                if dark_light == 1:
                    return (i - start, simple_event(EVENT_DARK_COLOR_SCHEME))
                if dark_light == 2:
                    return (i - start, simple_event(EVENT_LIGHT_COLOR_SCHEME))
            return (
                i - start,
                data_event(EVENT_UNKNOWN_CSI, buf, start, i),
            )

        # TERM-083: focus/blur.
        if prefix == 0 and intermed == 0 and final == ord("I"):
            return (i - start, simple_event(EVENT_FOCUS))
        if prefix == 0 and intermed == 0 and final == ord("O"):
            return (i - start, simple_event(EVENT_BLUR))

        # TERM-081 (decode side): bracketed-paste markers. The kitty
        # decoder (W1.4) explicitly leaves 200/201 here; the VT220 tilde
        # keys and rxvt @/^ finals are W1.3.
        if (
            prefix == 0
            and intermed == 0
            and (final == ord("~") or final == ord("@") or final == ord("^"))
        ):
            if params_len == 0:
                return (
                    i - start,
                    data_event(EVENT_UNKNOWN_CSI, buf, start, i),
                )
            var param = _param(params, params_len, 0, 0)
            if final == ord("~") and param == 200:
                return (i - start, simple_event(EVENT_PASTE_START))
            if final == ord("~") and param == 201:
                return (i - start, simple_event(EVENT_PASTE_END))
            return (
                i - start,
                data_event(EVENT_UNKNOWN_CSI, buf, start, i),
            )

        # Win32 input mode `CSI vk;sc;uc;kd;cs;rc _` (paste goldens feed it
        # through TERM-079's scanner; the full table is W1.3).
        if prefix == 0 and intermed == 0 and final == ord("_"):
            if params_len != 6:
                return (
                    i - start,
                    data_event(EVENT_UNKNOWN_CSI, buf, start, i),
                )
            var vk = _param(params, params_len, 0, 0)
            var uc = _param(params, params_len, 2, 0)
            var kd = _param(params, params_len, 3, 0)
            var cs = _param(params, params_len, 4, 0)
            return (i - start, _win32_key_event(vk, uc, kd == 1, cs))

        # CSI letter keys — the shared W1.4 table (arrows, home/end,
        # F1-F4, shift+tab, rxvt shifted arrows), with the upstream
        # `CSI 1 ; mod <letter>` modifier logic.
        if prefix == 0 and intermed == 0:
            var lk = csi_letter_key(final)
            if lk[0] != 0:
                var id_ = _param(params, params_len, 0, 1)
                var lmod = _param(params, params_len, 1, 1)
                if (
                    params_len > 2 and not param_has_more(_slot(params, 1))
                ) or id_ != 1:
                    return (
                        i - start,
                        data_event(EVENT_UNKNOWN_CSI, buf, start, i),
                    )
                var k = Key(code=lk[0], mod=KeyMod(lk[1]))
                if params_len > 1 and id_ == 1 and lmod != -1:
                    k.mod = KeyMod(k.mod.bits | (lmod - 1))
                return (i - start, key_event(EVENT_KEY_PRESS, k))

        # XTerm modifyOtherKeys (`CSI > 4 ; n m`), kitty `CSI u` (W1.4's
        # decode_kitty) and the W1.3/W1.6 surfaces: unknown CSI here.
        return (i - start, data_event(EVENT_UNKNOWN_CSI, buf, start, i))

    # --- SS3 (upstream parseSs3) ---

    def _parse_ss3(
        self, buf: List[UInt8], start: Int
    ) -> Tuple[Int, Event]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # alt+shift+o shortcut.
            return (
                2,
                key_event(
                    EVENT_KEY_PRESS,
                    Key(
                        mod=KeyMod(MOD_SHIFT | MOD_ALT),
                        code=_lower_ascii(Int(buf[start + 1])),
                    ),
                ),
            )
        var i = start
        if Int(buf[i]) == SS3_8BIT or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == ord("O"):
            i += 1

        # Modifier digits.
        var mod = 0
        while i < n and Int(buf[i]) >= ord("0") and Int(buf[i]) <= ord("9"):
            mod = mod * 10 + (Int(buf[i]) - ord("0"))
            i += 1

        # GL character, 0x21-0x7E.
        if i >= n or Int(buf[i]) < 0x21 or Int(buf[i]) > 0x7E:
            return (i - start, data_event(EVENT_UNKNOWN, buf, start, i))
        var gl = Int(buf[i])
        i += 1

        var code: Int
        var kmod = 0
        if gl >= ord("a") and gl <= ord("d"):
            code = KEY_UP + (gl - ord("a"))
            kmod = MOD_CTRL
        elif gl >= ord("A") and gl <= ord("D"):
            code = KEY_UP + (gl - ord("A"))
        elif gl == ord("E"):
            code = KEY_BEGIN
        elif gl == ord("F"):
            code = KEY_END
        elif gl == ord("H"):
            code = KEY_HOME
        elif gl >= ord("P") and gl <= ord("S"):
            code = KEY_F1 + (gl - ord("P"))
        elif gl == ord("M"):
            code = KEY_KP_ENTER
        elif gl == ord("X"):
            code = KEY_KP_EQUAL
        elif gl >= ord("j") and gl <= ord("y"):
            code = KEY_KP_MULTIPLY + (gl - ord("j"))
        else:
            return (
                i - start,
                data_event(EVENT_UNKNOWN_SS3, buf, start, i),
            )

        if mod > 0:
            kmod |= mod - 1
        return (
            i - start,
            key_event(EVENT_KEY_PRESS, Key(code=code, mod=KeyMod(kmod))),
        )

    # --- OSC (upstream parseOsc, scanning only) ---

    def _parse_osc(
        self, buf: List[UInt8], start: Int
    ) -> Tuple[Int, Event]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # alt+] shortcut.
            return (
                2,
                key_event(
                    EVENT_KEY_PRESS,
                    Key(mod=KeyMod(MOD_ALT), code=Int(buf[start + 1])),
                ),
            )
        var i = start
        if Int(buf[i]) == OSC_8BIT or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == ord("]"):
            i += 1

        # Scan past the command number and ';' to the data, then to the
        # terminator: BEL, ESC (ST), 0x9c, CAN or SUB.
        var data_start = start
        while i < n and Int(buf[i]) >= ord("0") and Int(buf[i]) <= ord("9"):
            i += 1
        if i < n and Int(buf[i]) == ord(";"):
            i += 1
            data_start = i
        while i < n:
            var c = Int(buf[i])
            if c == BEL or c == ESC or c == ST or c == CAN or c == SUB:
                break
            i += 1
        if i >= n:
            # Unterminated: unknown, so the scanner waits.
            return (i - start, data_event(EVENT_UNKNOWN, buf, start, i))
        var data_end = i
        var term = Int(buf[i])
        i += 1
        if term == CAN or term == SUB:
            return (i - start, data_event(EVENT_IGNORED, buf, start, i))
        if term == ESC:
            if i >= n or Int(buf[i]) != ord("\\"):
                # Cancelled (or a bare ESC]: the alt+] key upstream
                # re-synthesizes). Treat as ignored like upstream's
                # cancelled sequences; W1.6 owns the fine distinctions.
                if i - start == 2:
                    return (
                        2,
                        key_event(
                            EVENT_KEY_PRESS,
                            Key(
                                mod=KeyMod(MOD_ALT),
                                code=Int(buf[start + 1]),
                            ),
                        ),
                    )
                return (i - start, data_event(EVENT_IGNORED, buf, start, i))
            i += 1
        if data_end <= data_start:
            # Empty payload: unknown (raw), not an OSC reply.
            return (i - start, data_event(EVENT_UNKNOWN, buf, start, i))
        # The OSC reply events (colours, clipboard, ...) are W1.6
        # (TERM-085..TERM-100); the bytes ride along as unknown OSC.
        return (i - start, data_event(EVENT_UNKNOWN_OSC, buf, start, i))

    # --- DCS (upstream parseDcs, scanning only) ---

    def _parse_dcs(
        self, buf: List[UInt8], start: Int
    ) -> Tuple[Int, Event]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # alt+shift+p shortcut.
            return (
                2,
                key_event(
                    EVENT_KEY_PRESS,
                    Key(
                        mod=KeyMod(MOD_SHIFT | MOD_ALT),
                        code=_lower_ascii(Int(buf[start + 1])),
                    ),
                ),
            )
        var i = start
        if Int(buf[i]) == DCS_8BIT or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == ord("P"):
            i += 1

        # Prefix byte 0x3C-0x3F, parameter bytes 0x30-0x3F (the prefix is
        # absorbed), intermediate bytes 0x20-0x2F, final byte 0x40-0x7E —
        # the same ranges parseCsi scans.
        if i < n and Int(buf[i]) >= 0x3C and Int(buf[i]) <= 0x3F:
            pass  # prefix; consumed by the parameter scan below
        var params_len = 0
        var j = 0
        while i < n and params_len < 16:
            var c = Int(buf[i])
            if c < 0x30 or c > 0x3F:
                break
            if c == 0x3B or c == 0x3A:
                params_len += 1
            i += 1
            j += 1
        if j > 0 and params_len < 16:
            params_len += 1
        while i < n and Int(buf[i]) >= 0x20 and Int(buf[i]) <= 0x2F:
            i += 1
        if i >= n or Int(buf[i]) < 0x40 or Int(buf[i]) > 0x7E:
            return (i - start, data_event(EVENT_UNKNOWN, buf, start, i))
        i += 1

        # Data, ST-terminated (BEL does not terminate a DCS upstream).
        while i < n:
            var c = Int(buf[i])
            if c == ST or c == ESC:
                break
            i += 1
        if i >= n:
            return (i - start, data_event(EVENT_UNKNOWN, buf, start, i))
        i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == ord("\\"):
            i += 1
        # DCS replies (XTGETTCAP, kitty version, ...) are W1.6.
        return (i - start, data_event(EVENT_UNKNOWN_DCS, buf, start, i))

    # --- APC/PM/SOS (upstream parseStTerminated, scanning only) ---

    def _parse_st_terminated(
        self,
        buf: List[UInt8],
        start: Int,
        intro7: Int,
        unknown_kind: Int,
    ) -> Tuple[Int, Event]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            var code = Int(buf[start + 1])
            var kmod = MOD_ALT
            if intro7 == ord("X"):
                # alt+shift+x (SOS keeps upstream's lower-casing).
                code = _lower_ascii(code)
                kmod = MOD_SHIFT | MOD_ALT
            return (
                2,
                key_event(EVENT_KEY_PRESS, Key(mod=KeyMod(kmod), code=code)),
            )
        var i = start
        var intro8 = (
            APC_8BIT
            if intro7 == ord("_")
            else PM_8BIT if intro7 == ord("^") else SOS_8BIT
        )
        if Int(buf[i]) == intro8 or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == intro7:
            i += 1
        while i < n:
            var c = Int(buf[i])
            if c == ESC or c == ST or c == CAN or c == SUB:
                break
            i += 1
        if i >= n:
            return (i - start, data_event(EVENT_UNKNOWN, buf, start, i))
        var term = Int(buf[i])
        i += 1
        if term == CAN or term == SUB:
            return (i - start, data_event(EVENT_IGNORED, buf, start, i))
        if term == ESC:
            if i >= n or Int(buf[i]) != ord("\\"):
                return (i - start, data_event(EVENT_IGNORED, buf, start, i))
            i += 1
        # Kitty graphics (APC G) and the rest are W1.6.
        return (i - start, data_event(unknown_kind, buf, start, i))


# --- SGR / X10 mouse construction (upstream parseSGR/X10MouseEvent) ---


def _parse_sgr_mouse(
    final: Int, params: List[Int], params_len: Int
) -> Event:
    """TERM-070/072: build the mouse event from `CSI < b;x;y (M|m)`."""
    var x = _param(params, params_len, 1, 1) - 1
    var y = _param(params, params_len, 2, 1) - 1
    var b = _param(params, params_len, 0, 0)
    var release = final == ord("m")
    var parsed = parse_mouse_button(b)
    var m = Mouse(x, y, parsed[1], parsed[0])

    # Wheel buttons never release; motion wins over release (Windows
    # Terminal reports motion with an `m` final).
    if is_wheel(m.button):
        return mouse_event(EVENT_MOUSE_WHEEL, m)
    elif parsed[3] == False and release:
        return mouse_event(EVENT_MOUSE_RELEASE, m)
    elif parsed[3]:
        return mouse_event(EVENT_MOUSE_MOTION, m)
    return mouse_event(EVENT_MOUSE_CLICK, m)


def _parse_x10_mouse(buf: List[UInt8], i: Int) -> Event:
    """TERM-073: build the mouse event from the 3 raw bytes at `i`
    (Cb, Cx, Cy after `CSI M`), each offset by 32, coordinates 1-based."""
    var b = Int(buf[i])
    if b >= 0x20:
        b -= 0x20
    var parsed = parse_mouse_button(b)
    var x = Int(buf[i + 1]) - 0x20 - 1
    var y = Int(buf[i + 2]) - 0x20 - 1
    var m = Mouse(x, y, parsed[1], parsed[0])
    if is_wheel(m.button):
        return mouse_event(EVENT_MOUSE_WHEEL, m)
    elif parsed[3]:
        return mouse_event(EVENT_MOUSE_MOTION, m)
    elif parsed[2]:
        return mouse_event(EVENT_MOUSE_RELEASE, m)
    return mouse_event(EVENT_MOUSE_CLICK, m)


# --- win32 input mode (upstream parseWin32InputKeyEvent, minimal) ---

# Console key-state bits (upstream x/windows constants).
comptime WIN_SHIFT_PRESSED = 0x1
comptime WIN_LEFT_ALT_PRESSED = 0x2
comptime WIN_RIGHT_ALT_PRESSED = 0x4
comptime WIN_LEFT_CTRL_PRESSED = 0x8
comptime WIN_RIGHT_CTRL_PRESSED = 0x10
comptime WIN_CAPSLOCK_ON = 0x80
comptime WIN_NUMLOCK_ON = 0x20
comptime WIN_SCROLLLOCK_ON = 0x40


def _is_control_rune(r: Int) -> Bool:
    """unicode.IsControl."""
    return (r >= 0 and r <= 0x1F) or r == 0x7F


def _win32_base_code(vk: Int) -> Int:
    """The PC-101 base key for a virtual key code (upstream's VK table,
    the entries the paste golden needs; anything else passes through as
    its rune — W1.3 owns the full table)."""
    if vk == KEY_ENTER:
        return KEY_ENTER
    if vk == KEY_TAB:
        return KEY_TAB
    if vk >= ord("0") and vk <= ord("9"):
        return vk
    if vk >= ord("A") and vk <= ord("Z"):
        return vk + 32
    return vk


def _win32_key_event(vk: Int, r: Int, key_down: Bool, cs: Int) -> Event:
    """A win32-input-mode key event: `Code = BaseCode` unless the unicode
    char is a printable; `Text` is set only when printable and the control
    key state allows (none, shift, capslock, shift+capslock or AltGr)."""
    var base = _win32_base_code(vk)
    if vk == 0:
        base = r
    var code = base
    if not _is_control_rune(r):
        code = r

    var cks = cs & ~WIN_NUMLOCK_ON & ~WIN_SCROLLLOCK_ON
    var alt_gr = (
        cks & (WIN_LEFT_CTRL_PRESSED | WIN_RIGHT_ALT_PRESSED)
        == (WIN_LEFT_CTRL_PRESSED | WIN_RIGHT_ALT_PRESSED)
    )
    var text = ""
    if not _is_control_rune(r):
        if is_print(code) and (
            cks == 0
            or cks == WIN_SHIFT_PRESSED
            or cks == WIN_CAPSLOCK_ON
            or cks == (WIN_SHIFT_PRESSED | WIN_CAPSLOCK_ON)
            or alt_gr
        ):
            text = String(chr(code))

    var bits = 0
    if cks & (WIN_LEFT_CTRL_PRESSED | WIN_RIGHT_CTRL_PRESSED) != 0:
        bits |= MOD_CTRL
    if cks & (WIN_LEFT_ALT_PRESSED | WIN_RIGHT_ALT_PRESSED) != 0:
        bits |= MOD_ALT
    if cks & WIN_SHIFT_PRESSED != 0:
        bits |= MOD_SHIFT
    if cks & WIN_CAPSLOCK_ON != 0:
        bits |= MOD_CAPS_LOCK
    if cks & WIN_NUMLOCK_ON != 0:
        bits |= MOD_NUM_LOCK
    if cks & WIN_SCROLLLOCK_ON != 0:
        bits |= MOD_SCROLL_LOCK

    var kind = EVENT_KEY_PRESS if key_down else EVENT_KEY_RELEASE
    return key_event(
        kind, Key(text=text, mod=KeyMod(bits), code=code, base_code=base)
    )


# --- param helpers ---


def _slot(params: List[Int], i: Int) -> Int:
    """The packed parameter at index i (MISSING_PARAM when out of range)."""
    if i < 0 or i >= len(params):
        return MISSING_PARAM
    return params[i]


def _param(params: List[Int], params_len: Int, i: Int, default: Int) -> Int:
    """ansi.Params.Param(i, def): the value, or the default when the
    parameter is out of range or missing."""
    if i < 0 or i >= params_len:
        return default
    return param_value(params[i], default)


def _lower_ascii(c: Int) -> Int:
    if c >= ord("A") and c <= ord("Z"):
        return c + 32
    return c


# --- UTF-8 validation (Go utf8.DecodeRune rules) ---


def utf8_decode(buf: List[UInt8], i: Int) -> Tuple[Int, Int, Bool]:
    """Decode one rune at buf[i] -> (codepoint, size, valid). Mirrors Go's
    utf8.DecodeRune: any invalid or truncated encoding is (0xFFFD, 1,
    False)."""
    var n = len(buf)
    var b0 = Int(buf[i])
    if b0 < 0x80:
        return (b0, 1, True)

    var need: Int
    var cp: Int
    var lo = 0x80
    var hi = 0xBF
    if b0 >= 0xC2 and b0 <= 0xDF:
        need = 1
        cp = b0 & 0x1F
    elif b0 == 0xE0:
        need = 2
        cp = 0
        lo = 0xA0
    elif b0 >= 0xE1 and b0 <= 0xEC:
        need = 2
        cp = b0 & 0x0F
    elif b0 == 0xED:
        need = 2
        cp = 0x0D
        hi = 0x9F  # no surrogates
    elif b0 >= 0xEE and b0 <= 0xEF:
        need = 2
        cp = b0 & 0x0F
    elif b0 == 0xF0:
        need = 3
        cp = 0
        lo = 0x90
    elif b0 >= 0xF1 and b0 <= 0xF3:
        need = 3
        cp = b0 & 0x07
    elif b0 == 0xF4:
        need = 3
        cp = 0x07
        hi = 0x8F
    else:
        return (0xFFFD, 1, False)

    var k = 1
    while k <= need:
        if i + k >= n:
            return (0xFFFD, 1, False)
        var b = Int(buf[i + k])
        if k == 1:
            if b < lo or b > hi:
                return (0xFFFD, 1, False)
        else:
            if b < 0x80 or b > 0xBF:
                return (0xFFFD, 1, False)
        cp = (cp << 6) | (b & 0x3F)
        k += 1
    return (cp, 1 + need, True)
