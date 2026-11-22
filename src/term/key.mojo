"""tui.term.key: the key model for input decoding (task W1.4, 00 §2/§3).

Port of charmbracelet/ultraviolet `key.go` at the pinned commit
a45b7c86333f9dfedb95f81064e80259b02937f0: `KeyMod`, `Key` with
String/Keystroke/MatchString, the named key codes (KeyUp..KeyIsoLevel5Shift
plus the C0/G0 specials) and the name tables `keyTypeString`/`stringKeyType`.
W1.4 (00 §4.6) owns TERM-059..TERM-069; the Key type itself is the shared
foundation W1.3's control-char/CSI/SS3 decoder and W1.5-W1.6's event kinds
build on. Upstream is read for behaviour only.

Simplifications (documented per site, none reachable from the committed
goldens):

- `is_print` classifies C0/C1/DEL and anything above U+10FFFF as
  unprintable and everything else as printable, instead of Go's full
  Unicode category table (L/M/N/P/S + ASCII space). Every code point the
  key goldens exercise (ASCII, é, ф, U+1F600, U+FFFD, the named 0x110000+
  range) is classified identically; the full table lands with W1.3's
  decoder, which needs it for legacy sequences.
- `to_upper`/`to_lower` case-map ASCII and pass everything else through;
  the goldens only case-map ASCII letters.
"""

from std.collections import List


# --- modifiers (upstream KeyMod; bits follow the UV wire order) ---


comptime MOD_SHIFT = 1
comptime MOD_ALT = 2
comptime MOD_CTRL = 4
comptime MOD_META = 8
# These are used with the Kitty protocol. XXX: Meta and Super are swapped in
# the Kitty protocol relative to the UV bit order, to preserve compatibility
# with XTerm modifiers (see kitty.mojo from_kitty_mod).
comptime MOD_HYPER = 16
comptime MOD_SUPER = 32
# Key lock states.
comptime MOD_CAPS_LOCK = 64
comptime MOD_NUM_LOCK = 128
comptime MOD_SCROLL_LOCK = 256


struct KeyMod(Copyable, ImplicitlyCopyable, Movable):
    """A set of modifier keys (upstream KeyMod), held as a bitset."""

    var bits: Int

    def __init__(out self, bits: Int = 0):
        self.bits = bits

    def contains(self, mods: KeyMod) -> Bool:
        """Contains: whether every bit of `mods` is set (upstream KeyMod)."""
        return (self.bits & mods.bits) == mods.bits

    def equal(self, other: KeyMod) -> Bool:
        return self.bits == other.bits


# --- key codes (upstream key.go; KEY_EXTENDED = unicode.MaxRune + 1) ---


comptime KEY_EXTENDED = 0x110000

# Special names in C0/G0 (upstream aliases them onto the control bytes).
comptime KEY_BACKSPACE = 0x7F
comptime KEY_TAB = 0x09
comptime KEY_ENTER = 0x0D
comptime KEY_RETURN = KEY_ENTER
comptime KEY_ESCAPE = 0x1B
comptime KEY_ESC = KEY_ESCAPE
comptime KEY_SPACE = 0x20


# --- printability and case (see module docstring for the simplifications) ---


def is_print(c: Int) -> Bool:
    """unicode.IsPrint reduced to the range checks the key goldens exercise:
    printable is ASCII 0x20..0x7E or any non-C0/C1 code point up to
    U+10FFFF; C0/C1/DEL and the unassigned 0x110000+ range are not."""
    if c == 0x20:
        return True
    if c >= 0x21 and c <= 0x7E:
        return True
    if c < 0x20:
        return False
    if c >= 0x7F and c <= 0x9F:
        return False
    if c > 0x10FFFF:
        return False
    return True


def valid_rune(c: Int) -> Bool:
    """utf8.ValidRune: surrogates and anything above U+10FFFF are invalid."""
    if c < 0 or c > 0x10FFFF:
        return False
    if c >= 0xD800 and c <= 0xDFFF:
        return False
    return True


def to_upper(c: Int) -> Int:
    """unicode.ToUpper for the ASCII surface the goldens case-map."""
    if c >= 97 and c <= 122:
        return c - 32
    return c


def to_lower(c: Int) -> Int:
    """unicode.ToLower for the ASCII surface the goldens case-map."""
    if c >= 65 and c <= 90:
        return c + 32
    return c


def rune_count(s: String) -> Int:
    """utf8.RuneCountInString: count non-continuation bytes."""
    var n = 0
    for b in s.bytes():
        if Int(b) < 0x80 or Int(b) >= 0xC0:
            n += 1
    return n


