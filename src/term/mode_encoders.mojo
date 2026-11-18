"""tui.term.mode_encoders: encoders for terminal modes (task W1.7; 00 §4.10).

Ports ultraviolet's terminal-mode encoders at the pinned commit
(a45b7c86333f9dfedb95f81064e80259b02937f0): `CursorShape`/`EncodeCursorStyle`
(cursor.go), the OSC colour/title/progress-bar encoders (uv.go), and the
Program Status Protocol report (x/ansi v0.11.9 programstatus.go, re-exported
by uv.go). Bytes are pinned exactly by
`tests/goldens/ultraviolet/encode/mode_encoders.json` (decision D16).

Requirements covered:

- TERM-101 (MUST): `CursorShape.encode(blink)` — block/underline/bar map to
  DECSCUSR 1/3/5 blinking, 2/4/6 steady; `encode_cursor_style` emits
  `CSI Ps SP q`.
- TERM-102 (MUST): background/foreground/cursor colours via OSC 11/10/12 with
  `#rrggbb` hex; reset via OSC 111/110/112 (`NoColor` is upstream's nil).
- TERM-103 (MUST): window title via OSC 2, BEL-terminated. The title is
  emitted verbatim (upstream does not escape it); a BEL inside the title just
  terminates the sequence early at the terminal.
- TERM-104 (SHOULD): progress bar via OSC 9;4;state;value with the value
  clamped into 0..100. States none/default/error/indeterminate/warning encode
  as 0/1/2/3/4; none and indeterminate carry no value, and a nil bar (the
  no-argument overload) resets like state none.
- TERM-105 (MAY): Program Status Protocol report via OSC 7501. A nil status
  (the no-argument overload) clears every record. Reports are sanitized
  exactly like x/ansi `SetProgramStatus`: control characters in the free-text
  fields collapse to one space, text is trimmed and truncated to the protocol
  limits (192 bytes title, 2048 bytes message) on UTF-8 boundaries, then
  base64-encoded; an invalid state or record id raises (upstream returns the
  error `invalid program status: state=%q id=%q`); a kind or progress used
  with the wrong state, or an invalid app name, is omitted.

Colour inputs follow `tui.term.color`: `NoColor` resets, `Ansi16`/`Ansi256`
resolve through the pinned x/ansi palette, `RGB` is straight (upstream feeds
alpha-premultiplied `color.Color` values through go-colorful, which
un-premultiplies before formatting hex — see the color module docstring).

Screen-level wiring (re-asserting the title/progress/cursor state on Reset,
re-sending program status on Restore and deliberately not clearing it on
Stop) is 00 §4.18 work (W1.11), not this module.
"""

from std.collections import List
from std import base64

from tui.term.color import Color, NoColor, color_hex


# --- TERM-101: cursor shape (upstream cursor.go) ---


comptime CURSOR_BLOCK = 0
comptime CURSOR_UNDERLINE = 1
comptime CURSOR_BAR = 2


struct CursorShape(Copyable, Movable):
    """DECSCUSR cursor shape: block, underline or bar (upstream cursor.go)."""

    var value: UInt8

    def __init__(out self, value: Int):
        self.value = UInt8(value)

    def encode(self, blink: Bool) -> Int:
        """The DECSCUSR parameter: (shape*2)+1 blinking, +1 more when steady.

        block/underline/bar -> 1/3/5 blinking, 2/4/6 steady.
        """
        var p = Int(self.value) * 2 + 1
        if not blink:
            p += 1
        return p


def encode_cursor_style(shape: CursorShape, blink: Bool) -> String:
    """TERM-101: `CSI Ps SP q` for the cursor shape/blink pair."""
    return "\x1b[" + String(shape.encode(blink)) + " q"


# --- TERM-102: default colours (upstream uv.go EncodeBackground/Foreground/CursorColor) ---


def encode_background_color(c: Color) -> String:
    """TERM-102: OSC 11 ; #rrggbb BEL to set, OSC 111 BEL to reset."""
    if c.isa[NoColor]():
        return "\x1b]111\x07"
    return "\x1b]11;" + color_hex(c) + "\x07"


def encode_foreground_color(c: Color) -> String:
    """TERM-102: OSC 10 ; #rrggbb BEL to set, OSC 110 BEL to reset."""
    if c.isa[NoColor]():
        return "\x1b]110\x07"
    return "\x1b]10;" + color_hex(c) + "\x07"


def encode_cursor_color(c: Color) -> String:
    """TERM-102: OSC 12 ; #rrggbb BEL to set, OSC 112 BEL to reset."""
    if c.isa[NoColor]():
        return "\x1b]112\x07"
    return "\x1b]12;" + color_hex(c) + "\x07"


