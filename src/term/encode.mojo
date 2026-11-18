"""tui.term.encode: encoders for terminal modes (00 §4.10, task W1.7).

Port of ultraviolet's mode encoders @ a45b7c8 (uv.go, cursor.go) over the
x/ansi sequence builders @ faa4adf: cursor shape (DECSCUSR), fg/bg/cursor
colours (OSC 10/11/12 set, 110/111/112 reset), bracketed paste, mouse
tracking modes and encodings, the OSC 9;4 progress bar, the OSC 7501 program
status protocol (base64-wrapped free text), Kitty keyboard enhancement
flags, and the OSC 2 window title.

Every encoder returns the exact byte sequence; writers append it verbatim.

Requirement IDs: TERM-101..TERM-104 (00 §4.10). TERM-066/TERM-067 flags
types and TERM-074/TERM-075 mouse enums are also defined here because the
encoders consume them.
"""

from std.collections import List, Optional

from tui.style.color import (
    Color,
    _hex_str,
    _make_color_floats,
)


# ---------------------------------------------------------------------------
# Cursor shape (TERM-101)
# ---------------------------------------------------------------------------


@fieldwise_init
struct CursorShape(Copyable, Movable, ImplicitlyCopyable):
    """DECSCUSR cursor shape: block, underline or bar."""

    var value: UInt8

    def __eq__(self, other: CursorShape) -> Bool:
        return self.value == other.value


comptime CURSOR_BLOCK = CursorShape(0)
comptime CURSOR_UNDERLINE = CursorShape(1)
comptime CURSOR_BAR = CursorShape(2)


def encode_cursor_shape(shape: CursorShape, blink: Bool) -> Int:
    """CursorShape.Encode: block/underline/bar -> 1/3/5 blinking, 2/4/6 steady."""
    var s = Int(shape.value) * 2 + 1
    if not blink:
        s += 1
    return s


def encode_cursor_style(shape: CursorShape, blink: Bool) -> String:
    """TERM-101: DECSCUR `CSI <n> q`."""
    return "\x1b[" + String(encode_cursor_shape(shape, blink)) + " q"


# ---------------------------------------------------------------------------
# Colours (TERM-102)
# ---------------------------------------------------------------------------


def _colorful_hex(c: Color) raises -> String:
    """colorful.MakeColor(c).Hex(): lowercase `#rrggbb`, or error if opaqueless."""
    var floats = _make_color_floats(c)
    if floats == None:
        raise Error("invalid color")
    var f = floats.value()
    return _hex_str(
        UInt8(f[0] * 255.0 + 0.5),
        UInt8(f[1] * 255.0 + 0.5),
        UInt8(f[2] * 255.0 + 0.5),
    )


def encode_background_color(c: Optional[Color]) raises -> String:
    """TERM-102: OSC 11 with hex; nil resets via OSC 111."""
    if c == None:
        return "\x1b]111\x07"
    return "\x1b]11;" + _colorful_hex(c.value()) + "\x07"


def encode_foreground_color(c: Optional[Color]) raises -> String:
    """TERM-102: OSC 10 with hex; nil resets via OSC 110."""
    if c == None:
        return "\x1b]110\x07"
    return "\x1b]10;" + _colorful_hex(c.value()) + "\x07"


def encode_cursor_color(c: Optional[Color]) raises -> String:
    """TERM-102: OSC 12 with hex; nil resets via OSC 112."""
    if c == None:
        return "\x1b]112\x07"
    return "\x1b]12;" + _colorful_hex(c.value()) + "\x07"


# ---------------------------------------------------------------------------
# Window title (TERM-103)
# ---------------------------------------------------------------------------


def encode_window_title(title: String) -> String:
    """TERM-103: OSC 2 ; title BEL (title passed through verbatim)."""
    return "\x1b]2;" + title + "\x07"


# ---------------------------------------------------------------------------
# Progress bar (TERM-104)
# ---------------------------------------------------------------------------


@fieldwise_init
struct ProgressBar(Copyable, Movable, ImplicitlyCopyable):
    """OSC 9;4 progress bar state (value is kept clamped to 0..100)."""

    var state: UInt8
    var value: Int

    def __eq__(self, other: ProgressBar) -> Bool:
        return self.state == other.state and self.value == other.value


comptime PROGRESS_NONE = UInt8(0)
comptime PROGRESS_DEFAULT = UInt8(1)
comptime PROGRESS_ERROR = UInt8(2)
comptime PROGRESS_INDETERMINATE = UInt8(3)
comptime PROGRESS_WARNING = UInt8(4)