def first_rune(s: String) -> Int:
    """Decode the first UTF-8 code point of s (0xFFFD when empty/invalid),
    for MatchString's single-rune specs."""
    var buf = List[UInt8]()
    for b in s.bytes():
        buf.append(b)
    if len(buf) == 0:
        return 0xFFFD
    var b0 = Int(buf[0])
    if b0 < 0x80:
        return b0
    if b0 < 0xC2 or b0 > 0xF4:
        return 0xFFFD
    var need = 1
    if b0 >= 0xE0:
        need = 2
    if b0 >= 0xF0:
        need = 3
    if len(buf) <= need:
        return 0xFFFD
    var cp: Int
    if b0 < 0xE0:
        cp = b0 & 0x1F
    elif b0 < 0xF0:
        cp = b0 & 0x0F
    else:
        cp = b0 & 0x07
    var k = 1
    while k <= need:
        var b = Int(buf[k])
        if b < 0x80 or b >= 0xC0:
            return 0xFFFD
        cp = (cp << 6) | (b & 0x3F)
        k += 1
    if not valid_rune(cp):
        return 0xFFFD
    return cp


# --- Key (upstream key.go#L267) ---


struct Key(Copyable, ImplicitlyCopyable, Movable):
    """A key press/release payload (upstream Key).

    `text` is non-empty only for printable input; `code` is a special key
    code or the code point pressed; `shifted_code`/`base_code` carry the
    Kitty alternate-key reporting fields; `is_repeat` marks Kitty key
    repeat events.
    """

    var text: String
    var mod: KeyMod
    var code: Int
    var shifted_code: Int
    var base_code: Int
    var is_repeat: Bool

    def __init__(
        out self,
        text: String = "",
        mod: KeyMod = KeyMod(0),
        code: Int = 0,
        shifted_code: Int = 0,
        base_code: Int = 0,
        is_repeat: Bool = False,
    ):
        self.text = text
        self.mod = mod
        self.code = code
        self.shifted_code = shifted_code
        self.base_code = base_code
        self.is_repeat = is_repeat

    def equal(self, other: Key) -> Bool:
        """Field-wise equality (upstream compares Keys with ==)."""
        return (
            self.text == other.text
            and self.mod.equal(other.mod)
            and self.code == other.code
            and self.shifted_code == other.shifted_code
            and self.base_code == other.base_code
            and self.is_repeat == other.is_repeat
        )

    def string(self) -> String:
        """String: the text, unless empty or a plain space, else Keystroke."""
        if self.text != "" and self.text != " ":
            return self.text
        return self.keystroke()

    def keystroke(self) -> String:
        """Keystroke: "ctrl+alt+shift+meta+hyper+super+<name/rune>" (TERM-068).

        Modifier order is fixed (ctrl, alt, shift, meta, hyper, super); a
        modifier is omitted when the key itself is that modifier's
        left/right key; lock modifiers never print. A named code prints its
        name; an unnamed one prefers base_code (the PC-101 layout key),
        maps space to "space", writes the text for KEY_EXTENDED, else the
        rune itself.
        """
        var sb = String()
        if (
            self.mod.contains(KeyMod(MOD_CTRL))
            and self.code != KEY_LEFT_CTRL
            and self.code != KEY_RIGHT_CTRL
        ):
            sb += "ctrl+"
        if (
            self.mod.contains(KeyMod(MOD_ALT))
            and self.code != KEY_LEFT_ALT
            and self.code != KEY_RIGHT_ALT
        ):
            sb += "alt+"
        if (
            self.mod.contains(KeyMod(MOD_SHIFT))
            and self.code != KEY_LEFT_SHIFT
            and self.code != KEY_RIGHT_SHIFT
        ):
            sb += "shift+"
        if (
            self.mod.contains(KeyMod(MOD_META))
            and self.code != KEY_LEFT_META
            and self.code != KEY_RIGHT_META
        ):
            sb += "meta+"
        if (
            self.mod.contains(KeyMod(MOD_HYPER))
            and self.code != KEY_LEFT_HYPER
            and self.code != KEY_RIGHT_HYPER
        ):
            sb += "hyper+"
        if (
            self.mod.contains(KeyMod(MOD_SUPER))
            and self.code != KEY_LEFT_SUPER
            and self.code != KEY_RIGHT_SUPER
        ):
            sb += "super+"

        var name = key_name(self.code)
        if name != "":
            sb += name
        else:
            var code = self.code
            if self.base_code != 0:
                # A base code represents the key on the standard PC-101
                # layout; prefer it for international keyboards.
                code = self.base_code
            if code == KEY_SPACE:
                # Space is the only invisible printable character.
                sb += "space"
            elif code == KEY_EXTENDED:
                # A multi-rune key writes its text.
                sb += self.text
            else:
                if not valid_rune(code):
                    # Go's string(rune) conversion writes U+FFFD for invalid
                    # runes (surrogates, above U+10FFFF); the W1.6 win32
                    # goldens exercise this through keypad base codes.
                    sb += chr(0xFFFD)
                else:
                    sb += chr(code)
        return sb

    def match_string(self, *specs: String) -> Bool:
        """MatchString: whether this key matches any of the specs (TERM-069)."""
        for s in specs:
            if _match_one(self, s):
                return True
        return False


