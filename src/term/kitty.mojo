"""tui.term.kitty: Kitty keyboard protocol decoding (task W1.4, 00 §4.6).

Ports the Kitty keyboard protocol slice of charmbracelet/ultraviolet
`decoder.go`/`uv.go`/`event.go` at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0:

- `kitty_key_lookup`/`from_kitty_mod` (decoder.go kittyKeyMap + init and
  fromKittyMod),
- `parse_kitty_keyboard` (CSI u: `CSI code[:shifted[:base]] ; mods[:event] ;
  text u`, TERM-059..TERM-063),
- `parse_kitty_ext` (the Kitty event-type sub-parameter on `CSI <n> ~` and
  `CSI 1 ; m:e <letter>`, TERM-064),
- `KeyboardEnhancementsEvent` and `parse_keyboard_enhancements`
  (`CSI ? <flags> u`, TERM-065/TERM-066),
- the byte-level `decode_kitty` entry, which reproduces ultraviolet's
  `parseCsi` parameter scan for the kitty finals (see below).

The scanner-side machinery (sequence lookup table, bracketed-paste
accumulation, escape timeout; TERM-057/TERM-078..TERM-081) and the rest of
the CSI/SS3/xterm key surface (TERM-044..TERM-058) belong to W1.3/W1.5 and
land with them; `decode_kitty` carries the shared CSI tilde/letter key
tables those tasks extend. Upstream is read for behaviour only.

Spec corrections recorded in docs/spec-corrections.md:

- TERM-065: `CSI ? u` (no flags parameter) reports flags 0, not the -1 the
  spec prose says. This comes from ultraviolet's `parseCsi` using a local
  zero-initialised parameter array: the '?' prefix is scanned as a
  parameter byte, so the parameter list is [0], and `Param(0, -1)` reads
  the zero. The golden pins 0; the port replicates the scan exactly.

Two upstream quirks the byte scan must keep (both pinned by
tests/goldens/ultraviolet/decode/kitty_keyboard.json):

- the first parameter slot is zero-initialised, so an empty first field
  reads as 0, not as the caller's default (`CSI ; 5 u` decodes ctrl+space,
  `CSI ? u` reports flags 0);
- a ':' both marks the current slot as having sub-parameters and ends it,
  and slots after an explicit ';' or ':' are "missing" and read back as
  the per-call default (`CSI 0 ;; 229 u` keeps the default modifier 1).

Parameter packing reuses `tui.term.parser` (x/ansi parser flags): a slot is
`value | HAS_MORE_FLAG`, or `MISSING_PARAM` when nothing was collected
after a separator.
"""

from std.collections import List
from std.utils import Variant

from tui.term.key import (
    Key,
    KeyMod,
    KeyPressEvent,
    KeyReleaseEvent,
    KEY_EXTENDED,
    KEY_BACKSPACE,
    KEY_TAB,
    KEY_ENTER,
    KEY_ESCAPE,
    KEY_SPACE,
    KEY_UP,
    KEY_BEGIN,
    KEY_END,
    KEY_INSERT,
    KEY_DELETE,
    KEY_PG_UP,
    KEY_PG_DOWN,
    KEY_HOME,
    KEY_F1,
    KEY_F6,
    KEY_F11,
    KEY_F15,
    KEY_F17,
    KEY_KP0,
    KEY_KP9,
    KEY_KP_EQUAL,
    KEY_KP_MULTIPLY,
    KEY_KP_PLUS,
    KEY_KP_MINUS,
    KEY_KP_DECIMAL,
    KEY_KP_DIVIDE,
    KEY_KP_SEP,
    KEY_KP_LEFT,
    KEY_KP_RIGHT,
    KEY_KP_UP,
    KEY_KP_DOWN,
    KEY_KP_PG_UP,
    KEY_KP_PG_DOWN,
    KEY_KP_HOME,
    KEY_KP_END,
    KEY_KP_INSERT,
    KEY_KP_DELETE,
    KEY_KP_BEGIN,
    KEY_CAPS_LOCK,
    KEY_SCROLL_LOCK,
    KEY_NUM_LOCK,
    KEY_PRINT_SCREEN,
    KEY_PAUSE,
    KEY_MENU,
    KEY_MEDIA_PLAY,
    KEY_LOWER_VOL,
    KEY_RAISE_VOL,
    KEY_MUTE,
    KEY_LEFT_SHIFT,
    KEY_LEFT_ALT,
    KEY_LEFT_CTRL,
    KEY_LEFT_SUPER,
    KEY_LEFT_HYPER,
    KEY_LEFT_META,
    KEY_RIGHT_SHIFT,
    KEY_RIGHT_ALT,
    KEY_RIGHT_CTRL,
    KEY_RIGHT_SUPER,
    KEY_RIGHT_HYPER,
    KEY_RIGHT_META,
    KEY_ISO_LEVEL3_SHIFT,
    KEY_ISO_LEVEL5_SHIFT,
    is_print,
    valid_rune,
    to_upper,
    to_lower,
)
from tui.term.parser import (
    ESC,
    CSI_8BIT,
    HAS_MORE_FLAG,
    PARAM_MASK,
    MISSING_PARAM,
    param_value,
    param_has_more,
)