def progress_state_name(state: UInt8) -> String:
    if state == PROGRESS_NONE:
        return "none"
    if state == PROGRESS_DEFAULT:
        return "default"
    if state == PROGRESS_ERROR:
        return "error"
    if state == PROGRESS_INDETERMINATE:
        return "indeterminate"
    if state == PROGRESS_WARNING:
        return "warning"
    return "unknown"


def new_progress_bar(state: UInt8, value: Int) -> ProgressBar:
    """NewProgressBar: the value is clamped into 0..100 at construction."""
    var v = value
    if v < 0:
        v = 0
    if v > 100:
        v = 100
    return ProgressBar(state, v)


def encode_progress_bar(pb: Optional[ProgressBar]) raises -> String:
    """TERM-104: OSC 9;4;state[;value] BEL; nil resets (state none)."""
    var st = PROGRESS_NONE
    var value = 0
    if pb != None:
        st = pb.value().state
        value = pb.value().value
    if st == PROGRESS_NONE:
        return "\x1b]9;4;0\x07"
    if st == PROGRESS_DEFAULT:
        return "\x1b]9;4;1;" + String(value) + "\x07"
    if st == PROGRESS_ERROR:
        return "\x1b]9;4;2;" + String(value) + "\x07"
    if st == PROGRESS_INDETERMINATE:
        return "\x1b]9;4;3\x07"
    if st == PROGRESS_WARNING:
        return "\x1b]9;4;4;" + String(value) + "\x07"
    raise Error("invalid progress bar state: " + String(Int(st)))


# ---------------------------------------------------------------------------
# Program status (OSC 7501)
# ---------------------------------------------------------------------------


@fieldwise_init
struct ProgramStatus(Copyable, Movable, ImplicitlyCopyable):
    """Program Status Protocol report (x/ansi ProgramStatus)."""

    var state: String
    var id: String
    var app: String
    var kind: String
    var progress: Int
    var has_progress: Bool
    var title: String
    var message: String

    def __eq__(self, other: ProgramStatus) -> Bool:
        return (
            self.state == other.state
            and self.id == other.id
            and self.app == other.app
            and self.kind == other.kind
            and self.progress == other.progress
            and self.has_progress == other.has_progress
            and self.title == other.title
            and self.message == other.message
        )


def _base64_std(data: List[UInt8]) -> String:
    var alphabet = String("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/")
    var out = String()
    var i = 0
    while i + 2 < len(data):
        var n = (Int(data[i]) << 16) | (Int(data[i + 1]) << 8) | Int(data[i + 2])
        var d0 = (n >> 18) & 63
        var d1 = (n >> 12) & 63
        var d2 = (n >> 6) & 63
        var d3 = n & 63
        out += alphabet[byte=d0 : d0 + 1]
        out += alphabet[byte=d1 : d1 + 1]
        out += alphabet[byte=d2 : d2 + 1]
        out += alphabet[byte=d3 : d3 + 1]
        i += 3
    var rem = len(data) - i
    if rem == 1:
        var n = Int(data[i]) << 16
        var d0 = (n >> 18) & 63
        var d1 = (n >> 12) & 63
        out += alphabet[byte=d0 : d0 + 1]
        out += alphabet[byte=d1 : d1 + 1]
        out += "=="
    elif rem == 2:
        var n = (Int(data[i]) << 16) | (Int(data[i + 1]) << 8)
        var d0 = (n >> 18) & 63
        var d1 = (n >> 12) & 63
        var d2 = (n >> 6) & 63
        out += alphabet[byte=d0 : d0 + 1]
        out += alphabet[byte=d1 : d1 + 1]
        out += alphabet[byte=d2 : d2 + 1]
        out += "="
    return out


def _valid_program_status_segment(s: String) -> Bool:
    var n = s.byte_length()
    if n < 1 or n > 32:
        return False
    var bytes_: List[UInt8] = List[UInt8](capacity=n)
    for b in s.bytes():
        bytes_.append(b)
    for b in bytes_:
        var ok = (
            (b >= UInt8(ord("a")) and b <= UInt8(ord("z")))
            or (b >= UInt8(ord("A")) and b <= UInt8(ord("Z")))
            or (b >= UInt8(ord("0")) and b <= UInt8(ord("9")))
            or b == UInt8(ord("_"))
            or b == UInt8(ord("."))
            or b == UInt8(ord("+"))
            or b == UInt8(ord("-"))
        )
        if not ok:
            return False
    return True