def _match_one(k: Key, s: String) -> Bool:
    """keyMatchString: parse one "+".join(mods, key) spec and match it."""
    var mod = 0
    var code = 0
    var text = ""
    var parts = s.split("+")
    for pi in range(len(parts)):
        var part = String(parts[pi])
        if part == "ctrl":
            mod |= MOD_CTRL
        elif part == "alt":
            mod |= MOD_ALT
        elif part == "shift":
            mod |= MOD_SHIFT
        elif part == "meta":
            mod |= MOD_META
        elif part == "hyper":
            mod |= MOD_HYPER
        elif part == "super":
            mod |= MOD_SUPER
        elif part == "capslock":
            mod |= MOD_CAPS_LOCK
        elif part == "scrolllock":
            mod |= MOD_SCROLL_LOCK
        elif part == "numlock":
            mod |= MOD_NUM_LOCK
        else:
            var named = code_from_name(part)
            if named != -1:
                code = named
            else:
                if rune_count(part) == 1:
                    code = first_rune(part)
                else:
                    # A multi-rune (or empty) key spec.
                    code = KEY_EXTENDED
                    text = part

    # A printable character under only shift/caps also matches by text
    # ("shift+a" matches a key whose text is "A").
    var smod = mod & ~(MOD_SHIFT | MOD_CAPS_LOCK)
    if smod == 0 and text == "" and is_print(code):
        if (mod & MOD_SHIFT) != 0 or (mod & MOD_CAPS_LOCK) != 0:
            text = chr(to_upper(code))
        else:
            text = chr(code)

    return (k.mod.bits == mod and k.code == code) or (k.text != "" and k.text == text)


# --- press/release events (upstream event.go KeyPressEvent/KeyReleaseEvent) ---


struct KeyPressEvent(Copyable, ImplicitlyCopyable, Movable):
    """A key press event (upstream `type KeyPressEvent Key`)."""

    var key: Key

    def __init__(out self, key: Key = Key()):
        self.key = key

    def string(self) -> String:
        return self.key.string()

    def keystroke(self) -> String:
        return self.key.keystroke()

    def match_string(self, *specs: String) -> Bool:
        for s in specs:
            if self.key.match_string(String(s)):
                return True
        return False

    def equal(self, other: KeyPressEvent) -> Bool:
        return self.key.equal(other.key)


struct KeyReleaseEvent(Copyable, ImplicitlyCopyable, Movable):
    """A key release event (upstream `type KeyReleaseEvent Key`)."""

    var key: Key

    def __init__(out self, key: Key = Key()):
        self.key = key

    def string(self) -> String:
        return self.key.string()

    def keystroke(self) -> String:
        return self.key.keystroke()

    def match_string(self, *specs: String) -> Bool:
        for s in specs:
            if self.key.match_string(String(s)):
                return True
        return False

    def equal(self, other: KeyReleaseEvent) -> Bool:
        return self.key.equal(other.key)


# --- name tables (upstream keyTypeString / stringKeyType) ---


