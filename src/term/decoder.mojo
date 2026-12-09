"""tui.term.decoder: stateless input-event decoding.

Two decoders share this module since the W1.3/W1.5 landing merge; both
port charmbracelet/ultraviolet `decoder.go`/`event.go` (pinned a45b7c86)
with different event surfaces. Upstream is read for behaviour only.

- `EventDecoder` (W1.3, 00 §4.4-§4.5) decodes to the flat `DecoderEvent`
  struct: byte dispatch and C0/C1 controls (TERM-031..TERM-045), CSI/SS3
  keys, legacy and xterm (TERM-046..TERM-058), the kitty CSI u surface
  via `tui.term.kitty`, xterm modifyOtherKeys and cursor-position
  reports.
- `ScanDecoder` (W1.5, 00 §4.7-§4.8, renamed from W1.5's EventDecoder at
  the landing merge) decodes to the closed upstream `Event` set the
  bracketed-paste scanner (`tui.term.reader`) consumes: SGR/X10 mouse
  (TERM-070..TERM-073, wrong param counts and short X10 tails decode as
  unknown CSI), wheel reports always MouseWheel and the motion bit wins
  over an `m` release final (TERM-072), bracketed-paste markers
  `CSI 200~`/`CSI 201~` and accumulated paste text (TERM-078/TERM-081),
  focus/blur `CSI I`/`CSI O` (TERM-083) and the colour-scheme DSR
  `CSI ? 997 ; 1|2 n` (TERM-084), plus the minimum key/UTF-8 text
  machinery the scanner's goldens exercise; everything else returns
  unknown CSI so the scanner stays byte-exact either way.

Builds on the wave-1 modules that landed first:

- `tui.term.key` (W1.4): the shared `Key`/`KeyMod` model, key codes and
  name tables, `String()`/`Keystroke()`.
- `tui.term.kitty` (W1.4): `parse_kitty_keyboard` (CSI u), the CSI `? u`
  enhancements report and `parse_kitty_ext` (the event-type sub-parameter,
  TERM-064) are delegated to wholesale, and the shared CSI tilde/letter key
  tables are extended here with the legacy Find/Select encodings
  (TERM-050) and the `R` cursor-position/F3 ambiguity (TERM-053).
- `tui.term.parser` (W1.8): the x/ansi parameter packing helpers.
- `tui.term.mouse` (W1.5): the shared `Mouse` model the scan decoder's
  mouse events carry.

Scope boundaries (adjacent tasks extend this module in place):

- SGR/X10 mouse content (TERM-070..TERM-073, W1.5) lives in the
  ScanDecoder below; the W1.3 key decoder keeps upstream's X10 length
  boundary (fewer than 3 bytes after `CSI M` -> UnknownCsi) because the
  W1.3 goldens pin it, and reports a complete X10/SGR report as
  UnknownCsi rather than a mouse event.
- OSC/DCS/APC/PM/SOS *structure* parsing (introducers, parameters,
  terminators, cancels) is ported in both decoders (TERM-033/TERM-046/
  TERM-047 territory), but reply *content* (colours, clipboard, DA1/DA2/
  DA3, XTVERSION, XTGETTCAP, DECRPM, window ops, kitty graphics;
  TERM-083..TERM-103, W1.6) reports `UnknownOsc`/`UnknownDcs`/
  `UnknownApc` with upstream's consumed length. Focus/blur (CSI I/O) are
  structurally trivial and ported.
- Win32 input mode (TERM-099) is deferred with Windows (owner decision
  D10); the ScanDecoder carries only the minimal win32 key event the
  paste goldens exercise.

Faithful quirks (each recorded in docs/spec-corrections.md):

- `UnknownEvent(b[0])` for invalid UTF-8 leads re-encodes the byte as a
  rune (Go's deprecated string(byte) conversion), so the event carries the
  UTF-8 encoding of the Latin-1 byte while consuming one byte (TERM-045).
- A CSI that stops on a `$` intermediate without a final byte re-parses
  with `~` and adds shift (URxvt); an unknown tilde number under `$`
  yields the raw-flavoured Unknown, not UnknownCsi (TERM-050/TERM-051).
"""

from std.collections import List, Optional

from tui.term.key import (
    Key,
    KeyMod,
    MOD_SHIFT,
    MOD_ALT,
    MOD_CTRL,
    MOD_META,
    MOD_CAPS_LOCK,
    MOD_NUM_LOCK,
    MOD_SCROLL_LOCK,
    KEY_EXTENDED,
    KEY_UP,
    KEY_BEGIN,
    KEY_FIND,
    KEY_INSERT,
    KEY_DELETE,
    KEY_SELECT,
    KEY_PG_UP,
    KEY_PG_DOWN,
    KEY_HOME,
    KEY_END,
    KEY_TAB,
    KEY_ENTER,
    KEY_ESCAPE,
    KEY_BACKSPACE,
    KEY_SPACE,
    KEY_F1,
    KEY_KP_ENTER,
    KEY_KP_EQUAL,
    KEY_KP_MULTIPLY,
    to_lower,
    is_print,
)
from tui.term.kitty import (
    KittyDecode,
    KD_PRESS,
    KD_RELEASE,
    KD_ENHANCEMENTS,
    parse_kitty_keyboard,
    parse_kitty_ext,
    parse_keyboard_enhancements,
    _csi_tilde_key,
    csi_letter_key,
)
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
    ESC,
    HAS_MORE_FLAG,
    PARAM_MASK,
    MISSING_PARAM,
    param_value,
    param_has_more,
)
from tui.term.styled import string_from_bytes
from tui.term.width import WidthTables, next_cluster_len


# --- C0/C1 byte constants (ansi package values; parser owns the rest) ---


comptime BEL = 0x07
comptime CAN = 0x18
comptime SUB = 0x1A
comptime DEL = 0x7F
comptime US = 0x1F
comptime SP = 0x20

comptime SS3 = 0x8F
comptime DCS = 0x90
comptime OSC = 0x9D
comptime PM = 0x9E
comptime APC = 0x9F
comptime SOS = 0x98
comptime ST = 0x9C
comptime PAD = 0x80  # first C1 control

comptime CSI = 0x9B  # parser exports CSI_8BIT under its own name


comptime MAX_PARAMS = 32  # parser.MAX_PARAMS is private; same value