# --- kitty modifier bits (decoder.go; note the meta/super swap vs UV) ---


comptime KITTY_SHIFT = 1
comptime KITTY_ALT = 2
comptime KITTY_CTRL = 4
comptime KITTY_SUPER = 8
comptime KITTY_HYPER = 16
comptime KITTY_META = 32
comptime KITTY_CAPS_LOCK = 64
comptime KITTY_NUM_LOCK = 128


def from_kitty_mod(mod: Int) -> KeyMod:
    """fromKittyMod: kitty wire bits -> UV KeyMod (TERM-060).

    Kitty's super/hyper/meta bits (8/16/32) map to UV ModSuper/ModHyper/
    ModMeta, which is a different order than the UV bit layout on purpose
    (XTerm modifier compatibility; see upstream key.go).
    """
    var m = 0
    if mod & KITTY_SHIFT != 0:
        m |= 1  # MOD_SHIFT
    if mod & KITTY_ALT != 0:
        m |= 2  # MOD_ALT
    if mod & KITTY_CTRL != 0:
        m |= 4  # MOD_CTRL
    if mod & KITTY_SUPER != 0:
        m |= 32  # MOD_SUPER
    if mod & KITTY_HYPER != 0:
        m |= 16  # MOD_HYPER
    if mod & KITTY_META != 0:
        m |= 8  # MOD_META
    if mod & KITTY_CAPS_LOCK != 0:
        m |= 64  # MOD_CAPS_LOCK
    if mod & KITTY_NUM_LOCK != 0:
        m |= 128  # MOD_NUM_LOCK
    return KeyMod(m)


# --- kittyKeyMap (decoder.go#L1204 + the init rules) ---