def _valid_program_status_id(id: String) -> Bool:
    if id.byte_length() > 128:
        return False
    var segs = List[String]()
    var current = String()
    for cp in id.codepoints():
        if cp == Codepoint(unsafe_unchecked_codepoint=UInt32(ord("/"))):
            segs.append(current^)
            current = String()
        else:
            current += String(cp)
    segs.append(current^)
    if len(segs) > 8:
        return False
    for seg in segs:
        if not _valid_program_status_segment(seg):
            return False
    return True


def _valid_program_status_kind(kind: String) -> Bool:
    return kind == "permission" or kind == "question" or kind == "auth"


def _program_status_text(s: String, limit: Int) -> String:
    """Sanitize (controls -> single spaces), trim, truncate, base64."""
    var bytes_: List[UInt8] = List[UInt8]()
    var space = False
    for b in s.bytes():
        if b < 0x20 or (b >= 0x7F and b <= 0x9F):
            if not space:
                bytes_.append(UInt8(ord(" ")))
                space = True
            continue
        space = False
        bytes_.append(b)
    # Trim leading/trailing spaces.
    var start = 0
    while start < len(bytes_) and bytes_[start] == UInt8(ord(" ")):
        start += 1
    var end = len(bytes_)
    while end > start and bytes_[end - 1] == UInt8(ord(" ")):
        end -= 1
    var trimmed = List[UInt8]()
    var i = start
    while i < end:
        trimmed.append(bytes_[i])
        i += 1
    if len(trimmed) > limit:
        var cut = List[UInt8]()
        var i = 0
        while i < limit:
            cut.append(trimmed[i])
            i += 1
        trimmed = cut^
        # Trim again after truncation (and avoid splitting UTF-8: drop
        # trailing partial sequences by walking back over continuation
        # bytes; a full re-validation like upstream's utf8.ValidString loop).
        while len(trimmed) > 0 and (
            trimmed[len(trimmed) - 1] & 0xC0
        ) == 0x80:
            var _ = trimmed.pop()
        while len(trimmed) > 0 and (
            trimmed[len(trimmed) - 1] & 0x80
        ) != 0x00:
            var _ = trimmed.pop()
        while len(trimmed) > 0 and trimmed[len(trimmed) - 1] == UInt8(ord(" ")):
            var _ = trimmed.pop()
    if len(trimmed) == 0:
        return ""
    return _base64_std(trimmed)


def set_program_status(s: ProgramStatus) -> String:
    """x/ansi SetProgramStatus: OSC 7501 ; pairs BEL, empty on invalid input."""
    if not (
        s.state == "idle"
        or s.state == "working"
        or s.state == "done"
        or s.state == "blocked"
        or s.state == "error"
        or s.state == "clear"
    ):
        return ""
    if s.id.byte_length() > 0 and not _valid_program_status_id(s.id):
        return ""
    var pairs = List[String]()
    pairs.append("state=" + s.state)
    if s.id.byte_length() > 0:
        pairs.append("id=" + s.id)
    if s.state == "clear":
        return _program_status_sequence(pairs)
    if s.state == "blocked" and _valid_program_status_kind(s.kind):
        pairs.append("kind=" + s.kind)
    if s.has_progress and (s.state == "working" or s.state == "blocked"):
        var p = s.progress
        if p < 0:
            p = 0
        if p > 100:
            p = 100
        pairs.append("progress=" + String(p))
    if _valid_program_status_segment(s.app):
        pairs.append("app=" + s.app)
    var t = _program_status_text(s.title, 192)
    if t.byte_length() > 0:
        pairs.append("title=" + t)
    var m = _program_status_text(s.message, 2048)
    if m.byte_length() > 0:
        pairs.append("msg=" + m)
    return _program_status_sequence(pairs)


def _program_status_sequence(pairs: List[String]) -> String:
    var joined = String()
    var i = 0
    while i < len(pairs):
        if i > 0:
            joined += ":"
        joined += pairs[i]
        i += 1
    return "\x1b]7501;" + joined + "\x07"


def encode_program_status(ps: Optional[ProgramStatus]) raises -> String:
    """TERM-105 encode side: nil clears every record (OSC 7501 state=clear)."""
    if ps == None:
        return "\x1b]7501;state=clear\x07"
    var seq = set_program_status(ps.value())
    if seq.byte_length() == 0:
        raise Error(
            'invalid program status: state="'
            + ps.value().state
            + '" id="'
            + ps.value().id
            + '"'
        )
    return seq


# ---------------------------------------------------------------------------
# Bracketed paste / mouse (TERM-082, TERM-074, TERM-075)
# ---------------------------------------------------------------------------