# --- parameter access (upstream ansi.Params.Param semantics) ---


def _param_ok(params: List[Int], i: Int) -> Bool:
    """ansi.Params.Param's ok result: the slot exists and carries a value
    (not the missing sentinel; a ':'-subparameter slot is still present)."""
    if i < 0 or i >= len(params):
        return False
    return params[i] & PARAM_MASK != MISSING_PARAM


def _param_at(params: List[Int], i: Int, default: Int) -> Int:
    """ansi.Params.Param(i, def): def when out of range or missing.

    Callers pass the list trimmed to the sequence's parameter count, so
    `len(params)` here equals upstream's paramsLen.
    """
    if i < 0 or i >= len(params):
        return default
    return param_value(params[i], default)


def _has_more_at(params: List[Int], i: Int) -> Bool:
    if i < 0 or i >= len(params):
        return False
    return param_has_more(params[i])


def _w13_letter_key(fin: Int) -> Tuple[Int, Int]:
    """The CSI letter-key table (decoder.go's switch) with 'R' included:
    upstream's letter case lists 'P','Q','R','S' -> F1..F4, and the bare
    `CSI R` (paramsLen == 0) falls through the cursor-position case into
    it as unmodified F3 — the other half of the TERM-053 ambiguity.
    kitty's shared table leaves 'R' to W1.3 for exactly this reason."""
    if fin == 0x52:
        return (KEY_F1 + 2, 0)
    return csi_letter_key(fin)


def _is_letter_key(fin: Int) -> Bool:
    """The CSI letter-key finals (R included; TERM-048/TERM-053)."""
    var lk = _w13_letter_key(fin)
    return lk[0] != 0


def _is_tilde_final(fin: Int) -> Bool:
    """'@', '^' or '~' finals."""
    return fin == 0x40 or fin == 0x5E or fin == 0x7E


# --- key construction helpers (upstream Key literals) ---


def _key(code: Int) -> Key:
    return Key(code=code)


def _keym(code: Int, mod: Int) -> Key:
    return Key(mod=KeyMod(mod), code=code)


def _add_mod(k: Key, mod: Int) -> Key:
    var out = k
    out.mod = KeyMod(out.mod.bits | mod)
    return out^


def _rune_string(code: Int) -> String:
    """The rune for a code point as a UTF-8 string."""
    if code < 0 or code > 0x10FFFF:
        return ""
    return chr(code)


# --- event tags (the closed decoder event set for W1.3) ---


comptime EV_NONE = 0  # nil event (empty buffer)
comptime EV_KEY_PRESS = 1
comptime EV_KEY_RELEASE = 2
comptime EV_UNKNOWN = 3
comptime EV_MULTI = 4  # KeyPress + CursorPosition (the F3/CPR ambiguity)
comptime EV_CURSOR_POSITION = 5
comptime EV_MODIFY_OTHER_KEYS = 6
comptime EV_PASTE_START = 7
comptime EV_PASTE_END = 8
comptime EV_PASTE = 9
comptime EV_FOCUS = 10
comptime EV_BLUR = 11
comptime EV_IGNORED = 12  # cancelled sequence the scanner drops
comptime EV_KEYBOARD_ENHANCEMENTS = 13  # CSI ? <flags> u (TERM-065, W1.4)

# Unknown flavours (upstream UnknownEvent string types).
comptime UK_RAW = 0
comptime UK_CSI = 1
comptime UK_SS3 = 2
comptime UK_OSC = 3
comptime UK_DCS = 4
comptime UK_APC = 5
comptime UK_PM = 6
comptime UK_SOS = 7


struct DecoderEvent(Copyable, Movable):
    """One decoded input event.

    A flat closed struct instead of upstream's open `Event` interface: the
    only MultiEvent producer in the decoder is the F3/cursor-position
    ambiguity (TERM-053), so it gets a dedicated tag carrying both payloads.
    Wave 4-6 tasks extend the tag set in place.
    """

    var tag: Int
    var key: Key
    var x: Int  # CursorPosition X / the Multi CPR X
    var y: Int  # CursorPosition Y / the Multi CPR Y
    var value: Int  # ModifyOtherKeys value / KeyboardEnhancements flags
    var unknown_kind: Int
    var unknown_bytes: List[UInt8]
    var text: String  # Paste content

    def __init__(out self):
        self.tag = EV_NONE
        self.key = Key()
        self.x = 0
        self.y = 0
        self.value = 0
        self.unknown_kind = UK_RAW
        self.unknown_bytes = List[UInt8]()
        self.text = ""


def ev_none() -> DecoderEvent:
    var e = DecoderEvent()
    return e^


def ev_key_press(k: Key) -> DecoderEvent:
    var e = DecoderEvent()
    e.tag = EV_KEY_PRESS
    e.key = k.copy()
    return e^


def ev_key_release(k: Key) -> DecoderEvent:
    var e = DecoderEvent()
    e.tag = EV_KEY_RELEASE
    e.key = k.copy()
    return e^


def ev_kitty(r: KittyDecode) -> DecoderEvent:
    """Map a tui.term.kitty decode result onto the event set."""
    var e = DecoderEvent()
    if r.kind == KD_PRESS:
        e.tag = EV_KEY_PRESS
        e.key = r.key.copy()
    elif r.kind == KD_RELEASE:
        e.tag = EV_KEY_RELEASE
        e.key = r.key.copy()
    elif r.kind == KD_ENHANCEMENTS:
        e.tag = EV_KEYBOARD_ENHANCEMENTS
        e.value = r.flags
    else:
        e.tag = EV_UNKNOWN
        e.unknown_kind = UK_CSI
        for b in r.raw.bytes():
            e.unknown_bytes.append(b)
    return e^


def ev_unknown(kind: Int, bytes_: List[UInt8]) -> DecoderEvent:
    var e = DecoderEvent()
    e.tag = EV_UNKNOWN
    e.unknown_kind = kind
    e.unknown_bytes = bytes_.copy()
    return e^


def ev_unknown_span(buf: List[UInt8], start: Int, end_: Int, kind: Int) -> DecoderEvent:
    """Unknown event covering buf[start:end) (upstream `UnknownXxx(b[:i])`)."""
    var b = List[UInt8](capacity=max(end_ - start, 0))
    var i = start
    while i < end_:
        b.append(buf[i])
        i += 1
    return ev_unknown(kind, b^)