def _kitty_functional_code(code: Int) -> Int:
    """The named key for a kitty functional code 57344..57454."""
    if code >= 57364 and code <= 57398:
        return KEY_F1 + (code - 57364)  # F1..F35
    if code >= 57399 and code <= 57408:
        return KEY_KP0 + (code - 57399)  # KP0..KP9
    if code >= 57428 and code <= 57437:
        return KEY_MEDIA_PLAY + (code - 57428)  # media keys, same order
    if code == 57344:
        return KEY_ESCAPE
    if code == 57345:
        return KEY_ENTER
    if code == 57346:
        return KEY_TAB
    if code == 57347:
        return KEY_BACKSPACE
    if code == 57348:
        return KEY_INSERT
    if code == 57349:
        return KEY_DELETE
    if code == 57350:
        return KEY_EXTENDED + 4  # left
    if code == 57351:
        return KEY_EXTENDED + 3  # right
    if code == 57352:
        return KEY_EXTENDED + 1  # up
    if code == 57353:
        return KEY_EXTENDED + 2  # down
    if code == 57354:
        return KEY_PG_UP
    if code == 57355:
        return KEY_PG_DOWN
    if code == 57356:
        return KEY_HOME
    if code == 57357:
        return KEY_END
    if code == 57358:
        return KEY_CAPS_LOCK
    if code == 57359:
        return KEY_SCROLL_LOCK
    if code == 57360:
        return KEY_NUM_LOCK
    if code == 57361:
        return KEY_PRINT_SCREEN
    if code == 57362:
        return KEY_PAUSE
    if code == 57363:
        return KEY_MENU
    if code == 57409:
        return KEY_KP_DECIMAL
    if code == 57410:
        return KEY_KP_DIVIDE
    if code == 57411:
        return KEY_KP_MULTIPLY
    if code == 57412:
        return KEY_KP_MINUS
    if code == 57413:
        return KEY_KP_PLUS
    if code == 57414:
        return KEY_EXTENDED + 14  # kp enter
    if code == 57415:
        return KEY_KP_EQUAL
    if code == 57416:
        return KEY_KP_SEP
    if code == 57417:
        return KEY_KP_LEFT
    if code == 57418:
        return KEY_KP_RIGHT
    if code == 57419:
        return KEY_KP_UP
    if code == 57420:
        return KEY_KP_DOWN
    if code == 57421:
        return KEY_KP_PG_UP
    if code == 57422:
        return KEY_KP_PG_DOWN
    if code == 57423:
        return KEY_KP_HOME
    if code == 57424:
        return KEY_KP_END
    if code == 57425:
        return KEY_KP_INSERT
    if code == 57426:
        return KEY_KP_DELETE
    if code == 57427:
        return KEY_KP_BEGIN
    if code == 57438:
        return KEY_LOWER_VOL
    if code == 57439:
        return KEY_RAISE_VOL
    if code == 57440:
        return KEY_MUTE
    # Kitty's left/right modifier order (shift, ctrl, alt, super, hyper,
    # meta) differs from the UV enumeration (shift, alt, ctrl, ...), so
    # these are spelled out.
    if code == 57441:
        return KEY_LEFT_SHIFT
    if code == 57442:
        return KEY_LEFT_CTRL
    if code == 57443:
        return KEY_LEFT_ALT
    if code == 57444:
        return KEY_LEFT_SUPER
    if code == 57445:
        return KEY_LEFT_HYPER
    if code == 57446:
        return KEY_LEFT_META
    if code == 57447:
        return KEY_RIGHT_SHIFT
    if code == 57448:
        return KEY_RIGHT_CTRL
    if code == 57449:
        return KEY_RIGHT_ALT
    if code == 57450:
        return KEY_RIGHT_SUPER
    if code == 57451:
        return KEY_RIGHT_HYPER
    if code == 57452:
        return KEY_RIGHT_META
    if code == 57453:
        return KEY_ISO_LEVEL3_SHIFT
    return KEY_ISO_LEVEL5_SHIFT  # 57454


def kitty_key_lookup(code: Int) -> Tuple[Key, Bool]:
    """kittyKeyMap lookup: (key, found).

    Fixed C0 mappings (BS/HT/CR/ESC/DEL), the WezTerm-style NUL -> ctrl+space
    rule, the SOH..SUB -> ctrl+<lowercase> and FS..US -> ctrl+<symbol> init
    rules, and the functional range 57344..57454.
    """
    if code == 8:
        return (Key(code=KEY_BACKSPACE), True)
    if code == 9:
        return (Key(code=KEY_TAB), True)
    if code == 13:
        return (Key(code=KEY_ENTER), True)
    if code == 27:
        return (Key(code=KEY_ESCAPE), True)
    if code == 127:
        return (Key(code=KEY_BACKSPACE), True)
    if code == 0:
        return (Key(code=KEY_SPACE, mod=KeyMod(4)), True)
    if code >= 1 and code <= 26:
        return (Key(code=code + 0x60, mod=KeyMod(4)), True)
    if code >= 28 and code <= 31:
        return (Key(code=code + 0x40, mod=KeyMod(4)), True)
    if code >= 57344 and code <= 57454:
        return (Key(code=_kitty_functional_code(code)), True)
    return (Key(), False)


# --- events ---