comptime KEY_UP = KEY_EXTENDED + 1
comptime KEY_DOWN = KEY_EXTENDED + 2
comptime KEY_RIGHT = KEY_EXTENDED + 3
comptime KEY_LEFT = KEY_EXTENDED + 4
comptime KEY_BEGIN = KEY_EXTENDED + 5
comptime KEY_FIND = KEY_EXTENDED + 6
comptime KEY_INSERT = KEY_EXTENDED + 7
comptime KEY_DELETE = KEY_EXTENDED + 8
comptime KEY_SELECT = KEY_EXTENDED + 9
comptime KEY_PG_UP = KEY_EXTENDED + 10
comptime KEY_PG_DOWN = KEY_EXTENDED + 11
comptime KEY_HOME = KEY_EXTENDED + 12
comptime KEY_END = KEY_EXTENDED + 13
comptime KEY_KP_ENTER = KEY_EXTENDED + 14
comptime KEY_KP_EQUAL = KEY_EXTENDED + 15
comptime KEY_KP_MULTIPLY = KEY_EXTENDED + 16
comptime KEY_KP_PLUS = KEY_EXTENDED + 17
comptime KEY_KP_COMMA = KEY_EXTENDED + 18
comptime KEY_KP_MINUS = KEY_EXTENDED + 19
comptime KEY_KP_DECIMAL = KEY_EXTENDED + 20
comptime KEY_KP_DIVIDE = KEY_EXTENDED + 21
comptime KEY_KP0 = KEY_EXTENDED + 22
comptime KEY_KP1 = KEY_EXTENDED + 23
comptime KEY_KP2 = KEY_EXTENDED + 24
comptime KEY_KP3 = KEY_EXTENDED + 25
comptime KEY_KP4 = KEY_EXTENDED + 26
comptime KEY_KP5 = KEY_EXTENDED + 27
comptime KEY_KP6 = KEY_EXTENDED + 28
comptime KEY_KP7 = KEY_EXTENDED + 29
comptime KEY_KP8 = KEY_EXTENDED + 30
comptime KEY_KP9 = KEY_EXTENDED + 31
comptime KEY_KP_SEP = KEY_EXTENDED + 32
comptime KEY_KP_UP = KEY_EXTENDED + 33
comptime KEY_KP_DOWN = KEY_EXTENDED + 34
comptime KEY_KP_LEFT = KEY_EXTENDED + 35
comptime KEY_KP_RIGHT = KEY_EXTENDED + 36
comptime KEY_KP_PG_UP = KEY_EXTENDED + 37
comptime KEY_KP_PG_DOWN = KEY_EXTENDED + 38
comptime KEY_KP_HOME = KEY_EXTENDED + 39
comptime KEY_KP_END = KEY_EXTENDED + 40
comptime KEY_KP_INSERT = KEY_EXTENDED + 41
comptime KEY_KP_DELETE = KEY_EXTENDED + 42
comptime KEY_KP_BEGIN = KEY_EXTENDED + 43
comptime KEY_F1 = KEY_EXTENDED + 44
comptime KEY_F2 = KEY_EXTENDED + 45
comptime KEY_F3 = KEY_EXTENDED + 46
comptime KEY_F4 = KEY_EXTENDED + 47
comptime KEY_F5 = KEY_EXTENDED + 48
comptime KEY_F6 = KEY_EXTENDED + 49
comptime KEY_F7 = KEY_EXTENDED + 50
comptime KEY_F8 = KEY_EXTENDED + 51
comptime KEY_F9 = KEY_EXTENDED + 52
comptime KEY_F10 = KEY_EXTENDED + 53
comptime KEY_F11 = KEY_EXTENDED + 54
comptime KEY_F12 = KEY_EXTENDED + 55
comptime KEY_F13 = KEY_EXTENDED + 56
comptime KEY_F14 = KEY_EXTENDED + 57
comptime KEY_F15 = KEY_EXTENDED + 58
comptime KEY_F16 = KEY_EXTENDED + 59
comptime KEY_F17 = KEY_EXTENDED + 60
comptime KEY_F18 = KEY_EXTENDED + 61
comptime KEY_F19 = KEY_EXTENDED + 62
comptime KEY_F20 = KEY_EXTENDED + 63
comptime KEY_F21 = KEY_EXTENDED + 64
comptime KEY_F22 = KEY_EXTENDED + 65
comptime KEY_F23 = KEY_EXTENDED + 66
comptime KEY_F24 = KEY_EXTENDED + 67
comptime KEY_F25 = KEY_EXTENDED + 68
comptime KEY_F26 = KEY_EXTENDED + 69
comptime KEY_F27 = KEY_EXTENDED + 70
comptime KEY_F28 = KEY_EXTENDED + 71
comptime KEY_F29 = KEY_EXTENDED + 72
comptime KEY_F30 = KEY_EXTENDED + 73
comptime KEY_F31 = KEY_EXTENDED + 74
comptime KEY_F32 = KEY_EXTENDED + 75
comptime KEY_F33 = KEY_EXTENDED + 76
comptime KEY_F34 = KEY_EXTENDED + 77
comptime KEY_F35 = KEY_EXTENDED + 78
comptime KEY_F36 = KEY_EXTENDED + 79
comptime KEY_F37 = KEY_EXTENDED + 80
comptime KEY_F38 = KEY_EXTENDED + 81
comptime KEY_F39 = KEY_EXTENDED + 82
comptime KEY_F40 = KEY_EXTENDED + 83
comptime KEY_F41 = KEY_EXTENDED + 84
comptime KEY_F42 = KEY_EXTENDED + 85
comptime KEY_F43 = KEY_EXTENDED + 86
comptime KEY_F44 = KEY_EXTENDED + 87
comptime KEY_F45 = KEY_EXTENDED + 88
comptime KEY_F46 = KEY_EXTENDED + 89
comptime KEY_F47 = KEY_EXTENDED + 90
comptime KEY_F48 = KEY_EXTENDED + 91
comptime KEY_F49 = KEY_EXTENDED + 92
comptime KEY_F50 = KEY_EXTENDED + 93
comptime KEY_F51 = KEY_EXTENDED + 94
comptime KEY_F52 = KEY_EXTENDED + 95
comptime KEY_F53 = KEY_EXTENDED + 96
comptime KEY_F54 = KEY_EXTENDED + 97
comptime KEY_F55 = KEY_EXTENDED + 98
comptime KEY_F56 = KEY_EXTENDED + 99
comptime KEY_F57 = KEY_EXTENDED + 100
comptime KEY_F58 = KEY_EXTENDED + 101
comptime KEY_F59 = KEY_EXTENDED + 102
comptime KEY_F60 = KEY_EXTENDED + 103
comptime KEY_F61 = KEY_EXTENDED + 104
comptime KEY_F62 = KEY_EXTENDED + 105
comptime KEY_F63 = KEY_EXTENDED + 106
comptime KEY_CAPS_LOCK = KEY_EXTENDED + 107
comptime KEY_SCROLL_LOCK = KEY_EXTENDED + 108
comptime KEY_NUM_LOCK = KEY_EXTENDED + 109
comptime KEY_PRINT_SCREEN = KEY_EXTENDED + 110
comptime KEY_PAUSE = KEY_EXTENDED + 111
comptime KEY_MENU = KEY_EXTENDED + 112
comptime KEY_MEDIA_PLAY = KEY_EXTENDED + 113
comptime KEY_MEDIA_PAUSE = KEY_EXTENDED + 114
comptime KEY_MEDIA_PLAY_PAUSE = KEY_EXTENDED + 115
comptime KEY_MEDIA_REVERSE = KEY_EXTENDED + 116
comptime KEY_MEDIA_STOP = KEY_EXTENDED + 117
comptime KEY_MEDIA_FAST_FORWARD = KEY_EXTENDED + 118
comptime KEY_MEDIA_REWIND = KEY_EXTENDED + 119
comptime KEY_MEDIA_NEXT = KEY_EXTENDED + 120
comptime KEY_MEDIA_PREV = KEY_EXTENDED + 121
comptime KEY_MEDIA_RECORD = KEY_EXTENDED + 122
comptime KEY_LOWER_VOL = KEY_EXTENDED + 123
comptime KEY_RAISE_VOL = KEY_EXTENDED + 124
comptime KEY_MUTE = KEY_EXTENDED + 125
comptime KEY_LEFT_SHIFT = KEY_EXTENDED + 126
comptime KEY_LEFT_ALT = KEY_EXTENDED + 127
comptime KEY_LEFT_CTRL = KEY_EXTENDED + 128
comptime KEY_LEFT_SUPER = KEY_EXTENDED + 129
comptime KEY_LEFT_HYPER = KEY_EXTENDED + 130
comptime KEY_LEFT_META = KEY_EXTENDED + 131
comptime KEY_RIGHT_SHIFT = KEY_EXTENDED + 132
comptime KEY_RIGHT_ALT = KEY_EXTENDED + 133
comptime KEY_RIGHT_CTRL = KEY_EXTENDED + 134
comptime KEY_RIGHT_SUPER = KEY_EXTENDED + 135
comptime KEY_RIGHT_HYPER = KEY_EXTENDED + 136
comptime KEY_RIGHT_META = KEY_EXTENDED + 137
comptime KEY_ISO_LEVEL3_SHIFT = KEY_EXTENDED + 138
comptime KEY_ISO_LEVEL5_SHIFT = KEY_EXTENDED + 139