def ev_unknown_byte(b: Int) -> DecoderEvent:
    """Upstream `UnknownEvent(b[0])`: the byte re-encoded as a rune.

    Go's string(byte) conversion produces the UTF-8 encoding of the byte
    value as a rune, so 0xC3 becomes the two bytes C3 83. The decoder still
    consumes a single byte. Recorded as a spec correction for TERM-045.
    """
    var bytes_ = List[UInt8]()
    var cp = b & 0xFF
    if cp < 0x80:
        bytes_.append(UInt8(cp))
    elif cp < 0x800:
        bytes_.append(UInt8(0xC0 | (cp >> 6)))
        bytes_.append(UInt8(0x80 | (cp & 0x3F)))
    else:
        bytes_.append(UInt8(0xE0 | (cp >> 12)))
        bytes_.append(UInt8(0x80 | ((cp >> 6) & 0x3F)))
        bytes_.append(UInt8(0x80 | (cp & 0x3F)))
    return ev_unknown(UK_RAW, bytes_^)


def ev_cursor_position(x: Int, y: Int) -> DecoderEvent:
    var e = DecoderEvent()
    e.tag = EV_CURSOR_POSITION
    e.x = x
    e.y = y
    return e^


def ev_multi(k: Key, x: Int, y: Int) -> DecoderEvent:
    """MultiEvent{KeyPress, CursorPosition} (TERM-053)."""
    var e = DecoderEvent()
    e.tag = EV_MULTI
    e.key = k.copy()
    e.x = x
    e.y = y
    return e^


def ev_modify_other_keys(value: Int) -> DecoderEvent:
    var e = DecoderEvent()
    e.tag = EV_MODIFY_OTHER_KEYS
    e.value = value
    return e^


def ev_simple(tag: Int) -> DecoderEvent:
    var e = DecoderEvent()
    e.tag = tag
    return e^


def ev_paste(content: String) -> DecoderEvent:
    var e = DecoderEvent()
    e.tag = EV_PASTE
    e.text = content
    return e^


# --- LegacyKeyEncoding (TERM-042) ---


comptime FLAG_CTRL_AT = 1
comptime FLAG_CTRL_I = 2
comptime FLAG_CTRL_M = 4
comptime FLAG_CTRL_OPEN_BRACKET = 8
comptime FLAG_BACKSPACE = 16
comptime FLAG_FIND = 32
comptime FLAG_SELECT = 64
comptime FLAG_FKEYS = 128


@fieldwise_init
struct LegacyKeyEncoding(Copyable, ImplicitlyCopyable, Movable):
    """Legacy terminal key encoding flags (decoder.go LegacyKeyEncoding).

    Defaults (all clear): NUL -> ctrl+space, HT -> tab, CR -> enter,
    ESC -> escape, DEL -> backspace, CSI 1~ -> home, CSI 4~ -> end.
    """

    var bits: Int

    def ctrl_at(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_CTRL_AT)
        return LegacyKeyEncoding(self.bits & ~FLAG_CTRL_AT)

    def ctrl_i(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_CTRL_I)
        return LegacyKeyEncoding(self.bits & ~FLAG_CTRL_I)

    def ctrl_m(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_CTRL_M)
        return LegacyKeyEncoding(self.bits & ~FLAG_CTRL_M)

    def ctrl_open_bracket(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_CTRL_OPEN_BRACKET)
        return LegacyKeyEncoding(self.bits & ~FLAG_CTRL_OPEN_BRACKET)

    def backspace(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_BACKSPACE)
        return LegacyKeyEncoding(self.bits & ~FLAG_BACKSPACE)

    def find(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_FIND)
        return LegacyKeyEncoding(self.bits & ~FLAG_FIND)

    def select(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_SELECT)
        return LegacyKeyEncoding(self.bits & ~FLAG_SELECT)

    def fkeys(self, v: Bool) -> LegacyKeyEncoding:
        if v:
            return LegacyKeyEncoding(self.bits | FLAG_FKEYS)
        return LegacyKeyEncoding(self.bits & ~FLAG_FKEYS)


# --- strict UTF-8 decode (Go utf8.DecodeRune semantics) ---


def _strict_decode_rune(buf: List[UInt8], i: Int, n: Int) -> Tuple[Int, Int, Bool]:
    """Decode UTF-8 at buf[i] -> (codepoint, size, valid).

    Mirrors Go utf8.DecodeRune (like tui.term.mode_encoders._decode_rune):
    rejects bad leads (C0/C1, lone continuations, F5..FF), bad continuations,
    overlong forms, surrogates and anything above U+10FFFF; invalid input
    decodes as size 1.
    """
    var b0 = Int(buf[i])
    if b0 < 0x80:
        return (b0, 1, True)
    var need: Int
    var cp: Int
    var lo: Int
    if b0 < 0xC2:
        return (0xFFFD, 1, False)
    if b0 < 0xE0:
        need = 1
        cp = b0 & 0x1F
        lo = 0x80
    elif b0 < 0xF0:
        need = 2
        cp = b0 & 0x0F
        lo = 0x80
        if b0 == 0xE0:
            lo = 0xA0
    elif b0 < 0xF5:
        need = 3
        cp = b0 & 0x07
        lo = 0x80
        if b0 == 0xF0:
            lo = 0x90
    else:
        return (0xFFFD, 1, False)
    if i + need >= n:
        return (0xFFFD, 1, False)
    var k = 1
    while k <= need:
        var b = Int(buf[i + k])
        if k == 1:
            if b < lo or b > 0xBF:
                return (0xFFFD, 1, False)
        else:
            if b < 0x80 or b > 0xBF:
                return (0xFFFD, 1, False)
        cp = (cp << 6) | (b & 0x3F)
        k += 1
    # Surrogate halves and anything above U+10FFFF are invalid.
    if cp >= 0xD800 and cp <= 0xDFFF:
        return (0xFFFD, 1, False)
    if cp > 0x10FFFF:
        return (0xFFFD, 1, False)
    return (cp, 1 + need, True)


# --- the decoder ---