struct KeyboardEnhancementsEvent(Copyable, ImplicitlyCopyable, Movable):
    """A keyboard-enhancements report (`CSI ? <flags> u`; TERM-065/066)."""

    var flags: Int

    def __init__(out self, flags: Int = 0):
        self.flags = flags

    def contains(self, enhancements: Int) -> Bool:
        """Contains: whether every given enhancement bit is reported."""
        return self.flags & enhancements == enhancements

    def supports_key_disambiguation(self) -> Bool:
        """Bit 1: disambiguate escape codes."""
        return self.flags & 1 != 0

    def supports_key_releases(self) -> Bool:
        """Bit 2: report event types (key releases/repeats)."""
        return self.flags & 2 != 0

    def supports_uniform_key_layout(self) -> Bool:
        """Disambiguation plus alternate keys (4) and all-keys-as-escapes
        (8): key events reported as if on a PC-101 layout."""
        return (
            self.supports_key_disambiguation()
            and self.flags & 4 != 0
            and self.flags & 8 != 0
        )


struct UnknownCsiEvent(Copyable, ImplicitlyCopyable, Movable):
    """An unrecognized CSI sequence: the raw bytes (upstream stores them in
    a string; the kitty surface only produces ASCII)."""

    var data: String

    def __init__(out self, data: String = ""):
        self.data = data


comptime KittyEvent = Variant[
    KeyPressEvent, KeyReleaseEvent, KeyboardEnhancementsEvent, UnknownCsiEvent
]

# Decode result kinds (before wrapping into the KittyEvent variant).
comptime KD_PRESS = 0
comptime KD_RELEASE = 1
comptime KD_ENHANCEMENTS = 2
comptime KD_UNKNOWN = 3


struct KittyDecode(Copyable, Movable):
    """One decoded kitty-surface event: a discriminated result."""

    var kind: Int
    var key: Key
    var flags: Int
    var raw: String

    def __init__(
        out self,
        kind: Int = KD_UNKNOWN,
        key: Key = Key(),
        flags: Int = 0,
        raw: String = "",
    ):
        self.kind = kind
        self.key = key
        self.flags = flags
        self.raw = raw


def _event_of(r: KittyDecode) -> KittyEvent:
    """Wrap a decode result into the KittyEvent variant."""
    if r.kind == KD_PRESS:
        return KittyEvent(KeyPressEvent(r.key))
    if r.kind == KD_RELEASE:
        return KittyEvent(KeyReleaseEvent(r.key))
    if r.kind == KD_ENHANCEMENTS:
        return KittyEvent(KeyboardEnhancementsEvent(r.flags))
    return KittyEvent(UnknownCsiEvent(r.raw))


# --- CSI u parsing (decoder.go parseKittyKeyboard, TERM-059..TERM-063) ---


def _slot(params: List[Int], i: Int) -> Int:
    """The packed parameter at index i (0 when out of range)."""
    if i < 0 or i >= len(params):
        return 0
    return params[i]