# --- TERM-103: window title (upstream uv.go EncodeWindowTitle) ---


def encode_window_title(title: String) -> String:
    """TERM-103: OSC 2 ; title BEL. Verbatim: upstream does not escape the
    title, so an embedded BEL terminates the sequence early (golden case
    "with\\x07bel"). An empty title is the Reset-time clear (OSC 2 ; BEL)."""
    return "\x1b]2;" + title + "\x07"


# --- TERM-104: progress bar (upstream uv.go ProgressBar / x/ansi progress.go) ---


comptime PROGRESS_NONE = 0
comptime PROGRESS_DEFAULT = 1
comptime PROGRESS_ERROR = 2
comptime PROGRESS_INDETERMINATE = 3
comptime PROGRESS_WARNING = 4


struct ProgressBarState(Copyable, Movable):
    """Progress bar state (upstream ProgressBarNone..ProgressBarWarning)."""

    var value: UInt8

    def __init__(out self, value: Int):
        self.value = UInt8(value)

    def string(self) -> String:
        """Upstream `ProgressBarState.String()`: "None".."Warning"."""
        var v = Int(self.value)
        if v == PROGRESS_NONE:
            return "None"
        if v == PROGRESS_DEFAULT:
            return "Default"
        if v == PROGRESS_ERROR:
            return "Error"
        if v == PROGRESS_INDETERMINATE:
            return "Indeterminate"
        if v == PROGRESS_WARNING:
            return "Warning"
        return ""


struct ProgressBar(Copyable, Movable):
    """A terminal progress bar (OSC 9;4). `value` is a 0..100 percentage.

    The constructor clamps like upstream `NewProgressBar`; the none and
    indeterminate states ignore the value when encoding.
    """

    var state: ProgressBarState
    var value: Int

    def __init__(out self, state: ProgressBarState, value: Int):
        self.state = state.copy()
        self.value = min(max(value, 0), 100)


def _progress_value(v: Int) -> String:
    # x/ansi Set{Error,Warning}ProgressBar clamp inside the sequence builder
    return String(min(max(v, 0), 100))


def encode_progress_bar() -> String:
    """TERM-104 nil bar: reset to the default (hidden) state — OSC 9;4;0 BEL."""
    return "\x1b]9;4;0\x07"


def encode_progress_bar(pb: ProgressBar) raises -> String:
    """TERM-104: OSC 9 ; 4 ; state [; value] BEL.

    none -> `9;4;0` (reset), default -> `9;4;1;v`, error -> `9;4;2;v`,
    indeterminate -> `9;4;3` (no value), warning -> `9;4;4;v`. An unknown
    state raises (upstream: `invalid progress bar state: %d`).
    """
    var v = _progress_value(pb.value)
    var s = Int(pb.state.value)
    if s == PROGRESS_NONE:
        return "\x1b]9;4;0\x07"
    if s == PROGRESS_DEFAULT:
        return "\x1b]9;4;1;" + v + "\x07"
    if s == PROGRESS_ERROR:
        return "\x1b]9;4;2;" + v + "\x07"
    if s == PROGRESS_INDETERMINATE:
        return "\x1b]9;4;3\x07"
    if s == PROGRESS_WARNING:
        return "\x1b]9;4;4;" + v + "\x07"
    raise Error("invalid progress bar state: " + String(s))


# --- TERM-105: program status (x/ansi v0.11.9 programstatus.go, via uv.go) ---


comptime STATE_IDLE = "idle"
comptime STATE_WORKING = "working"
comptime STATE_DONE = "done"
comptime STATE_BLOCKED = "blocked"
comptime STATE_ERROR = "error"
comptime STATE_CLEAR = "clear"

comptime KIND_PERMISSION = "permission"
comptime KIND_QUESTION = "question"
comptime KIND_AUTH = "auth"

# Protocol limits on decoded text (x/ansi programStatusMaxTitle/Message).
comptime STATUS_MAX_TITLE = 192
comptime STATUS_MAX_MESSAGE = 2048


struct ProgramStatus(Copyable, Movable):
    """One Program Status Protocol (OSC 7501) report.

    `state` is one of the STATE_* strings and validated at encode time (Go's
    `ProgramState` is a string type, so an unknown state is representable and
    must fail at encode — matching upstream keeps the golden "bogus" error
    case exact). Fields otherwise follow x/ansi `ProgramStatus`: `id` is a
    "/"-separated record path (empty = root record), `app` a stable
    machine-readable name, `kind` what a blocked program waits for, and
    `progress`/`has_progress` a 0..100 percentage used only with working and
    blocked states. `title` and `message` are free text, sanitized and
    base64-encoded on the wire.
    """

    var state: String
    var id: String
    var app: String
    var kind: String
    var progress: Int
    var has_progress: Bool
    var title: String
    var message: String

    def __init__(
        out self,
        state: String,
        id: String = "",
        app: String = "",
        kind: String = "",
        progress: Int = 0,
        has_progress: Bool = False,
        title: String = "",
        message: String = "",
    ):
        self.state = state.copy()
        self.id = id
        self.app = app
        self.kind = kind
        self.progress = progress
        self.has_progress = has_progress
        self.title = title
        self.message = message