struct EventDecoder:
    """Stateless terminal input event decoder (decoder.go EventDecoder)."""

    var legacy: Int  # LegacyKeyEncoding bits
    var use_terminfo: Bool  # reserved: terminfo keys are opt-in (TERM-058)
    var _tables: WidthTables

    def __init__(out self, legacy: Int = 0):
        self.legacy = legacy
        self.use_terminfo = False
        self._tables = WidthTables()

    def __init__(out self, legacy: LegacyKeyEncoding):
        self.legacy = legacy.bits
        self.use_terminfo = False
        self._tables = WidthTables()

    def decode(self, buf: List[UInt8], start: Int) -> Tuple[Int, DecoderEvent]:
        """Decode one event at buf[start] -> (consumed, event).

        (0, EV_NONE) for an empty span. Cancelled sequences come back as
        EV_IGNORED, which the scanner drops.
        """
        var n = len(buf)
        if start >= n:
            return (0, ev_none())

        var b = Int(buf[start])
        if b == ESC:
            if start + 1 >= n:
                # Lone ESC: the escape key.
                return (1, ev_key_press(_key(KEY_ESCAPE)))
            var b_prime = Int(buf[start + 1])
            if b_prime == 0x4F:  # 'O': Esc-prefixed SS3
                return self._parse_ss3(buf, start)
            if b_prime == 0x50:  # 'P': Esc-prefixed DCS
                return self._parse_dcs(buf, start)
            if b_prime == 0x5B:  # '[': Esc-prefixed CSI
                return self._parse_csi(buf, start)
            if b_prime == 0x5D:  # ']': Esc-prefixed OSC
                return self._parse_osc(buf, start)
            if b_prime == 0x5F:  # '_': Esc-prefixed APC
                return self._parse_apc(buf, start)
            if b_prime == 0x5E:  # '^': Esc-prefixed PM
                return self._parse_st_terminated(buf, start, PM, 0x5E, UK_PM)
            if b_prime == 0x58:  # 'X': Esc-prefixed SOS
                return self._parse_st_terminated(
                    buf, start, SOS, 0x58, UK_SOS, sos_default=True
                )
            # ESC + any other decodable key: that key with alt added and the
            # text cleared. Anything else: a lone escape key consuming 1 byte.
            var sub = self.decode(buf, start + 1)
            if sub[1].tag == EV_KEY_PRESS:
                var ev = sub[1].copy()
                ev.key.text = ""
                ev.key.mod = KeyMod(ev.key.mod.bits | MOD_ALT)
                return (sub[0] + 1, ev^)
            return (1, ev_key_press(_key(KEY_ESCAPE)))
        if b == SS3:
            return self._parse_ss3(buf, start)
        if b == DCS:
            return self._parse_dcs(buf, start)
        if b == CSI:
            return self._parse_csi(buf, start)
        if b == OSC:
            return self._parse_osc(buf, start)
        if b == APC:
            return self._parse_apc(buf, start)
        if b == PM:
            return self._parse_st_terminated(buf, start, PM, 0x5E, UK_PM)
        if b == SOS:
            return self._parse_st_terminated(
                buf, start, SOS, 0x58, UK_SOS, sos_default=True
            )
        if b <= US or b == DEL or b == SP:
            return (1, self._parse_control(b))
        if b >= PAD and b <= APC:
            # C1 control (never valid UTF-8 at ground state):
            # ctrl+alt+<code - 0x40>.
            return (
                1,
                ev_key_press(_keym(b - 0x40, MOD_CTRL | MOD_ALT)),
            )
        return self._parse_utf8(buf, start)

    # --- C0 controls (TERM-037..TERM-041) ---

    def _parse_control(self, b: Int) -> DecoderEvent:
        if b == 0x00:  # NUL
            if self.legacy & FLAG_CTRL_AT != 0:
                return ev_key_press(_keym(0x40, MOD_CTRL))
            return ev_key_press(_keym(KEY_SPACE, MOD_CTRL))
        if b == 0x08:  # BS
            return ev_key_press(_keym(0x68, MOD_CTRL))
        if b == 0x09:  # HT
            if self.legacy & FLAG_CTRL_I != 0:
                return ev_key_press(_keym(0x69, MOD_CTRL))
            return ev_key_press(_key(KEY_TAB))
        if b == 0x0D:  # CR
            if self.legacy & FLAG_CTRL_M != 0:
                return ev_key_press(_keym(0x6D, MOD_CTRL))
            return ev_key_press(_key(KEY_ENTER))
        if b == 0x1B:  # ESC
            if self.legacy & FLAG_CTRL_OPEN_BRACKET != 0:
                return ev_key_press(_keym(0x5B, MOD_CTRL))
            return ev_key_press(_key(KEY_ESCAPE))
        if b == DEL:
            if self.legacy & FLAG_BACKSPACE != 0:
                return ev_key_press(_key(KEY_DELETE))
            return ev_key_press(_key(KEY_BACKSPACE))
        if b == SP:
            var k = _key(KEY_SPACE)
            k.text = " "
            return ev_key_press(k^)
        if b >= 0x01 and b <= 0x1A:
            # ctrl + lowercase letters
            return ev_key_press(_keym(b + 0x60, MOD_CTRL))
        if b >= 0x1C and b <= 0x1F:
            # ctrl + \ ] ^ _
            return ev_key_press(_keym(b + 0x40, MOD_CTRL))
        return ev_unknown_byte(b)

    # --- UTF-8 text (TERM-043..TERM-045) ---

    def _parse_utf8(self, buf: List[UInt8], start: Int) -> Tuple[Int, DecoderEvent]:
        var n = len(buf)
        var c = Int(buf[start])
        if c <= US or c == DEL:
            # Control codes get handled by parseControl.
            return (1, self._parse_control(c))
        if c > US and c < DEL:
            # ASCII printable characters never cluster.
            var k = _key(c)
            k.text = _rune_string(c)
            if c >= 0x41 and c <= 0x5A:
                # Uppercase: lowercase code + shift modifier + shifted code.
                k.code = to_lower(c)
                k.shifted_code = c
                k.mod = KeyMod(MOD_SHIFT)
            return (1, ev_key_press(k^))

        var dec = _strict_decode_rune(buf, start, n)
        if not dec[2]:
            # Invalid UTF-8: one byte consumed, Latin-1 re-encoded payload
            # (upstream UnknownEvent(b[0]) quirk; see module docstring).
            return (1, ev_unknown_byte(c))
        var code = dec[0]

        # First grapheme cluster. Only non-ASCII first runes reach here, so
        # clusters extend exactly like upstream's uniseg call.
        var clen = next_cluster_len(self._tables, buf, start)
        var text = String()
        var pos = start
        var runes = 0
        while pos < start + clen and pos < n:
            var d = _strict_decode_rune(buf, pos, n)
            if not d[2]:
                break
            text += chr(d[0])
            runes += 1
            pos += d[1]
        if runes > 1:
            # Multi-rune graphemes use KeyExtended.
            code = KEY_EXTENDED
        var k = _key(code)
        k.text = text^
        return (clen, ev_key_press(k^))

    # --- CSI (TERM-046..TERM-056) ---

    def _parse_csi(self, buf: List[UInt8], start: Int) -> Tuple[Int, DecoderEvent]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # Shortcut: this is an alt+[ key.
            return (2, ev_key_press(_keym(0x5B, MOD_ALT)))

        var cmd = 0
        var params = List[Int](capacity=MAX_PARAMS)
        # Upstream zero-initialises its parameter array: a slot that only
        # sees prefix-range bytes (the re-scanned '?' of `CSI ? u`, a
        # second prefix byte) reads as the value 0, not missing.
        params.append(0)
        var params_len = 0

        var i = start
        if Int(buf[i]) == CSI or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x5B:
            i += 1

        # A single prefix byte in '<'..'?' (extra prefix bytes later are
        # swallowed by the parameter range, like upstream).
        if i < n and Int(buf[i]) >= 0x3C and Int(buf[i]) <= 0x3F:
            cmd |= Int(buf[i]) << 8

        # Parameter bytes 0x30-0x3F: digits, ';' and ':' sub-parameters.
        var j = 0
        while (
            i < n
            and params_len < MAX_PARAMS
            and Int(buf[i]) >= 0x30
            and Int(buf[i]) <= 0x3F
        ):
            var b = Int(buf[i])
            if b >= 0x30 and b <= 0x39:
                var cur = params[params_len]
                var v = param_value(cur, 0)
                params[params_len] = (v * 10 + (b - 0x30)) | (cur & HAS_MORE_FLAG)
            if b == 0x3A:
                params[params_len] |= HAS_MORE_FLAG
            if b == 0x3B or b == 0x3A:
                params_len += 1
                if params_len < MAX_PARAMS:
                    params.append(MISSING_PARAM)
            i += 1
            j += 1

        if j > 0 and params_len < MAX_PARAMS:
            # Has parameters: count the slot being accumulated.
            params_len += 1

        # Intermediate bytes 0x20-0x2F.
        var intermed = 0
        while i < n and Int(buf[i]) >= 0x20 and Int(buf[i]) <= 0x2F:
            intermed = Int(buf[i])
            i += 1
        cmd |= intermed << 16

        # Final byte 0x40-0x7E.
        if i >= n or Int(buf[i]) < 0x40 or Int(buf[i]) > 0x7E:
            # URxvt shift keys: CSI <number> $ with no final byte re-parses
            # with '~' and adds shift.
            if intermed == 0x24 and Int(buf[i - 1]) == 0x24:
                var retry = List[UInt8](capacity=i - start)
                var q = start
                while q < i - 1:
                    retry.append(buf[q])
                    q += 1
                retry.append(UInt8(0x7E))
                var sub = self._parse_csi(retry, 0)
                if sub[1].tag == EV_KEY_PRESS:
                    var ev = sub[1].copy()
                    ev.key.mod = KeyMod(ev.key.mod.bits | MOD_SHIFT)
                    return (sub[0], ev^)
            return (i - start, ev_unknown_span(buf, start, i, UK_RAW))
        cmd |= Int(buf[i])
        i += 1

        # Trim the accumulator slot so len(params) == paramsLen (upstream
        # slices its fixed array to paramsLen before dispatch).
        while len(params) > params_len:
            _ = params.pop()

        return self._dispatch_csi(buf, start, i, cmd, params^, params_len)

    def _dispatch_csi(
        self,
        buf: List[UInt8],
        start: Int,
        i: Int,
        cmd: Int,
        params: List[Int],
        params_len: Int,
    ) -> Tuple[Int, DecoderEvent]:
        """The CSI switch of decoder.go parseCsi (cmd = fin | pre<<8 | int<<16)."""
        var n = i - start
        var fin = cmd & 0xFF
        var prefix = (cmd >> 8) & 0xFF
        var inter = (cmd >> 16) & 0xFF

        if prefix == 0x3F and inter == 0 and fin == 0x52:
            # 'R' | '?' prefix: DECXCPR cursor position (TERM-054).
            if len(params) < 2:
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            var row = _param_at(params, 0, 1)
            var col = _param_at(params, 1, 1)
            if not _param_ok(params, 1):
                # Upstream breaks to Unknown when the column is missing
                # (e.g. `CSI ? 5 ; R`).
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            return (n, ev_cursor_position(col - 1, row - 1))

        if prefix == 0x3C and inter == 0 and (fin == 0x6D or fin == 0x4D):
            # 'm'/'M' | '<' prefix: SGR mouse; the content is W1.5 (TERM-070).
            if params_len == 3:
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            # else: break to unknown below.

        elif prefix == 0x3E and inter == 0 and fin == 0x6D:
            # 'm' | '>' prefix: XTQMODKEYS report (TERM-056).
            var mok = _param_at(params, 0, 0)
            if len(params) >= 1 and mok == 4:
                var val = _param_at(params, 1, -1)
                if len(params) >= 2 and val != -1:
                    return (n, ev_modify_other_keys(val))
            # else: break to unknown below.

        elif prefix == 0 and inter == 0 and fin == 0x49:
            # CSI I: focus (TERM-086 structure).
            return (n, ev_simple(EV_FOCUS))

        elif prefix == 0 and inter == 0 and fin == 0x4F:
            # CSI O: blur.
            return (n, ev_simple(EV_BLUR))

        elif prefix == 0 and inter == 0 and fin == 0x52:
            # Plain 'R': cursor position report OR modified F3 (TERM-053).
            if params_len == 2 and _param_ok(params, 0) and _param_ok(params, 1):
                var row = _param_at(params, 0, 1)
                var col = _param_at(params, 1, 1)
                if row == 1 and col - 1 <= (MOD_META | MOD_SHIFT | MOD_ALT | MOD_CTRL):
                    # Ambiguous on row 1 with a modifier-looking column:
                    # report both the modified F3 and the position.
                    var k = _keym(KEY_F1 + 2, col - 1)
                    var m = ev_multi(k^, col - 1, row - 1)
                    return (n, m^)
                return (n, ev_cursor_position(col - 1, row - 1))
            if params_len != 0:
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            # Unmodified F3 (CSI R): falls through to the letter keys.

        if prefix == 0 and inter == 0 and fin == 0x75:
            # 'u': the Kitty keyboard protocol (W1.4's tui.term.kitty).
            if params_len == 0:
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            var r = parse_kitty_keyboard(params)
            return (n, ev_kitty(r))

        if prefix == 0x3F and inter == 0 and fin == 0x75:
            # 'u' | '?' prefix: keyboard-enhancements report (TERM-065).
            var flags = parse_keyboard_enhancements(params)
            var e = DecoderEvent()
            e.tag = EV_KEYBOARD_ENHANCEMENTS
            e.value = flags
            return (n, e^)

        if prefix == 0 and inter == 0 and _is_letter_key(fin):
            # Letter keys: a-d (rxvt shift arrows), A-H, P-S, Z, and the
            # bare-R fallthrough above (TERM-048/TERM-049; table from
            # tui.term.kitty extended with R).
            var lk = _w13_letter_key(fin)
            var k = Key(mod=KeyMod(lk[1]), code=lk[0])
            var id_ = _param_at(params, 0, 1)
            var mod = _param_at(params, 1, 1)
            if (params_len > 2 and not _has_more_at(params, 1)) or id_ != 1:
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            if params_len > 1 and id_ == 1 and mod != -1:
                # CSI 1 ; <modifiers> <func>
                k.mod = KeyMod(k.mod.bits | (mod - 1))
            return (n, ev_kitty(parse_kitty_ext(params, k^)))

        if prefix == 0 and inter == 0 and fin == 0x4D:
            # 'M': X10 mouse. The length boundary (fewer than 3 bytes follow)
            # is pinned by the W1.3 goldens; complete reports await W1.5
            # (TERM-073), consuming the same bytes.
            if i + 3 > len(buf):
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            return (
                n + 3,
                ev_unknown_span(buf, start, i + 3, UK_CSI),
            )

        # 'y' DECRPM, 'c' DA1/DA2, 'n' colour scheme, 't' window ops are
        # W1.6 (TERM-083+); '_' win32 input mode is deferred with Windows
        # (D10). All consume the sequence and fall through to UnknownCsi.

        if prefix == 0 and inter == 0 and _is_tilde_final(fin):
            # '@', '^', '~': VT220 tilde keys and friends
            # (TERM-050/TERM-051/TERM-055).
            if params_len == 0:
                return (n, ev_unknown_span(buf, start, i, UK_CSI))
            var param = _param_at(params, 0, 0)
            if fin == 0x7E:
                if param == 27:
                    # XTerm modifyOtherKeys 2 (TERM-055): exactly 3 params.
                    if params_len != 3:
                        return (n, ev_unknown_span(buf, start, i, UK_CSI))
                    return (n, self._parse_xterm_modify_other_keys(params))
                if param == 200:
                    # Bracketed-paste start.
                    return (n, ev_simple(EV_PASTE_START))
                if param == 201:
                    # Bracketed-paste end.
                    return (n, ev_simple(EV_PASTE_END))
            var k_opt = self._tilde_key(param)
            if k_opt != None:
                var k = k_opt.value().copy()
                var mod = _param_at(params, 1, -1)
                if params_len > 1 and mod != -1:
                    k.mod = KeyMod(k.mod.bits | (mod - 1))
                # URxvt '^' and '@' finals add ctrl / ctrl+shift.
                if fin == 0x7E:
                    return (n, ev_kitty(parse_kitty_ext(params, k^)))
                if fin == 0x5E:
                    k.mod = KeyMod(k.mod.bits | MOD_CTRL)
                    return (n, ev_key_press(k^))
                k.mod = KeyMod(k.mod.bits | MOD_CTRL | MOD_SHIFT)
                return (n, ev_key_press(k^))

        return (n, ev_unknown_span(buf, start, i, UK_CSI))

    def _tilde_key(self, param: Int) -> Optional[Key]:
        """The CSI <n>~ key for a tilde number (None when unmapped).

        Extends tui.term.kitty's shared table with the legacy Find/Select
        encodings: CSI 1~ is the Find key and CSI 4~ the Select key under
        their flags (TERM-050). The mapped set follows the goldens: 1-8,
        11-15, 17-21, 23-26, 28-29, 31-34 (no 9, 10, 16, 22, 27, 30, 35+).
        """
        if param == 1 and self.legacy & FLAG_FIND != 0:
            return Optional[Key](_key(KEY_FIND))
        if param == 4 and self.legacy & FLAG_SELECT != 0:
            return Optional[Key](_key(KEY_SELECT))
        var code = _csi_tilde_key(param)
        if code == 0:
            return Optional[Key](None)
        return Optional[Key](_key(code))

    def _parse_xterm_modify_other_keys(self, params: List[Int]) -> DecoderEvent:
        """CSI 27 ; <modifier> ; <code> ~ (TERM-055)."""
        var xmod = _param_at(params, 1, 1)
        var xrune = _param_at(params, 2, 1)
        var mod = xmod - 1
        var r = xrune
        if r == 0x08:  # BS
            return ev_key_press(_keym(KEY_BACKSPACE, mod))
        if r == 0x09:  # HT
            return ev_key_press(_keym(KEY_TAB, mod))
        if r == 0x0D:  # CR
            return ev_key_press(_keym(KEY_ENTER, mod))
        if r == 0x1B:  # ESC
            return ev_key_press(_keym(KEY_ESCAPE, mod))
        if r == DEL:
            return ev_key_press(_keym(KEY_BACKSPACE, mod))
        var k = _keym(r, mod)
        if mod <= MOD_SHIFT:
            # Text is set only when the modifier is none or shift.
            k.text = _rune_string(r)
        return ev_key_press(k^)

    # --- SS3 (TERM-052) ---

    def _parse_ss3(self, buf: List[UInt8], start: Int) -> Tuple[Int, DecoderEvent]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # Shortcut: this is an alt+shift+o style key (code lowercased,
            # no shifted code — upstream builds this key differently).
            var c = Int(buf[start + 1])
            return (2, ev_key_press(_keym(to_lower(c), MOD_SHIFT | MOD_ALT)))

        var i = start
        if Int(buf[i]) == SS3 or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x4F:
            i += 1

        # Numeric modifier prefix.
        var mod = 0
        while i < n and Int(buf[i]) >= 0x30 and Int(buf[i]) <= 0x39:
            mod = mod * 10 + (Int(buf[i]) - 0x30)
            i += 1

        # GL character 0x21-0x7E.
        if i >= n or Int(buf[i]) < 0x21 or Int(buf[i]) > 0x7E:
            return (i - start, ev_unknown_span(buf, start, i, UK_RAW))

        var gl = Int(buf[i])
        i += 1

        var k: Key
        if gl >= 0x61 and gl <= 0x64:
            # URxvt ctrl arrows.
            k = _keym(KEY_UP + (gl - 0x61), MOD_CTRL)
        elif gl >= 0x41 and gl <= 0x44:
            k = _key(KEY_UP + (gl - 0x41))
        elif gl == 0x45:
            k = _key(KEY_BEGIN)
        elif gl == 0x46:
            k = _key(KEY_END)
        elif gl == 0x48:
            k = _key(KEY_HOME)
        elif gl >= 0x50 and gl <= 0x53:
            k = _key(KEY_F1 + (gl - 0x50))
        elif gl == 0x4D:
            k = _key(KEY_KP_ENTER)
        elif gl == 0x58:
            k = _key(KEY_KP_EQUAL)
        elif gl >= 0x6A and gl <= 0x79:
            k = _key(KEY_KP_MULTIPLY + (gl - 0x6A))
        else:
            return (i - start, ev_unknown_span(buf, start, i, UK_SS3))

        # SS3 <modifier> Func.
        if mod > 0:
            k.mod = KeyMod(k.mod.bits | (mod - 1))
        return (i - start, ev_key_press(k^))

    # --- OSC / DCS / APC / PM / SOS structure (TERM-033/046/047) ---

    def _parse_osc(self, buf: List[UInt8], start: Int) -> Tuple[Int, DecoderEvent]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # Shortcut: this is an alt+] key.
            return (2, ev_key_press(_keym(0x5D, MOD_ALT)))

        var i = start
        if Int(buf[i]) == OSC or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x5D:
            i += 1

        # OSC command number.
        var cmd = -1
        while i < n and Int(buf[i]) >= 0x30 and Int(buf[i]) <= 0x39:
            if cmd == -1:
                cmd = 0
            else:
                cmd *= 10
            cmd += Int(buf[i]) - 0x30
            i += 1

        var data_start = 0
        if i < n and Int(buf[i]) == 0x3B:
            # Mark the start of the sequence data.
            i += 1
            data_start = i
        var data_end: Int
        while i < n:
            var b = Int(buf[i])
            if b == BEL or b == ESC or b == ST or b == CAN or b == SUB:
                break
            i += 1

        if i >= n:
            # Unterminated: raw Unknown covering what was read.
            return (i - start, ev_unknown_span(buf, start, i, UK_RAW))

        data_end = i
        i += 1

        # 7-bit ST (string terminator).
        var term = Int(buf[i - 1])
        if term == CAN or term == SUB:
            # Cancelled sequence: ignored.
            return (i - start, ev_simple(EV_IGNORED))
        if term == ESC:
            if i >= n or Int(buf[i]) != 0x5C:
                if cmd == -1 or (data_start == 0 and data_end == 2):
                    return (2, ev_key_press(_keym(0x5D, MOD_ALT)))
                # Cancelled sequence: ignored.
                return (i - start, ev_simple(EV_IGNORED))
            i += 1

        if data_end <= data_start:
            return (i - start, ev_unknown_span(buf, start, i, UK_RAW))

        # Content (OSC 10/11/12/52/7501) is task W1.6: same consumed length,
        # UnknownOsc.
        return (i - start, ev_unknown_span(buf, start, i, UK_OSC))

    def _parse_dcs(self, buf: List[UInt8], start: Int) -> Tuple[Int, DecoderEvent]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # Shortcut: this is an alt+shift+p key.
            var c = Int(buf[start + 1])
            return (2, ev_key_press(_keym(to_lower(c), MOD_SHIFT | MOD_ALT)))

        var cmd = 0
        var params = List[Int](capacity=16)
        # Zero-initialised accumulator slot, like upstream's parseDcs array
        # (a slot that sees no digits reads as 0, not missing).
        params.append(0)
        var params_len = 0

        var i = start
        if Int(buf[i]) == DCS or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x50:
            i += 1

        if i < n and Int(buf[i]) >= 0x3C and Int(buf[i]) <= 0x3F:
            cmd |= Int(buf[i]) << 8

        var j = 0
        while i < n and params_len < 16 and Int(buf[i]) >= 0x30 and Int(buf[i]) <= 0x3F:
            var b = Int(buf[i])
            if b >= 0x30 and b <= 0x39:
                var cur = params[params_len]
                var v = param_value(cur, 0)
                params[params_len] = (v * 10 + (b - 0x30)) | (cur & HAS_MORE_FLAG)
            if b == 0x3A:
                params[params_len] |= HAS_MORE_FLAG
            if b == 0x3B or b == 0x3A:
                params_len += 1
                if params_len < 16:
                    params.append(MISSING_PARAM)
            i += 1
            j += 1
        if j > 0 and params_len < 16:
            params_len += 1

        var intermed = 0
        while i < n and Int(buf[i]) >= 0x20 and Int(buf[i]) <= 0x2F:
            intermed = Int(buf[i])
            i += 1
        cmd |= intermed << 16

        if i >= n or Int(buf[i]) < 0x40 or Int(buf[i]) > 0x7E:
            return (i - start, ev_unknown_span(buf, start, i, UK_RAW))
        cmd |= Int(buf[i])
        i += 1

        # DCS string data until ST (8-bit) or ESC.
        while i < n:
            var b = Int(buf[i])
            if b == ST or b == ESC:
                break
            i += 1
        if i >= n:
            return (i - start, ev_unknown_span(buf, start, i, UK_RAW))
        i += 1
        # 7-bit ST.
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == 0x5C:
            i += 1

        # Content (XTGETTCAP/XTVERSION/DA3) is task W1.6: UnknownDcs.
        return (i - start, ev_unknown_span(buf, start, i, UK_DCS))

    def _parse_apc(self, buf: List[UInt8], start: Int) -> Tuple[Int, DecoderEvent]:
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            # Shortcut: this is an alt+_ key.
            return (2, ev_key_press(_keym(0x5F, MOD_ALT)))
        # Kitty graphics content is task W1.6; structure parsed here.
        return self._parse_st_terminated(buf, start, APC, 0x5F, UK_APC)

    def _parse_st_terminated(
        self,
        buf: List[UInt8],
        start: Int,
        intro8: Int,
        intro7: Int,
        unknown_kind: Int,
        sos_default: Bool = False,
    ) -> Tuple[Int, DecoderEvent]:
        """PM/SOS/APC bodies: scan to ST, honour cancels, apply the two-byte
        fallbacks. `sos_default` marks the SOS introducer, whose fallback key
        is lowercased with shift (upstream parseStTerminated defaultKey)."""
        var n = len(buf)
        if n - start == 2 and Int(buf[start]) == ESC:
            return self._st_default_key(buf, start, sos_default)

        var i = start
        if Int(buf[i]) == intro8 or Int(buf[i]) == ESC:
            i += 1
        if i < n and Int(buf[i - 1]) == ESC and Int(buf[i]) == intro7:
            i += 1

        # String data until ST/ESC/CAN/SUB.
        var data_start = i
        while i < n:
            var b = Int(buf[i])
            if b == ESC or b == ST or b == CAN or b == SUB:
                break
            i += 1
        if i >= n:
            return (i - start, ev_unknown_span(buf, start, i, UK_RAW))
        var data_end = i
        i += 1

        var term = Int(buf[i - 1])
        if term == CAN or term == SUB:
            # Cancelled sequence: ignored.
            return (i - start, ev_simple(EV_IGNORED))
        if term == ESC:
            if i >= n or Int(buf[i]) != 0x5C:
                if data_start == data_end:
                    # Bare introducer + ESC: the fallback alt key.
                    return self._st_default_key(buf, start, sos_default)
                # Cancelled sequence: ignored.
                return (i - start, ev_simple(EV_IGNORED))
            i += 1

        # Content handlers are task W1.6.
        return (i - start, ev_unknown_span(buf, start, i, unknown_kind))

    def _st_default_key(
        self, buf: List[UInt8], start: Int, sos_default: Bool
    ) -> Tuple[Int, DecoderEvent]:
        """The two-byte fallback key for a bare ESC introducer.

        SOS lowercases with shift+alt; PM/APC use the raw byte with alt
        (upstream defaultKey). The byte read is buf[start+1], which for an
        8-bit introduction is the first data byte — faithful to upstream.
        """
        var c = Int(buf[start + 1])
        if sos_default:
            return (
                2,
                ev_key_press(_keym(to_lower(c), MOD_SHIFT | MOD_ALT)),
            )
        return (2, ev_key_press(_keym(c, MOD_ALT)))