def parse_kitty_keyboard(params: List[Int]) -> KittyDecode:
    """parseKittyKeyboard: `CSI code[:shifted[:base]] ; mods[:event] ; text u`.

    TERM-059: the first field's code resolves through kittyKeyMap (functional
    keys) or becomes the code point, with invalid runes replaced by U+FFFD;
    sub-fields 1/2 carry the shifted/base codes (printable only).
    TERM-060: modifiers are `mods-1` in kitty bit order.
    TERM-061: event type 2 marks repeat, 3 marks release.
    TERM-062: any modifier beyond shift clears the text; the third field
    appends text code points.
    TERM-063: with no text, keypad keys produce their character and printable
    codes produce text (shifted code if present, else upper-case under
    shift/caps, else lower-case), ignoring NumLock.
    """
    var key = Key()
    var is_release = False
    var param_idx = 0
    var sud_idx = 0
    for slot in params:
        if param_idx == 0:
            if sud_idx == 0:
                var code = param_value(slot, 1)  # CSI u has a default of 1
                var mapped = kitty_key_lookup(code)
                if mapped[1]:
                    key = mapped[0]
                else:
                    var r = code
                    if not valid_rune(r):
                        r = 0xFFFD
                    key.code = r
            elif sud_idx == 2:
                # shifted key + base key (fallthrough includes shifted)
                var b = param_value(slot, 1)
                if is_print(b):
                    key.base_code = b
                var s = param_value(slot, 1)
                if is_print(s):
                    key.shifted_code = s
            elif sud_idx == 1:
                # shifted key
                var s = param_value(slot, 1)
                if is_print(s):
                    key.shifted_code = s
        elif param_idx == 1:
            if sud_idx == 0:
                var mod = param_value(slot, 1)
                if mod > 1:
                    key.mod = from_kitty_mod(mod - 1)
                    if key.mod.bits > 1:  # > MOD_SHIFT: clear the text
                        key.text = ""
            elif sud_idx == 1:
                var ev = param_value(slot, 1)
                if ev == 2:
                    key.is_repeat = True
                elif ev == 3:
                    is_release = True
            # sud_idx == 2: upstream ignores it
        elif param_idx == 2:
            var code = param_value(slot, 0)
            if code != 0:
                key.text += chr(code)

        sud_idx += 1
        if not param_has_more(slot):
            param_idx += 1
            sud_idx = 0

    var key_mod = key.mod.bits & ~128  # drop ModNumLock; locks never affect text

    var print_mod = (
        key_mod <= 1 or key_mod == 64 or key_mod == 65  # none, shift, caps, shift+caps
    )
    var print_keypad = key.code >= KEY_KP_EQUAL and key.code <= KEY_KP_SEP
    if key.text == "" and print_keypad and print_mod:
        # Keypad keys produce their character.
        if key.code >= KEY_KP0 and key.code <= KEY_KP9:
            key.text = chr(48 + key.code - KEY_KP0)
        elif key.code == KEY_KP_EQUAL:
            key.text = "="
        elif key.code == KEY_KP_MULTIPLY:
            key.text = "*"
        elif key.code == KEY_KP_PLUS:
            key.text = "+"
        elif key.code == KEY_KP_MINUS:
            key.text = "-"
        elif key.code == KEY_KP_DECIMAL:
            key.text = "."
        elif key.code == KEY_KP_DIVIDE:
            key.text = "/"
        elif key.code == KEY_KP_SEP:
            key.text = ","

    if key.text == "" and is_print(key.code) and print_mod:
        if key_mod == 0:
            key.text = chr(key.code)
        else:
            var desired = to_lower(key.code)
            if (key_mod & 1) != 0 or (key_mod & 64) != 0:
                # shift or caps lock
                desired = to_upper(key.code)
            if key.shifted_code != 0:
                key.text = chr(key.shifted_code)
            else:
                key.text = chr(desired)

    if is_release:
        return KittyDecode(kind=KD_RELEASE, key=key)
    return KittyDecode(kind=KD_PRESS, key=key)


def parse_kitty_ext(params: List[Int], key: Key) -> KittyDecode:
    """parseKittyKeyboardExt: the Kitty event-type sub-parameter on non-CSI-u
    sequences (TERM-064).

    With at least three parameters and a sub-parameter on the second one
    (`mods:event`), the third parameter is the event type: 2 marks a key
    repeat, 3 a key release (1 or anything else is a plain press).
    """
    if len(params) > 2 and param_has_more(_slot(params, 1)):
        var ev = param_value(_slot(params, 2), 1)
        if ev == 2:
            var k = key
            k.is_repeat = True
            return KittyDecode(kind=KD_PRESS, key=k)
        elif ev == 3:
            return KittyDecode(kind=KD_RELEASE, key=key)
    return KittyDecode(kind=KD_PRESS, key=key)


def parse_keyboard_enhancements(params: List[Int]) -> Int:
    """The flags of `CSI ? <flags> u` (TERM-065): parameter 0, default -1
    when the list is empty (with ultraviolet's zero-initialised first slot
    an empty-but-scanned field reads as 0; see the module docstring)."""
    if len(params) == 0:
        return -1
    return param_value(_slot(params, 0), -1)


# --- shared CSI key tables (seed of W1.3's decoder) ---


def _csi_tilde_key(param: Int) -> Int:
    """The VT220 `CSI <n> ~` key table (decoder.go; TERM-050's surface,
    legacy=0: the Find/Select/FKeys legacy encodings are W1.3's)."""
    if param == 1:
        return KEY_HOME
    if param == 2:
        return KEY_INSERT
    if param == 3:
        return KEY_DELETE
    if param == 4:
        return KEY_END
    if param == 5:
        return KEY_PG_UP
    if param == 6:
        return KEY_PG_DOWN
    if param == 7:
        return KEY_HOME
    if param == 8:
        return KEY_END
    if param >= 11 and param <= 15:
        return KEY_F1 + (param - 11)
    if param >= 17 and param <= 21:
        return KEY_F6 + (param - 17)
    if param >= 23 and param <= 26:
        return KEY_F11 + (param - 23)
    if param == 28 or param == 29:
        return KEY_F15 + (param - 28)
    if param >= 31 and param <= 34:
        return KEY_F17 + (param - 31)
    return 0