def key_name(code: Int) -> String:
    """The canonical name of a key code (upstream keyTypeString); "" when unnamed."""
    if code == KEY_ENTER:
        return "enter"
    if code == KEY_TAB:
        return "tab"
    if code == KEY_BACKSPACE:
        return "backspace"
    if code == KEY_ESCAPE:
        return "esc"
    if code == KEY_SPACE:
        return "space"
    var i = code - KEY_UP
    if i < 0 or i > KEY_ISO_LEVEL5_SHIFT - KEY_UP:
        return ""
    if i == 0:
        return "up"
    if i == 1:
        return "down"
    if i == 2:
        return "right"
    if i == 3:
        return "left"
    if i == 4:
        return "begin"
    if i == 5:
        return "find"
    if i == 6:
        return "insert"
    if i == 7:
        return "delete"
    if i == 8:
        return "select"
    if i == 9:
        return "pgup"
    if i == 10:
        return "pgdown"
    if i == 11:
        return "home"
    if i == 12:
        return "end"
    if i == 13:
        return "enter"
    if i == 14:
        return "equal"
    if i == 15:
        return "mul"
    if i == 16:
        return "plus"
    if i == 17:
        return "comma"
    if i == 18:
        return "minus"
    if i == 19:
        return "period"
    if i == 20:
        return "div"
    if i == 21:
        return "0"
    if i == 22:
        return "1"
    if i == 23:
        return "2"
    if i == 24:
        return "3"
    if i == 25:
        return "4"
    if i == 26:
        return "5"
    if i == 27:
        return "6"
    if i == 28:
        return "7"
    if i == 29:
        return "8"
    if i == 30:
        return "9"
    if i == 31:
        return "sep"
    if i == 32:
        return "up"
    if i == 33:
        return "down"
    if i == 34:
        return "left"
    if i == 35:
        return "right"
    if i == 36:
        return "pgup"
    if i == 37:
        return "pgdown"
    if i == 38:
        return "home"
    if i == 39:
        return "end"
    if i == 40:
        return "insert"
    if i == 41:
        return "delete"
    if i == 42:
        return "begin"
    if i == 43:
        return "f1"
    if i == 44:
        return "f2"
    if i == 45:
        return "f3"
    if i == 46:
        return "f4"
    if i == 47:
        return "f5"
    if i == 48:
        return "f6"
    if i == 49:
        return "f7"
    if i == 50:
        return "f8"
    if i == 51:
        return "f9"
    if i == 52:
        return "f10"
    if i == 53:
        return "f11"
    if i == 54:
        return "f12"
    if i == 55:
        return "f13"
    if i == 56:
        return "f14"
    if i == 57:
        return "f15"
    if i == 58:
        return "f16"
    if i == 59:
        return "f17"
    if i == 60:
        return "f18"
    if i == 61:
        return "f19"
    if i == 62:
        return "f20"
    if i == 63:
        return "f21"
    if i == 64:
        return "f22"
    if i == 65:
        return "f23"
    if i == 66:
        return "f24"
    if i == 67:
        return "f25"
    if i == 68:
        return "f26"
    if i == 69:
        return "f27"
    if i == 70:
        return "f28"
    if i == 71:
        return "f29"
    if i == 72:
        return "f30"
    if i == 73:
        return "f31"
    if i == 74:
        return "f32"
    if i == 75:
        return "f33"
    if i == 76:
        return "f34"
    if i == 77:
        return "f35"
    if i == 78:
        return "f36"
    if i == 79:
        return "f37"
    if i == 80:
        return "f38"
    if i == 81:
        return "f39"
    if i == 82:
        return "f40"
    if i == 83:
        return "f41"
    if i == 84:
        return "f42"
    if i == 85:
        return "f43"
    if i == 86:
        return "f44"
    if i == 87:
        return "f45"
    if i == 88:
        return "f46"
    if i == 89:
        return "f47"
    if i == 90:
        return "f48"
    if i == 91:
        return "f49"
    if i == 92:
        return "f50"
    if i == 93:
        return "f51"
    if i == 94:
        return "f52"
    if i == 95:
        return "f53"
    if i == 96:
        return "f54"
    if i == 97:
        return "f55"
    if i == 98:
        return "f56"
    if i == 99:
        return "f57"
    if i == 100:
        return "f58"
    if i == 101:
        return "f59"
    if i == 102:
        return "f60"
    if i == 103:
        return "f61"
    if i == 104:
        return "f62"
    if i == 105:
        return "f63"
    if i == 106:
        return "capslock"
    if i == 107:
        return "scrolllock"
    if i == 108:
        return "numlock"
    if i == 109:
        return "printscreen"
    if i == 110:
        return "pause"
    if i == 111:
        return "menu"
    if i == 112:
        return "mediaplay"
    if i == 113:
        return "mediapause"
    if i == 114:
        return "mediaplaypause"
    if i == 115:
        return "mediareverse"
    if i == 116:
        return "mediastop"
    if i == 117:
        return "mediafastforward"
    if i == 118:
        return "mediarewind"
    if i == 119:
        return "medianext"
    if i == 120:
        return "mediaprev"
    if i == 121:
        return "mediarecord"
    if i == 122:
        return "lowervol"
    if i == 123:
        return "raisevol"
    if i == 124:
        return "mute"
    if i == 125:
        return "leftshift"
    if i == 126:
        return "leftalt"
    if i == 127:
        return "leftctrl"
    if i == 128:
        return "leftsuper"
    if i == 129:
        return "lefthyper"
    if i == 130:
        return "leftmeta"
    if i == 131:
        return "rightshift"
    if i == 132:
        return "rightalt"
    if i == 133:
        return "rightctrl"
    if i == 134:
        return "rightsuper"
    if i == 135:
        return "righthyper"
    if i == 136:
        return "rightmeta"
    if i == 137:
        return "isolevel3shift"
    if i == 138:
        return "isolevel5shift"
    return ""