def _is_space_rune(cp: Int) -> Bool:
    # Go unicode.IsSpace. Post-sanitize, \t..\r and U+0085 have already become
    # ' ', so this covers the rest of the whitespace set.
    return (
        cp == 0x20
        or cp == 0xA0
        or cp == 0x1680
        or (cp >= 0x2000 and cp <= 0x200A)
        or cp == 0x2028
        or cp == 0x2029
        or cp == 0x202F
        or cp == 0x205F
        or cp == 0x3000
    )


def _bytes_of(s: String) -> List[UInt8]:
    # Raw UTF-8 bytes of a String. `s[byte=i]` is a one-codepoint span, not
    # a byte, so rune-level helpers work on this list instead (the same
    # pattern as tui.term.width).
    var buf = List[UInt8](capacity=s.byte_length())
    for b in s.bytes():
        buf.append(b)
    return buf^


def _decode_rune(buf: List[UInt8], i: Int, n: Int) -> Tuple[Int, Int, Bool]:
    """Strict UTF-8 decode at buf[i] -> (codepoint, size, valid).

    Mirrors Go utf8.DecodeRune semantics: reject bad leads (C0/C1, lone
    continuations, F5..FF), bad continuations, overlong forms, surrogates and
    anything above U+10FFFF. Invalid input decodes as size 1 (the caller
    substitutes U+FFFD, like Go range/ToValidUTF8). Mojo String literals
    cannot hold invalid UTF-8 (hex escapes encode codepoints, not bytes), so
    the invalid path is defensive parity with upstream.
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
        lo = 0x800
    elif b0 < 0xF5:
        need = 3
        cp = b0 & 0x07
        lo = 0x10000
    else:
        return (0xFFFD, 1, False)
    if i + need >= n:
        return (0xFFFD, 1, False)
    var k = 1
    while k <= need:
        var b = Int(buf[i + k])
        if b < 0x80 or b >= 0xC0:
            return (0xFFFD, 1, False)
        cp = (cp << 6) | (b & 0x3F)
        k += 1
    if cp < lo or (cp >= 0xD800 and cp <= 0xDFFF) or cp > 0x10FFFF:
        return (0xFFFD, 1, False)
    return (cp, 1 + need, True)


def _sanitize_text(s: String) -> String:
    """x/ansi programStatusText, stage 1: ToValidUTF8 + control substitution.

    Invalid UTF-8 becomes U+FFFD; C0 controls and the C1 range U+007F..U+009F
    collapse to a single space run (one space for consecutive controls).
    Valid runes are copied by slicing the (valid-UTF-8) input on rune
    boundaries; U+FFFD and the substituted space are appended as literals.
    """
    var buf = _bytes_of(s)
    var n = len(buf)
    var out = String()
    var i = 0
    var last_sub_space = False
    while i < n:
        var decoded = _decode_rune(buf, i, n)
        var cp = decoded[0]
        var size = decoded[1]
        var valid = decoded[2]
        if not valid:
            out += "\uFFFD"
            last_sub_space = False
            i += 1
            continue
        if cp < 0x20 or (cp >= 0x7F and cp <= 0x9F):
            if not last_sub_space:
                out += " "
                last_sub_space = True
            i += size
            continue
        out += s[byte = i : i + size]
        last_sub_space = False
        i += size
    return out^


def _trim_spaces(s: String) -> String:
    """Go strings.TrimSpace over the sanitizer output (rune-wise)."""
    var buf = _bytes_of(s)
    var n = len(buf)
    var i = 0
    while i < n:
        var lead = _decode_rune(buf, i, n)
        if not _is_space_rune(lead[0]):
            break
        i += lead[1]
    var start = i
    i = n
    while i > start:
        # walk back one rune from the end
        var j = i - 1
        while j > start:
            var b = Int(buf[j])
            if b < 0x80 or b >= 0xC0:
                break
            j -= 1
        var tail = _decode_rune(buf, j, n)
        if not _is_space_rune(tail[0]):
            break
        i = j
    if start >= i:
        return ""
    return String(s[byte=start:i])


def _truncate_utf8(s: String, limit: Int) -> String:
    """Cut at `limit` bytes, backing off to a rune boundary (Go: s[:limit]
    then drop bytes while !utf8.ValidString — equivalent on valid input)."""
    var n = s.byte_length()
    if n <= limit:
        return s
    var buf = _bytes_of(s)
    var i = 0
    while i < limit and i < n:
        var decoded = _decode_rune(buf, i, n)
        var size = decoded[1]
        if i + size > limit:
            break
        i += size
    return String(s[byte=0:i])


def _program_status_text(s: String, limit: Int) -> String:
    """x/ansi programStatusText: sanitize, trim, truncate to `limit` bytes on
    a UTF-8 boundary, re-trim; empty result encodes as nothing (omitted)."""
    var t = _trim_spaces(_sanitize_text(s))
    if t.byte_length() > limit:
        t = _trim_spaces(_truncate_utf8(t, limit))
    if t == "":
        return ""
    return base64.b64encode(t)


def _valid_segment(seg: String) -> Bool:
    # [A-Za-z0-9_.+-]{1,32} (x/ansi validProgramStatusSegment)
    var buf = _bytes_of(seg)
    var n = len(buf)
    if n < 1 or n > 32:
        return False
    var i = 0
    while i < n:
        var c = Int(buf[i])
        var ok = (
            (c >= 0x61 and c <= 0x7A)
            or (c >= 0x41 and c <= 0x5A)
            or (c >= 0x30 and c <= 0x39)
            or c == 0x5F  # _
            or c == 0x2E  # .
            or c == 0x2B  # +
            or c == 0x2D  # -
        )
        if not ok:
            return False
        i += 1
    return True


def _valid_id(id: String) -> Bool:
    # <=128 bytes, <=8 "/"-separated segments, each a valid segment
    var buf = _bytes_of(id)
    if len(buf) > 128:
        return False
    var count = 1
    var i = 0
    var n = len(buf)
    var seg_start = 0
    while i <= n:
        if i == n or Int(buf[i]) == 0x2F:  # '/'
            if not _valid_segment(String(id[byte=seg_start:i])):
                return False
            count += 1
            seg_start = i + 1
            if count > 8:
                return False
        i += 1
    return True


def _valid_kind(kind: String) -> Bool:
    return kind == KIND_PERMISSION or kind == KIND_QUESTION or kind == KIND_AUTH


def _join_pairs(pairs: List[String]) -> String:
    var out = String()
    var first = True
    for p in pairs:
        if not first:
            out += ":"
        first = False
        out += p
    return out^


def encode_program_status() -> String:
    """TERM-105 nil status: remove every record — OSC 7501;state=clear BEL."""
    return "\x1b]7501;state=clear\x07"


def encode_program_status(ps: ProgramStatus) raises -> String:
    """TERM-105: one OSC 7501 ; key=value[:...] BEL report.

    Pairs in upstream order: state, id (when set), kind (blocked only, valid
    kinds only), progress (working/blocked with has_progress, clamped), app
    (valid names only), title, msg — free text sanitized and base64-encoded.
    An unknown state or an invalid record id raises
    `invalid program status: state="..." id="..."` (upstream returns the
    equivalent error and writes nothing).
    """
    var known_state = (
        ps.state == STATE_IDLE
        or ps.state == STATE_WORKING
        or ps.state == STATE_DONE
        or ps.state == STATE_BLOCKED
        or ps.state == STATE_ERROR
        or ps.state == STATE_CLEAR
    )
    if not known_state:
        raise Error(
            'invalid program status: state="' + ps.state + '" id="' + ps.id + '"'
        )
    if ps.id != "" and not _valid_id(ps.id):
        raise Error(
            'invalid program status: state="' + ps.state + '" id="' + ps.id + '"'
        )

    var pairs = List[String](capacity=8)
    pairs.append("state=" + ps.state)
    if ps.id != "":
        pairs.append("id=" + ps.id)
    if ps.state == STATE_CLEAR:
        # clear carries nothing but the (optional) id
        return "\x1b]7501;" + _join_pairs(pairs) + "\x07"
    if ps.state == STATE_BLOCKED and _valid_kind(ps.kind):
        pairs.append("kind=" + ps.kind)
    if ps.has_progress and (ps.state == STATE_WORKING or ps.state == STATE_BLOCKED):
        pairs.append("progress=" + String(min(max(ps.progress, 0), 100)))
    if _valid_segment(ps.app):
        pairs.append("app=" + ps.app)
    var title = _program_status_text(ps.title, STATUS_MAX_TITLE)
    if title != "":
        pairs.append("title=" + title)
    var message = _program_status_text(ps.message, STATUS_MAX_MESSAGE)
    if message != "":
        pairs.append("msg=" + message)
    return "\x1b]7501;" + _join_pairs(pairs) + "\x07"