def csi_letter_key(final: Int) -> Tuple[Int, Int]:
    """The plain CSI letter keys (decoder.go; a subset of TERM-048's surface
    — 'R' is the cursor-position/F3 ambiguity of TERM-053 and stays with
    W1.3). Returns (code, base mod bits); (0, 0) when not a letter key.

    Public since W1.5: the mouse/paste decoder (tui.term.decoder) reuses
    this table for the letter keys its paste goldens exercise."""
    if final >= 0x61 and final <= 0x64:  # rxvt a-d: shifted arrows
        return (KEY_UP + (final - 0x61), 1)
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
        return (KEY_TAB, 1)
    return (0, 0)


# --- byte-level decode (ultraviolet parseCsi, kitty surface) ---


def _raw_bytes(b: List[UInt8], end: Int) -> String:
    """The raw bytes b[0:end] as a string (ASCII on this surface)."""
    var s = String()
    for i in range(end):
        s += chr(Int(b[i]))
    return s


def decode_kitty(buf: List[UInt8]) raises -> Tuple[Int, KittyEvent]:
    """Decode one kitty-surface event from buf (upstream Decode -> parseCsi
    restricted to the kitty finals).

    buf must start with `ESC [` (or an 8-bit CSI introducer). Returns
    (bytes consumed, event); the event is a KeyPress/KeyRelease
    (TERM-059..TERM-064), a KeyboardEnhancementsEvent (TERM-065) or an
    UnknownCsiEvent for everything this decoder does not own.
    """
    if len(buf) == 0:
        raise Error("decode_kitty: empty buffer")
    var b0 = Int(buf[0])
    if b0 == ESC:
        if len(buf) >= 2 and Int(buf[1]) == 0x5B:
            var r = _scan_csi(buf, 2)
            return (r[0], _event_of(r[1]))
        raise Error("decode_kitty: buffer must start with ESC [")
    if b0 == CSI_8BIT:
        var r2 = _scan_csi(buf, 1)
        return (r2[0], _event_of(r2[1]))
    raise Error("decode_kitty: buffer must start with ESC [ or 8-bit CSI")