def encode_bracketed_paste(enable: Bool) -> String:
    """TERM-082 encode side: `CSI ? 2004 h/l`."""
    if enable:
        return "\x1b[?2004h"
    return "\x1b[?2004l"


@fieldwise_init
struct MouseMode(Copyable, Movable, ImplicitlyCopyable):
    """Mouse tracking mode (TERM-074)."""

    var value: UInt8

    def __eq__(self, other: MouseMode) -> Bool:
        return self.value == other.value


comptime MOUSE_MODE_NONE = MouseMode(0)
comptime MOUSE_MODE_PRESS = MouseMode(1)
comptime MOUSE_MODE_CLICK = MouseMode(2)
comptime MOUSE_MODE_DRAG = MouseMode(3)
comptime MOUSE_MODE_MOTION = MouseMode(4)


def encode_mouse_mode(mode: MouseMode) -> String:
    """TERM-074 encode side: mode set, or none resets 9/1000/1002/1003."""
    if mode == MOUSE_MODE_NONE:
        return "\x1b[?9l\x1b[?1000l\x1b[?1002l\x1b[?1003l"
    if mode == MOUSE_MODE_PRESS:
        return "\x1b[?9h"
    if mode == MOUSE_MODE_CLICK:
        return "\x1b[?1000h"
    if mode == MOUSE_MODE_DRAG:
        return "\x1b[?1002h"
    return "\x1b[?1003h"


@fieldwise_init
struct MouseEncoding(Copyable, Movable, ImplicitlyCopyable):
    """Mouse report encoding (TERM-075)."""

    var value: UInt8

    def __eq__(self, other: MouseEncoding) -> Bool:
        return self.value == other.value


comptime MOUSE_ENCODING_LEGACY = MouseEncoding(0)
comptime MOUSE_ENCODING_SGR = MouseEncoding(1)
comptime MOUSE_ENCODING_SGR_PIXEL = MouseEncoding(2)


def encode_mouse_encoding(enc: MouseEncoding) -> String:
    """TERM-075 encode side: encoding set, or legacy resets 1006/1015/1016."""
    if enc == MOUSE_ENCODING_LEGACY:
        return "\x1b[?1006l\x1b[?1015l\x1b[?1016l"
    if enc == MOUSE_ENCODING_SGR:
        return "\x1b[?1006h"
    return "\x1b[?1016h"


# ---------------------------------------------------------------------------
# Kitty keyboard enhancements (TERM-066, TERM-067 encode side)
# ---------------------------------------------------------------------------


@fieldwise_init
struct KeyboardEnhancements(
    Copyable, Movable, ImplicitlyCopyable
):
    """Kitty keyboard protocol flags (TERM-066)."""

    var disambiguate_escape_codes: Bool
    var report_event_types: Bool
    var report_alternate_keys: Bool
    var report_all_keys_as_escape_codes: Bool
    var report_associated_text: Bool

    def __eq__(self, other: KeyboardEnhancements) -> Bool:
        return (
            self.disambiguate_escape_codes
            == other.disambiguate_escape_codes
            and self.report_event_types == other.report_event_types
            and self.report_alternate_keys == other.report_alternate_keys
            and self.report_all_keys_as_escape_codes
            == other.report_all_keys_as_escape_codes
            and self.report_associated_text == other.report_associated_text
        )


def new_keyboard_enhancements(flags: Int) -> KeyboardEnhancements:
    """TERM-066: flags <= 0 is empty; only bits 1 (disambiguate) and 2
    (event types) are honoured."""
    var ke = KeyboardEnhancements(False, False, False, False, False)
    if flags <= 0:
        return ke
    ke.disambiguate_escape_codes = (flags & 1) != 0
    ke.report_event_types = (flags & 2) != 0
    return ke


def keyboard_enhancements_flags(ke: KeyboardEnhancements) -> Int:
    """TERM-066: the bitmask used to set the terminal mode."""
    var bits = 0
    if ke.disambiguate_escape_codes:
        bits |= 1
    if ke.report_event_types:
        bits |= 2
    if ke.report_alternate_keys:
        bits |= 4
    if ke.report_all_keys_as_escape_codes:
        bits |= 8
    if ke.report_associated_text:
        bits |= 16
    return bits


def encode_keyboard_enhancements(
    ke: Optional[KeyboardEnhancements],
) -> String:
    """TERM-067 encode side: `CSI = flags ; 1 u` (set given, unset others)."""
    var flags = 0
    if ke != None:
        flags = keyboard_enhancements_flags(ke.value())
    return "\x1b[=" + String(flags) + ";1u"