def code_from_name(name: String) -> Int:
    """The key code for a canonical name (upstream stringKeyType); -1 when unknown."""
    if name == "up":
        return KEY_UP
    if name == "down":
        return KEY_DOWN
    if name == "left":
        return KEY_LEFT
    if name == "right":
        return KEY_RIGHT
    if name == "begin":
        return KEY_BEGIN
    if name == "find":
        return KEY_FIND
    if name == "insert":
        return KEY_INSERT
    if name == "delete":
        return KEY_DELETE
    if name == "select":
        return KEY_SELECT
    if name == "pgup":
        return KEY_PG_UP
    if name == "pgdown":
        return KEY_PG_DOWN
    if name == "home":
        return KEY_HOME
    if name == "end":
        return KEY_END
    if name == "kpenter":
        return KEY_KP_ENTER
    if name == "kpequal":
        return KEY_KP_EQUAL
    if name == "kpmul":
        return KEY_KP_MULTIPLY
    if name == "kpplus":
        return KEY_KP_PLUS
    if name == "kpcomma":
        return KEY_KP_COMMA
    if name == "kpminus":
        return KEY_KP_MINUS
    if name == "kpperiod":
        return KEY_KP_DECIMAL
    if name == "kpdiv":
        return KEY_KP_DIVIDE
    if name == "kp0":
        return KEY_KP0
    if name == "kp1":
        return KEY_KP1
    if name == "kp2":
        return KEY_KP2
    if name == "kp3":
        return KEY_KP3
    if name == "kp4":
        return KEY_KP4
    if name == "kp5":
        return KEY_KP5
    if name == "kp6":
        return KEY_KP6
    if name == "kp7":
        return KEY_KP7
    if name == "kp8":
        return KEY_KP8
    if name == "kp9":
        return KEY_KP9
    if name == "kpsep":
        return KEY_KP_SEP
    if name == "kpup":
        return KEY_KP_UP
    if name == "kpdown":
        return KEY_KP_DOWN
    if name == "kpleft":
        return KEY_KP_LEFT
    if name == "kpright":
        return KEY_KP_RIGHT
    if name == "kppgup":
        return KEY_KP_PG_UP
    if name == "kppgdown":
        return KEY_KP_PG_DOWN
    if name == "kphome":
        return KEY_KP_HOME
    if name == "kpend":
        return KEY_KP_END
    if name == "kpinsert":
        return KEY_KP_INSERT
    if name == "kpdelete":
        return KEY_KP_DELETE
    if name == "kpbegin":
        return KEY_KP_BEGIN
    if name == "f1":
        return KEY_F1
    if name == "f2":
        return KEY_F2
    if name == "f3":
        return KEY_F3
    if name == "f4":
        return KEY_F4
    if name == "f5":
        return KEY_F5
    if name == "f6":
        return KEY_F6
    if name == "f7":
        return KEY_F7
    if name == "f8":
        return KEY_F8
    if name == "f9":
        return KEY_F9
    if name == "f10":
        return KEY_F10
    if name == "f11":
        return KEY_F11
    if name == "f12":
        return KEY_F12
    if name == "f13":
        return KEY_F13
    if name == "f14":
        return KEY_F14
    if name == "f15":
        return KEY_F15
    if name == "f16":
        return KEY_F16
    if name == "f17":
        return KEY_F17
    if name == "f18":
        return KEY_F18
    if name == "f19":
        return KEY_F19
    if name == "f20":
        return KEY_F20
    if name == "f21":
        return KEY_F21
    if name == "f22":
        return KEY_F22
    if name == "f23":
        return KEY_F23
    if name == "f24":
        return KEY_F24
    if name == "f25":
        return KEY_F25
    if name == "f26":
        return KEY_F26
    if name == "f27":
        return KEY_F27
    if name == "f28":
        return KEY_F28
    if name == "f29":
        return KEY_F29
    if name == "f30":
        return KEY_F30
    if name == "f31":
        return KEY_F31
    if name == "f32":
        return KEY_F32
    if name == "f33":
        return KEY_F33
    if name == "f34":
        return KEY_F34
    if name == "f35":
        return KEY_F35
    if name == "f36":
        return KEY_F36
    if name == "f37":
        return KEY_F37
    if name == "f38":
        return KEY_F38
    if name == "f39":
        return KEY_F39
    if name == "f40":
        return KEY_F40
    if name == "f41":
        return KEY_F41
    if name == "f42":
        return KEY_F42
    if name == "f43":
        return KEY_F43
    if name == "f44":
        return KEY_F44
    if name == "f45":
        return KEY_F45
    if name == "f46":
        return KEY_F46
    if name == "f47":
        return KEY_F47
    if name == "f48":
        return KEY_F48
    if name == "f49":
        return KEY_F49
    if name == "f50":
        return KEY_F50
    if name == "f51":
        return KEY_F51
    if name == "f52":
        return KEY_F52
    if name == "f53":
        return KEY_F53
    if name == "f54":
        return KEY_F54
    if name == "f55":
        return KEY_F55
    if name == "f56":
        return KEY_F56
    if name == "f57":
        return KEY_F57
    if name == "f58":
        return KEY_F58
    if name == "f59":
        return KEY_F59
    if name == "f60":
        return KEY_F60
    if name == "f61":
        return KEY_F61
    if name == "f62":
        return KEY_F62
    if name == "f63":
        return KEY_F63
    if name == "capslock":
        return KEY_CAPS_LOCK
    if name == "scrolllock":
        return KEY_SCROLL_LOCK
    if name == "numlock":
        return KEY_NUM_LOCK
    if name == "printscreen":
        return KEY_PRINT_SCREEN
    if name == "pause":
        return KEY_PAUSE
    if name == "menu":
        return KEY_MENU
    if name == "mediaplay":
        return KEY_MEDIA_PLAY
    if name == "mediapause":
        return KEY_MEDIA_PAUSE
    if name == "mediaplaypause":
        return KEY_MEDIA_PLAY_PAUSE
    if name == "mediareverse":
        return KEY_MEDIA_REVERSE
    if name == "mediastop":
        return KEY_MEDIA_STOP
    if name == "mediafastforward":
        return KEY_MEDIA_FAST_FORWARD
    if name == "mediarewind":
        return KEY_MEDIA_REWIND
    if name == "medianext":
        return KEY_MEDIA_NEXT
    if name == "mediaprev":
        return KEY_MEDIA_PREV
    if name == "mediarecord":
        return KEY_MEDIA_RECORD
    if name == "lowervol":
        return KEY_LOWER_VOL
    if name == "raisevol":
        return KEY_RAISE_VOL
    if name == "mute":
        return KEY_MUTE
    if name == "leftshift":
        return KEY_LEFT_SHIFT
    if name == "leftalt":
        return KEY_LEFT_ALT
    if name == "leftctrl":
        return KEY_LEFT_CTRL
    if name == "leftsuper":
        return KEY_LEFT_SUPER
    if name == "lefthyper":
        return KEY_LEFT_HYPER
    if name == "leftmeta":
        return KEY_LEFT_META
    if name == "rightshift":
        return KEY_RIGHT_SHIFT
    if name == "rightalt":
        return KEY_RIGHT_ALT
    if name == "rightctrl":
        return KEY_RIGHT_CTRL
    if name == "rightsuper":
        return KEY_RIGHT_SUPER
    if name == "righthyper":
        return KEY_RIGHT_HYPER
    if name == "rightmeta":
        return KEY_RIGHT_META
    if name == "isolevel3shift":
        return KEY_ISO_LEVEL3_SHIFT
    if name == "isolevel5shift":
        return KEY_ISO_LEVEL5_SHIFT
    if name == "enter":
        return KEY_ENTER
    if name == "tab":
        return KEY_TAB
    if name == "backspace":
        return KEY_BACKSPACE
    if name == "escape":
        return KEY_ESCAPE
    if name == "esc":
        return KEY_ESCAPE
    if name == "space":
        return KEY_SPACE
    return -1