def _scan_csi(b: List[UInt8], var i: Int) raises -> Tuple[Int, KittyDecode]:
    """ultraviolet parseCsi from the byte after the introducer.

    Faithful to upstream's parameter scan, including the zero-initialised
    first slot, the 32-parameter cap, prefix bytes being re-scanned as
    parameter bytes, and the URxvt `CSI ... $` rewrite to `~` + shift.
    """
    var n = len(b)
    var cmd = 0

    # Initial CSI byte (private prefix '<' '=' '>' '?'): recorded, not
    # consumed — the parameter scan below re-scans it as a parameter byte.
    if i < n:
        var c0 = Int(b[i])
        if c0 >= 0x3C and c0 <= 0x3F:
            cmd |= c0 << 16

    # Parameter bytes 0x30-0x3F (digits, ';' and ':').
    var slots = List[Int](capacity=32)
    slots.append(0)  # zero-initialised, like upstream's local array
    var count = 0
    var j = 0
    while i < n and count < 32 and Int(b[i]) >= 0x30 and Int(b[i]) <= 0x3F:
        var c = Int(b[i])
        if c >= 0x30 and c <= 0x39:
            var cur = slots[count]
            var v = cur & PARAM_MASK
            if v == MISSING_PARAM:
                v = 0
            slots[count] = (v * 10 + (c - 0x30)) | (cur & HAS_MORE_FLAG)
        if c == 0x3A:  # ':'
            slots[count] |= HAS_MORE_FLAG
        if c == 0x3B or c == 0x3A:  # ';' or ':'
            count += 1
            if count < 32:
                slots.append(MISSING_PARAM)
        i += 1
        j += 1
    if j > 0 and count < 32:
        # Count the last slot (upstream increments at the final byte).
        count += 1

    # Intermediate bytes 0x20-0x2F.
    var intermed = 0
    while i < n and Int(b[i]) >= 0x20 and Int(b[i]) <= 0x2F:
        intermed = Int(b[i])
        i += 1
    cmd |= intermed << 8

    # Final byte 0x40-0x7E.
    if i >= n or Int(b[i]) < 0x40 or Int(b[i]) > 0x7E:
        # URxvt shift keys: an invalid `CSI ... $` sequence is re-parsed
        # with '~' and shift added.
        if intermed == 0x24 and i >= 1 and Int(b[i - 1]) == 0x24:
            var sub = List[UInt8]()
            for k in range(i - 1):
                sub.append(b[k])
            sub.append(UInt8(0x7E))  # '~'
            var r = _scan_csi(sub, 2)
            if r[1].kind == KD_PRESS:
                var kp = r[1].key
                kp.mod = KeyMod(kp.mod.bits | 1)  # MOD_SHIFT
                return (r[0], KittyDecode(kind=KD_PRESS, key=kp))
        return (i, KittyDecode(kind=KD_UNKNOWN, raw=_raw_bytes(b, i)))
    var final = Int(b[i])
    cmd |= final
    i += 1

    var prefix = (cmd >> 16) & 0xFF
    var inter = (cmd >> 8) & 0xFF

    var pa = List[Int]()
    for k in range(count):
        pa.append(slots[k])

    var unknown = KittyDecode(kind=KD_UNKNOWN, raw=_raw_bytes(b, i))

    # Kitty keyboard protocol & CSI u (fixterms).
    if final == 0x75 and inter == 0:  # 'u'
        if prefix == 0x3F:  # '?': keyboard-enhancements report
            var flags = parse_keyboard_enhancements(pa)
            return (i, KittyDecode(kind=KD_ENHANCEMENTS, flags=flags))
        if prefix == 0:
            if count == 0:
                return (i, unknown^)
            return (i, parse_kitty_keyboard(pa))
        return (i, unknown^)

    # CSI <n> ~ (and the rxvt '^'/'@' finals) and CSI letter keys with the
    # Kitty event-type sub-parameter (TERM-064). Only the subset the kitty
    # goldens pin is decoded here; W1.3 owns the rest of the surface.
    if prefix == 0 and inter == 0:
        if final == 0x7E or final == 0x5E or final == 0x40:  # '~' '^' '@'
            var param0 = param_value(_slot(pa, 0), 0)
            # 27 (modifyOtherKeys), 200/201 (paste markers) are W1.3/W1.5.
            if param0 == 27 or param0 == 200 or param0 == 201:
                return (i, unknown^)
            var kc = _csi_tilde_key(param0)
            if kc == 0:
                return (i, unknown^)
            var tkey = Key(code=kc)
            var tmod = param_value(_slot(pa, 1), -1)
            if count > 1 and tmod != -1:
                tkey.mod = KeyMod(tkey.mod.bits | (tmod - 1))
            if final == 0x7E:
                return (i, parse_kitty_ext(pa, tkey))
            if final == 0x5E:  # '^': ctrl
                tkey.mod = KeyMod(tkey.mod.bits | 4)
                return (i, KittyDecode(kind=KD_PRESS, key=tkey))
            # '@': ctrl+shift
            tkey.mod = KeyMod(tkey.mod.bits | 5)
            return (i, KittyDecode(kind=KD_PRESS, key=tkey))

        var lk = csi_letter_key(final)
        if lk[0] != 0:
            var lkey = Key(code=lk[0], mod=KeyMod(lk[1]))
            var id_ = param_value(_slot(pa, 0), 1)
            var lmod = param_value(_slot(pa, 1), 1)
            if (count > 2 and not param_has_more(_slot(pa, 1))) or id_ != 1:
                return (i, unknown^)
            if count > 1 and id_ == 1 and lmod != -1:
                lkey.mod = KeyMod(lkey.mod.bits | (lmod - 1))
            # Kitty keyboard protocol event types.
            return (i, parse_kitty_ext(pa, lkey))

    return (i, unknown^)
