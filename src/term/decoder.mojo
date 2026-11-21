"""tui.term.decoder: stateless input event decoder (task W1.3, 00 §4.4-§4.5).

Port of charmbracelet/ultraviolet `decoder.go` (pinned a45b7c86) reduced to
the sections task W1.3 owns: byte dispatch and C0/C1 controls (TERM-031..
TERM-045) and CSI/SS3 keys, legacy and xterm (TERM-046..TERM-058). Upstream
is read for behaviour only.

Builds on the wave-1 modules that landed first:

- `tui.term.key` (W1.4): the shared `Key`/`KeyMod` model, key codes and
  name tables, `String()`/`Keystroke()`.
- `tui.term.kitty` (W1.4): `parse_kitty_keyboard` (CSI u), the CSI `? u`
  enhancements report and `parse_kitty_ext` (the event-type sub-parameter,
  TERM-064) are delegated to wholesale, and the shared CSI tilde/letter key
  tables are extended here with the legacy Find/Select encodings
  (TERM-050) and the `R` cursor-position/F3 ambiguity (TERM-053).
- `tui.term.parser` (W1.8): the x/ansi parameter packing helpers.

Scope boundaries (adjacent tasks extend this module in place):

- SGR/X10 mouse content (TERM-070..TERM-073, W1.5): the X10 length
  boundary (fewer than 3 bytes after `CSI M` -> UnknownCsi) is ported
  because the W1.3 goldens pin it; a complete X10/SGR report consumes the
  same bytes as upstream but reports `UnknownCsi` until W1.5.
- OSC/DCS/APC/PM/SOS *structure* parsing (introducers, parameters,
  terminators, cancels) is ported (TERM-033/TERM-046/TERM-047 territory),
  but reply *content* (colours, clipboard, DA1/DA2/DA3, XTVERSION,
  XTGETTCAP, DECRPM, window ops, kitty graphics; TERM-083..TERM-103, W1.6)
  reports `UnknownOsc`/`UnknownDcs`/`UnknownApc` with upstream's consumed
  length. Focus/blur (CSI I/O) are structurally trivial and ported.
- Win32 input mode (TERM-099) is deferred with Windows (owner decision
  D10).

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
    _csi_letter_key,
)
from tui.term.parser import (
    ESC,
    HAS_MORE_FLAG,
    PARAM_MASK,
    MISSING_PARAM,
    param_value,
    param_has_more,
)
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
    return _csi_letter_key(fin)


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