# --- modifier names (added by W1.5 for the mouse/paste goldens) ---


def mod_names(mod: KeyMod) -> List[String]:
    """The modifier names of a KeyMod, in upstream order (shift, alt,
    ctrl, meta, hyper, super, capslock, numlock, scrolllock).

    The ultraviolet goldens list exactly these next to every event that
    carries modifiers (mouse reports, key events), so the W1.5 tests
    assert them; only the six functional modifiers ever print in a
    keystroke (Key.Keystroke), but the lock bits are still named here.
    """
    var out = List[String]()
    if mod.bits & MOD_SHIFT != 0:
        out.append("shift")
    if mod.bits & MOD_ALT != 0:
        out.append("alt")
    if mod.bits & MOD_CTRL != 0:
        out.append("ctrl")
    if mod.bits & MOD_META != 0:
        out.append("meta")
    if mod.bits & MOD_HYPER != 0:
        out.append("hyper")
    if mod.bits & MOD_SUPER != 0:
        out.append("super")
    if mod.bits & MOD_CAPS_LOCK != 0:
        out.append("capslock")
    if mod.bits & MOD_NUM_LOCK != 0:
        out.append("numlock")
    if mod.bits & MOD_SCROLL_LOCK != 0:
        out.append("scrolllock")
    return out^