# ============================================================================
# W1.5 scan decoder: the upstream event.go Event surface
# ============================================================================
#
# Renamed from W1.5's `EventDecoder` to `ScanDecoder` at the W1.3/W1.5
# landing merge so the W1.3 key decoder (above) keeps the module's
# `EventDecoder` name its scanner and goldens already use. The C1 byte
# constants below alias the ones above under the upstream x/ansi names
# the scan decoder was written against.


comptime CSI_8BIT = 0x9B  # CSI
comptime DCS_8BIT = 0x90  # DCS
comptime OSC_8BIT = 0x9D  # OSC
comptime APC_8BIT = 0x9F  # APC
comptime SOS_8BIT = 0x98  # SOS
comptime PM_8BIT = 0x9E  # PM
comptime SS3_8BIT = 0x8F  # SS3

# W1.5's name for the ESC legacy flag (FLAG_CTRL_OPEN_BRACKET above).
comptime CTRL_OPEN_BRACKET = 8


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
    return Event(kind, Key(), _empty_mouse(), "", List[UInt8]())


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


struct ScanDecoder(Copyable, Movable):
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
                return self._parse_st_terminated(buf, start, ord("^"), EVENT_UNKNOWN_PM)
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
            return self._parse_st_terminated(buf, start, ord("_"), EVENT_UNKNOWN_APC)
        elif b == PM_8BIT:
            return self._parse_st_terminated(buf, start, ord("^"), EVENT_UNKNOWN_PM)
        elif b == SOS_8BIT:
            return self._parse_st_terminated(buf, start, ord("X"), EVENT_UNKNOWN_SOS)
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
            return key_event(EVENT_KEY_PRESS, Key(mod=KeyMod(MOD_CTRL), code=ord(" ")))
        if b == 0x08:  # BS
            return key_event(EVENT_KEY_PRESS, Key(mod=KeyMod(MOD_CTRL), code=ord("h")))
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
            return key_event(EVENT_KEY_PRESS, Key(text=" ", code=ord(" ")))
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
        return Event(EVENT_UNKNOWN, Key(), _empty_mouse(), "", single^)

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
            # The text keeps the typed rune; only the code is lowered.
            var typed = String(chr(c))
            if code >= ord("A") and code <= ord("Z"):
                shifted = code
                code += 32
                mod = KeyMod(MOD_SHIFT)
            return (
                1,
                key_event(
                    EVENT_KEY_PRESS,
                    Key(
                        text=typed,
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

    def _parse_csi(self, buf: List[UInt8], start: Int) -> Tuple[Int, Event]:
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

    def _parse_ss3(self, buf: List[UInt8], start: Int) -> Tuple[Int, Event]:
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

    def _parse_osc(self, buf: List[UInt8], start: Int) -> Tuple[Int, Event]:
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

    def _parse_dcs(self, buf: List[UInt8], start: Int) -> Tuple[Int, Event]:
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
            APC_8BIT if intro7
            == ord("_") else PM_8BIT if intro7
            == ord("^") else SOS_8BIT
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


def _parse_sgr_mouse(final: Int, params: List[Int], params_len: Int) -> Event:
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
    var alt_gr = cks & (WIN_LEFT_CTRL_PRESSED | WIN_RIGHT_ALT_PRESSED) == (
        WIN_LEFT_CTRL_PRESSED | WIN_RIGHT_ALT_PRESSED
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
    return key_event(kind, Key(text=text, mod=KeyMod(bits), code=code, base_code=base))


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
